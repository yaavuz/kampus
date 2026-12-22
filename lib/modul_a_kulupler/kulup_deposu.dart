import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../ortak/firebase_baglantisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/tema.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';

// KULÜP DEPOSU (Modül A): kulüplerin Firestore bağlantısı
//
// Uygulama içindeki kurallar (kulup_yetkileri.dart) aynen çalışır; bu dosya yalnızca
// girişte verileri veritabanından okur ve her işlemden sonra değişen kaydı yazar.
//
// Veritabanı yapısı:
//   kulupler/{kulupId}                       kulüp bilgileri, üyeler, yönetim ekibi
//   kulupler/{kulupId}/basvurular/{kimlik}   üyelik başvuruları
//   kulupler/{kulupId}/davetler/{eposta}     üyelik davetleri
//   kulupler/{kulupId}/baskanlikTalepleri/…  başkanlık devri talepleri
//   kulupler/{kulupId}/islemler/{kimlik}     işlem geçmişi (yalnızca eklenir)
//
// Güvenlik: üyelik, başkanlık ve yönetici yetkileri değişmeyen kullanıcı kimliğine (uid)
// bağlıdır; ad ya da e-posta tek başına hak vermez. Hesabı bilinmeyen örnek üyeler
// "ad:<Ad Soyad>" anahtarıyla durur ve kimse tarafından sahiplenilemez.
// Gizlilik: üyelerin e-postaları kulüp belgesinde yoktur (başkan ve yöneticilerinki vardır).

const String koleksiyonKulupler = 'kulupler';
const String altBasvurular = 'basvurular';
const String altDavetler = 'davetler';
const String altTalepler = 'baskanlikTalepleri';
const String altIslemler = 'islemler';

// Kulübün değişmeyen belge kimliği: ilk adından üretilir ("Satranç Kulübü" → "satranc-kulubu").
// Kulübün adı sonradan değişse de kimlik aynı kalır.
String kulupKimligiUret(String ad) {
  const Map<String, String> harfler = {
    'ç': 'c',
    'ğ': 'g',
    'ı': 'i',
    'ö': 'o',
    'ş': 's',
    'ü': 'u',
    'â': 'a',
    'î': 'i',
    'û': 'u',
  };
  String kucuk = ad.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
  StringBuffer sonuc = StringBuffer();
  for (String harf in kucuk.split('')) {
    String h = harfler[harf] ?? harf;
    sonuc.write(RegExp(r'[a-z0-9]').hasMatch(h) ? h : '-');
  }
  String kimlik = sonuc.toString().replaceAll(RegExp(r'-+'), '-');
  kimlik = kimlik.replaceAll(RegExp(r'^-|-$'), '');
  return kimlik.isEmpty ? 'kulup' : kimlik;
}

// Uygulamadaki örnek kulüplere kimlik verir (veritabanındaki kayıtlarla eşleşmek için)
void ornekKulupKimlikleriniAta() {
  for (Kulup kulup in kulupler) {
    kulup.belgeKimligi ??= kulupKimligiUret(kulup.ad);
  }
}

// ---------------- DÖNÜŞÜMLER (veritabanı ↔ uygulama) ----------------

// Üye adının veritabanındaki anahtarı: bilinen anahtar → giriş yapan kişinin kimliği →
// başvurusundaki kimlik → yoksa "ad:<Ad Soyad>"
String uyeAnahtariBul(Kulup kulup, String ad, {String? benimKimligim, String? benimAdim}) {
  String? bilinen = kulup.uyeAnahtarlari[ad];
  if (bilinen != null) return bilinen;
  if (benimKimligim != null && ad == benimAdim) return benimKimligim;
  for (Basvuru basvuru in basvurular) {
    if (basvuru.kulupAdi == kulup.ad && basvuru.adSoyad == ad && basvuru.basvuranKimlik != null) {
      return basvuru.basvuranKimlik!;
    }
  }
  return '$uyeAdOneki$ad';
}

List<String> _sirala(Iterable<String> liste) => liste.toList()..sort();

