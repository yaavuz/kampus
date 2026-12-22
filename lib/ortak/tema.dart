import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

// ORTAK ÇEKİRDEK — Tema ve renkler
// Bütün renkler burada tek bir yerde tutulur; ekranlar renkleri buradan okur.
//
// Kullanım kuralı:
// - petrol: dokunulan ve seçili olan her şey (buton, aktif sekme, bağlantı)
// - mandalina: yalnızca "şu an" olan şeyler (canlı nokta, hikâye halkası). Beyazla
//   kontrastı 3,4 olduğu için küçük beyaz yazının zemini yapılmaz; üstüne koyu yazı gelir.
// - siyah: metin ve ikonlar (adı eski düzenden kaldı; karanlık modda açık renktir)
//
// Karanlık mod: aşağıdaki "get" renkleri moda göre değişir. Değişmeyen (const) renkler ya
// beyaz yazının zeminidir ya da fotoğraf gibi her modda koyu olan yerlerde kullanılır.
class Renkler {
  // Hangi modda çizildiğini gorunum.dart belirler; ekranlar bunu değiştirmez
  static bool karanlik = false;

  static Color _sec(Color acik, Color koyu) => karanlik ? koyu : acik;

  static Color get petrol => _sec(const Color(0xFF0F5E6E),
      const Color(0xFF177A8E)); // düğme ve seçili öğe zemini (beyaz yazılı)
  static Color get petrolYazi =>
      _sec(const Color(0xFF0F5E6E), const Color(0xFF6CC5D6)); // petrol yazı, ikon ve çerçeve
  static const Color petrolKoyu = Color(0xFF0F5E6E); // üstünde soluk beyaz yazı olan zemin
  static Color get petrolAcik =>
      _sec(const Color(0xFFE1EEF0), const Color(0xFF16343B)); // seçili öğenin açık zemini, motif
  static const Color mandalina = Color(0xFFE8622C);

  static Color get zemin => _sec(const Color(0xFFFFFFFF),
      const Color(0xFF10171C)); // sayfa, pencere, kart içindeki ikon kutusu
  static Color get siyah =>
      _sec(const Color(0xFF17212B), const Color(0xFFE8EDF0)); // metin, başlık, ikon
  static const Color koyu = Color(0xFF17212B); // her modda koyu kalan yazı ve zemin
  static const Color koyuGri = Color(0xFF5B6672); // her modda beyaz kalan kutudaki ikincil yazı
  static Color get yaziGrisi =>
      _sec(const Color(0xFF5B6672), const Color(0xFFA3B0BA)); // ikincil metin
  static Color get gri =>
      _sec(const Color(0xFFD5DCE0), const Color(0xFF35424B)); // ince çizgi, çerçeve, çubuk zemini
  static Color get acikGri =>
      _sec(const Color(0xFFEBEFF1), const Color(0xFF253038)); // form alanı ve seçili olmayan çip
  static Color get kartZemini =>
      _sec(const Color(0xFFF4F6F7), const Color(0xFF1A2329)); // yüzey: liste kartları
  static Color get basili =>
      _sec(const Color(0x0A000000), const Color(0x14FFFFFF)); // basılan satırın koyulaşması

  static const Color yesil = Color(0xFF2E7D32); // "kabul edildi", "katılıyorsun"
  static const Color sari = Color(0xFFF2C200); // "beklemede", "yedek"
  static const Color kirmizi = Color(0xFFD92D43); // tehlikeli düğme ve rozet zemini
  static Color get yesilYazi => _sec(const Color(0xFF2E7D32), const Color(0xFF7CC98A));
  static Color get kirmiziYazi =>
      _sec(const Color(0xFFD92D43), const Color(0xFFFF8A96)); // hata, "vazgeç" ve beğeni

  // Baş harfli avatarların zeminleri; hepsinde beyaz yazı okunur
  static const List<Color> avatarTonlari = [
    petrolKoyu,
    Color(0xFF3F5B7A),
    Color(0xFF6B4E71),
    Color(0xFF2F6B4F),
    Color(0xFF7A4B3A),
  ];

  // Kişinin avatar rengi: ada göre sabit, bu yüzden her ekranda aynıdır
  static Color avatarTonu(String ad) =>
      avatarTonlari[ad.codeUnits.fold<int>(0, (a, b) => a + b) % avatarTonlari.length];
}

