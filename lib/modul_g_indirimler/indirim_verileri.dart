import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/kullanici.dart';

// MODÜL G — ÖĞRENCİ İNDİRİMLERİ VE KAMPANYALAR: veri modeli ve örnek kampanyalar.
// İşletme adları kurgusaldır; logo yerine baş harfli renkli kutu kullanılır
// (gerçek marka ya da sahte fotoğraf yok).

const String yontemKod = 'Kod';
const String yontemKart = 'Öğrenci kartı';

// Kategoriler: ad → ikon
const Map<String, IconData> indirimKategorileri = {
  'Yeme-içme': Icons.restaurant_outlined,
  'Kafe': Icons.local_cafe_outlined,
  'Kitap': Icons.menu_book_outlined,
  'Spor': Icons.fitness_center_outlined,
  'Teknoloji': Icons.devices_outlined,
  'Kültür': Icons.theater_comedy_outlined,
};

class Kampanya {
  final String isletme; // kurgusal işletme adı
  final String kategori;
  final String baslik; // ör. "Tüm menülerde %20 indirim"
  final String oran; // kartta öne çıkan kısa yazı: "%20", "2 al 1 öde"
  final String aciklama;
  final List<String> kosullar;
  final String konum;
  final DateTime sonTarih;
  final String yontem; // Kod veya Öğrenci kartı
  final String? kod;
  final Color renk; // logo kutusunun zemini
  final Color yaziRengi; // logo harfinin rengi
  final Set<String> kaydedenler = {}; // kampanyayı kaydeden e-postalar

  Kampanya({
    required this.isletme,
    required this.kategori,
    required this.baslik,
    required this.oran,
    required this.aciklama,
    required this.kosullar,
    required this.konum,
    required this.sonTarih,
    required this.yontem,
    this.kod,
    required this.renk,
    required this.yaziRengi,
  });

  bool get sonaErdi => sonTarih.isBefore(DateTime(bugun.year, bugun.month, bugun.day));

  // Son güne kaç gün kaldı (bugün bitiyorsa 0)
  int get kalanGun => DateTime(sonTarih.year, sonTarih.month, sonTarih.day)
      .difference(DateTime(bugun.year, bugun.month, bugun.day))
      .inDays;

  bool get yakindaBitiyor => !sonaErdi && kalanGun <= 7;

  bool get kaydedildi => aktifKullanici != null && kaydedenler.contains(aktifKullanici!.eposta);

  void kaydetDegistir() {
    String? eposta = aktifKullanici?.eposta;
    if (eposta == null) return;
    if (!kaydedenler.remove(eposta)) kaydedenler.add(eposta);
  }
}

// "3 gün kaldı", "Bugün bitiyor", "Sona erdi"
String kalanSureYazisi(Kampanya kampanya) {
  if (kampanya.sonaErdi) return 'Sona erdi';
  if (kampanya.kalanGun == 0) return 'Bugün bitiyor';
  if (kampanya.kalanGun == 1) return 'Yarın bitiyor';
  return '${kampanya.kalanGun} gün kaldı';
}

// Örnek kampanyalar (tarihler uygulamanın açıldığı güne göre)
List<Kampanya> kampanyalar = [
  Kampanya(
    isletme: 'Lezzet Durağı',
    kategori: 'Yeme-içme',
    baslik: 'Öğle menülerinde %20 indirim',
    oran: '%20',
    aciklama: 'Hafta içi 11.00–15.00 arasında bütün öğle menülerinde öğrencilere '
        '%20 indirim.',
    kosullar: ['Hafta içi geçerlidir', 'Paket serviste geçerli değildir'],
    konum: 'Kampüs Ana Kapı karşısı',
    sonTarih: bugun.add(const Duration(days: 3)),
    yontem: yontemKart,
    renk: const Color(0xFFFFF1D6),
    yaziRengi: const Color(0xFFE65100),
  ),
  Kampanya(
    isletme: 'Köşe Kahve',
    kategori: 'Kafe',
    baslik: 'Filtre kahvede 2 al 1 öde',
    oran: '2 al 1 öde',
    aciklama: 'Sınav haftası boyunca filtre kahve ve çaylarda 2 al 1 öde.',
    kosullar: ['Aynı siparişte geçerlidir', 'Kişi başı günde bir kez'],
    konum: 'Merkez Kütüphane girişi',
    sonTarih: bugun.add(const Duration(days: 12)),
    yontem: yontemKod,
    kod: 'KAMPUS2X1',
    renk: const Color(0xFFE8F5E9),
    yaziRengi: const Color(0xFF2E7D32),
  ),
  Kampanya(
    isletme: 'Sayfa Kitabevi',
    kategori: 'Kitap',
    baslik: 'Ders kitaplarında %15 indirim',
    oran: '%15',
    aciklama: 'Ders kitapları, sözlükler ve kırtasiye ürünlerinde öğrencilere %15 indirim.',
    kosullar: ['İndirimli ürünlerde geçerli değildir'],
    konum: 'Çarşı Caddesi No: 12',
    sonTarih: bugun.add(const Duration(days: 40)),
    yontem: yontemKart,
    renk: const Color(0xFFE3F2FD),
    yaziRengi: const Color(0xFF1E4FD8),
  ),
  Kampanya(
    isletme: 'FormNokta Spor',
    kategori: 'Spor',
    baslik: 'Aylık üyelikte öğrenci fiyatı',
    oran: '%30',
    aciklama: 'Aylık spor salonu üyeliğinde öğrencilere %30 indirim; ilk ders ücretsiz.',
    kosullar: ['Öğrenci belgesi gösterilmelidir', 'Taksit yapılmaz'],
    konum: 'Spor Salonu yanı',
    sonTarih: bugun.add(const Duration(days: 6)),
    yontem: yontemKod,
    kod: 'FORM30',
    renk: const Color(0xFFFFD6E7),
    yaziRengi: const Color(0xFFC2185B),
  ),
  Kampanya(
    isletme: 'Bit Teknoloji',
    kategori: 'Teknoloji',
    baslik: 'Kulaklık ve aksesuarlarda %10',
    oran: '%10',
    aciklama: 'Kulaklık, şarj aleti ve klavye gibi aksesuarlarda öğrencilere %10 indirim.',
    kosullar: ['İnternet sitesinde kod ile geçerlidir', 'Tek kullanımlıktır'],
    konum: 'İnternet mağazası',
    sonTarih: bugun.add(const Duration(days: 25)),
    yontem: yontemKod,
    kod: 'BITOGR10',
    renk: const Color(0xFFF3E5F5),
    yaziRengi: const Color(0xFF7B1FA2),
  ),
  Kampanya(
    isletme: 'Perde Sahnesi',
    kategori: 'Kültür',
    baslik: 'Tiyatro biletlerinde öğrenci indirimi',
    oran: '%40',
    aciklama: 'Hafta içi oyunlarında öğrencilere %40 indirimli bilet.',
    kosullar: ['Gişede öğrenci kartı gösterilmelidir'],
    konum: 'Kültür Merkezi',
    sonTarih: bugun.subtract(const Duration(days: 2)),
    yontem: yontemKart,
    renk: const Color(0xFFEFEFEF),
    yaziRengi: const Color(0xFF4A4A4A),
  ),
];

// Akış kısayolunda gösterilen geçerli kampanya sayısı
int gecerliKampanyaSayisi() => kampanyalar.where((k) => !k.sonaErdi).length;
