import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import '../ortak/yardimcilar.dart';
import 'duyuru_verileri.dart';
import 'icerik_yonetimi.dart';

// DUYURULARIN VERİTABANI BAĞLANTISI (Modül D)
//
//   duyurular/{id}         metin, yayımlayan kulüp (resmî duyuruda boş), anket ve oylar
//                          bitis: bu andan sonra görünmez (süresizde çok ileri bir tarih)
//   duyuruYorumlari/{id}   duyuruId, yazar, metin, kaldirildi
//   kurulum/duyuruBitis    bütün duyurularda `bitis` alanı var işareti
//
// Süresi dolan duyuruyu sunucu göndermez: sorgu "bitis > şimdi" diye süzer. Bu süzgeç, alanı
// hiç olmayan eski kayıtları da gizlerdi. Bu yüzden yönetim ilk girişinde eski duyurulara alanı
// ekler ve işareti koyar; işaret yokken eskisi gibi hepsi okunur (ekran süresi dolanı gizler).

const String koleksiyonDuyurular = 'duyurular';
const String koleksiyonDuyuruYorumlari = 'duyuruYorumlari';

const String _bitisIsareti = 'duyuruBitis';
final DateTime _suresiz = DateTime.utc(9999);
bool _bitisSuzulur = false;

Future<void> _bitisHazirla(CollectionReference<Belge> kolon, Oturum oturum) async {
  _bitisSuzulur = false;
  DocumentReference<Belge> isaret = kolon.firestore.collection('kurulum').doc(_bitisIsareti);
  try {
    _bitisSuzulur = (await isaret.get().timeout(const Duration(seconds: 5))).exists;
    if (_bitisSuzulur || !oturum.admin) return;
    List<QueryDocumentSnapshot<Belge>> eksikler = [
      for (QueryDocumentSnapshot<Belge> b in (await kolon.get()).docs)
        if (!b.data().containsKey('bitis')) b,
    ];
    // Bir toplu yazmaya en çok 500 işlem sığar; işaret hepsi bittikten sonra konur
    for (int i = 0; i < eksikler.length; i += 400) {
      WriteBatch toplu = kolon.firestore.batch();
      for (QueryDocumentSnapshot<Belge> b in eksikler.skip(i).take(400)) {
        toplu.update(b.reference, {'bitis': zamanYaz(_suresiz)});
      }
      await toplu.commit();
    }
    await isaret.set({'tarih': FieldValue.serverTimestamp()});
    _bitisSuzulur = true;
  } catch (hata) {
    debugPrint('Duyuru bitiş işareti okunamadı, duyurular süzülmeden okunacak: $hata');
  }
}

// Örnek duyuruların yalnızca "24 Kasım" gibi yazısı var; sıralama için tarihe çevrilir
DateTime _yazidanTarih(String yazi) {
  List<String> p = yazi.split(' ');
  int gun = int.tryParse(p.first) ?? 0;
  int ay = p.length > 1 ? aylar.indexOf(p[1]) + 1 : 0;
  return gun > 0 && ay > 0 ? DateTime(2026, ay, gun) : DateTime.now();
}

Belge duyuruBelgesi(Duyuru d) {
  d.an ??= d.belgesiVar ? _yazidanTarih(d.tarih) : DateTime.now();
  String kulupId = d.kulupDuyurusu ? (kulupBul(d.birim)?.belgeKimligi ?? '') : '';
  Anket? a = d.anket;
  return {
    'baslik': d.baslik,
    'ozet': d.ozet,
    'metin': d.metin,
    'kulupId': kulupId,
    'birim': kulupId.isEmpty ? d.birim : '',
    'tarih': d.tarih,
    'an': zamanYaz(d.an),
    'resmi': d.resmi,
    'uygulama': d.uygulama,
    'ikon': ikonAdi(d.ikon),
    'renk': d.renk.toARGB32(),
    'ikonRengi': d.ikonRengi.toARGB32(),
    'gorsel': d.gorsel,
    'yorumlaraAcik': d.yorumlaraAcik,
    'duzenlendi': d.duzenlendi,
    'bitis': d.bitisEksik ? null : zamanYaz(d.bitis ?? _suresiz),
    'anketSoru': a?.soru,
    'anketSecenekler': List.of(a?.secenekler ?? const <String>[]),
    'anketKapali': a?.kapali ?? false,
    'oylar': {
      for (MapEntry<String, int> o in (a?.oylar ?? const <String, int>{}).entries)
        kimligeCevir(o.key): o.value,
    },
  };
}

