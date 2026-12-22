import 'package:cloud_firestore/cloud_firestore.dart';

import '../../modul_i_universite/universite_talepleri.dart';
import '../../modul_i_universite/universite_verileri.dart';
import '../kullanici.dart';
import 'belge_araclari.dart';
import 'esitleme.dart';
import 'kisi_kimlikleri.dart';

// ORTAK VERİLER — üniversiteler, herkese açık profiller ve üniversite doğrulaması
//
//   universiteler/{id}          alan adları; herkes okur, yönetim yazar
//   kisiler/{uid}               herkese açık profil. E-posta, telefon, öğrenci no YOK.
//   universiteProfilleri/{uid}  "yalnızca üniversitem" seçen kişinin profil ayrıntıları
//   dogrulamalar/{uid}          onaylı üniversite; güvenlik kuralları buradan okur
//   dogrulamaTalepleri/{uid}    üniversite e-postası; sahibi ve yönetim okur

const String koleksiyonKisiler = 'kisiler';
const String koleksiyonDogrulamalar = 'dogrulamalar';

Map<String, dynamic> _ayrintilar(Kullanici k) => {
      'fakulte': k.akademikBilgiGoster ? k.fakulte : '',
      'bolum': k.akademikBilgiGoster ? k.bolum : '',
      'sinif': k.akademikBilgiGoster ? k.sinif : '',
      'biyografi': k.biyografi,
      'ilgiAlanlari': List.of(k.ilgiAlanlari),
      'fotograf': k.fotograf,
    };

void _ayrintilariUygula(Kullanici k, Belge v) {
  k
    ..fakulte = yaziOku(v, 'fakulte')
    ..bolum = yaziOku(v, 'bolum')
    ..sinif = yaziOku(v, 'sinif')
    ..biyografi = yaziOku(v, 'biyografi')
    ..ilgiAlanlari = yaziListesi(v, 'ilgiAlanlari')
    ..fotograf = yaziVarsa(v, 'fotograf');
}

bool _acik(Kullanici k) => k.profilGorunurlugu == profilHerkeseAcik;
bool _benim(Kullanici k) => k.kimlik != null && k.kimlik == Esitleyici.oturum?.uid;
bool get _yonetimdeyim => Esitleyici.oturum?.admin ?? false;

Kullanici? kimliktenKullanici(String kimlik) {
  for (Kullanici k in kullanicilar) {
    if (k.kimlik == kimlik) return k;
  }
  return null;
}

final Set<Kullanici> _eklenenler = {};

Belge kisiBelgesi(Kullanici k) => {
      'adSoyad': k.adSoyad,
      'acik': _acik(k),
      'kesfedilebilir': k.kesfedilebilir,
      'akademikBilgiGoster': k.akademikBilgiGoster,
      'takipListesiniGoster': k.takipListesiniGoster,
      'denemeHesabi': denemeHesaplari.contains(k.eposta) ? k.eposta : '',
      ...(_acik(k)
          ? _ayrintilar(k)
          : {
              'fakulte': '',
              'bolum': '',
              'sinif': '',
              'biyografi': '',
              'ilgiAlanlari': [],
              'fotograf': null
            }),
    };

Kullanici kisiOku(String kimlik, Belge v) {
  Kullanici? k = kimliktenKullanici(kimlik);
  // Kendi profilimin aslı kullanicilar/{uid} belgesinde; yönetim de asıllarını okur
  if (k != null && (_benim(k) || _yonetimdeyim)) return k;
  String deneme = yaziOku(v, 'denemeHesabi');
  if (k == null && denemeHesaplari.contains(deneme)) {
    k = kullanicilar.where((x) => x.eposta == deneme).firstOrNull;
  }
  if (k == null) {
    k = Kullanici(
      adSoyad: yaziOku(v, 'adSoyad', 'Üye'),
      ogrenciNo: '',
      eposta: epostayaCevir(kimlik),
      sifre: '',
      rol: rolOgrenci,
    );
    _eklenenler.add(k);
  }
  k
    ..kimlik = kimlik
    ..adSoyad = yaziOku(v, 'adSoyad', k.adSoyad)
    ..kesfedilebilir = evetMi(v, 'kesfedilebilir')
    ..akademikBilgiGoster = evetMi(v, 'akademikBilgiGoster')
    ..takipListesiniGoster = evetMi(v, 'takipListesiniGoster')
    ..profilGorunurlugu = evetMi(v, 'acik') ? profilHerkeseAcik : profilUniversiteyeAcik;
  if (evetMi(v, 'acik')) _ayrintilariUygula(k, v);
  if (!epostasiBiliniyorMu(kimlik) && !k.eposta.endsWith('@uye')) {
    kisiKimligiKaydet(kimlik, k.eposta);
  }
  return k;
}

void _dogrulamayiKaldir(Kullanici k) => k
  ..universiteDogrulama = dogrulamaYok
  ..universiteId = null
  ..universiteEpostasi = null
  ..dogrulamaTarihi = null;

Query<Belge> _hepsi(CollectionReference<Belge> kolon) => kolon;

