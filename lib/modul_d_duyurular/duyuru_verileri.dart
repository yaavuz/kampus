import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_verileri.dart' show bugun;
import '../ortak/yardimcilar.dart';

// MODÜL D — Resmî Duyurular ve Yönetim: veri modeli ve örnek veriler

// Bir duyurunun bilgilerini tutan sınıf (model)
class Duyuru {
  String baslik;
  String ozet; // kartta görünen kısa açıklama
  String metin; // detay sayfasında görünen tam metin
  String birim; // yayımlayan birim (ör. Öğrenci İşleri)
  String tarih; // ör. "24 Kasım"
  bool resmi; // true: üniversitenin resmî duyurusu, false: kulüp duyurusu
  bool uygulama; // true: uygulamanın kendisiyle ilgili duyuru (sürüm, bakım vb.)
  IconData ikon;
  Color renk;
  Color ikonRengi;
  String? gorsel; // kapak fotoğrafı (asset yolu); uygulama duyurularında kullanılmaz
  // Kulüp duyurularında: anket, yorumlar ve yorumların açık olup olmadığı
  Anket? anket;
  List<Yorum> yorumlar;
  bool yorumlaraAcik;
  DateTime? an; // yayımlandığı an (veritabanı bağlıyken; sıralama için)
  bool belgesiVar = false; // örnek kayıt: anı `tarih` yazısından hesaplanır
  bool duzenlendi; // yayımlandıktan sonra düzenlendiyse "düzenlendi" yazar
  DateTime? bitis; // bu andan sonra akışta görünmez (null: süresiz)
  bool bitisEksik = false; // eski sürümün yazdığı kayıt: belgede bitiş alanı hiç yok

  Duyuru({
    required this.baslik,
    required this.ozet,
    required this.metin,
    required this.birim,
    required this.tarih,
    required this.resmi,
    this.uygulama = false, // verilmezse uygulama duyurusu değildir
    required this.ikon,
    required this.renk,
    required this.ikonRengi,
    this.gorsel,
    this.anket,
    List<Yorum>? yorumlar,
    this.yorumlaraAcik = true,
    this.duzenlendi = false,
    this.bitis,
  }) : yorumlar = yorumlar ?? [];

  // Kulüp duyurusu: birim alanı yayımlayan kulübün adıdır
  bool get kulupDuyurusu => !resmi && !uygulama;

  // Kaldırılmamış yorumlar
  List<Yorum> get gorunurYorumlar => yorumlar.where((y) => !y.kaldirildi).toList();
}

// Kulüp duyurusuna yazılan yorum. Uygunsuz yorum silinmez, "kaldırıldı" olarak işaretlenir
// (kim, neden kaldırdı kulübün işlem geçmişinde durur).
class Yorum {
  final String yazarAd;
  final String yazarEposta;
  final String metin;
  final String _zaman; // ör. "şimdi", "2 sa"
  DateTime? an; // yazıldığı an (veritabanı bağlıyken)
  String get zaman => an == null ? _zaman : gecenSure(an!);
  bool kaldirildi;

  Yorum({
    required this.yazarAd,
    required this.yazarEposta,
    required this.metin,
    String zaman = 'şimdi',
    this.kaldirildi = false,
  }) : _zaman = zaman;
}

// Duyuruya eklenen anket: her kişi bir kez oy verir (e-posta → seçenek sırası)
class Anket {
  final String soru;
  final List<String> secenekler;
  final Map<String, int> oylar;
  bool kapali;

  Anket(
      {required this.soru, required this.secenekler, Map<String, int>? oylar, this.kapali = false})
      : oylar = oylar ?? {};

  int get toplamOy => oylar.length;
  int oySayisi(int secenek) => oylar.values.where((o) => o == secenek).length;
}

// Süresi dolmamış mı? (süresiz duyuru hep geçerlidir)
bool duyuruGecerliMi(Duyuru duyuru) => duyuru.bitis == null || duyuru.bitis!.isAfter(bugun);

// Öğrencilere gösterilenler. Süresi dolanı yalnızca yönetenler (düzenlemek için) görür.
List<Duyuru> get gecerliDuyurular => duyurular.where(duyuruGecerliMi).toList();

// Seçilen gün de geçerlidir: duyuru o günün sonunda kalkar
DateTime gununSonu(DateTime gun) => DateTime(gun.year, gun.month, gun.day, 23, 59, 59);

// Duyurunun hangi çipte (bölümde) görüneceğini söyler
String duyuruTuru(Duyuru duyuru) {
  if (duyuru.uygulama) return 'UYGULAMA';
  if (duyuru.resmi) return 'RESMİ';
  return 'KULÜP DUYURULARI';
}

