import 'package:flutter/material.dart';

import '../ortak/fotograf.dart';

// MODÜL B — Etkinlik ve Gezi: veri modeli, örnek veriler ve kurallar

// Etkinlik kategorileri (sosyal ağ: Keşfet → Etkinlikler filtresi)
const String kategoriKonser = 'Konser';
const String kategoriWorkshop = 'Workshop';
const String kategoriKonferans = 'Konferans';
const String kategoriSeminer = 'Seminer';
const String kategoriKariyer = 'Kariyer etkinliği';
const String kategoriKulup = 'Kulüp etkinliği';
const String kategoriSpor = 'Spor';
const String kategoriSosyal = 'Sosyal buluşmalar';
const List<String> etkinlikKategorileri = [
  kategoriKonser,
  kategoriWorkshop,
  kategoriKonferans,
  kategoriSeminer,
  kategoriKariyer,
  kategoriKulup,
  kategoriSpor,
  kategoriSosyal,
];

// Saat dilimi: tarih ve saat, etkinliğin yapılacağı yerin YEREL saatiyle (duvar saati) tutulur.
// Türkiye etkinliklerinde Europe/Istanbul kullanılır. Sunucuya (Firestore) geçerken tarih
// mutlaka UTC anı olarak (Timestamp) yazılır; bkz. etkinlikAniUtc.
const String istanbulSaatDilimi = 'Europe/Istanbul';

// Kulüp etkinlikleri hangi üniversiteye aittir? (Kulüpler şimdilik tek kampüse bağlı)
const String varsayilanUniversiteId = 'kampus360-universitesi';

int _sonrakiEtkinlikNo = 1;
int yeniEtkinlikNo() => _sonrakiEtkinlikNo++;

// Bir etkinliğin / gezinin bilgilerini tutan sınıf (model)
class Etkinlik {
  // Kalıcı kimlik (Firestore belge kimliği olacak); hatırlatma ve bildirim tekrarını önler
  final int no;
  String ad;
  String tur; // 'Etkinlik' veya 'Gezi'
  DateTime tarih; // tarih ve saat birlikte tutulur
  String yer;
  int kontenjan; // en fazla kaç kişi katılabilir
  int katilimciSayisi; // şu an kaç kişi katılıyor
  String aciklama;
  String duzenleyen; // etkinliği düzenleyen kulüp
  IconData ikon; // afiş yerine gösterilen ikon
  Color renk; // afişin arka plan rengi
  Color ikonRengi;
  String? gorsel; // kapak fotoğrafı (asset yolu); yoksa kategoriye uygun yedek kapak gösterilir

  // ---- Etkinlik sistemi (sosyal ağ) ----
  String kategori; // etkinlikKategorileri içinden biri
  final String universiteId; // etkinliğin ait olduğu üniversite (başka üniversite görmez)
  // Öğrencinin kendi adına açtığı etkinlikte düzenleyen kişinin e-postası; kulüp etkinliğinde
  // null. Kulüp etkinliklerinde yetki kulüp rolünden, öğrenci etkinliklerinde bu alandan gelir.
  String? olusturanEposta;
  final String saatDilimi;

  // ---- Kulüp etkinliği yönetimi (Aşama 3) ----
  // Üniversite onayı: kulüp etkinliği önce "Onay bekliyor" olur, admin onaylayınca yayımlanır
  String onayDurumu;
  String redNedeni; // admin reddettiyse nedeni
  // Yayındaki etkinlikte yapılan değişiklik, admin onaylayana kadar burada bekler
  EtkinlikBilgisi? bekleyenDegisiklik;
  bool iptalEdildi;
  String iptalNedeni;
  // true ise katılım bildirimleri yöneticinin onayından sonra kesinleşir
  bool katilimOnayli;
  String? afisKaynagi; // yeni afiş seçildiyse adresi (ortak/fotograf.dart)
  // Etkinlik bittikten sonra kulübün paylaştığı not ve fotoğraf
  String? sonrasiPaylasim;
  String? sonrasiFotograf;
  // Kapakta görünen: yüklenen afiş, yoksa ilk görsel
  String? get kapak => gorselGosterilirMi(afisKaynagi) ? afisKaynagi : gorsel;
  // Katılımcıların herkese görünen adları (kimlik → ad); veritabanından gelir
  Map<String, String> katilimciAdlari = {};

