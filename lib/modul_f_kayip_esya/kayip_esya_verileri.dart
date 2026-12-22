import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';
import '../ortak/yardimcilar.dart';

// MODÜL F — KAYIP EŞYA: veri modeli ve örnek (mock) duyurular.
// Veritabanı bağlantısı kayip_esya_esitlemesi.dart dosyasındadır.
// Örnek duyurularda gerçek görünümlü sahte fotoğraf yok: fotoğrafı olmayan
// duyuru, kategorisinin renk ve ikonuyla gösterilir.

const String turKayip = 'Kayıp';
const String turBulundu = 'Bulundu';

const String durumAktif = 'Aktif';
const String durumCozuldu = 'Sahibine ulaştı';

// Kategoriler ve her birinin ikon/renkleri (kapakta ve kartta kullanılır)
class EsyaKategorisi {
  final String ad;
  final IconData ikon;
  final Color renk; // açık zemin
  final Color ikonRengi;

  const EsyaKategorisi(this.ad, this.ikon, this.renk, this.ikonRengi);
}

const List<EsyaKategorisi> esyaKategorileri = [
  EsyaKategorisi(
    'Cüzdan',
    Icons.account_balance_wallet_outlined,
    Color(0xFFFFF1D6),
    Color(0xFFE65100),
  ),
  EsyaKategorisi('Anahtar', Icons.key_outlined, Color(0xFFE3F2FD), Color(0xFF1E4FD8)),
  EsyaKategorisi('Telefon', Icons.smartphone, Color(0xFFE8F5E9), Color(0xFF2E7D32)),
  EsyaKategorisi('Kimlik/Kart', Icons.badge_outlined, Color(0xFFF3E5F5), Color(0xFF7B1FA2)),
  EsyaKategorisi('Çanta', Icons.backpack_outlined, Color(0xFFFFD6E7), Color(0xFFC2185B)),
  EsyaKategorisi('Diğer', Icons.category_outlined, Color(0xFFEFEFEF), Color(0xFF4A4A4A)),
];

EsyaKategorisi kategoriBilgisi(String ad) {
  return esyaKategorileri.firstWhere(
    (kategori) => kategori.ad == ad,
    orElse: () => esyaKategorileri.last,
  );
}

// Kampüsteki bilinen yerler (filtre ve formda öneri olarak)
const List<String> kampusKonumlari = [
  'Merkez Kütüphane',
  'Mühendislik Fakültesi',
  'Yemekhane',
  'Spor Salonu',
  'Kültür Merkezi',
  'Kampüs Ana Kapı',
];

// Tarih filtresi seçenekleri
const String tarihHerZaman = 'Her zaman';
const String tarihSon7 = 'Son 7 gün';
const String tarihSon30 = 'Son 30 gün';

class KayipEsya {
  String tur; // Kayıp veya Bulundu
  String kategori;
  String baslik;
  String aciklama;
  String konum;
  DateTime tarih; // kaybedildiği / bulunduğu gün
  String? fotograf; // fotoğrafın adresi (ortak/fotograf.dart); null ise yok
  String durum; // Aktif veya Sahibine ulaştı
  String paylasanEposta;

  KayipEsya({
    required this.tur,
    required this.kategori,
    required this.baslik,
    required this.aciklama,
    required this.konum,
    required this.tarih,
    this.fotograf,
    this.durum = durumAktif,
    required this.paylasanEposta,
  });

  bool get cozuldu => durum == durumCozuldu;
}