Map<String, dynamic> kulupBelgesi(Kulup k, {String? benimKimligim, String? benimAdim}) {
  String anahtar(String ad) {
    String bulunan = uyeAnahtariBul(k, ad, benimKimligim: benimKimligim, benimAdim: benimAdim);
    k.uyeAnahtarlari[ad] = bulunan; // bir kez belirlenen anahtar hep aynı kalır
    return bulunan;
  }

  return {
    'ad': k.ad,
    'kategori': k.kategori,
    'uyeSayisi': k.uyeSayisi,
    'toplanti': k.toplanti,
    'yer': k.yer,
    'aciklama': k.aciklama,
    'gorsel': k.gorsel,
    'dogrulandi': k.dogrulandi,
    'uyeler': {for (String ad in k.uyeler) anahtar(ad): k.ayniAdliUyeler[ad] ?? ad},
    // Görev ve askı ayrı alanlarda: her biri ayrı yetki ister (firestore.rules)
    'uyeGorevleri': {
      for (MapEntry<String, UyeBilgisi> kayit in k.uyeBilgileri.entries)
        if (kayit.value.gorev != gorevUye) anahtar(kayit.key): kayit.value.gorev,
    },
    'uyeAskilari': {
      for (MapEntry<String, UyeBilgisi> kayit in k.uyeBilgileri.entries)
        if (kayit.value.askiBitis != null)
          anahtar(kayit.key): {
            'bitis': Timestamp.fromDate(kayit.value.askiBitis!),
            'neden': kayit.value.askiNedeni,
          },
    },
    'baskanEposta': k.baskanEposta,
    'baskanKimlik': k.baskanKimlik,
    'yonetimEkibi': [
      for (KulupYonetici y in k.yonetimEkibi)
        {
          'eposta': y.eposta,
          'gorev': y.gorev,
          'yetkiler': _sirala(y.yetkiler),
          'kimlik': y.kimlik,
        },
    ],
    // Güvenlik kuralları için: hangi yöneticinin hangi yetkileri var
    'yetkiHaritasi': {
      for (KulupYonetici y in k.yonetimEkibi)
        if (y.kimlik != null) y.kimlik!: _sirala(y.yetkiler),
    },
    'uyelikAcik': k.uyelikAcik,
    'otomatikOnay': k.otomatikOnay,
    'eposta': k.eposta,
    'instagram': k.instagram,
    'logoKaynagi': k.logoKaynagi,
    'kapakKaynagi': k.kapakKaynagi,
  };
}

String _yazi(Map<String, dynamic> v, String alan, String varsayilan) =>
    v[alan] is String ? v[alan] as String : varsayilan;
bool _evetHayir(Map<String, dynamic> v, String alan, bool varsayilan) =>
    v[alan] is bool ? v[alan] as bool : varsayilan;
DateTime? _tarih(dynamic deger) => deger is Timestamp ? deger.toDate() : null;
Map<String, dynamic> _harita(dynamic deger) =>
    deger is Map ? deger.map((a, d) => MapEntry('$a', d)) : <String, dynamic>{};