Duyuru duyuruOku(String id, Belge v, Duyuru? eski) {
  String kulupId = yaziOku(v, 'kulupId');
  Kulup? kulup = kulupler.where((k) => k.belgeKimligi == kulupId).firstOrNull;
  String? soru = yaziVarsa(v, 'anketSoru');
  DateTime? bitis = zamanVarsa(v, 'bitis');
  Duyuru d = eski ??
      Duyuru(
        baslik: '',
        ozet: '',
        metin: '',
        birim: '',
        tarih: yaziOku(v, 'tarih'),
        resmi: evetMi(v, 'resmi'),
        uygulama: evetMi(v, 'uygulama'),
        ikon: ikonBul(yaziOku(v, 'ikon'), Icons.campaign),
        renk: Color(sayiOku(v, 'renk', 0xFFFFF1C1)),
        ikonRengi: Color(sayiOku(v, 'ikonRengi', 0xFF231F20)),
      );
  d
    ..baslik = yaziOku(v, 'baslik')
    ..ozet = yaziOku(v, 'ozet')
    ..metin = yaziOku(v, 'metin')
    ..birim = kulup?.ad ?? yaziOku(v, 'birim')
    ..an = zamanOku(v, 'an')
    ..gorsel = yaziVarsa(v, 'gorsel')
    ..yorumlaraAcik = evetMi(v, 'yorumlaraAcik')
    ..duzenlendi = evetMi(v, 'duzenlendi')
    ..bitis = bitis == null || bitis.year > 9000 ? null : bitis
    ..bitisEksik = bitis == null;
  if (soru != null) {
    d.anket ??= Anket(soru: soru, secenekler: yaziListesi(v, 'anketSecenekler'));
    d.anket!
      ..kapali = evetMi(v, 'anketKapali')
      ..oylar.clear()
      ..oylar.addAll({
        for (MapEntry<String, dynamic> o in haritaOku(v, 'oylar').entries)
          if (o.value is num) epostayaCevir(o.key): (o.value as num).toInt(),
      });
  }
  return d;
}

List<Esitleme<Object>> duyuruEsitlemeleri() {
  for (Duyuru d in duyurular) {
    d.belgesiVar = true; // örnek kayıt: tarihi yazısından hesaplanır
  }
  Esitleme<Duyuru> duyuru = Esitleme<Duyuru>(
    ad: 'Duyuru',
    koleksiyon: koleksiyonDuyurular,
    liste: () => duyurular,
    ornekleriYukle: true,
    yaz: duyuruBelgesi,
    oku: duyuruOku,
    haritalar: const {'oylar'},
    hazirla: _bitisHazirla,
    // Süresi dolanları yalnızca yönetim ve kulübünün duyurularını yönetenler okur
    sorgular: (k, o) => o.admin || !_bitisSuzulur
        ? [k]
        : [
            k.where('bitis', isGreaterThan: zamanYaz(DateTime.now())),
            for (Kulup kulup in kulupler)
              if (kulup.belgeKimligi != null && kulupYoneticisiMi(kulup, o.ben))
                k.where('kulupId', isEqualTo: kulup.belgeKimligi),
          ],
    yazilirMi: (d, o) {
      // Eski sürümden sonradan yayımlanan duyuruya bitiş alanını, onu düzenleyebilen ekler
      if (d.bitisEksik && (o.admin || duyuruYetkisiVarMi(d, yetkiGonderiYonet, o.ben))) {
        d.bitisEksik = false;
      }
      return true;
    },
    sirala: (a, b) => (b.an ?? DateTime.now()).compareTo(a.an ?? DateTime.now()),
  );

  List<Yorum> hepsi() => [
        for (Duyuru d in duyurular)
          if (duyuru.kimlik(d) != null) ...d.yorumlar,
      ];
  Duyuru? duyurusu(Yorum y) => duyurular.where((d) => d.yorumlar.contains(y)).firstOrNull;
  Expando<Duyuru> gelenDuyurusu = Expando();

  return [
    duyuru,
    Esitleme<Yorum>(
      ad: 'Yorum',
      koleksiyon: koleksiyonDuyuruYorumlari,
      liste: hepsi,
      ornekleriYukle: true,
      ornekler: hepsi,
      yaz: (y) {
        y.an ??= DateTime.now();
        Duyuru? d = gelenDuyurusu[y] ?? duyurusu(y);
        return {
          'duyuruId': d == null ? '' : duyuru.kimlik(d),
          'yazar': kimligeCevir(y.yazarEposta),
          'yazarAd': y.yazarAd,
          'metin': y.metin,
          'an': zamanYaz(y.an),
          'kaldirildi': y.kaldirildi,
        };
      },
      oku: (id, v, eski) {
        Duyuru? d = duyuru.bul(yaziOku(v, 'duyuruId'));
        if (d == null) return null;
        Yorum y = eski ??
            Yorum(
              yazarAd: yaziOku(v, 'yazarAd'),
              yazarEposta: epostayaCevir(yaziOku(v, 'yazar')),
              metin: yaziOku(v, 'metin'),
            );
        gelenDuyurusu[y] = d;
        return y
          ..an = zamanOku(v, 'an')
          ..kaldirildi = evetMi(v, 'kaldirildi');
      },
      ekle: (y) {
        List<Yorum>? liste = gelenDuyurusu[y]?.yorumlar;
        if (liste == null || liste.contains(y)) return;
        liste
          ..add(y)
          ..sort((a, b) => (a.an ?? DateTime.now()).compareTo(b.an ?? DateTime.now()));
      },
      cikar: (y) => (gelenDuyurusu[y] ?? duyurusu(y))?.yorumlar.remove(y),
      yazilirMi: (y, o) {
        if (y.yazarEposta == o.ben.eposta || o.admin) return true;
        Duyuru? d = gelenDuyurusu[y] ?? duyurusu(y);
        return d != null && duyuruYetkisiVarMi(d, yetkiYorumDenetle, o.ben);
      },
      sorgular: (CollectionReference<Belge> k, _) => [k],
    ),
  ];
}
