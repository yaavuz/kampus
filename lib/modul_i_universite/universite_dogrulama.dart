// MODÜL I — Üniversite doğrulaması ve üniversite yönetimi (iş kuralları)
//
// Bu dosya "sunucu" rolündedir: ekranlar buradaki fonksiyonları çağırır, kurallar
// burada denetlenir. Firebase bağlanınca:
//   - dogrulamaKoduGonder / dogrulamaKodunuOnayla → Cloud Functions (callable)
//   - kodlar → istemcinin hiç okuyamadığı "dogrulamaKodlari" koleksiyonu (kodun özeti)
//   - gonderilenEpostalar → gerçek e-posta servisi
// Ekranların çağırdığı fonksiyon adları aynı kalır.
//
// Kurallar:
//   - Alan adı yalnızca admin'in eklediği AKTİF üniversite alan adlarıyla birebir eşleşmeli.
//   - Kod 6 haneli, rastgele (Random.secure), 10 dakika geçerli, tek kullanımlık.
//   - Yeni kod istenince eskisi geçersiz olur.
//   - En fazla 5 yanlış deneme; sonra kod iptal edilir.
//   - Yeniden kod için 60 sn beklenir; saatte en fazla 5 kod istenir.
//   - Aynı üniversite e-postası yalnızca bir hesapta doğrulanabilir.
//   - Üniversite bilgisi yalnızca kod doğru girilince hesaba yazılır.

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'universite_verileri.dart';

const Duration kodGecerlilikSuresi = Duration(minutes: 10);
const Duration yenidenGondermeBeklemesi = Duration(seconds: 60);
const int saatlikKodSiniri = 5;
const int enFazlaYanlisDeneme = 5;

// Yönetim kayıtlarının alanı ve işlem türleri (işlem geçmişine yazılır)
const String alanUniversiteYonetimi = 'Üniversite yönetimi';
const String islemUniversiteEklendi = 'Üniversite eklendi';
const String islemUniversiteDuzenlendi = 'Üniversite düzenlendi';
const String islemUniversiteDurumu = 'Üniversite durumu değişti';
const String islemDogrulamaGeriAlindi = 'Doğrulama geri alındı';
const String islemDogrulamaOnaylandi = 'Üniversite doğrulandı';

// Saat: testlerde ileri alınabilsin diye değiştirilebilir
DateTime Function() dogrulamaSaati = DateTime.now;

// Genel e-posta servisleri hiçbir zaman üniversite alan adı olarak eklenemez
const Set<String> _genelEpostaServisleri = {
  'gmail.com',
  'hotmail.com',
  'outlook.com',
  'live.com',
  'yahoo.com',
  'icloud.com',
  'yandex.com',
  'yandex.com.tr',
  'protonmail.com',
  'proton.me',
};

// ---------------- DEMO E-POSTA KUTUSU ----------------
// E-posta servisi bağlanana kadar gönderilen e-postalar burada tutulur;
// doğrulama ekranı kodu buradan gösterir (yalnızca demo).
class DemoEposta {
  final String alici;
  final String konu;
  final String metin;
  final DateTime zaman;

  const DemoEposta({
    required this.alici,
    required this.konu,
    required this.metin,
    required this.zaman,
  });
}

List<DemoEposta> gonderilenEpostalar = [];

DemoEposta? sonEposta(String alici) {
  for (DemoEposta eposta in gonderilenEpostalar.reversed) {
    if (eposta.alici == alici) return eposta;
  }
  return null;
}

// ---------------- KOD KAYITLARI (yalnızca bu dosya görür) ----------------
class _KodKaydi {
  final String universiteEpostasi;
  final String universiteId;
  final String kod;
  final DateTime sonGecerlilik;
  int yanlisDeneme = 0;

  _KodKaydi({
    required this.universiteEpostasi,
    required this.universiteId,
    required this.kod,
    required this.sonGecerlilik,
  });
}

// Kullanıcının giriş e-postası → bekleyen kod
final Map<String, _KodKaydi> _bekleyenKodlar = {};
// Kullanıcının giriş e-postası → kod isteme zamanları (sıklık sınırı için)
final Map<String, List<DateTime>> _kodIstekleri = {};
final Random _rastgele = Random.secure();