// Veritabanındaki kaydı uygulamadaki kulübe uygular (görsel alanlar, ikon ve renk korunur).
// Uygulama kişiyi adıyla ve e-postasıyla tanır; bu yüzden giriş yapanın adı yalnızca kendi
// kimliğindeki üyeye verilir, aynı adlı başkaları "(2)" ile ayrılır.
void kulubuUygula(
  Kulup k,
  String kimlik,
  Map<String, dynamic> v, {
  String? benimKimligim,
  String? benimAdim,
  String? benimEpostam,
}) {
  k.belgeKimligi = kimlik;
  k
    ..ad = _yazi(v, 'ad', k.ad)
    ..kategori = _yazi(v, 'kategori', k.kategori)
    ..uyeSayisi = v['uyeSayisi'] is int ? v['uyeSayisi'] as int : k.uyeSayisi
    ..toplanti = _yazi(v, 'toplanti', k.toplanti)
    ..yer = _yazi(v, 'yer', k.yer)
    ..aciklama = _yazi(v, 'aciklama', k.aciklama)
    ..gorsel = v['gorsel'] is String ? v['gorsel'] as String : null
    ..dogrulandi = _evetHayir(v, 'dogrulandi', k.dogrulandi)
    ..baskanEposta = v['baskanEposta'] is String ? v['baskanEposta'] as String : null
    ..baskanKimlik = v['baskanKimlik'] is String ? v['baskanKimlik'] as String : null
    ..uyelikAcik = _evetHayir(v, 'uyelikAcik', k.uyelikAcik)
    ..otomatikOnay = _evetHayir(v, 'otomatikOnay', k.otomatikOnay)
    ..eposta = _yazi(v, 'eposta', k.eposta)
    ..instagram = _yazi(v, 'instagram', k.instagram)
    ..logoKaynagi = v['logoKaynagi'] is String ? v['logoKaynagi'] as String : null
    ..kapakKaynagi = v['kapakKaynagi'] is String ? v['kapakKaynagi'] as String : null;

  // Üyeler: önceki sıra korunur, yeni üyeler sona eklenir
  Map<String, dynamic> uyeler = _harita(v['uyeler']);
  List<String> anahtarlar = uyeler.keys.toList()..sort();
  if (anahtarlar.remove(benimKimligim)) anahtarlar.insert(0, benimKimligim!);
  Map<String, String> gorunenAdlar = {}; // anahtar → listede görünen ad
  k.ayniAdliUyeler = {};
  for (String anahtar in anahtarlar) {
    String ad = '${uyeler[anahtar]}';
    String gorunen = bosUyeAdi(
      ad,
      (aday) => gorunenAdlar.containsValue(aday) || (aday == benimAdim && anahtar != benimKimligim),
    );
    gorunenAdlar[anahtar] = gorunen;
    if (gorunen != ad) k.ayniAdliUyeler[gorunen] = ad;
  }
  List<String> eskiSira = k.uyeler;
  List<String> adlar = gorunenAdlar.values.toList();
  int sira(String ad) => eskiSira.contains(ad) ? eskiSira.indexOf(ad) : eskiSira.length;
  adlar.sort((a, b) => sira(a).compareTo(sira(b)));
  k.uyeler = adlar;
  k.uyeAnahtarlari = {for (MapEntry<String, String> e in gorunenAdlar.entries) e.value: e.key};

  k.uyeBilgileri = {};
  UyeBilgisi bilgi(String ad) => k.uyeBilgileri.putIfAbsent(ad, () => UyeBilgisi());
  _harita(v['uyeGorevleri']).forEach((anahtar, gorev) {
    String? ad = gorunenAdlar[anahtar];
    if (ad != null && gorev is String) bilgi(ad).gorev = gorev;
  });
  _harita(v['uyeAskilari']).forEach((anahtar, deger) {
    String? ad = gorunenAdlar[anahtar];
    if (ad == null) return;
    Map<String, dynamic> aski = _harita(deger);
    bilgi(ad)
      ..askiBitis = _tarih(aski['bitis'])
      ..askiNedeni = _yazi(aski, 'neden', '');
  });

  k.yonetimEkibi = [
    for (dynamic y in (v['yonetimEkibi'] is List ? v['yonetimEkibi'] as List : const []))
      if (y is Map)
        KulupYonetici(
          eposta: '${y['eposta']}',
          gorev: '${y['gorev'] ?? ''}',
          yetkiler: {
            for (dynamic yetki in (y['yetkiler'] is List ? y['yetkiler'] as List : const []))
              '$yetki',
          },
          kimlik: y['kimlik'] is String ? y['kimlik'] as String : null,
        ),
  ];
  // E-postası değişen başkan / yönetici kimliğinden tanınır
  if (benimKimligim != null && benimEpostam != null) {
    if (k.baskanKimlik == benimKimligim) k.baskanEposta = benimEpostam;
    for (KulupYonetici y in k.yonetimEkibi) {
      if (y.kimlik == benimKimligim) y.eposta = benimEpostam;
    }
  }
}

// Örnek listede karşılığı olmayan (sonradan eklenen) kulüp: ikon ve renk kategoriden gelir
Kulup _yeniKulup(Map<String, dynamic> v) {
  const Map<String, IconData> ikonlar = {
    'Teknoloji': Icons.code,
    'Sanat': Icons.palette_outlined,
    'Spor': Icons.sports_soccer,
    'Gezi': Icons.luggage,
  };
  return Kulup(
    ad: _yazi(v, 'ad', 'Kulüp'),
    kategori: _yazi(v, 'kategori', kulupKategorileri.first),
    uyeSayisi: 0,
    toplanti: '',
    yer: '',
    aciklama: '',
    ikon: ikonlar[v['kategori']] ?? Icons.groups_outlined,
    renk: Renkler.acikGri,
    ikonRengi: Renkler.koyu,
    dogrulandi: false,
    uyeler: [],
  );
}

