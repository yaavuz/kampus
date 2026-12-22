import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'etkinlik_verileri.dart';

// ETKİNLİK VE KATILIMLARIN VERİTABANI BAĞLANTISI (Modül B ve C)
//
//   etkinlikler/{id}               bilgiler + kimlerin katıldığı:
//       katilanlar   [uid]         yedekler [uid] (sırayla)
//       bekleyenler  [uid]         reddedilenler [uid]
//       adlar        { uid: ad }   gizlenmek isteyenin adı ''
//       ornekKatilimci             örnek veriden gelen, hesabı olmayan katılımcı sayısı
//   katilimlar/{etkinlikId_uid}    öğrenci no, telefon, giriş kodu, yoklama: yalnızca kişinin
//                                  kendisi, kulübün etkinlik yöneticileri ve üniversite yönetimi
//
// Kontenjanı ve yedek sırasını sunucu da denetler: iki kişi son yere aynı anda basarsa
// ikincisinin yazması reddedilir ve ekranı güncel hâle döner.

const String koleksiyonEtkinlikler = 'etkinlikler';
const String koleksiyonKatilimlar = 'katilimlar';

String _kulupKimligi(Etkinlik e) =>
    e.kisiEtkinligi ? '' : (kulupBul(e.duzenleyen)?.belgeKimligi ?? '');

Belge? _bilgiYaz(EtkinlikBilgisi? b) => b == null
    ? null
    : {
        'ad': b.ad.trim(),
        'tur': b.tur,
        'tarih': zamanYaz(yerelSaattenUtc(b.tarih, istanbulSaatDilimi)),
        'yer': b.yer.trim(),
        'kontenjan': b.kontenjan,
        'aciklama': b.aciklama.trim(),
        'katilimOnayli': b.katilimOnayli,
        'afisKaynagi': b.afisKaynagi,
        'kategori': b.kategori,
      };

EtkinlikBilgisi? _bilgiOku(Belge v) => v.isEmpty
    ? null
    : EtkinlikBilgisi(
        ad: yaziOku(v, 'ad'),
        tur: yaziOku(v, 'tur'),
        tarih: utcdenYerelSaate(zamanOku(v, 'tarih'), istanbulSaatDilimi),
        yer: yaziOku(v, 'yer'),
        kontenjan: sayiOku(v, 'kontenjan'),
        aciklama: yaziOku(v, 'aciklama'),
        katilimOnayli: evetMi(v, 'katilimOnayli'),
        afisKaynagi: yaziVarsa(v, 'afisKaynagi'),
        kategori: yaziOku(v, 'kategori'),
      );

List<Katilim> _durumdakiler(Etkinlik e, String durum) => [
      for (Katilim k in katilimlar)
        if (k.etkinlik == e && k.durum == durum) k,
    ];

// Katılımcı listesinde görünecek ad: keşfedilmek istemeyenin adı yazılmaz. Başkasının adı
// sunucudaki hâliyle korunur.
String _gorunenAd(Etkinlik e, Katilim k) {
  Kullanici? kisi = kullaniciBul(k.eposta);
  if (kisi != null && kisi.kimlik != null && kisi.kimlik == Esitleyici.oturum?.uid) {
    return kisi.kesfedilebilir ? kisi.adSoyad : '';
  }
  return e.katilimciAdlari[kimligeCevir(k.eposta)] ?? k.adSoyad;
}

Belge etkinlikBelgesi(Etkinlik e) {
  List<String> durum(String d) => kimlikler(_durumdakiler(e, d).map((k) => k.eposta));
  List<Katilim> yedekler = _durumdakiler(e, durumYedek)
    ..sort((a, b) => a.yedekSirasi.compareTo(b.yedekSirasi));
  List<String> katilanlar = durum(durumKatiliyor);
  String kulupId = _kulupKimligi(e);
  return {
    'ad': e.ad,
    'tur': e.tur,
    'tarih': zamanYaz(etkinlikAniUtc(e)),
    'yer': e.yer,
    'kontenjan': e.kontenjan,
    'aciklama': e.aciklama,
    'kulupId': kulupId,
    // Kulüp etkinliğinde ad kulüpten okunur (kulübün adı değişebilir)
    'duzenleyen': kulupId.isEmpty ? e.duzenleyen : '',
    'olusturan': e.kisiEtkinligi ? kimligeCevir(e.olusturanEposta!) : '',
    'kategori': e.kategori,
    'universiteId': e.universiteId,
    'gorsel': e.gorsel,
    'ikon': ikonAdi(e.ikon),
    'renk': e.renk.toARGB32(),
    'ikonRengi': e.ikonRengi.toARGB32(),
    'onayDurumu': e.onayDurumu,
    'redNedeni': e.redNedeni,
    'bekleyenDegisiklik': _bilgiYaz(e.bekleyenDegisiklik),
    'iptalEdildi': e.iptalEdildi,
    'iptalNedeni': e.iptalNedeni,
    'katilimOnayli': e.katilimOnayli,
    'afisKaynagi': e.afisKaynagi,
    'sonrasiPaylasim': e.sonrasiPaylasim,
    'sonrasiFotograf': e.sonrasiFotograf,
    'katilanlar': katilanlar,
    'yedekler': kimlikler(yedekler.map((k) => k.eposta)),
    'bekleyenler': durum(durumKatilimOnayBekliyor),
    'reddedilenler': durum(durumKatilimRet),
    'adlar': {
      for (Katilim k in katilimlar)
        if (k.etkinlik == e) kimligeCevir(k.eposta): _gorunenAd(e, k),
    },
    'ornekKatilimci': e.katilimciSayisi - katilanlar.length,
  };
}