// Örnek (mock) duyuru listesi. Yeni duyurular listenin başına eklenir.
List<Duyuru> duyurular = [
  // Uygulama ile ilgili duyurular (UYGULAMA DUYURULARI bölümünde görünür)
  Duyuru(
    baslik: 'Kampüs360 Yeni Sürüm',
    ozet: 'Bildirimler artık bölümlere ayrıldı',
    metin: 'Uygulamanın yeni sürümünde bildirimler kişisel bildirimler ve '
        'uygulama bildirimleri olarak iki ayrı bölümde gösteriliyor.',
    birim: 'Kampüs360 Ekibi',
    tarih: '23 Kasım',
    resmi: false,
    uygulama: true,
    ikon: Icons.system_update,
    renk: const Color(0xFFE8F5E9),
    ikonRengi: const Color(0xFF2E7D32),
  ),
  Duyuru(
    baslik: 'Planlı Bakım Çalışması',
    ozet: '30 Kasım 02:00-04:00 arası',
    metin: 'Sunucu bakımı nedeniyle uygulama 30 Kasım gecesi 02:00-04:00 '
        'saatleri arasında kısa süreli kullanılamayabilir.',
    birim: 'Kampüs360 Ekibi',
    tarih: '22 Kasım',
    resmi: false,
    uygulama: true,
    ikon: Icons.build_circle,
    renk: const Color(0xFFE3F2FD),
    ikonRengi: const Color(0xFF1E4FD8),
  ),
  Duyuru(
    baslik: 'Kulüp Tanıtım Günleri',
    gorsel: 'assets/images/kapaklar/kampus.jpg',
    ozet: '2-4 Aralık, Merkez Kütüphane',
    metin: 'Öğrenci kulüpleri 2-4 Aralık tarihleri arasında Merkez Kütüphane '
        'önünde stant açacak. Bütün öğrencilerimiz davetlidir; kulüplerle '
        'tanışabilir ve yerinde üyelik başvurusu yapabilirsiniz.',
    birim: 'Öğrenci İşleri',
    tarih: '24 Kasım',
    resmi: true,
    ikon: Icons.campaign,
    renk: const Color(0xFFFFF1C1),
    ikonRengi: const Color(0xFFD32F2F),
  ),
  Duyuru(
    baslik: 'Final Sınav Takvimi',
    gorsel: 'assets/images/kapaklar/kampus.jpg',
    ozet: "Sınavlar 5 Ocak'ta başlıyor",
    metin: '2026-2027 Güz dönemi final sınavları 5 Ocak tarihinde başlayacaktır. '
        'Sınav yerleri ve saatleri bölüm sayfalarında ilan edilecektir.',
    birim: 'Rektörlük',
    tarih: '20 Kasım',
    resmi: true,
    ikon: Icons.view_agenda,
    renk: const Color(0xFFDFF0D8),
    ikonRengi: const Color(0xFFE65100),
  ),
  Duyuru(
    baslik: 'Hackathon Takımları Kuruluyor',
    gorsel: 'assets/images/kapaklar/kodlama.jpg',
    ozet: '19 Aralık · Mühendislik Fakültesi B-104',
    metin: 'Mobil Uygulama Hackathonu için takımlar kuruluyor. Takımlar 3-4 kişiden '
        'oluşacak. Takımın yoksa yorumlara yaz, eşleştirelim. Aşağıdaki ankete de oy ver.',
    birim: 'Yazılım ve Mobil Kulübü',
    tarih: '23 Kasım',
    resmi: false,
    ikon: Icons.code,
    renk: const Color(0xFFCFE0FF),
    ikonRengi: const Color(0xFF1A56DB),
    anket: Anket(
      soru: 'Hangi platformda geliştirmek istersin?',
      secenekler: ['Flutter', 'Kotlin', 'Swift'],
      oylar: {'elif@kampus360.edu.tr': 0, 'zeynep@kampus360.edu.tr': 0},
    ),
    yorumlar: [
      Yorum(
        yazarAd: 'Zeynep Arslan',
        yazarEposta: 'zeynep@kampus360.edu.tr',
        metin: 'Takımım var ama bir tasarımcı arıyoruz.',
        zaman: '5 sa',
      ),
      Yorum(
        yazarAd: 'Deniz Yaman',
        yazarEposta: 'ogrenci@kampus360.edu.tr',
        metin: 'Ben de katılmak istiyorum, takımı olmayan var mı?',
        zaman: '2 sa',
      ),
    ],
  ),
  Duyuru(
    baslik: 'Fotoğraf Sergisi Açılıyor',
    gorsel: 'assets/images/kapaklar/sergi.jpg',
    ozet: 'Kültür Merkezi fuayesi, 10 Aralık',
    metin: 'Kulübümüzün dönem sonu fotoğraf sergisi 10 Aralık\'ta Kültür '
        'Merkezi fuayesinde açılıyor. Herkesi bekliyoruz.',
    birim: 'Fotoğrafçılık Kulübü',
    tarih: '22 Kasım',
    resmi: false,
    ikon: Icons.photo,
    renk: const Color(0xFFFFD6E7),
    ikonRengi: const Color(0xFFC2185B),
  ),
  Duyuru(
    baslik: 'Yeni Oyun Seçmeleri',
    gorsel: 'assets/images/kapaklar/tiyatro.jpg',
    ozet: 'Kültür Merkezi Küçük Sahne',
    metin: 'Bahar dönemi oyunumuz için seçmeler 9 Aralık Çarşamba 17:30\'da. '
        'Deneyim gerekmez, gelmen yeterli.',
    birim: 'Tiyatro Kulübü',
    tarih: '21 Kasım',
    resmi: false,
    ikon: Icons.theater_comedy,
    renk: const Color(0xFFFFF1D6),
    ikonRengi: const Color(0xFFE65100),
  ),
];
