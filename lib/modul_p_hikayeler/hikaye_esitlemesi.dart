import 'package:cloud_firestore/cloud_firestore.dart';

import '../modul_k_kisiler/engel_listesi.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart' show Mesaj;
import '../modul_q_su_an/su_an_verileri.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'hikaye_verileri.dart';

// HİKÂYELERİN VE "ŞU AN"IN VERİTABANI BAĞLANTISI (Modül P ve Q)
//
//   hikayeler/{no}               yazar, tur, gorsel, metin, zemin, olusturma, bitis
//   hikayeGorulmeleri/{no_uid}   { hikayeNo, sahip, kisi, emoji, gun }
//   hikayeYanitlari/{id}         { hikayeNo, sahip, kisi, metin, zaman, gun }
//   suAnMesajlari/{id}           aktiviteNo, gonderen, metin, zaman  (grup sohbeti)
//   aktiviteler/{no}             yazar, kategori, metin, konum, gorsel, olusturma, katilanlar
//
// Bir hikâyeyi kimin gördüğünü, tepkileri ve yanıtları yalnızca hikâye sahibi ile o kişinin
// kendisi okuyabilir. Süresi dolanlar sorgulara girmez.

class _Gorulme {
  final Hikaye hikaye;
  final String eposta;
  final String emoji;
  _Gorulme(this.hikaye, this.eposta, this.emoji);
}

// Hikâyenin paylaşıldığı gün; görülme ve yanıtların yalnızca son iki günü okunur
String _gun(DateTime z) => z.toUtc().toIso8601String().substring(0, 10);
List<String> _sonGunler() {
  DateTime simdi = DateTime.now();
  return [_gun(simdi), _gun(simdi.subtract(const Duration(days: 1)))];
}

Hikaye? _hikayeBul(int no) => hikayeler.where((h) => h.no == no).firstOrNull;

List<Query<Belge>> _hikayeBaglari(CollectionReference<Belge> k, Oturum o) => [
      for (String alan in ['kisi', 'sahip'])
        k.where(alan, isEqualTo: o.uid).where('gun', whereIn: _sonGunler()),
    ];

List<Esitleme<Object>> hikayeEsitlemeleri() {
  Expando<Hikaye> hikayesi = Expando(); // yanıt → hikâyesi
  return [
    Esitleme<Hikaye>(
      ad: 'Hikâye',
      koleksiyon: 'hikayeler',
      liste: () => hikayeler,
      ornekleriYukle: true,
      kimlikUret: (h) => '${h.no}',
      // Yönetim, şikâyet edilen hikâyeyi kaldırabilir
      yazilirMi: (h, o) => h.yazarEposta == o.ben.eposta || o.admin,
      yaz: (h) => {
        'no': h.no,
        'yazar': kimligeCevir(h.yazarEposta),
        'tur': h.tur,
        'gorsel': h.gorsel,
        'metin': h.metin,
        'zemin': h.zemin,
        'olusturma': zamanYaz(h.olusturma),
        'bitis': zamanYaz(h.bitis),
      },
      oku: (id, v, eski) =>
          eski ??
          Hikaye(
            no: sayiOku(v, 'no'),
            yazarEposta: epostayaCevir(yaziOku(v, 'yazar')),
            tur: yaziOku(v, 'tur'),
            gorsel: yaziVarsa(v, 'gorsel'),
            metin: yaziOku(v, 'metin'),
            zemin: sayiOku(v, 'zemin', 0xFF231F20),
            olusturma: zamanOku(v, 'olusturma'),
          ),
      sorgular: (k, o) =>
          engelsizSorgular(k.where('bitis', isGreaterThan: Timestamp.now()), 'yazar', o),
      sorguDurumu: engelDurumu,
      sirala: (a, b) => a.olusturma.compareTo(b.olusturma),
    ),
    Esitleme<_Gorulme>(
      ad: 'Hikâye tepkisi',
      koleksiyon: 'hikayeGorulmeleri',
      liste: () => [
        for (Hikaye h in hikayeler)
          for (String e in {...h.gorenler, ...h.tepkiler.keys}) _Gorulme(h, e, h.tepkiler[e] ?? ''),
      ],
      ornekleriYukle: true,
      sessiz: true, // hikâye bakarken silinmiş olabilir
      kimlikUret: (g) => '${g.hikaye.no}_${kimligeCevir(g.eposta)}',
      yazilirMi: (g, o) => g.eposta == o.ben.eposta,
      yaz: (g) => {
        'hikayeNo': g.hikaye.no,
        'sahip': kimligeCevir(g.hikaye.yazarEposta),
        'kisi': kimligeCevir(g.eposta),
        'emoji': g.emoji,
        'gun': _gun(g.hikaye.olusturma),
      },
      oku: (id, v, _) {
        Hikaye? h = _hikayeBul(sayiOku(v, 'hikayeNo'));
        return h == null
            ? null
            : _Gorulme(h, epostayaCevir(yaziOku(v, 'kisi')), yaziOku(v, 'emoji'));
      },
      ekle: (g) {
        g.hikaye.gorenler.add(g.eposta);
        if (g.emoji.isNotEmpty) g.hikaye.tepkiler[g.eposta] = g.emoji;
      },
      cikar: (g) {
        g.hikaye.gorenler.remove(g.eposta);
        g.hikaye.tepkiler.remove(g.eposta);
      },
      sorgular: _hikayeBaglari,
    ),
    Esitleme<HikayeYaniti>(
      ad: 'Hikâye yanıtı',
      koleksiyon: 'hikayeYanitlari',
      liste: () {
        List<HikayeYaniti> hepsi = [];
        for (Hikaye h in hikayeler) {
          for (HikayeYaniti y in h.yanitlar) {
            hikayesi[y] = h;
            hepsi.add(y);
          }
        }
        return hepsi;
      },
      silinebilir: false,
      yazilirMi: (y, o) => y.yazarEposta == o.ben.eposta,
      yaz: (y) => {
        'hikayeNo': hikayesi[y]!.no,
        'sahip': kimligeCevir(hikayesi[y]!.yazarEposta),
        'kisi': kimligeCevir(y.yazarEposta),
        'metin': y.metin,
        'zaman': zamanYaz(y.zaman),
        'gun': _gun(hikayesi[y]!.olusturma),
      },
      oku: (id, v, eski) {
        if (eski != null) return eski;
        Hikaye? h = _hikayeBul(sayiOku(v, 'hikayeNo'));
        if (h == null) return null;
        HikayeYaniti y = HikayeYaniti(
            epostayaCevir(yaziOku(v, 'kisi')), yaziOku(v, 'metin'), zamanOku(v, 'zaman'));
        hikayesi[y] = h;
        return y;
      },
      ekle: (y) => hikayesi[y]!.yanitlar
        ..add(y)
        ..sort((a, b) => a.zaman.compareTo(b.zaman)),
      cikar: (y) => hikayesi[y]?.yanitlar.remove(y),
      sorgular: _hikayeBaglari,
    ),
    Esitleme<Aktivite>(
      ad: 'Şu an paylaşımı',
      koleksiyon: 'aktiviteler',
      liste: () => aktiviteler,
      ornekleriYukle: true,
      kimlikUret: (a) => '${a.no}',
      yaz: (a) => {
        'no': a.no,
        'yazar': kimligeCevir(a.yazarEposta),
        'kategori': a.kategori,
        'metin': a.metin,
        'konum': a.konum,
        'gorsel': a.gorsel,
        'olusturma': zamanYaz(a.olusturma),
        'katilanlar': kimlikler(a.katilanlar)..sort(),
      },
      oku: (id, v, eski) => (eski ??
          Aktivite(
            no: sayiOku(v, 'no'),
            yazarEposta: epostayaCevir(yaziOku(v, 'yazar')),
            kategori: yaziOku(v, 'kategori'),
            metin: yaziOku(v, 'metin'),
            konum: yaziOku(v, 'konum'),
            gorsel: yaziVarsa(v, 'gorsel'),
            olusturma: zamanOku(v, 'olusturma'),
          ))
        ..katilanlar.clear()
        ..katilanlar.addAll(epostalar(v, 'katilanlar')),
      kumeler: const {'katilanlar'},
      sorgular: (k, o) => engelsizSorgular(
          k.where('olusturma', isGreaterThan: zamanYaz(DateTime.now().subtract(aktiviteOmru))),
          'yazar',
          o),
      sorguDurumu: engelDurumu,
      sirala: (a, b) => a.olusturma.compareTo(b.olusturma),
    ),
    _suAnMesajEsitlemesi(), // paylaşımlardan sonra: sorguları katıldıklarıma bağlı
  ];
}