List<Esitleme<Object>> kisiEsitlemeleri() {
  // Örnek hesapların üniversiteleri: ilk kurulumda yönetim hesabı yazar. Bundan sonra
  // doğrulama yalnızca veritabanından gelir.
  Map<String, String> ornekUniversiteler = {
    for (Kullanici k in kullanicilar)
      if (k.universiteDogrulama == dogrulamaOnayli) k.eposta: k.universiteId!,
  };
  for (Kullanici k in kullanicilar) {
    _dogrulamayiKaldir(k);
  }

  return [
    Esitleme<Universite>(
      ad: 'Üniversite',
      koleksiyon: 'universiteler',
      liste: () => universiteler,
      kimlikUret: (u) => u.id,
      yazilirMi: (_, o) => o.admin,
      ornekleriYukle: true,
      yaz: (u) => {
        'ad': u.ad,
        'sehir': u.sehir,
        'alanAdlari': List.of(u.alanAdlari),
        'aktif': u.aktif,
      },
      oku: (id, v, eski) => (eski ?? Universite(id: id, ad: '', sehir: '', alanAdlari: []))
        ..ad = yaziOku(v, 'ad')
        ..sehir = yaziOku(v, 'sehir')
        ..alanAdlari = yaziListesi(v, 'alanAdlari')
        ..aktif = evetMi(v, 'aktif'),
      sorgular: (k, _) => [_hepsi(k)],
      sirala: (a, b) => a.ad.compareTo(b.ad),
    ),
    Esitleme<Kullanici>(
      ad: 'Profil',
      koleksiyon: koleksiyonKisiler,
      liste: () => kullanicilar.where((k) => k.kimlik != null).toList(),
      kimlikUret: (k) => k.kimlik!,
      yazilirMi: (k, _) => _benim(k),
      silinebilir: false,
      yaz: kisiBelgesi,
      oku: (id, v, _) => kisiOku(id, v),
      ekle: (k) {
        if (!kullanicilar.contains(k)) kullanicilar.add(k);
      },
      cikar: (k) {
        if (_eklenenler.remove(k)) kullanicilar.remove(k);
      },
      sorgular: (k, _) => [_hepsi(k)],
    ),
    Esitleme<Kullanici>(
      ad: 'Üniversite doğrulaması',
      koleksiyon: koleksiyonDogrulamalar,
      liste: () => kullanicilar
          .where((k) => k.kimlik != null && k.universiteDogrulama == dogrulamaOnayli)
          .toList(),
      kimlikUret: (k) => k.kimlik!,
      yazilirMi: (k, o) => o.admin || _benim(k),
      ornekleriYukle: true,
      ornekler: () => [
        for (Kullanici k in kullanicilar)
          if (k.kimlik != null && ornekUniversiteler[k.eposta] != null)
            k
              ..universiteDogrulama = dogrulamaOnayli
              ..universiteId = ornekUniversiteler[k.eposta]
              ..dogrulamaTarihi = DateTime.now(),
      ],
      yaz: (k) => {'universiteId': k.universiteId, 'tarih': zamanYaz(k.dogrulamaTarihi)},
      oku: (id, v, _) => kimliktenKullanici(id)
        ?..universiteDogrulama = dogrulamaOnayli
        ..universiteId = yaziOku(v, 'universiteId')
        ..dogrulamaTarihi = zamanVarsa(v, 'tarih'),
      ekle: (_) {},
      cikar: _dogrulamayiKaldir,
      sorgular: (k, _) => [_hepsi(k)],
    ),
    Esitleme<Kullanici>(
      ad: 'Profil',
      koleksiyon: 'universiteProfilleri',
      liste: () => kullanicilar
          .where((k) => k.kimlik != null && !_acik(k) && universiteDogrulandiMi(k))
          .toList(),
      kimlikUret: (k) => k.kimlik!,
      yazilirMi: (k, _) => _benim(k),
      yaz: (k) => {'universiteId': k.universiteId, ..._ayrintilar(k)},
      oku: (id, v, _) {
        Kullanici? k = kimliktenKullanici(id);
        if (k != null && !_benim(k) && !_yonetimdeyim) _ayrintilariUygula(k, v);
        return k;
      },
      ekle: (_) {},
      cikar: (_) {},
      sorgular: (k, o) => [
        if (o.admin)
          _hepsi(k)
        else if (kullaniciUniversitesi(o.ben) != null)
          k.where('universiteId', isEqualTo: o.ben.universiteId),
      ],
    ),
    Esitleme<DogrulamaTalebi>(
      ad: 'Doğrulama talebi',
      koleksiyon: 'dogrulamaTalepleri',
      liste: () => dogrulamaTalepleri,
      kimlikUret: (t) => kimligeCevir(t.eposta),
      yaz: (t) => {
        'kisi': kimligeCevir(t.eposta),
        'adSoyad': t.adSoyad,
        'universiteEpostasi': t.universiteEpostasi,
        'universiteId': t.universiteId,
        'tarih': zamanYaz(t.tarih),
        'durum': t.durum,
        'neden': t.neden,
      },
      oku: (id, v, _) => DogrulamaTalebi(
        eposta: epostayaCevir(yaziOku(v, 'kisi')),
        adSoyad: yaziOku(v, 'adSoyad'),
        universiteEpostasi: yaziOku(v, 'universiteEpostasi'),
        universiteId: yaziOku(v, 'universiteId'),
        tarih: zamanOku(v, 'tarih'),
        durum: yaziOku(v, 'durum'),
        neden: yaziOku(v, 'neden'),
      ),
      sorgular: (k, o) => [o.admin ? _hepsi(k) : k.where('kisi', isEqualTo: o.uid)],
    ),
  ];
}