// Yazı tipi ayarları. Bütün uygulamanın yazı tipi buradan yönetilir
// (web'deki global CSS değişkeninin Flutter karşılığı).
class YaziTipi {
  // Ana yazı tipi: Inter. Modern, ekran için tasarlanmış ve SF Pro'ya çok
  // yakın açık kaynak bir yazı tipi. Dosyaları assets/fonts içinde,
  // pubspec.yaml'da tanıtıldı; bu sayede her cihazda aynı görünür.
  // (SF Pro'nun lisansı yalnızca Apple cihazlarda kullanıma izin verdiği
  // için uygulamaya eklenemiyor.)
  static const String ana = 'Inter';

  // Başlık yazı tipi: Bricolage Grotesque (SIL OFL). Yalnızca 600 ve 700 kalınlığı var;
  // sayfa, bölüm ve büyük kart başlıklarında kullanılır, metinlerde kullanılmaz.
  static const String baslik = 'BricolageGrotesque';

  // Ana yazı tipinde bir karakter bulunamazsa sırayla denenecek yazı tipleri.
  // Cihazda olmayan bir yazı tipi atlanır, sıradaki denenir.
  static const List<String> yedekler = [
    'SF Pro Display',
    'SF Pro Text',
    'Segoe UI',
    'Roboto',
  ];
}

// ---------------- TASARIM SİSTEMİ ----------------
// Yeni bileşenlerin (ör. form_bilesenleri.dart) kullandığı ortak ölçüler ve
// yazı stilleri. Ekranlar sayı yazmak yerine bu sabitleri kullanır; böylece
// bir ölçü değişince her yerde aynı anda değişir.

// Boşluk, köşe ve yükseklik ölçüleri (mantıksal piksel)
class Olculer {
  // Boşluklar: 4'ün katları
  static const double boslukXs = 4;
  static const double boslukS = 8;
  static const double boslukM = 12;
  static const double boslukL = 16;
  static const double boslukXl = 24;
  static const double boslukXxl = 32;

  static const double kose = 16; // form alanı ve ana buton köşe yuvarlaklığı
  static const double cipKose = 16; // filtre ve seçim çipleri
  static const double butonYuksekligi = 56; // ana buton
  static const double alanYuksekligi = 54; // tek satırlı form alanı
  static const double formMaksGenislik = 420; // tablet/masaüstünde form genişliği

  // Ana ekranların ortak yerleşimi
  static const double sayfaKenari = 20; // ekran kenarı ile içerik arası
  static const double kartIcBosluk = 14; // kartın iç boşluğu
  static const double kartArasi = 12; // iki kart arası
  static const double kartKose = 16; // bütün kartların köşe yuvarlaklığı
}

// Durum renkleri (form alanı ve uyarı kutusu için açık zeminler)
class DurumRenkleri {
  static Color get hataZemini => Renkler._sec(const Color(0xFFFDECEE), const Color(0xFF43191F));
  static Color get hataYazisi => Renkler._sec(
      const Color(0xFFB71F35), const Color(0xFFFFB3BA)); // hataZemini üstünde okunan ton
  static Color get basariZemini => Renkler._sec(const Color(0xFFE6F4EA), const Color(0xFF17331F));
  static Color get uyariZemini => Renkler._sec(const Color(0xFFFFF6D6), const Color(0xFF3A3010));
  static Color get uyariYazisi =>
      Renkler._sec(const Color(0xFF7A5F00), const Color(0xFFF0D57A)); // sarı zeminde okunan hardal
  static Color get pasifYazi =>
      Renkler._sec(const Color(0xFF8A959E), const Color(0xFF71808B)); // pasif alandaki yazı
  static const Color basiliButonAcik = Color(0xFF0A4753);
  static Color get basiliButon =>
      Renkler._sec(const Color(0xFF0A4753), const Color(0xFF126475)); // basılı ana buton
  static Color get pasifButon =>
      Renkler._sec(const Color(0xFFDDE3E6), const Color(0xFF2B363E)); // pasif ana buton
  static Color get pasifButonYazisi => Renkler.yaziGrisi;

  // Durum renginin, kendi açık tonunun üstünde okunan karşılığı
  static Color okunur(Color renk) => switch (renk) {
        Renkler.sari => uyariYazisi,
        Renkler.kirmizi => hataYazisi,
        Renkler.yesil => Renkler.yesilYazi,
        _ => renk,
      };
}

// Kart gölgesi: çok hafif ve yumuşak; kartı zeminden ayırmaya yetecek kadar
class Golgeler {
  static const List<BoxShadow> kart = [
    BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, 2)),
  ];
}

// Animasyon süreleri: bütün geçişler kısa ve sade
class Sureler {
  static const Duration kisa = Duration(milliseconds: 120); // basılma tepkisi
  static const Duration normal = Duration(milliseconds: 180); // çip, sekme geçişi
}