@visibleForTesting
void dogrulamaKayitlariniSifirla() {
  _bekleyenKodlar.clear();
  _kodIstekleri.clear();
  gonderilenEpostalar.clear();
  dogrulamaSaati = DateTime.now;
}

Kullanici _girisGerekli(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

// ---------------- ÖĞRENCİ: DOĞRULAMA ----------------

// Bekleyen doğrulamanın e-postası (kod gönderildiyse ve süresi dolmadıysa)
String? bekleyenDogrulamaEpostasi([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  if (kisi == null) return null;
  _KodKaydi? kayit = _bekleyenKodlar[kisi.eposta];
  if (kayit == null) return null;
  if (!dogrulamaSaati().isBefore(kayit.sonGecerlilik)) return null;
  return kayit.universiteEpostasi;
}

Universite? bekleyenDogrulamaUniversitesi([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  if (kisi == null || bekleyenDogrulamaEpostasi(kisi) == null) return null;
  return universiteBul(_bekleyenKodlar[kisi.eposta]!.universiteId);
}

// Yeniden kod istemek için kalan saniye (0 ise hemen istenebilir)
int yenidenGondermeyeKalanSaniye([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  List<DateTime>? istekler = kisi == null ? null : _kodIstekleri[kisi.eposta];
  if (istekler == null || istekler.isEmpty) return 0;
  Duration gecen = dogrulamaSaati().difference(istekler.last);
  int kalan = yenidenGondermeBeklemesi.inSeconds - gecen.inSeconds;
  return kalan > 0 ? kalan : 0;
}

// Üniversite e-postasına doğrulama kodu gönderir
void dogrulamaKoduGonder(String universiteEpostasi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  String eposta = universiteEpostasi.trim().toLowerCase();

  if (kisi.universiteDogrulama == dogrulamaOnayli) {
    throw const YetkiHatasi('Üniversiten zaten doğrulanmış.');
  }
  if (epostaKontrol(eposta) != null || eposta.contains(' ')) {
    throw const YetkiHatasi('Geçerli bir e-posta yaz.');
  }
  Universite? universite = epostaUniversitesi(eposta);
  if (universite == null) {
    throw YetkiHatasi(
      '"${alanAdi(eposta)}" kayıtlı bir üniversitenin alan adı değil. '
      'Üniversitenin verdiği öğrenci e-postanı yaz.',
    );
  }
  if (_baskaHesaptaDogrulanmis(eposta, kisi)) {
    throw const YetkiHatasi('Bu üniversite e-postası başka bir hesapta doğrulanmış.');
  }

  // Sıklık sınırı: 60 sn bekleme ve saatte en fazla 5 kod
  int kalan = yenidenGondermeyeKalanSaniye(kisi);
  if (kalan > 0) throw YetkiHatasi('Yeni kod için $kalan saniye bekle.');
  DateTime simdi = dogrulamaSaati();
  List<DateTime> istekler = _kodIstekleri.putIfAbsent(kisi.eposta, () => []);
  istekler.removeWhere((zaman) => simdi.difference(zaman) >= const Duration(hours: 1));
  if (istekler.length >= saatlikKodSiniri) {
    throw const YetkiHatasi('Çok fazla kod istedin. Bir saat sonra tekrar dene.');
  }
  istekler.add(simdi);

  // Yeni kod eskisini geçersiz kılar
  String kod = List.generate(6, (_) => _rastgele.nextInt(10)).join();
  _bekleyenKodlar[kisi.eposta] = _KodKaydi(
    universiteEpostasi: eposta,
    universiteId: universite.id,
    kod: kod,
    sonGecerlilik: simdi.add(kodGecerlilikSuresi),
  );
  kisi.universiteDogrulama = dogrulamaBekliyor;

  gonderilenEpostalar.add(
    DemoEposta(
      alici: eposta,
      konu: 'Kampüs360 doğrulama kodun',
      metin: 'Doğrulama kodun: $kod. Kod ${kodGecerlilikSuresi.inMinutes} dakika geçerlidir. '
          'Bu isteği sen yapmadıysan bu e-postayı dikkate alma.',
      zaman: simdi,
    ),
  );
}

// Kullanıcının girdiği kodu kontrol eder; doğruysa üniversite hesaba yazılır
void dogrulamaKodunuOnayla(String kod, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  _KodKaydi? kayit = _bekleyenKodlar[kisi.eposta];
  if (kayit == null) throw const YetkiHatasi('Önce doğrulama kodu iste.');

  if (!dogrulamaSaati().isBefore(kayit.sonGecerlilik)) {
    _kodIptal(kisi);
    throw const YetkiHatasi('Kodun süresi doldu. Yeni kod iste.');
  }
  String girilen = kod.trim();
  if (girilen != kayit.kod) {
    kayit.yanlisDeneme++;
    int kalanHak = enFazlaYanlisDeneme - kayit.yanlisDeneme;
    if (kalanHak <= 0) {
      _kodIptal(kisi);
      throw const YetkiHatasi('Çok fazla yanlış deneme. Güvenliğin için kod iptal edildi; '
          'yeni kod iste.');
    }
    throw YetkiHatasi('Kod hatalı. $kalanHak deneme hakkın kaldı.');
  }

  // Kod doğru: onaylamadan önce koşullar hâlâ geçerli mi?
  Universite? universite = universiteBul(kayit.universiteId);
  if (universite == null ||
      !universite.aktif ||
      !universite.alanAdlari.contains(alanAdi(kayit.universiteEpostasi))) {
    _kodIptal(kisi);
    throw const YetkiHatasi('Bu üniversite şu an doğrulama kabul etmiyor.');
  }
  if (_baskaHesaptaDogrulanmis(kayit.universiteEpostasi, kisi)) {
    _kodIptal(kisi);
    throw const YetkiHatasi('Bu üniversite e-postası başka bir hesapta doğrulanmış.');
  }

  _bekleyenKodlar.remove(kisi.eposta); // tek kullanımlık
  kisi
    ..universiteDogrulama = dogrulamaOnayli
    ..universiteId = universite.id
    ..universiteEpostasi = kayit.universiteEpostasi
    ..dogrulamaTarihi = dogrulamaSaati();
  yonetimIslemiKaydet(alanUniversiteYonetimi, kisi, islemDogrulamaOnaylandi, universite.ad);
}

// Öğrenci e-postayı değiştirmek isterse bekleyen kodu iptal eder
void dogrulamayiIptalEt({Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (kisi.universiteDogrulama == dogrulamaOnayli) return;
  _kodIptal(kisi);
}

void _kodIptal(Kullanici kisi) {
  _bekleyenKodlar.remove(kisi.eposta);
  if (kisi.universiteDogrulama == dogrulamaBekliyor) kisi.universiteDogrulama = dogrulamaYok;
}

bool _baskaHesaptaDogrulanmis(String universiteEpostasi, Kullanici kisi) => kullanicilar.any(
      (diger) =>
          !identical(diger, kisi) &&
          diger.universiteDogrulama == dogrulamaOnayli &&
          diger.universiteEpostasi == universiteEpostasi,
    );

// ---------------- ADMIN: ÜNİVERSİTE YÖNETİMİ ----------------

Kullanici _adminGerekli(Kullanici? yapan, String islem) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null || kisi.rol != rolAdmin) {
    yonetimIslemiKaydet(alanUniversiteYonetimi, kisi, islemYetkisizDeneme, islem);
    throw const YetkiHatasi('Bu işlemi yalnızca üniversite yönetimi yapabilir.');
  }
  return kisi;
}

class UniversiteBilgisi {
  final String ad;
  final String sehir;
  final String alanAdlari; // virgül veya boşlukla ayrılmış

  const UniversiteBilgisi({required this.ad, required this.sehir, required this.alanAdlari});
}

// "Kampüs360 Üniversitesi" → "kampus360-universitesi"
String universiteKimligi(String ad) {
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
  String kucuk = turkceKucukHarf(ad.trim());
  String sade = kucuk.split('').map((h) => harfler[h] ?? h).join();
  return sade.replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
}

final RegExp _alanAdiBicimi =
    RegExp(r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$');

// Alan adlarını ayrıştırır ve denetler; hatalıysa YetkiHatasi
List<String> _alanAdlariniAyikla(String metin, {Universite? haric}) {
  List<String> alanlar = [];
  for (String parca in metin.toLowerCase().split(RegExp(r'[\s,;]+'))) {
    String alan = parca.trim().replaceFirst(RegExp(r'^@'), '');
    if (alan.isEmpty || alanlar.contains(alan)) continue;
    if (!_alanAdiBicimi.hasMatch(alan)) throw YetkiHatasi('"$alan" geçerli bir alan adı değil.');
    if (_genelEpostaServisleri.contains(alan)) {
      throw YetkiHatasi('"$alan" genel bir e-posta servisi; üniversite alan adı olamaz.');
    }
    for (Universite diger in universiteler) {
      if (!identical(diger, haric) && diger.alanAdlari.contains(alan)) {
        throw YetkiHatasi('"$alan" zaten ${diger.ad} için kayıtlı.');
      }
    }
    alanlar.add(alan);
  }
  if (alanlar.isEmpty) throw const YetkiHatasi('En az bir alan adı yaz.');
  return alanlar;
}

String _adKontrol(String ad, {Universite? haric}) {
  String temiz = ad.trim();
  if (temiz.length < 3) throw const YetkiHatasi('Üniversite adı en az 3 karakter olmalı.');
  if (universiteler
      .any((u) => !identical(u, haric) && turkceKucukHarf(u.ad) == turkceKucukHarf(temiz))) {
    throw const YetkiHatasi('Bu adla bir üniversite zaten var.');
  }
  return temiz;
}

Universite universiteEkle(UniversiteBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici admin = _adminGerekli(yapan, islemUniversiteEklendi);
  String ad = _adKontrol(bilgi.ad);
  String id = universiteKimligi(ad);
  if (id.isEmpty || universiteBul(id) != null) {
    throw const YetkiHatasi('Bu adla bir üniversite zaten var.');
  }
  Universite universite = Universite(
    id: id,
    ad: ad,
    sehir: bilgi.sehir.trim(),
    alanAdlari: _alanAdlariniAyikla(bilgi.alanAdlari),
  );
  universiteler.add(universite);
  yonetimIslemiKaydet(alanUniversiteYonetimi, admin, islemUniversiteEklendi,
      '${universite.ad} (${universite.alanAdlari.join(', ')})');
  return universite;
}

void universiteyiDuzenle(Universite universite, UniversiteBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici admin = _adminGerekli(yapan, islemUniversiteDuzenlendi);
  String ad = _adKontrol(bilgi.ad, haric: universite);
  List<String> alanlar = _alanAdlariniAyikla(bilgi.alanAdlari, haric: universite);
  universite
    ..ad = ad
    ..sehir = bilgi.sehir.trim()
    ..alanAdlari = alanlar;
  // Not: alan adı listeden çıkarılsa da daha önce doğrulanmış öğrenciler onaylı kalır;
  // gerekirse admin tek tek geri alır.
  yonetimIslemiKaydet(alanUniversiteYonetimi, admin, islemUniversiteDuzenlendi,
      '${universite.ad} (${alanlar.join(', ')})');
}

// Pasif üniversiteyle yeni doğrulama yapılamaz; mevcut doğrulamalar korunur
void universiteDurumunuDegistir(Universite universite, bool aktif, {Kullanici? yapan}) {
  Kullanici admin = _adminGerekli(yapan, islemUniversiteDurumu);
  if (universite.aktif == aktif) return;
  universite.aktif = aktif;
  yonetimIslemiKaydet(alanUniversiteYonetimi, admin, islemUniversiteDurumu,
      '${universite.ad}: ${aktif ? 'aktif' : 'pasif'}');
}

// Admin bir öğrencinin doğrulamasını gerekçeyle geri alır
void dogrulamayiGeriAl(Kullanici ogrenci, String gerekce, {Kullanici? yapan}) {
  Kullanici admin = _adminGerekli(yapan, islemDogrulamaGeriAlindi);
  if (ogrenci.universiteDogrulama != dogrulamaOnayli) {
    throw const YetkiHatasi('Bu kişinin onaylı bir doğrulaması yok.');
  }
  if (gerekce.trim().length < 5) throw const YetkiHatasi('Gerekçe en az 5 karakter olmalı.');
  String universiteAdi = universiteBul(ogrenci.universiteId)?.ad ?? '-';
  ogrenci
    ..universiteDogrulama = dogrulamaYok
    ..universiteId = null
    ..universiteEpostasi = null
    ..dogrulamaTarihi = null;
  yonetimIslemiKaydet(alanUniversiteYonetimi, admin, islemDogrulamaGeriAlindi,
      '${ogrenci.adSoyad} · $universiteAdi · ${gerekce.trim()}');
}