Etkinlik etkinlikOku(String id, Belge v, Etkinlik? eski) {
  String kulupId = yaziOku(v, 'kulupId');
  Kulup? kulup = kulupler.where((k) => k.belgeKimligi == kulupId).firstOrNull;
  String olusturan = yaziOku(v, 'olusturan');
  IconData ikon = ikonBul(yaziOku(v, 'ikon'), Icons.event);
  Etkinlik e = eski ??
      Etkinlik(
        ad: '',
        tur: '',
        tarih: bugun,
        yer: '',
        kontenjan: 1,
        katilimciSayisi: 0,
        aciklama: '',
        duzenleyen: '',
        ikon: ikon,
        renk: Color(sayiOku(v, 'renk', 0xFFCFE0FF)),
        ikonRengi: Color(sayiOku(v, 'ikonRengi', 0xFF231F20)),
        universiteId: yaziOku(v, 'universiteId', varsayilanUniversiteId),
      );
  e
    ..ad = yaziOku(v, 'ad')
    ..tur = yaziOku(v, 'tur')
    ..tarih = utcdenYerelSaate(zamanOku(v, 'tarih'), e.saatDilimi)
    ..yer = yaziOku(v, 'yer')
    ..kontenjan = sayiOku(v, 'kontenjan')
    ..aciklama = yaziOku(v, 'aciklama')
    ..duzenleyen = kulup?.ad ?? yaziOku(v, 'duzenleyen')
    ..olusturanEposta = olusturan.isEmpty ? null : epostayaCevir(olusturan)
    ..kategori = yaziOku(v, 'kategori')
    ..gorsel = yaziVarsa(v, 'gorsel')
    ..ikon = ikon
    ..onayDurumu = yaziOku(v, 'onayDurumu')
    ..redNedeni = yaziOku(v, 'redNedeni')
    ..bekleyenDegisiklik = _bilgiOku(haritaOku(v, 'bekleyenDegisiklik'))
    ..iptalEdildi = evetMi(v, 'iptalEdildi')
    ..iptalNedeni = yaziOku(v, 'iptalNedeni')
    ..katilimOnayli = evetMi(v, 'katilimOnayli')
    ..afisKaynagi = yaziVarsa(v, 'afisKaynagi')
    ..sonrasiPaylasim = yaziVarsa(v, 'sonrasiPaylasim')
    ..sonrasiFotograf = yaziVarsa(v, 'sonrasiFotograf')
    ..katilimciAdlari = haritaOku(v, 'adlar').map((k, d) => MapEntry(k, '$d'))
    ..katilimciSayisi = sayiOku(v, 'ornekKatilimci') + yaziListesi(v, 'katilanlar').length;

  // Katılım kayıtları belgedeki listelerden kurulur; var olan kayıt nesnesi korunur
  Map<String, Katilim> onceki = {
    for (Katilim k in katilimlar)
      if (k.etkinlik == e) k.eposta: k,
  };
  katilimlar.removeWhere((k) => k.etkinlik == e);
  void ekle(String alan, String durum) {
    List<String> kisiler = yaziListesi(v, alan);
    for (int i = 0; i < kisiler.length; i++) {
      String eposta = epostayaCevir(kisiler[i]);
      Katilim k = onceki[eposta] ??
          Katilim(
            etkinlik: e,
            adSoyad: e.katilimciAdlari[kisiler[i]] ?? '',
            ogrenciNo: '',
            telefon: '',
            eposta: eposta,
            durum: durum,
            kod: '',
          );
      k
        ..durum = durum
        ..yedekSirasi = durum == durumYedek ? i + 1 : 0;
      katilimlar.add(k);
    }
  }

  ekle('katilanlar', durumKatiliyor);
  ekle('yedekler', durumYedek);
  ekle('bekleyenler', durumKatilimOnayBekliyor);
  ekle('reddedilenler', durumKatilimRet);
  return e;
}