// Yazı kalınlıkları (Inter). Uygulamadaki bütün kalınlıklar bu 4 değerden biridir;
// ekranlar FontWeight.w900 gibi sayılar yerine bunları kullanır.
class YaziAgirligi {
  static const FontWeight anaBaslik = FontWeight.w700; // Bold: sayfa başlıkları
  static const FontWeight altBaslik = FontWeight.w600; // SemiBold: kart/bölüm başlıkları
  static const FontWeight vurgu = FontWeight.w500; // Medium: butonlar, rozetler, vurgulu metin
  static const FontWeight normal = FontWeight.w400; // Regular: metin ve açıklamalar
}

// Hazır yazı stilleri: ana başlık 700, alt başlık 600, vurgu 500, metin 400.
// Yazı tipi her stilde açıkça belirtilir; böylece bir bileşenin tema stilini
// tamamen değiştirdiği yerlerde (ör. buton textStyle) de Inter korunur.
class YaziStilleri {
  static TextStyle get anaBaslik => TextStyle(
        fontFamily: YaziTipi.baslik,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 28,
        fontWeight: YaziAgirligi.anaBaslik,
        letterSpacing: -0.5,
        color: Renkler.siyah,
      );
  static TextStyle get altBaslik => TextStyle(
        fontFamily: YaziTipi.baslik,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 20,
        fontWeight: YaziAgirligi.altBaslik,
        letterSpacing: -0.2,
        color: Renkler.siyah,
      );
  static TextStyle get etiket => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 13,
        fontWeight: YaziAgirligi.vurgu,
        color: Renkler.siyah,
      );
  static TextStyle get metin => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 15,
        fontWeight: YaziAgirligi.normal,
        color: Renkler.siyah,
      );
  static TextStyle get yardimci => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 13,
        fontWeight: YaziAgirligi.normal,
        color: Renkler.yaziGrisi,
      );
  // Ana ekranların büyük başlığı (ör. "Etkinlikler")
  static TextStyle get sayfaBasligi => TextStyle(
        fontFamily: YaziTipi.baslik,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 26,
        fontWeight: YaziAgirligi.anaBaslik,
        letterSpacing: -0.6,
        color: Renkler.siyah,
      );
  // Sayfa içindeki bölüm başlığı (ör. "Yaklaşan etkinlikler")
  static TextStyle get bolumBasligi => TextStyle(
        fontFamily: YaziTipi.baslik,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 17,
        fontWeight: YaziAgirligi.altBaslik,
        letterSpacing: -0.2,
        color: Renkler.siyah,
      );
  // Kart başlığı (ör. etkinlik, kulüp, duyuru adı)
  static TextStyle get kartBasligi => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 15,
        height: 1.3,
        fontWeight: YaziAgirligi.altBaslik,
        letterSpacing: -0.1,
        color: Renkler.siyah,
      );
  // Kartlardaki ikincil bilgi (saat, yer, yayıncı...)
  static TextStyle get bilgi => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 12,
        fontWeight: YaziAgirligi.normal,
        color: Renkler.yaziGrisi,
      );
  // Küçük etiketler (tür, durum)
  static TextStyle get kucukEtiket => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 11,
        fontWeight: YaziAgirligi.vurgu,
        color: Renkler.siyah,
      );
  // Dokununca bir yere götüren yazı (ör. "Kopyala", "Tümünü gör")
  static TextStyle get baglanti => TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 13,
        fontWeight: YaziAgirligi.vurgu,
        color: Renkler.petrolYazi,
      );
  static TextStyle get buton => const TextStyle(
        fontFamily: YaziTipi.ana,
        fontFamilyFallback: YaziTipi.yedekler,
        fontSize: 16,
        fontWeight: YaziAgirligi.vurgu,
      );
}