Map<String, dynamic> basvuruBelgesi(Basvuru b, String kulupId) => {
      'kulupId': kulupId,
      'kulupAdi': b.kulupAdi,
      'adSoyad': b.adSoyad,
      'ogrenciNo': b.ogrenciNo,
      'bolum': b.bolum,
      'neden': b.neden,
      'durum': b.durum,
      'tarih': b.tarih,
      'basvuranEposta': b.basvuranEposta,
      'basvuranKimlik': b.basvuranKimlik,
      'yoneticiNotu': b.yoneticiNotu,
    };

Basvuru basvuruOku(Kulup k, String kimlik, Map<String, dynamic> v) => Basvuru(
      kulupAdi: k.ad, // kulüp adı değiştiyse güncel ad
      adSoyad: _yazi(v, 'adSoyad', ''),
      ogrenciNo: _yazi(v, 'ogrenciNo', ''),
      bolum: _yazi(v, 'bolum', ''),
      neden: _yazi(v, 'neden', ''),
      durum: _yazi(v, 'durum', durumBeklemede),
      tarih: _yazi(v, 'tarih', ''),
      basvuranEposta: _yazi(v, 'basvuranEposta', ''),
      yoneticiNotu: _yazi(v, 'yoneticiNotu', ''),
    )
      ..belgeKimligi = kimlik
      ..basvuranKimlik = v['basvuranKimlik'] is String ? v['basvuranKimlik'] as String : null;

Map<String, dynamic> davetBelgesi(KulupDaveti d, String kulupId) => {
      'kulupId': kulupId,
      'eposta': d.eposta,
      'davetEden': d.davetEden,
      'tarih': Timestamp.fromDate(d.tarih),
      'durum': d.durum,
    };

KulupDaveti davetOku(Kulup k, Map<String, dynamic> v) => KulupDaveti(
      kulupAdi: k.ad,
      eposta: _yazi(v, 'eposta', ''),
      davetEden: _yazi(v, 'davetEden', ''),
      tarih: _tarih(v['tarih']) ?? DateTime.now(),
      durum: _yazi(v, 'durum', davetBekliyor),
    );

Map<String, dynamic> talepBelgesi(BaskanlikTalebi t, String kulupId) => {
      'kulupId': kulupId,
      'mevcutBaskanEposta': t.mevcutBaskanEposta,
      'yeniBaskanEposta': t.yeniBaskanEposta,
      'gerekce': t.gerekce,
      'tarih': Timestamp.fromDate(t.tarih),
      'durum': t.durum,
    };

BaskanlikTalebi talepOku(Kulup k, String kimlik, Map<String, dynamic> v) => BaskanlikTalebi(
      kulupAdi: k.ad,
      mevcutBaskanEposta: _yazi(v, 'mevcutBaskanEposta', ''),
      yeniBaskanEposta: _yazi(v, 'yeniBaskanEposta', ''),
      gerekce: _yazi(v, 'gerekce', ''),
      tarih: _tarih(v['tarih']) ?? DateTime.now(),
      durum: _yazi(v, 'durum', talepBekliyor),
    )..belgeKimligi = kimlik;

Map<String, dynamic> islemBelgesi(IslemKaydi i) => {
      'yapanEposta': i.yapanEposta,
      'yapanAd': i.yapanAd,
      'islem': i.islem,
      'ayrinti': i.ayrinti.length > 300 ? i.ayrinti.substring(0, 300) : i.ayrinti,
      'tarih': Timestamp.fromDate(i.tarih),
    };

IslemKaydi islemOku(Kulup k, Map<String, dynamic> v) => IslemKaydi(
      kulupAdi: k.ad,
      yapanEposta: _yazi(v, 'yapanEposta', '-'),
      yapanAd: _yazi(v, 'yapanAd', ''),
      islem: _yazi(v, 'islem', ''),
      ayrinti: _yazi(v, 'ayrinti', ''),
      tarih: _tarih(v['tarih']) ?? DateTime.now(),
    );