// Örnek duyurular (tarihler uygulamanın açıldığı güne göre)
List<KayipEsya> kayipEsyalar = [
  KayipEsya(
    tur: turKayip,
    kategori: 'Anahtar',
    baslik: 'Mavi anahtarlıklı ev anahtarı',
    aciklama: 'Üzerinde mavi deri anahtarlık ve iki anahtar var. Öğle arası '
        'yemekhanede masada unutmuş olabilirim.',
    konum: 'Yemekhane',
    tarih: bugun.subtract(const Duration(days: 1)),
    paylasanEposta: 'ogrenci@kampus360.edu.tr',
  ),
  KayipEsya(
    tur: turBulundu,
    kategori: 'Kimlik/Kart',
    baslik: 'Öğrenci kartı bulundu',
    aciklama: 'Kütüphane 2. katta, bilgisayarların yanında bulundu. Kartın '
        'sahibi numarasını yazarak benimle iletişime geçebilir.',
    konum: 'Merkez Kütüphane',
    tarih: bugun.subtract(const Duration(days: 2)),
    paylasanEposta: 'elif@kampus360.edu.tr',
  ),
  KayipEsya(
    tur: turKayip,
    kategori: 'Telefon',
    baslik: 'Siyah kılıflı telefon',
    aciklama: 'Siyah silikon kılıflı, ekranında küçük bir çizik var. Spor '
        'salonunun soyunma odasında kaybettim.',
    konum: 'Spor Salonu',
    tarih: bugun.subtract(const Duration(days: 3)),
    paylasanEposta: 'can@kampus360.edu.tr',
  ),
  KayipEsya(
    tur: turBulundu,
    kategori: 'Çanta',
    baslik: 'Gri sırt çantası',
    aciklama: 'İçinde defterler ve bir hesap makinesi olan gri sırt çantası. '
        'Mühendislik B blok girişindeki banklarda bulundu.',
    konum: 'Mühendislik Fakültesi',
    tarih: bugun.subtract(const Duration(days: 5)),
    paylasanEposta: 'yonetici@kampus360.edu.tr',
  ),
  KayipEsya(
    tur: turKayip,
    kategori: 'Cüzdan',
    baslik: 'Kahverengi deri cüzdan',
    aciklama: 'İçinde kimlik ve banka kartları var. Kültür Merkezi konserinden '
        'sonra fark ettim.',
    konum: 'Kültür Merkezi',
    tarih: bugun.subtract(const Duration(days: 12)),
    durum: durumCozuldu,
    paylasanEposta: 'elif@kampus360.edu.tr',
  ),
  KayipEsya(
    tur: turBulundu,
    kategori: 'Diğer',
    baslik: 'Kablosuz kulaklık kutusu',
    aciklama: 'Beyaz kablosuz kulaklık kutusu, ana kapıdaki otobüs durağında bulundu.',
    konum: 'Kampüs Ana Kapı',
    tarih: bugun.subtract(const Duration(days: 20)),
    paylasanEposta: 'ogrenci@kampus360.edu.tr',
  ),
];

// Duyuruyu paylaşan kişinin adı (kullanıcı bulunamazsa e-posta)
String paylasanAdi(KayipEsya esya) {
  for (Kullanici kullanici in kullanicilar) {
    if (kullanici.eposta == esya.paylasanEposta) return kullanici.adSoyad;
  }
  return genelNumara ? 'Bir öğrenci' : esya.paylasanEposta;
}

// Duyuruyu paylaşanın telefonu (profilinde yoksa boş)
String paylasanTelefonu(KayipEsya esya) {
  for (Kullanici kullanici in kullanicilar) {
    if (kullanici.eposta == esya.paylasanEposta) return kullanici.telefon;
  }
  return '';
}

// "Dün", "3 gün önce", "24 Kasım" gibi kısa tarih
String kisaTarih(DateTime tarih) {
  int fark = DateTime(bugun.year, bugun.month, bugun.day)
      .difference(DateTime(tarih.year, tarih.month, tarih.day))
      .inDays;
  if (fark == 0) return 'Bugün';
  if (fark == 1) return 'Dün';
  if (fark < 7) return '$fark gün önce';
  return '${tarih.day} ${aylar[tarih.month - 1]}';
}

// Tarih filtresine uyuyor mu?
bool tarihFiltresineUyuyor(DateTime tarih, String filtre) {
  int fark = bugun.difference(tarih).inDays;
  if (filtre == tarihSon7) return fark <= 7;
  if (filtre == tarihSon30) return fark <= 30;
  return true;
}

// Aktif duyuru sayısı (Akış'taki kısayolda gösterilir)
int aktifKayipEsyaSayisi() => kayipEsyalar.where((esya) => !esya.cozuldu).length;
