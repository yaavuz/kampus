import 'package:cloud_firestore/cloud_firestore.dart';

import '../ortak/kullanici.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'mesaj_verileri.dart';

// MESAJLARIN VERİTABANI BAĞLANTISI (Modül H)
//
//   sohbetler/{uid_uid}  kisiler, baslatan, okunan {uid: okuduğu mesaj sayısı}, yaziyor {uid: an}
//   mesajlar/{id}        sohbetId, kisiler, gonderen, metin, gorsel, zaman  (değiştirilemez)
//
// İkisini de yalnızca sohbetin iki kişisi okur; üniversite yönetimi de okuyamaz. Yönetim
// yalnızca şikâyetle birlikte gönderilen mesaj kopyalarını görür.

String _sohbetKimligi(Sohbet s) => (kimlikler(s.katilimcilar)..sort()).join('_');

// "Yazıyor" bilgisi her tuşta değil en çok üç saniyede bir yazılsın diye yukarı yuvarlanır
Timestamp _yaziyorAni(DateTime an) {
  const int adim = 3000;
  return Timestamp.fromMillisecondsSinceEpoch((an.millisecondsSinceEpoch / adim).ceil() * adim);
}

List<Esitleme<Object>> mesajEsitlemeleri() {
  late final Esitleme<Sohbet> sohbetE;
  late final Esitleme<Mesaj> mesajE;
  Expando<Sohbet> sohbeti = Expando(); // mesaj → ait olduğu sohbet
  Oturum? yuklenen; // ilk yükleme bitti: bundan sonra gelen mesaj gerçekten yenidir
  Esitleyici.uygulaninca.add(() => yuklenen = Esitleyici.oturum);
  bool canli() => yuklenen != null && identical(yuklenen, Esitleyici.oturum);

  sohbetE = Esitleme<Sohbet>(
    ad: 'Sohbet',
    koleksiyon: 'sohbetler',
    liste: () => sohbetler,
    ornekleriYukle: true,
    silinebilir: false,
    kimlikUret: _sohbetKimligi,
    // Açılıp hiç yazılmayan sohbet kaydedilmez
    yazilirMi: (s, _) => s.mesajlar.isNotEmpty || sohbetE.kimlik(s) != null,
    yaz: (s) => {
      'no': s.no,
      'kisiler': kimlikler(s.katilimcilar)..sort(),
      'baslatan': kimligeCevir(s.baslatan ?? ''),
      'olusturma': zamanYaz(s.olusturma),
      'okunan': {
        for (MapEntry<String, int> e in s.okunan.entries) kimligeCevir(e.key): e.value,
      },
      'yaziyor': {
        for (MapEntry<String, DateTime> e in s.yaziyor.entries)
          kimligeCevir(e.key): _yaziyorAni(e.value),
      },
    },
    oku: (id, v, eski) {
      Set<String> kisiler = epostalar(v, 'kisiler');
      // Karşı taraf, benim henüz yazmadığım açık sohbeti başlatmış olabilir
      Sohbet s = eski ??
          sohbetler.where((x) => x.katilimcilar.containsAll(kisiler)).firstOrNull ??
          Sohbet(katilimcilar: kisiler);
      String baslatan = yaziOku(v, 'baslatan');
      return s
        ..no = sayiOku(v, 'no')
        ..baslatan = baslatan.isEmpty ? null : epostayaCevir(baslatan)
        ..olusturma = zamanVarsa(v, 'olusturma')
        ..okunan.clear()
        ..okunan.addAll({
          for (MapEntry<String, dynamic> e in haritaOku(v, 'okunan').entries)
            if (e.value is num) epostayaCevir(e.key): (e.value as num).toInt(),
        })
        ..yaziyor.clear()
        ..yaziyor.addAll({
          for (MapEntry<String, dynamic> e in haritaOku(v, 'yaziyor').entries)
            if (e.value is Timestamp) epostayaCevir(e.key): (e.value as Timestamp).toDate(),
        });
    },
    ekle: (s) {
      if (!sohbetler.contains(s)) sohbetler.add(s);
    },
    cikar: (s) {
      yuklenen = null;
      sohbetler.remove(s);
    },
    haritalar: const {'okunan', 'yaziyor'},
    sorgular: (k, o) => [k.where('kisiler', arrayContains: o.uid)],
  );

  mesajE = Esitleme<Mesaj>(
    ad: 'Mesaj',
    koleksiyon: 'mesajlar',
    liste: () {
      List<Mesaj> hepsi = [];
      for (Sohbet s in sohbetler) {
        for (Mesaj m in s.mesajlar) {
          sohbeti[m] = s;
          hepsi.add(m);
        }
      }
      return hepsi;
    },
    ornekleriYukle: true,
    silinebilir: false,
    yazilirMi: (m, o) => mesajE.kimlik(m) == null && m.gonderenEposta == o.ben.eposta,
    yaz: (m) => {
      'sohbetId': _sohbetKimligi(sohbeti[m]!),
      'kisiler': kimlikler(sohbeti[m]!.katilimcilar)..sort(),
      'gonderen': kimligeCevir(m.gonderenEposta),
      'metin': m.metin,
      'gorsel': m.gorsel,
      'zaman': zamanYaz(m.zaman),
    },
    oku: (id, v, eski) {
      if (eski != null) return eski;
      Sohbet? s = sohbetE.bul(yaziOku(v, 'sohbetId'));
      if (s == null) return null; // sohbeti henüz gelmedi
      Mesaj m = Mesaj(
        gonderenEposta: epostayaCevir(yaziOku(v, 'gonderen')),
        metin: yaziOku(v, 'metin'),
        zaman: zamanOku(v, 'zaman'),
        gorsel: yaziVarsa(v, 'gorsel'),
      );
      sohbeti[m] = s;
      return m;
    },
    ekle: (m) {
      Sohbet s = sohbeti[m]!;
      int sira = s.mesajlar.length;
      while (sira > 0 && s.mesajlar[sira - 1].zaman.isAfter(m.zaman)) {
        sira--;
      }
      s.mesajlar.insert(sira, m);
      // Saati geri olan bir cihazdan gelen mesaj, okunmuşların arasında kaybolmasın
      Kullanici? ben = Esitleyici.oturum?.ben;
      if (canli() && ben != null && m.gonderenEposta != ben.eposta) {
        if ((s.okunan[ben.eposta] ?? 0) > sira) s.okunan[ben.eposta] = sira;
      }
    },
    cikar: (m) {
      Sohbet? s = sohbeti[m];
      if (s == null) return;
      s.mesajlar.remove(m);
      String? ben = Esitleyici.oturum?.ben.eposta;
      if (canli() && ben != null && (s.okunan[ben] ?? 0) > s.mesajlar.length) {
        s.okunan[ben] = s.mesajlar.length; // gönderilemeyen mesaj geri alındı
      }
    },
    sorgular: (k, o) => [k.where('kisiler', arrayContains: o.uid)],
  );
  return [sohbetE, mesajE];
}