// İki değer (iç içe harita / liste dahil) aynı mı? Yalnızca değişen alanlar yazılsın diye.
bool degerlerAyni(dynamic a, dynamic b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (dynamic anahtar in a.keys) {
      if (!b.containsKey(anahtar) || !degerlerAyni(a[anahtar], b[anahtar])) return false;
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!degerlerAyni(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

// Kişi başına kayıt tutan alanlar: bütün harita değil yalnızca değişen kişi yazılır
const List<String> _kisiHaritalari = ['uyeler', 'uyeGorevleri', 'uyeAskilari', 'yetkiHaritasi'];

// İki hâl arasındaki fark, update() için. İki yönetici aynı anda farklı üyeleri değiştirirse
// biri ötekininkini silmez; üye sayısı da sunucudaki güncel sayının üstüne eklenir.
Map<FieldPath, Object?> kulupFarki(Map<String, dynamic> eski, Map<String, dynamic> yeni) {
  Map<FieldPath, Object?> fark = {};
  yeni.forEach((alan, deger) {
    dynamic onceki = eski[alan];
    if (degerlerAyni(deger, onceki)) return;
    if (_kisiHaritalari.contains(alan) && onceki is Map) {
      Map<String, dynamic> eskiKisiler = _harita(onceki);
      Map<String, dynamic> yeniKisiler = _harita(deger);
      yeniKisiler.forEach((kisi, bilgi) {
        if (!degerlerAyni(bilgi, eskiKisiler[kisi])) fark[FieldPath([alan, kisi])] = bilgi;
      });
      for (String kisi in eskiKisiler.keys) {
        if (!yeniKisiler.containsKey(kisi)) fark[FieldPath([alan, kisi])] = FieldValue.delete();
      }
    } else if (alan == 'uyeSayisi' && onceki is int) {
      fark[FieldPath([alan])] = FieldValue.increment((deger as int) - onceki);
    } else {
      fark[FieldPath([alan])] = deger;
    }
  });
  return fark;
}

// ---------------- FIRESTORE DEPOSU ----------------

class FirestoreKulupDeposu implements KulupKaydedici {
  FirestoreKulupDeposu() {
    ornekKulupKimlikleriniAta();
  }

  FirebaseFirestore get _db => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  // Sunucudaki son bilinen hâl: kulüpte yalnızca değişen alanlar gönderilir, böylece
  // iki kişi aynı kulübün farklı bölümlerini değiştirirse biri ötekini silmez.
  final Map<String, Map<String, dynamic>> _sonBilinen = {};
  Kullanici? _girisYapan;

  // Yazmalar sırayla yapılır (ör. önce davet "kabul", sonra kulübe katılma)
  Future<void> _sira = Future.value();
  Future<void> bekle() => _sira;

  Kullanici? get _ben => aktifKullanici ?? _girisYapan;

  CollectionReference<Map<String, dynamic>> get _kulupler => _db.collection(koleksiyonKulupler);

  DocumentReference<Map<String, dynamic>> _kulupRef(Kulup k) =>
      _kulupler.doc(k.belgeKimligi ??= kulupKimligiUret(k.ad));

  void _yaz(String ne, Future<void> Function() islem) {
    _sira = _sira.then((_) => islem()).catchError((Object hata) {
      debugPrint('Kulüp kaydı yazılamadı ($ne): $hata');
      bool yetkiYok = hata is FirebaseException && hata.code == 'permission-denied';
      arkaPlanHatasiGoster(
        yetkiYok
            ? '$ne kaydedilemedi: sunucu bu değişikliğe izin vermedi.'
            : '$ne kaydedilemedi. İnternet bağlantını kontrol et; '
                'uygulama kapanınca bu değişiklik kaybolabilir.',
      );
    });
  }

  Map<String, dynamic> _belge(Kulup kulup) =>
      kulupBelgesi(kulup, benimKimligim: _auth.currentUser?.uid, benimAdim: _ben?.adSoyad);

  // Sunucudaki kaydı uygular ve son bilinen hâl olarak saklar
  void _kaydiUygula(Kulup k, String kimlik, Map<String, dynamic> veri) {
    User? kisi = _auth.currentUser;
    kulubuUygula(k, kimlik, veri,
        benimKimligim: kisi?.uid, benimAdim: _ben?.adSoyad, benimEpostam: _ben?.eposta);
    // Başkan ve yöneticilerin e-postaları kulüp sayfasında zaten görünür; kimlikleriyle eşlenir
    void tanit(String? kimlik, String? eposta) {
      if (kimlik != null && eposta != null && !epostasiBiliniyorMu(kimlik)) {
        kisiKimligiKaydet(kimlik, eposta);
      }
    }

    tanit(k.baskanKimlik, k.baskanEposta);
    for (KulupYonetici y in k.yonetimEkibi) {
      tanit(y.kimlik, y.eposta);
    }
    // Kimlikten düzeltilen e-postalar "değişiklik" sayılıp yazılmaya çalışılmasın
    Map<String, dynamic> uygulanan = _belge(k);
    _sonBilinen[kimlik] = {
      ...veri,
      'baskanEposta': uygulanan['baskanEposta'],
      'yonetimEkibi': uygulanan['yonetimEkibi'],
    };
  }

  // Yazılacak hâl çağrı anında alınır; fark, sırası gelince son bilinen hâle göre bulunur
  void _kulubuYaz(String ne, Kulup kulup, {void Function(WriteBatch toplu)? birlikte}) {
    Map<String, dynamic> yeni = _belge(kulup);
    DocumentReference<Map<String, dynamic>> ref = _kulupRef(kulup);
    _yaz(ne, () async {
      Map<String, dynamic>? eski = _sonBilinen[ref.id];
      WriteBatch toplu = _db.batch();
      birlikte?.call(toplu);
      if (eski == null) {
        toplu.set(ref, yeni);
      } else {
        Map<FieldPath, Object?> fark = kulupFarki(eski, yeni);
        if (fark.isEmpty && birlikte == null) return;
        if (fark.isNotEmpty) toplu.update(ref, fark);
      }
      try {
        await toplu.commit();
      } on FirebaseException catch (hata) {
        // Reddedilen değişiklik sonraki kayıtlara karışmasın: sunucudaki hâle dönülür
        if (hata.code == 'permission-denied') {
          DocumentSnapshot<Map<String, dynamic>> guncel = await ref.get();
          if (guncel.exists) _kaydiUygula(kulup, ref.id, guncel.data()!);
        }
        rethrow;
      }
      _sonBilinen[ref.id] = yeni;
    });
  }

  @override
  void kulup(Kulup kulup) => _kulubuYaz('Kulüp bilgisi', kulup);

  @override
  void davetKabul(Kulup kulup, KulupDaveti davet) {
    DocumentReference<Map<String, dynamic>> davetRef =
        _kulupRef(kulup).collection(altDavetler).doc(davet.eposta);
    _kulubuYaz('Davet', kulup, birlikte: (toplu) => toplu.update(davetRef, {'durum': davet.durum}));
  }

  @override
  void kulupSilindi(Kulup kulup) {
    DocumentReference<Map<String, dynamic>> ref = _kulupRef(kulup);
    _yaz('Kulüp silme', () async {
      await ref.delete();
      _sonBilinen.remove(ref.id);
    });
  }

  @override
  void basvuru(Kulup kulup, Basvuru basvuru) {
    CollectionReference<Map<String, dynamic>> kolon = _kulupRef(kulup).collection(altBasvurular);
    User? ben = _auth.currentUser;
    if (basvuru.belgeKimligi == null) {
      // Yeni başvuru: başvuranın kendisi gönderir, kimliği başvuruya eklenir
      if (ben != null && basvuru.basvuranEposta == ben.email) {
        basvuru.basvuranKimlik ??= ben.uid;
      }
      DocumentReference<Map<String, dynamic>> ref = kolon.doc();
      basvuru.belgeKimligi = ref.id;
      Map<String, dynamic> veri = basvuruBelgesi(basvuru, kolon.parent!.id);
      _yaz('Başvuru', () => ref.set(veri));
    } else {
      Map<String, dynamic> veri = basvuruBelgesi(basvuru, kolon.parent!.id);
      _yaz('Başvuru', () => kolon.doc(basvuru.belgeKimligi).update(veri));
    }
  }

  @override
  void davet(Kulup kulup, KulupDaveti davet) {
    DocumentReference<Map<String, dynamic>> kulupRef = _kulupRef(kulup);
    Map<String, dynamic> veri = davetBelgesi(davet, kulupRef.id);
    DocumentReference<Map<String, dynamic>> ref =
        kulupRef.collection(altDavetler).doc(davet.eposta);
    // Davet edilen yalnızca durumu değiştirebilir (kurallar böyle ister)
    bool davetEdilen = _auth.currentUser?.email == davet.eposta;
    _yaz('Davet', () => davetEdilen ? ref.update({'durum': davet.durum}) : ref.set(veri));
  }

  @override
  void talep(Kulup kulup, BaskanlikTalebi talep) {
    DocumentReference<Map<String, dynamic>> kulupRef = _kulupRef(kulup);
    Map<String, dynamic> veri = talepBelgesi(talep, kulupRef.id);
    CollectionReference<Map<String, dynamic>> kolon = kulupRef.collection(altTalepler);
    if (talep.belgeKimligi == null) {
      DocumentReference<Map<String, dynamic>> ref = kolon.doc();
      talep.belgeKimligi = ref.id;
      _yaz('Başkanlık talebi', () => ref.set(veri));
    } else {
      _yaz('Başkanlık talebi', () => kolon.doc(talep.belgeKimligi).update({'durum': talep.durum}));
    }
  }

  @override
  void islem(Kulup kulup, IslemKaydi kayit) {
    if (kayit.yapanEposta != _auth.currentUser?.email) return; // kurallar yalnızca kendi adına
    Map<String, dynamic> veri = islemBelgesi(kayit);
    CollectionReference<Map<String, dynamic>> kolon = _kulupRef(kulup).collection(altIslemler);
    _yaz('İşlem geçmişi', () => kolon.add(veri));
  }

  // ---------------- GİRİŞTE YÜKLEME ----------------
  // Veritabanı boşsa: admin girişinde örnek kulüpler yüklenir; diğer hesaplar örnek
  // verilerle devam eder.
  Future<void> yukle(Kullanici ben) async {
    _girisYapan = ben;
    bool admin = ben.rol == rolAdmin;
    QuerySnapshot<Map<String, dynamic>> anlik = await _kulupler.get();
    if (anlik.docs.isEmpty) {
      if (admin) await _ornekleriYukle();
      return;
    }

    // 1. Kulüpler: örnek listedeki karşılığı güncellenir (ikon, renk, kapak korunur)
    Map<String, Kulup> eslesen = {
      for (Kulup k in kulupler)
        if (k.belgeKimligi != null) k.belgeKimligi!: k,
    };
    List<Kulup> yeniListe = [];
    _sonBilinen.clear();
    for (QueryDocumentSnapshot<Map<String, dynamic>> belge in anlik.docs) {
      Kulup k = eslesen[belge.id] ?? _yeniKulup(belge.data());
      _kaydiUygula(k, belge.id, belge.data());
      yeniListe.add(k);
    }
    // Veritabanı kimliğe göre sıralı döner; uygulamadaki önceki sıra korunur, yeniler sona
    List<Kulup> oncekiSira = List.of(kulupler);
    int sira(Kulup k) => oncekiSira.contains(k) ? oncekiSira.indexOf(k) : oncekiSira.length;
    yeniListe.sort((a, b) => sira(a).compareTo(sira(b)));
    kulupler
      ..clear()
      ..addAll(yeniListe);

    // 2. Kulübe bağlı kayıtlar: herkes yalnızca görmeye yetkili olduklarını okur
    List<Basvuru> yeniBasvurular = [];
    List<KulupDaveti> yeniDavetler = [];
    List<BaskanlikTalebi> yeniTalepler = [];
    List<IslemKaydi> yeniIslemler = [];
    await Future.wait([
      for (Kulup k in kulupler)
        _ayrintilariOku(k, ben, admin, yeniBasvurular, yeniDavetler, yeniTalepler, yeniIslemler),
    ]);
    basvurular
      ..clear()
      ..addAll(yeniBasvurular);
    kulupDavetleri
      ..clear()
      ..addAll(yeniDavetler);
    baskanlikTalepleri
      ..clear()
      ..addAll(yeniTalepler);
    Set<String> kulupAdlari = {for (Kulup k in kulupler) k.ad};
    islemGecmisi
      ..removeWhere((kayit) => kulupAdlari.contains(kayit.kulupAdi))
      ..addAll(yeniIslemler)
      ..sort((a, b) => b.tarih.compareTo(a.tarih));

    // 3. Rol: kulüp başkanıysa "Kulüp Yöneticisi" (admin dokunulmaz)
    if (!admin) {
      bool baskan = kulupler.any((k) => k.baskanEposta == ben.eposta);
      ben.rol = baskan ? rolKulupYoneticisi : rolOgrenci;
    }
  }

  Future<void> _ayrintilariOku(
    Kulup k,
    Kullanici ben,
    bool admin,
    List<Basvuru> basvuruListesi,
    List<KulupDaveti> davetListesi,
    List<BaskanlikTalebi> talepListesi,
    List<IslemKaydi> islemListesi,
  ) async {
    DocumentReference<Map<String, dynamic>> ref = _kulupRef(k);
    bool yetkili = admin || kulupYoneticisiMi(k, ben);
    try {
      QuerySnapshot<Map<String, dynamic>> basvurularAnlik = yetkili
          ? await ref.collection(altBasvurular).get()
          : await ref
              .collection(altBasvurular)
              .where('basvuranKimlik', isEqualTo: _auth.currentUser?.uid)
              .get();
      for (QueryDocumentSnapshot<Map<String, dynamic>> b in basvurularAnlik.docs) {
        Basvuru basvuru = basvuruOku(k, b.id, b.data());
        if (basvuru.basvuranKimlik != null &&
            basvuru.basvuranEposta.isNotEmpty &&
            !epostasiBiliniyorMu(basvuru.basvuranKimlik!)) {
          kisiKimligiKaydet(basvuru.basvuranKimlik!, basvuru.basvuranEposta);
        }
        basvuruListesi.add(basvuru);
      }

      if (yetkili) {
        for (QueryDocumentSnapshot<Map<String, dynamic>> d
            in (await ref.collection(altDavetler).get()).docs) {
          davetListesi.add(davetOku(k, d.data()));
        }
        QuerySnapshot<Map<String, dynamic>> islemler =
            await ref.collection(altIslemler).orderBy('tarih', descending: true).limit(100).get();
        for (QueryDocumentSnapshot<Map<String, dynamic>> i in islemler.docs) {
          islemListesi.add(islemOku(k, i.data()));
        }
      } else {
        DocumentSnapshot<Map<String, dynamic>> benimDavetim =
            await ref.collection(altDavetler).doc(ben.eposta).get();
        if (benimDavetim.exists) davetListesi.add(davetOku(k, benimDavetim.data()!));
      }

      if (admin || kulupBaskaniMi(k, ben)) {
        for (QueryDocumentSnapshot<Map<String, dynamic>> t
            in (await ref.collection(altTalepler).get()).docs) {
          talepListesi.add(talepOku(k, t.id, t.data()));
        }
      }
    } catch (hata) {
      debugPrint('${k.ad} ayrıntıları okunamadı: $hata');
    }
  }

  // İlk kurulum: uygulamadaki örnek kulüpleri ve başvuruları veritabanına yazar
  Future<void> _ornekleriYukle() async {
    WriteBatch toplu = _db.batch();
    Map<String, Map<String, dynamic>> yazilan = {};
    for (Kulup k in kulupler) {
      DocumentReference<Map<String, dynamic>> ref = _kulupRef(k);
      Map<String, dynamic> veri = kulupBelgesi(k);
      toplu.set(ref, veri);
      yazilan[ref.id] = veri;
      for (Basvuru b in basvurular.where((b) => b.kulupAdi == k.ad)) {
        DocumentReference<Map<String, dynamic>> bRef = ref.collection(altBasvurular).doc();
        b.belgeKimligi = bRef.id;
        toplu.set(bRef, basvuruBelgesi(b, ref.id));
      }
      for (KulupDaveti d in kulupDavetleri.where((d) => d.kulupAdi == k.ad)) {
        toplu.set(ref.collection(altDavetler).doc(d.eposta), davetBelgesi(d, ref.id));
      }
      for (BaskanlikTalebi t in baskanlikTalepleri.where((t) => t.kulupAdi == k.ad)) {
        DocumentReference<Map<String, dynamic>> tRef = ref.collection(altTalepler).doc();
        t.belgeKimligi = tRef.id;
        toplu.set(tRef, talepBelgesi(t, ref.id));
      }
    }
    await toplu.commit();
    _sonBilinen
      ..clear()
      ..addAll(yazilan);
  }
}