  Etkinlik({
    required this.ad,
    required this.tur,
    required this.tarih,
    required this.yer,
    required this.kontenjan,
    required this.katilimciSayisi,
    required this.aciklama,
    required this.duzenleyen,
    required this.ikon,
    required this.renk,
    required this.ikonRengi,
    this.gorsel,
    int? no,
    this.kategori = kategoriKulup,
    this.universiteId = varsayilanUniversiteId,
    this.olusturanEposta,
    this.saatDilimi = istanbulSaatDilimi,
    this.onayDurumu = etkinlikYayinda,
    this.redNedeni = '',
    this.bekleyenDegisiklik,
    this.iptalEdildi = false,
    this.iptalNedeni = '',
    this.katilimOnayli = false,
    this.afisKaynagi,
    this.sonrasiPaylasim,
    this.sonrasiFotograf,
  }) : no = no ?? yeniEtkinlikNo();

  bool get yayinda => onayDurumu == etkinlikYayinda;

  // Öğrencinin kendi adına açtığı etkinlik mi? (false: kulüp etkinliği)
  bool get kisiEtkinligi => olusturanEposta != null;
}

// Etkinliğin onay durumları
const String etkinlikOnayBekliyor = 'Onay bekliyor';
const String etkinlikYayinda = 'Yayında';
const String etkinlikReddedildi = 'Reddedildi';

// Etkinlik formunun bilgileri: yeni talepte ve değişiklik talebinde kullanılır
class EtkinlikBilgisi {
  final String ad;
  final String tur;
  final DateTime tarih;
  final String yer;
  final int kontenjan;
  final String aciklama;
  final bool katilimOnayli;
  final String? afisKaynagi;
  final String kategori;

  const EtkinlikBilgisi({
    required this.ad,
    required this.tur,
    required this.tarih,
    required this.yer,
    required this.kontenjan,
    required this.aciklama,
    this.katilimOnayli = false,
    this.afisKaynagi,
    this.kategori = kategoriKulup,
  });

  // Etkinliğin şu anki bilgileri (düzenleme formunu doldurmak için)
  factory EtkinlikBilgisi.etkinliktenAl(Etkinlik etkinlik) => EtkinlikBilgisi(
        ad: etkinlik.ad,
        tur: etkinlik.tur,
        tarih: etkinlik.tarih,
        yer: etkinlik.yer,
        kontenjan: etkinlik.kontenjan,
        aciklama: etkinlik.aciklama,
        katilimOnayli: etkinlik.katilimOnayli,
        afisKaynagi: etkinlik.afisKaynagi,
        kategori: etkinlik.kategori,
      );
}

// Katılım bildirilebilir mi? (yayında, iptal edilmemiş ve tarihi geçmemiş)
bool katilimaAcikMi(Etkinlik etkinlik) =>
    etkinlik.yayinda && !etkinlik.iptalEdildi && yaklasanMi(etkinlik, bugun);

// Kartlarda tür etiketinin yanında gösterilen durum (normal yayındaysa null)
String? etkinlikDurumYazisi(Etkinlik etkinlik) {
  if (etkinlik.iptalEdildi) return 'İptal edildi';
  if (etkinlik.onayDurumu == etkinlikOnayBekliyor) return 'Onay bekliyor';
  if (etkinlik.onayDurumu == etkinlikReddedildi) return 'Reddedildi';
  return null;
}

// Şu anki tarih ve saat. Testler sonuçları değişmesin diye saati sabitler
// (test/flutter_test_config.dart).
DateTime Function() bugunSaati = DateTime.now;
DateTime get bugun => bugunSaati();

// Örnek etkinlik tarihi: uygulamanın açıldığı güne göre. Böylece örnek etkinlikler hangi gün
// açılırsa açılsın "yaklaşan" ve "geçmiş" olarak doğru yerde durur.
DateTime _ornekTarih(int gunSonra, int saat, [int dakika = 0]) {
  DateTime gun = bugun;
  return DateTime(gun.year, gun.month, gun.day + gunSonra, saat, dakika);
}