// Grup sohbeti: yalnızca sahibi ya da katılanı olduğum paylaşımların mesajları okunur.
// Her paylaşım ayrı sorgudur; kural, sorgudaki numaradan katılımı denetler.
Esitleme<Mesaj> _suAnMesajEsitlemesi() {
  late final Esitleme<Mesaj> e;
  Expando<Aktivite> aktivitesi = Expando();
  List<int> sohbetlerim(Oturum o) => [
        for (Aktivite a in aktiviteler)
          if (suAnSohbetindeMi(a, o.ben)) a.no,
      ]..sort();
  return e = Esitleme<Mesaj>(
    ad: 'Grup mesajı',
    koleksiyon: 'suAnMesajlari',
    liste: () => [
      for (Aktivite a in aktiviteler)
        for (Mesaj m in a.mesajlar) _bagla(aktivitesi, m, a),
    ],
    silinebilir: false,
    yazilirMi: (m, o) => e.kimlik(m) == null && m.gonderenEposta == o.ben.eposta,
    yaz: (m) => {
      'aktiviteNo': aktivitesi[m]!.no,
      'gonderen': kimligeCevir(m.gonderenEposta),
      'metin': m.metin,
      'zaman': zamanYaz(m.zaman),
    },
    oku: (id, v, eski) {
      if (eski != null) return eski;
      int no = sayiOku(v, 'aktiviteNo');
      Aktivite? a = aktiviteler.where((x) => x.no == no).firstOrNull;
      if (a == null) return null; // paylaşımı henüz gelmedi
      return _bagla(
        aktivitesi,
        Mesaj(
          gonderenEposta: epostayaCevir(yaziOku(v, 'gonderen')),
          metin: yaziOku(v, 'metin'),
          zaman: zamanOku(v, 'zaman'),
        ),
        a,
      );
    },
    ekle: (m) => aktivitesi[m]!.mesajlar
      ..add(m)
      ..sort((a, b) => a.zaman.compareTo(b.zaman)),
    cikar: (m) => aktivitesi[m]?.mesajlar.remove(m),
    sorgular: (k, o) => [
      for (int no in sohbetlerim(o)) k.where('aktiviteNo', isEqualTo: no),
    ],
    sorguDurumu: (o) => sohbetlerim(o).join(','),
  );
}

Mesaj _bagla(Expando<Aktivite> aktivitesi, Mesaj m, Aktivite a) {
  aktivitesi[m] = a;
  return m;
}