// Material bileşenlerinin (TextField, butonlar, menüler, diyaloglar, SnackBar,
// alt menü...) kullandığı yazı teması. Boyutlar Material 3'ün varsayılanları;
// yalnızca kalınlık ve harf aralığı Inter standardına göre ayarlanır.
// Harf aralığı: başlıklarda hafif sıkı (eksi), diğer metinlerde 0 (açılmaz).
TextTheme _yaziTemasi(TextTheme temel) {
  TextStyle? ayarla(TextStyle? stil, FontWeight kalinlik, double harfAraligi) {
    return stil?.copyWith(fontWeight: kalinlik, letterSpacing: harfAraligi);
  }

  TextStyle? baslik(TextStyle? stil, FontWeight kalinlik, double harfAraligi) =>
      ayarla(stil, kalinlik, harfAraligi)?.copyWith(fontFamily: YaziTipi.baslik);

  return temel.copyWith(
    // Ana başlıklar → Bold
    displayLarge: baslik(temel.displayLarge, YaziAgirligi.anaBaslik, -0.5),
    displayMedium: baslik(temel.displayMedium, YaziAgirligi.anaBaslik, -0.5),
    displaySmall: baslik(temel.displaySmall, YaziAgirligi.anaBaslik, -0.4),
    headlineLarge: baslik(temel.headlineLarge, YaziAgirligi.anaBaslik, -0.4),
    headlineMedium: baslik(temel.headlineMedium, YaziAgirligi.anaBaslik, -0.3),
    headlineSmall: baslik(temel.headlineSmall, YaziAgirligi.anaBaslik, -0.3),
    // Alt başlıklar (AppBar, diyalog ve liste başlıkları) → SemiBold
    titleLarge: baslik(temel.titleLarge, YaziAgirligi.altBaslik, -0.2),
    titleMedium: ayarla(temel.titleMedium, YaziAgirligi.altBaslik, 0),
    titleSmall: ayarla(temel.titleSmall, YaziAgirligi.altBaslik, 0),
    // Normal metin ve açıklamalar (TextField içi, SnackBar, liste) → Regular
    bodyLarge: ayarla(temel.bodyLarge, YaziAgirligi.normal, 0),
    bodyMedium: ayarla(temel.bodyMedium, YaziAgirligi.normal, 0),
    bodySmall: ayarla(temel.bodySmall, YaziAgirligi.normal, 0),
    // Butonlar, çipler, alt menü etiketleri → Medium
    labelLarge: ayarla(temel.labelLarge, YaziAgirligi.vurgu, 0),
    labelMedium: ayarla(temel.labelMedium, YaziAgirligi.vurgu, 0),
    labelSmall: ayarla(temel.labelSmall, YaziAgirligi.vurgu, 0),
  );
}

// Uygulamanın genel teması. main.dart içindeki MaterialApp bunu kullanır.
ThemeData uygulamaTemasi() {
  // Inter ile kurulmuş Material 3 temel yazı teması
  Brightness parlaklik = Renkler.karanlik ? Brightness.dark : Brightness.light;
  TextTheme temelYazilar = ThemeData(
    brightness: parlaklik,
    useMaterial3: true,
    fontFamily: YaziTipi.ana,
    fontFamilyFallback: YaziTipi.yedekler,
  ).textTheme;
  if (Renkler.karanlik) {
    // Flutter'ın karanlık varsayılanı pembemsi beyazdır; uygulamanın metin rengi kullanılır
    temelYazilar = temelYazilar.apply(bodyColor: Renkler.siyah, displayColor: Renkler.siyah);
  }

  return ThemeData(
    useMaterial3: true,
    // Bütün yazılar (başlık, buton, menü, form, kart...) bu yazı tipini kullanır
    fontFamily: YaziTipi.ana,
    fontFamilyFallback: YaziTipi.yedekler,
    // Kalınlık ve harf aralıkları merkezi olarak burada ayarlanır
    textTheme: _yaziTemasi(temelYazilar),
    // Ana renk petrol: imleç, seçim kutusu, yazı butonları vb. bunu kullanır
    colorScheme: ColorScheme.fromSeed(
      seedColor: Renkler.petrolKoyu,
      brightness: parlaklik,
      primary: Renkler.petrolYazi,
      onPrimary: Renkler.karanlik ? Renkler.koyu : Colors.white,
      error: Renkler.kirmiziYazi,
      surface: Renkler.zemin,
      onSurface: Renkler.siyah,
    ),
    scaffoldBackgroundColor: Renkler.zemin,
    // Flutter'ın karanlık varsayılanı fazla parlak; açık modda varsayılan kalır
    highlightColor: Renkler.karanlik ? Renkler.basili : null,
    splashColor: Renkler.karanlik ? Renkler.basili : null,
    // Bütün sayfa geçişleri aynı: iOS tarzı sağdan kayma (her platformda)
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
        TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
      },
    ),
    // Alttan çıkan bilgi mesajları (SnackBar) koyu renkte ve yüzen biçimde
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Renkler.karanlik ? const Color(0xFF33414B) : Renkler.koyu,
      contentTextStyle: Renkler.karanlik ? YaziStilleri.metin.copyWith(fontSize: 14) : null,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