// Örnek (mock) etkinlik listesi. Gerçek veritabanı yerine bu liste kullanılıyor.
List<Etkinlik> etkinlikler = [
  Etkinlik(
    ad: 'Flutter Atölyesi',
    kategori: kategoriWorkshop,
    gorsel: 'assets/images/kapaklar/kodlama.jpg',
    tur: 'Etkinlik',
    tarih: _ornekTarih(4, 14),
    yer: 'Amfi 2',
    kontenjan: 40,
    katilimciSayisi: 32,
    aciklama: 'Flutter ile basit bir mobil uygulama yapacağız. '
        'Bilgisayarını getirmeyi unutma.',
    duzenleyen: 'Yazılım ve Mobil Kulübü',
    ikon: Icons.laptop_mac,
    renk: const Color(0xFF5B8DEF),
    ikonRengi: const Color(0xFF1E1E2E),
  ),
  Etkinlik(
    ad: 'Safranbolu Kültür Gezisi',
    gorsel: 'assets/images/kapaklar/safranbolu.jpg',
    tur: 'Gezi',
    tarih: _ornekTarih(12, 8, 30),
    yer: 'Kampüs Ana Kapı - Safranbolu',
    kontenjan: 45,
    katilimciSayisi: 38,
    aciklama: "Tarihi çarşıyı ve Hıdırlık Tepesi'ni gezeceğiz. "
        'Öğle yemeği dahil, müze girişleri kişiye aittir.',
    duzenleyen: 'Gezi ve Kültür Kulübü',
    ikon: Icons.holiday_village,
    renk: const Color(0xFFA8D8F0),
    ikonRengi: const Color(0xFFB5402F),
  ),
  Etkinlik(
    ad: 'Kariyer Söyleşisi',
    kategori: kategoriKariyer,
    gorsel: 'assets/images/kapaklar/kariyer.jpg',
    tur: 'Etkinlik',
    tarih: _ornekTarih(9, 13, 30),
    yer: 'Kongre Merkezi',
    kontenjan: 80,
    katilimciSayisi: 80,
    aciklama: 'Mezunlarımız iş hayatına geçiş deneyimlerini anlatıyor.',
    duzenleyen: 'Kariyer Merkezi',
    ikon: Icons.mic,
    renk: const Color(0xFF5E3D9C),
    ikonRengi: const Color(0xFFFFC857),
  ),
  Etkinlik(
    ad: 'Fotoğraf Yürüyüşü',
    kategori: kategoriSosyal,
    gorsel: 'assets/images/kapaklar/fotograf.jpg',
    tur: 'Etkinlik',
    tarih: _ornekTarih(20, 10),
    yer: 'Kampüs Göleti',
    kontenjan: 25,
    katilimciSayisi: 12,
    aciklama: 'Kampüs göleti çevresinde doğa fotoğrafı çekeceğiz.',
    duzenleyen: 'Fotoğrafçılık Kulübü',
    ikon: Icons.park,
    renk: const Color(0xFFCDEBF7),
    ikonRengi: const Color(0xFF2E7D32),
  ),
  // Geçmiş etkinlikler ("GEÇMİŞ" sekmesinde görünür)
  Etkinlik(
    ad: 'Kulüp Tanışma Kahvaltısı',
    kategori: kategoriSosyal,
    gorsel: 'assets/images/kapaklar/kahvalti.jpg',
    tur: 'Etkinlik',
    tarih: _ornekTarih(-9, 9, 30),
    yer: 'Merkez Yemekhane',
    kontenjan: 60,
    katilimciSayisi: 54,
    aciklama: 'Yeni dönemde kulüpler ve üyeler tanıştı.',
    duzenleyen: 'Gezi ve Kültür Kulübü',
    ikon: Icons.free_breakfast,
    renk: const Color(0xFFFFE0B2),
    ikonRengi: const Color(0xFF8D4E00),
  ),
  Etkinlik(
    ad: 'Kamp Ateşi Gecesi',
    kategori: kategoriSpor,
    gorsel: 'assets/images/kapaklar/kamp_atesi.jpg',
    tur: 'Gezi',
    tarih: _ornekTarih(-16, 19),
    yer: 'Yenice Ormanları',
    kontenjan: 30,
    katilimciSayisi: 30,
    aciklama: 'Doğa yürüyüşü ve kamp ateşi etkinliği.',
    duzenleyen: 'Dağcılık ve Doğa Sporları',
    ikon: Icons.local_fire_department,
    renk: const Color(0xFF263238),
    ikonRengi: const Color(0xFFFF7043),
  ),
  // Üniversite onayı bekleyen kulüp etkinliği: öğrenciler göremez, kulüp
  // yöneticileri ve admin görür. Katılımları kulüp yönetimi onaylar.
  Etkinlik(
    ad: 'Mobil Uygulama Hackathonu',
    kategori: kategoriWorkshop,
    tur: 'Etkinlik',
    tarih: _ornekTarih(25, 10),
    yer: 'Mühendislik Fakültesi B-104',
    kontenjan: 30,
    katilimciSayisi: 0,
    aciklama: '24 saat sürecek takım yarışması. Takımlar 3-4 kişiden oluşur; '
        'katılım başvuruları kulüp yönetimince değerlendirilir.',
    duzenleyen: 'Yazılım ve Mobil Kulübü',
    ikon: Icons.code,
    renk: const Color(0xFFCFE0FF),
    ikonRengi: const Color(0xFF231F20),
    onayDurumu: etkinlikOnayBekliyor,
    katilimOnayli: true,
  ),
];

// ---------------- KURALLAR ----------------