List<Esitleme<Object>> etkinlikEsitlemeleri() {
  late Esitleme<Etkinlik> etkinlik;
  late Esitleme<Katilim> ozel;

  String ozelKimlik(Katilim k) => '${etkinlik.kimlik(k.etkinlik)}_${kimligeCevir(k.eposta)}';

  etkinlik = Esitleme<Etkinlik>(
    ad: 'Etkinlik',
    koleksiyon: koleksiyonEtkinlikler,
    liste: () => etkinlikler,
    ornekleriYukle: true,
    silinebilir: false, // etkinlik silinmez, iptal edilir
    yaz: etkinlikBelgesi,
    oku: etkinlikOku,
    cikar: (e) {
      etkinlikler.remove(e);
      katilimlar.removeWhere((k) => k.etkinlik == e);
    },
    kumeler: const {'katilanlar', 'yedekler', 'bekleyenler', 'reddedilenler'},
    haritalar: const {'adlar'},
    sorgular: (kolon, o) {
      if (o.admin) return [kolon];
      String? universite = kullaniciUniversitesi(o.ben)?.id;
      return [
        kolon.where('onayDurumu', isEqualTo: etkinlikYayinda).where('olusturan', isEqualTo: ''),
        kolon.where('olusturan', isEqualTo: o.uid),
        if (universite != null)
          kolon
              .where('onayDurumu', isEqualTo: etkinlikYayinda)
              .where('universiteId', isEqualTo: universite),
        for (Kulup k in kulupler)
          if (k.belgeKimligi != null && kulupYoneticisiMi(k, o.ben))
            kolon.where('kulupId', isEqualTo: k.belgeKimligi),
      ];
    },
    sirala: (a, b) => a.tarih.compareTo(b.tarih),
  );

  // Kişisel katılım bilgileri: aynı Katilim nesnesinin gizli yarısı
  ozel = Esitleme<Katilim>(
    ad: 'Katılım',
    koleksiyon: koleksiyonKatilimlar,
    liste: () => [
      for (Katilim k in katilimlar)
        if (k.kod.isNotEmpty && etkinlik.kimlik(k.etkinlik) != null) k,
    ],
    kimlikUret: ozelKimlik,
    ornekleriYukle: true,
    ornekler: () => [
      for (Katilim k in katilimlar)
        if (k.kod.isNotEmpty && etkinlik.kimlik(k.etkinlik) != null) k,
    ],
    yaz: (k) => {
      'etkinlikId': etkinlik.kimlik(k.etkinlik),
      'kulupId': _kulupKimligi(k.etkinlik),
      'kisi': kimligeCevir(k.eposta),
      'adSoyad': k.adSoyad,
      'ogrenciNo': k.ogrenciNo,
      'telefon': k.telefon,
      'kod': k.kod,
      'geldi': k.geldi,
    },
    oku: (id, v, eski) {
      Etkinlik? e = etkinlik.bul(yaziOku(v, 'etkinlikId'));
      Katilim? k = e == null ? null : katilimBul(e, epostayaCevir(yaziOku(v, 'kisi')));
      return k
        ?..adSoyad = yaziOku(v, 'adSoyad')
        ..ogrenciNo = yaziOku(v, 'ogrenciNo')
        ..telefon = yaziOku(v, 'telefon')
        ..kod = yaziOku(v, 'kod')
        ..geldi = evetMi(v, 'geldi');
    },
    ekle: (_) {},
    cikar: (_) {},
    yazilirMi: (k, o) => kimligeCevir(k.eposta) == o.uid || etkinlikYoneticisiMi(k.etkinlik, o.ben),
    sorgular: (kolon, o) => o.admin
        ? [kolon]
        : [
            kolon.where('kisi', isEqualTo: o.uid),
            for (Kulup k in kulupler)
              if (k.belgeKimligi != null &&
                  (kulupYetkisiVarMi(k, yetkiEtkinlikYonet, o.ben) ||
                      kulupYetkisiVarMi(k, yetkiEtkinlikBasvuruOnayla, o.ben)))
                kolon.where('kulupId', isEqualTo: k.belgeKimligi),
          ],
  );
  return [etkinlik, ozel];
}

bool etkinlikYoneticisiMi(Etkinlik e, Kullanici kisi) =>
    kisi.rol == rolAdmin || (!e.kisiEtkinligi && etkinligiYonetebilirMi(e.duzenleyen, kisi));