// SAAT DİLİMİ — etkinlik zamanı yerel saatle (duvar saati) tutulur; sunucuya UTC anı olarak yazılır.
// Türkiye 2016'dan beri yaz/kış saati uygulamıyor: Europe/Istanbul her zaman UTC+3.
Duration saatDilimiFarki(String saatDilimi) {
  if (saatDilimi == istanbulSaatDilimi) return const Duration(hours: 3);
  throw ArgumentError('Desteklenmeyen saat dilimi: $saatDilimi');
}

// Yerel duvar saati → UTC anı (Firestore Timestamp'e yazılacak değer)
DateTime yerelSaattenUtc(DateTime yerel, String saatDilimi) {
  DateTime duvar = DateTime.utc(yerel.year, yerel.month, yerel.day, yerel.hour, yerel.minute);
  return duvar.subtract(saatDilimiFarki(saatDilimi));
}

// UTC anı → yerel duvar saati (ekranda gösterilen değer)
DateTime utcdenYerelSaate(DateTime utc, String saatDilimi) {
  DateTime an = utc.toUtc().add(saatDilimiFarki(saatDilimi));
  return DateTime(an.year, an.month, an.day, an.hour, an.minute);
}

// Etkinliğin başlangıç anı (UTC). Hatırlatma zamanlayıcısı ve sıralama bunu kullanır.
DateTime etkinlikAniUtc(Etkinlik etkinlik) => yerelSaattenUtc(etkinlik.tarih, etkinlik.saatDilimi);

// KURAL 1 — Kontenjan kuralı: katılımcı sayısı kontenjana ulaştıysa etkinlik doludur.
bool kontenjanDoluMu(Etkinlik etkinlik) {
  return etkinlik.katilimciSayisi >= etkinlik.kontenjan;
}

// KURAL 2 — Tarih kuralı: etkinlik tarihi "bugün"den sonraysa yaklaşan etkinliktir.
bool yaklasanMi(Etkinlik etkinlik, DateTime bugun) {
  return etkinlik.tarih.isAfter(bugun);
}

// Kartlarda görünen kontenjan yazısı: "32/40" veya "80/80 (dolu)"
String kontenjanYazisi(Etkinlik etkinlik) {
  String yazi = '${etkinlik.katilimciSayisi}/${etkinlik.kontenjan}';
  if (kontenjanDoluMu(etkinlik)) {
    yazi = '$yazi (dolu)';
  }
  return yazi;
}

// ---------------- FORM YARDIMCILARI (Etkinlik Oluştur ekranı) ----------------

// "28.11.2026" ve "14:00" yazılarını tek bir DateTime değerine çevirir.
// Yazı hatalıysa null döndürür.
DateTime? tarihVeSaatiCevir(String tarihYazisi, String saatYazisi) {
  List<String> tarihParcalari = tarihYazisi.trim().split('.');
  List<String> saatParcalari = saatYazisi.trim().split(':');
  if (tarihParcalari.length != 3 || saatParcalari.length != 2) return null;

  int? gun = int.tryParse(tarihParcalari[0]);
  int? ay = int.tryParse(tarihParcalari[1]);
  int? yil = int.tryParse(tarihParcalari[2]);
  int? saat = int.tryParse(saatParcalari[0]);
  int? dakika = int.tryParse(saatParcalari[1]);
  if (gun == null || ay == null || yil == null || saat == null || dakika == null) {
    return null;
  }
  if (saat < 0 || saat > 23 || dakika < 0 || dakika > 59) return null;

  DateTime sonuc = DateTime(yil, ay, gun, saat, dakika);
  // 31.02.2026 gibi olmayan bir tarih yazıldıysa DateTime onu Mart'a kaydırır.
  // Gün ve ay değiştiyse tarih geçersiz demektir.
  if (sonuc.day != gun || sonuc.month != ay) return null;
  return sonuc;
}

String? tarihKontrol(String? deger) {
  if (deger == null || deger.trim().isEmpty) return 'Tarih boş olamaz';
  // Saat olarak geçerli bir değer verip sadece tarihi kontrol ediyoruz
  if (tarihVeSaatiCevir(deger, '12:00') == null) return 'gg.aa.yyyy yaz';
  return null;
}

String? saatKontrol(String? deger) {
  if (deger == null || deger.trim().isEmpty) return 'Saat boş olamaz';
  if (tarihVeSaatiCevir('01.01.2026', deger) == null) return 'ss:dd yaz';
  return null;
}

String? kontenjanKontrol(String? deger) {
  int? sayi = int.tryParse(deger ?? '');
  if (sayi == null || sayi < 1) return 'Kontenjan 1 veya daha büyük bir sayı olmalı';
  return null;
}
