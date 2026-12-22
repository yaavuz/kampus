// WIDGET TESTLERİ: Ekranların açıldığını, sayfa geçişlerinin çalıştığını ve
// küçük/büyük telefon boyutlarında taşma (overflow) hatası olmadığını kontrol eder.
// Çalıştırmak için: flutter test
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/main.dart';
import 'package:kampus360/modul_a_kulupler/basvuru_degerlendirme_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_detay_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_istatistik_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/uyelik_basvurusu_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_karti.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_olustur_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_formu_ekrani.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilimci_listesi_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/baskanlik_onay_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_detay_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_olustur_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/modul_d_duyurular/etkinlik_onay_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/kulup_dogrulama_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/rol_yonetimi_ekrani.dart';
import 'package:kampus360/modul_e_profil/bildirim_tercihleri_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_duzenle_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_e_profil/sifre_degistir_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_detay_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_formu_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_verileri.dart';
import 'package:kampus360/modul_g_indirimler/indirim_detay_ekrani.dart';
import 'package:kampus360/modul_g_indirimler/indirim_verileri.dart';
import 'package:kampus360/modul_g_indirimler/indirimler_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_profili_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yonetim_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/uye_yonetimi_ekrani.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kesfet_ekrani.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesmelerim_ekrani.dart';
import 'package:kampus360/modul_l_gruplar/grup_detay_ekrani.dart';
import 'package:kampus360/modul_l_gruplar/grup_form_ekrani.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_yonetim_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_ilan_detay_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_ilan_formu_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_ilani_detay_ekrani.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_ilani_formu_ekrani.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_verileri.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_ekrani.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_i_universite/universite_dogrulama.dart';
import 'package:kampus360/modul_i_universite/universite_dogrulama_ekrani.dart';
import 'package:kampus360/modul_i_universite/universite_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_gonderilerim_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_islemleri.dart';
import 'package:kampus360/modul_j_gonderiler/engellenenler_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/takip_listesi_ekrani.dart';
import 'package:kampus360/modul_e_profil/gizlilik_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_detay_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_olustur_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kaydedilenler_ekrani.dart';
import 'package:kampus360/modul_i_universite/universite_yonetimi_ekrani.dart';
import 'package:kampus360/modul_c_katilim/bildirimler_ekrani.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/sohbet_ekrani.dart';
import 'package:kampus360/ortak/gorsel_kartlar.dart';
import 'package:kampus360/ortak/giris_ekrani.dart';
import 'package:kampus360/modul_q_su_an/su_an_sohbet_ekrani.dart';
import 'package:kampus360/modul_q_su_an/su_an_verileri.dart';
import 'package:kampus360/ortak/eposta_bekleniyor_ekrani.dart';
import 'package:kampus360/ortak/kayit_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/ortak_widgetlar.dart';
import 'package:kampus360/ortak/tema.dart';

import 'kontrast_ortak.dart';

import 'gonderi_test_ortak.dart' show gonderiVerisiniKoru;

// Bir ekranı MaterialApp içinde açan yardımcı
Widget uygulamaIcinde(Widget ekran) {
  return MaterialApp(theme: uygulamaTemasi(), home: ekran);
}

// Test edilen telefon boyutları (genişlik x yükseklik, mantıksal piksel)
const List<Size> telefonBoyutlari = [
  Size(320, 568), // küçük telefon
  Size(360, 640), // orta telefon
  Size(412, 915), // büyük telefon
];

// Akış testleri gerçek bir telefon boyutunda (412x915) çalışsın
// Ana ekranın büyük başlığını bulur (alt menüdeki aynı adlı etiketle karışmasın)
Finder sayfaBasligi(String baslik) =>
    find.byWidgetPredicate((w) => w is AnaSayfaBasligi && w.baslik == baslik);

// Sayfa içindeki bölüm başlığını bulur (aynı adlı filtre etiketiyle karışmasın)
Finder bolumBasligi(String yazi) =>
    find.byWidgetPredicate((w) => w is BolumBasligi && w.yazi == yazi);

// Filtre satırındaki seçeneği bulur (kartlardaki aynı yazılı etiketlerle karışmasın)
Finder filtre(String yazi) =>
    find.descendant(of: find.byType(KompaktSegment), matching: find.text(yazi));

void telefonBoyutuAyarla(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

// Listeye eklenmeyen, uzun metinli bir öğrenci etkinliği (Deniz açmış)
Etkinlik _uzunOgrenciEtkinligi() => Etkinlik(
      ad: 'Kampüs Göleti Çevresinde Uzun Soluklu Sabah Koşusu ve Kahvaltı Buluşması',
      tur: 'Etkinlik',
      tarih: DateTime(2026, 12, 5, 8, 0),
      yer: 'Kampüs Göleti Doğu Girişi, Spor Salonunun Hemen Yanındaki Büyük Çınar Ağacı',
      kontenjan: 20,
      katilimciSayisi: 0,
      aciklama: 'Hep birlikte koşup ardından kahvaltı yapıyoruz. ' * 5,
      duzenleyen: 'Deniz Yaman',
      ikon: Icons.event,
      renk: const Color(0xFFCFE0FF),
      ikonRengi: const Color(0xFF231F20),
      kategori: kategoriSpor,
      olusturanEposta: 'ogrenci@kampus360.edu.tr',
    );

void main() {
  gonderiVerisiniKoru(); // boyut testleri gönderi verisini değiştirebilir; her test sonunda geri yüklenir

  testWidgets('Giriş: hatalı şifrede uyarı, doğru bilgide ana ekran açılır', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(const Kampus360Uygulamasi());
    expect(find.text('Kampüs360'), findsOneWidget);

    // Boş form gönderilirse hata mesajları görünür
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.pump();
    expect(find.text('E-posta boş bırakılamaz'), findsOneWidget);

    // Yanlış şifre
    await tester.enterText(find.byType(TextFormField).at(0), 'ogrenci@kampus360.edu.tr');
    await tester.enterText(find.byType(TextFormField).at(1), 'yanlis1');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    // Giriş ekranındaki kısa sahte bekleme (500 ms) bitsin
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('E-posta veya şifre hatalı'), findsOneWidget);

    // Doğru şifre → Kampüs Akışı
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Kampüs akışı'), findsOneWidget);
  });

  testWidgets('Giriş: rol seçilmez, hesaptan gelir', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(const Kampus360Uygulamasi());

    for (String rol in ['Öğrenci', 'Kulüp Yöneticisi', 'Admin']) {
      expect(find.text(rol), findsNothing);
    }

    // Kulüp yöneticisi hesabı doğrudan girer ve Etkinlikler açılır
    await tester.enterText(find.byType(TextFormField).at(0), 'yonetici@kampus360.edu.tr');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Etkinlikler'), findsOneWidget);
  });

  testWidgets('Giriş: admin hesabı yönetim paneline gider', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(const Kampus360Uygulamasi());

    await tester.enterText(find.byType(TextFormField).at(0), 'admin@kampus360.edu.tr');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Duyurular'), findsOneWidget);
    expect(find.text('Yönetim'), findsOneWidget); // admin yönetim kutusu
  });

  testWidgets('Kayıt: kayıtlı e-postada uyarı, yeni hesapta girişe dönülür', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(const Kampus360Uygulamasi());
    await tester.ensureVisible(find.text('Kayıt ol'));
    await tester.tap(find.text('Kayıt ol'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ElevatedButton, 'Kayıt Ol'), findsOneWidget);

    Future<void> formuDoldur(String eposta) async {
      await tester.enterText(find.byType(TextFormField).at(0), 'Test Kullanıcı');
      await tester.enterText(find.byType(TextFormField).at(1), '100000099');
      await tester.enterText(find.byType(TextFormField).at(2), 'Örnek Üniversitesi');
      await tester.enterText(find.byType(TextFormField).at(3), eposta);
      await tester.enterText(find.byType(TextFormField).at(4), 'sifre123');
      await tester.enterText(find.byType(TextFormField).at(5), 'sifre123');
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Kayıt Ol'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Kayıt Ol'));
      await tester.pumpAndSettle();
    }

    await formuDoldur('ogrenci@kampus360.edu.tr'); // zaten kayıtlı
    expect(find.text('Bu e-posta ile zaten kayıt olunmuş'), findsOneWidget);

    await formuDoldur('yeni@gmail.com'); // her e-posta adresi olur
    expect(find.text('Giriş yap'), findsOneWidget); // giriş ekranına dönüldü
    Kullanici yeni = kullanicilar.firstWhere((k) => k.eposta == 'yeni@gmail.com');
    expect(yeni.universiteAdi, 'Örnek Üniversitesi');
    expect(yeni.ogrenciNo, '100000099');
  });

  testWidgets('Kayıt: öğrenci no yalnızca 9 rakam alır, üniversite adı zorunlu', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(uygulamaIcinde(const KayitEkrani()));
    Finder no = find.byType(TextFormField).at(1);
    String yazilan() => tester.widget<TextFormField>(no).controller!.text;

    await tester.enterText(no, 'a1 2-3b.4_5+');
    expect(yazilan(), '12345');
    await tester.enterText(no, '1234567890123');
    expect(yazilan(), '123456789');

    await tester.enterText(no, '12345678'); // eksik
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Kayıt Ol'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Kayıt Ol'));
    await tester.pumpAndSettle();
    expect(find.text('Öğrenci numarası 9 haneli olmalı.'), findsOneWidget);
    expect(find.text('Üniversite Adı'), findsOneWidget);
    expect(find.text('Bu alan boş bırakılamaz'), findsNWidgets(2)); // ad soyad, üniversite adı
  });

  testWidgets('Giriş: çok kısa pencerede (ör. tarayıcı açılırken) hata vermez', (tester) async {
    tester.view.physicalSize = const Size(400, 20);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(uygulamaIcinde(const GirisEkrani()));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Giriş: şifre göster/gizle ikonu çalışır', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(uygulamaIcinde(const GirisEkrani()));
    EditableText sifre() => tester.widget<EditableText>(find.byType(EditableText).at(1));

    expect(sifre().obscureText, isTrue);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    expect(sifre().obscureText, isFalse);
    await tester.tap(find.byTooltip('Şifreyi gizle'));
    await tester.pump();
    expect(sifre().obscureText, isTrue);
  });

  testWidgets('Giriş: yüklenirken gösterge çıkar, buton ikinci kez tıklanamaz', (tester) async {
    telefonBoyutuAyarla(tester);
    await tester.pumpWidget(uygulamaIcinde(const GirisEkrani()));
    await tester.enterText(find.byType(TextFormField).at(0), 'ogrenci@kampus360.edu.tr');
    await tester.enterText(find.byType(TextFormField).at(1), 'yanlis1');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
    await tester.pump();

    // Bekleme sırasında: dönen gösterge var, buton pasif
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed, isNull);

    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('E-posta veya şifre hatalı'), findsOneWidget);
  });

  testWidgets('Alt menü: Akış · Keşfet · Paylaş · Mesajlar · Profil', (tester) async {
    // Uzun ekran: Duyurular'daki yönetim bölümü ve buton da çizilsin
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    aktifKullanici = kullanicilar[2]; // admin: bütün butonlar görünsün
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));

    // Keşfet: Etkinlikler, Kulüpler ve Duyurular aynı sekmede
    await tester.tap(find.text('Keşfet'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Etkinlikler'), findsOneWidget);
    await tester.tap(find.text('Kulüpler'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Kulüpler'), findsOneWidget);
    await tester.tap(find.text('Duyurular'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Duyurular'), findsOneWidget);
    expect(find.text('Duyuru yayımla'), findsOneWidget);

    await tester.tap(find.text('Mesajlar'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Mesajlar'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Profil'), findsOneWidget);
    expect(find.byType(GeriButonu), findsNothing); // sekmede geri butonu yok

    // Paylaş bir sekme değil: seçenekler alttan açılır, seçili sekme değişmez
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Üniversite adına'), findsOneWidget); // admin: resmî duyuru
    expect(find.text('Kayıp eşya ilanı'), findsOneWidget);
    expect(find.text('Etkinlik talebi'), findsNothing); // admin kulüp yönetmiyor
    await tester.tapAt(const Offset(200, 20)); // pencerenin dışına dokun
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Profil'), findsOneWidget);

    // Akış: bildirimler sağ üstteki zilde
    await tester.tap(find.text('Akış'));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Kampüs akışı'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.notifications_none));
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Bildirimler'), findsOneWidget);
  });

  testWidgets('Paylaş: kulüp başkanı kulüp seçeneklerini, öğrenci yalnızca ilanı görür',
      (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[1]; // Mert: Yazılım kulübü başkanı
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Etkinlik talebi'), findsOneWidget);
    expect(find.text('Kulüp duyurusu'), findsOneWidget);
    expect(find.text('Üniversite adına'), findsNothing);
    await tester.tap(find.text('Kulüp duyurusu'));
    await tester.pumpAndSettle();
    expect(find.text('Yazılım ve Mobil Kulübü adına'), findsOneWidget);
    await tester.tap(find.byType(GeriButonu)); // formu kapat
    await tester.pumpAndSettle();

    aktifKullanici = kullanicilar[0]; // Deniz: öğrenci
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey(2))));
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Kayıp eşya ilanı'), findsOneWidget);
    expect(find.text('Etkinlik talebi'), findsNothing);
    expect(find.text('Kulüp duyurusu'), findsNothing);
  });

  testWidgets('Akış "Tümü" bağlantısı Keşfet\'in ilgili bölümünü açar', (tester) async {
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    aktifKullanici = kullanicilar[0];
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Kampüs')); // Akış'ın kampüs görünümü
    await tester.pumpAndSettle();
    // Resmî duyuru akışın en üstünde
    expect(
      tester.getTopLeft(find.text('Resmî duyuru')).dy,
      lessThan(tester.getTopLeft(find.text('Yaklaşan etkinlikler')).dy),
    );
    await tester.tap(find.text('Tümü').last); // Kulüp paylaşımları → Duyurular
    await tester.pumpAndSettle();
    expect(sayfaBasligi('Duyurular'), findsOneWidget);
  });

  testWidgets('Mesajlar: sohbet açılınca okundu sayılır, mesaj gönderilir', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0]; // Deniz: Mert'ten 1 okunmamış mesaj
    Sohbet sohbet = sohbetlerim().first;
    int mesajSayisi = sohbet.mesajlar.length;
    Map<String, int> okunan = Map.of(sohbet.okunan);
    addTearDown(() {
      sohbet.mesajlar.removeRange(mesajSayisi, sohbet.mesajlar.length);
      sohbet.okunan
        ..clear()
        ..addAll(okunan);
    });

    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    expect(find.bySemanticsLabel('Mesajlar, 1 okunmamış'), findsOneWidget);
    await tester.tap(find.text('Mesajlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mert Aydın'));
    await tester.pumpAndSettle();
    expect(find.byType(SohbetEkrani), findsOneWidget);
    expect(okunmamisMesajSayisi(sohbet), 0);

    await tester.enterText(find.byType(TextField), 'Tamam, getiririm. Teşekkürler!');
    await tester.tap(find.byTooltip('Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Tamam, getiririm. Teşekkürler!'), findsOneWidget);
    expect(sohbet.mesajlar.last.gonderenEposta, kullanicilar[0].eposta);

    await tester.tap(find.byType(GeriButonu));
    await tester.pumpAndSettle();
    expect(find.text('Sen: Tamam, getiririm. Teşekkürler!'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Mesajlar, .* okunmamış')), findsNothing);
  });

  testWidgets('Akış: resmî duyuru, yaklaşan etkinlikler ve kulüp paylaşımları', (tester) async {
    // Uzun ekran: akışın tamamı kaydırmadan çizilsin
    tester.view.physicalSize = const Size(412, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    aktifKullanici = kullanicilar[0];
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Kampüs')); // Akış'ın kampüs görünümü
    await tester.pumpAndSettle();

    expect(find.text('Resmî duyuru'), findsOneWidget);
    expect(find.text('Kulüp Tanıtım Günleri'), findsOneWidget);
    expect(find.text('Yaklaşan etkinlikler'), findsOneWidget);
    expect(find.text('Kulüp paylaşımları'), findsOneWidget);
    expect(find.text('Fotoğraf Sergisi Açılıyor'), findsOneWidget);
    expect(find.text('Kampüs360 Yeni Sürüm'), findsNothing); // uygulama duyurusu akışta yok

    // Fotoğraflı kartlar: üstte doluluğa göre karusel, altta küçük kartlar.
    // Deniz Fotoğrafçılık Kulübü üyesi: kulübün yaklaşan etkinliği ayrı bölümde.
    expect(find.text('En çok ilgi görenler'), findsOneWidget);
    expect(find.byType(OneCikanEtkinlikKarti), findsWidgets);
    expect(find.byType(KucukEtkinlikKarti), findsWidgets);
    expect(find.text('Kulüplerinden'), findsOneWidget);
    expect(find.text('Dolu'), findsWidgets); // dolu Kariyer Söyleşisi ilk sırada

    // Karta dokununca etkinlik detayı açılır, geri dönülür
    await tester.tap(find.byType(OneCikanEtkinlikKarti).first);
    await tester.pumpAndSettle();
    expect(find.byType(EtkinlikDetayEkrani), findsOneWidget);
    Navigator.of(tester.element(find.byType(EtkinlikDetayEkrani))).pop();
    await tester.pumpAndSettle();

    // Aramaya uyan bir şey yoksa boş durum görünür
    await tester.enterText(find.byType(TextField).first, 'zzzz');
    await tester.pump();
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);
  });

  testWidgets('Etkinlikler: Yaklaşan/Geçmiş sayıları ve geçmişte "Tamamlandı"', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0];
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(baslangicSekmesi: sekmeKesfet)));

    expect(find.text('Yaklaşan · 4'), findsOneWidget);
    expect(find.text('Geçmiş · 2'), findsOneWidget);
    expect(find.text('Tamamlandı'), findsNothing);

    await tester.tap(find.text('Geçmiş · 2'));
    await tester.pumpAndSettle();
    expect(find.text('Tamamlandı'), findsNWidgets(2));

    // Görünüm seçici: fotoğraflı kartlar ↔ kompakt liste (aynı etkinlikler)
    expect(find.byType(EtkinlikFotoKarti), findsNWidgets(2));
    await tester.tap(find.byTooltip('Liste görünümü'));
    await tester.pumpAndSettle();
    expect(find.byType(EtkinlikFotoKarti), findsNothing);
    expect(find.byType(EtkinlikKarti), findsNWidgets(2));
    expect(find.text('Tamamlandı'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Fotoğraflı görünüm'));
    await tester.pumpAndSettle();
    expect(find.byType(EtkinlikFotoKarti), findsNWidgets(2));

    // Karttan detaya geçiş: fotoğraf Hero ile büyür, hata çıkmaz
    await tester.tap(find.byType(EtkinlikFotoKarti).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(Hero), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.byType(EtkinlikDetayEkrani), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Duyurular ve Bildirimler: türe göre kartlar, katılımda kapak fotoğrafı',
      (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0];

    // Duyurular: resmî kartlar sade (fotoğrafsız), kulüp kartları fotoğraflı
    await tester.pumpWidget(uygulamaIcinde(
        const AnaEkran(baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetDuyurular)));
    expect(find.byType(DuyuruGorselKarti), findsNWidgets(2));
    expect(find.byType(FotoKart), findsNothing); // resmî kartta fotoğraf yok
    expect(find.text('Resmî'), findsNWidgets(3)); // filtre + 2 kart etiketi

    await tester.ensureVisible(filtre('Kulüp duyuruları'));
    await tester.tap(filtre('Kulüp duyuruları'));
    await tester.pumpAndSettle();
    expect(find.byType(FotoKart), findsNWidgets(3));
    expect(find.text('Fotoğrafçılık Kulübü'), findsOneWidget);

    // Kulüp duyurusundan detaya: fotoğraf Hero ile geçer, hata çıkmaz
    await tester.tap(find.byType(FotoKart).first);
    await tester.pumpAndSettle();
    expect(find.byType(DuyuruDetayEkrani), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Bildirimler: katılım kartlarında etkinlik kapağı var
    await tester.pumpWidget(uygulamaIcinde(const BildirimlerSayfasi(key: ValueKey('b'))));
    expect(find.byType(KapakGorseli), findsWidgets);
  });

  testWidgets('Filtreler: kompakt segment aynı kategorilere göre süzer', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0];

    // Kulüpler: "Sanat" seçilince teknoloji kulübü listeden çıkar
    await tester.pumpWidget(uygulamaIcinde(
        const AnaEkran(baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetKulupler)));
    expect(find.text('Yazılım ve Mobil Kulübü'), findsOneWidget);
    await tester.ensureVisible(filtre('Sanat'));
    await tester.tap(filtre('Sanat'));
    await tester.pumpAndSettle();
    expect(find.text('Yazılım ve Mobil Kulübü'), findsNothing);
    expect(find.text('Fotoğrafçılık Kulübü'), findsOneWidget);

    // Duyurular: "Uygulama" seçilince uygulama duyuruları bölümü açılır
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(
        key: ValueKey('d'), baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetDuyurular)));
    await tester.ensureVisible(filtre('Uygulama'));
    await tester.tap(filtre('Uygulama'));
    await tester.pumpAndSettle();
    expect(find.text('Uygulama duyuruları'), findsOneWidget);

    // Bildirimler: "Başvurular" seçilince başvurularım bölümü görünür
    await tester.pumpWidget(uygulamaIcinde(const BildirimlerSayfasi(key: ValueKey('b'))));
    await tester.ensureVisible(filtre('Başvurular'));
    await tester.tap(filtre('Başvurular'));
    await tester.pumpAndSettle();
    expect(bolumBasligi('Başvurularım'), findsOneWidget);
    expect(bolumBasligi('Katılımlarım'), findsNothing);
  });

  testWidgets('Alt menü: aktif sekme Fill, diğerleri Regular Phosphor ikonu', (tester) async {
    aktifKullanici = kullanicilar[0];
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));

    List<String?> aileler() => tester
        .widgetList<Icon>(find.byType(Icon))
        .map((ikon) => ikon.icon?.fontFamily)
        .where((aile) => aile?.startsWith('Phosphor') ?? false)
        .toList();

    // Akış seçili: 1 Fill + 4 Regular, hepsi 24 px
    expect(aileler().where((a) => a == 'PhosphorFill').length, 1);
    expect(aileler().where((a) => a == 'PhosphorRegular').length, 4);

    await tester.tap(find.text('Keşfet'));
    await tester.pumpAndSettle();
    expect(aileler().where((a) => a == 'PhosphorFill').length, 1);
    final Icon kesfetIkonu = tester.widget<Icon>(find.byIcon(
        const IconData(0xe1c8, fontFamily: 'PhosphorFill', fontPackage: 'phosphor_flutter')));
    expect(kesfetIkonu.size, 24);
  });

  testWidgets('Alt menü: bildirim rozeti 0 iken gizli, 99 üstü "99+"', (tester) async {
    aktifKullanici = kullanicilar[0];
    final List<Bildirim> yedek = List.of(bildirimler);
    final List<bool> okunduYedek = [for (final b in bildirimler) b.okundu];
    addTearDown(() {
      bildirimler
        ..clear()
        ..addAll(yedek);
      for (int i = 0; i < yedek.length; i++) {
        yedek[i].okundu = okunduYedek[i];
      }
    });

    // Hiç okunmamış yok → rozet yok
    for (final b in bildirimler) {
      b.okundu = true;
    }
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey(1))));
    expect(find.bySemanticsLabel(RegExp('Bildirimler, .* okunmamış')), findsNothing);

    // 3 okunmamış → "3"
    bildirimler.first.okundu = false;
    bildirimler[1].okundu = false;
    bildirimler[2].okundu = false;
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey(2))));
    expect(find.byTooltip('Bildirimler, 3 okunmamış'), findsOneWidget);

    // 120 okunmamış → "99+"
    for (int i = 0; i < 117; i++) {
      bildirimler.add(
          Bildirim(baslik: 'Test', aciklama: '', zaman: 'şimdi', ikon: Icons.info, tur: 'genel'));
    }
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey(3))));
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('Kulüpler: açıklama ve üye sayısı listede görünür', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0];
    await tester.pumpWidget(uygulamaIcinde(
        const AnaEkran(baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetKulupler)));
    Kulup kulup = kulupler[0];
    expect(find.text(kulup.aciklama), findsOneWidget);
    expect(find.text('${kulup.kategori} · ${kulup.uyeSayisi} üye'), findsOneWidget);
  });

  testWidgets('Etkinlik detayı: katılım ve paylaş düğmesi kaydırmadan görünür', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[3];
    await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: etkinlikler[3])));
    double ekran = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(tester.getBottomLeft(find.text('Katılacağım')).dy, lessThan(ekran));
    expect(tester.getTopLeft(find.byTooltip('Etkinliği paylaş')).dy, lessThan(80));
    expect(tester.getSize(find.byTooltip('Etkinliği paylaş')).height, greaterThanOrEqualTo(44));
    // Sayfa sonuna inince de yerinde kalır
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('Katılacağım').hitTestable(), findsOneWidget);
  });

  testWidgets('Geçiş: kulüp kartı → detay → başvuru formu → geri', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0]; // öğrenci
    await tester.pumpWidget(uygulamaIcinde(
        const AnaEkran(baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetKulupler)));
    await tester.tap(
        find.ancestor(of: find.text('Yazılım ve Mobil Kulübü'), matching: find.byType(KulupKarti)));
    await tester.pumpAndSettle();
    expect(find.text('Üyelik başvurusu yap'), findsOneWidget);

    await tester.ensureVisible(find.text('Üyelik başvurusu yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Üyelik başvurusu yap'));
    await tester.pumpAndSettle();
    expect(find.text('Üyelik başvurusu'), findsOneWidget);

    // Kısa öğrenci numarası doğrulama hatası verir
    await tester.enterText(find.byType(TextFormField).at(1), '3002');
    await tester.ensureVisible(find.text('Başvuruyu gönder'));
    await tester.tap(find.text('Başvuruyu gönder'));
    await tester.pump();
    expect(find.text('Öğrenci numarası 9 haneli olmalı.'), findsOneWidget);

    // Geri butonu (sayfanın üstüne kaydırıp dokun)
    await tester.ensureVisible(find.byIcon(Icons.undo));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.undo));
    await tester.pumpAndSettle();
    expect(find.text('Üyelik başvurusu yap'), findsOneWidget);
  });

  testWidgets('Geçiş: etkinlik detayı → katılım formu → katılım bildirilir', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[3]; // Elif (Fotoğraf Yürüyüşü'ne katılmamış)
    Etkinlik etkinlik = etkinlikler[3];
    int onceki = etkinlik.katilimciSayisi;
    await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: etkinlik)));
    await tester.tap(find.text('Katılacağım'));
    await tester.pumpAndSettle();
    expect(find.text('Katılım bildirimi'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Elif Kaya');
    await tester.enterText(find.byType(TextFormField).at(1), '100000004');
    await tester.enterText(find.byType(TextFormField).at(2), '05551112233');
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Katılımı bildir'));
    await tester.tap(find.text('Katılımı bildir'));
    await tester.pumpAndSettle();
    expect(etkinlik.katilimciSayisi, onceki + 1);
    expect(find.text('Katılım bildirdin'), findsOneWidget); // detay ekranına dönüldü
  });

  testWidgets('Katılım formu: onay kutusu hatası ve dolu etkinlikte yedek liste', (tester) async {
    telefonBoyutuAyarla(tester);
    aktifKullanici = kullanicilar[0];

    // Boş yer olan etkinlik: kalan yer bilgisi ve "Katılımı bildir"
    Etkinlik bos = etkinlikler.firstWhere((e) => !kontenjanDoluMu(e));
    await tester.pumpWidget(uygulamaIcinde(KatilimFormuEkrani(etkinlik: bos)));
    expect(find.byType(EtkinlikOzetKarti), findsOneWidget);
    expect(find.textContaining('kişilik yer kaldı'), findsOneWidget);

    // Onay kutusu işaretlenmeden gönderilirse hata görünür, işaretlenince kalkar
    await tester.ensureVisible(find.text('Katılımı bildir'));
    await tester.tap(find.text('Katılımı bildir'));
    await tester.pump();
    expect(find.text('Devam etmek için kutuyu işaretlemelisin'), findsOneWidget);
    await tester.ensureVisible(find.text('Katılamazsam yerimi bırakacağımı kabul ediyorum.'));
    await tester.tap(find.text('Katılamazsam yerimi bırakacağımı kabul ediyorum.'));
    await tester.pump();
    expect(find.text('Devam etmek için kutuyu işaretlemelisin'), findsNothing);

    // Dolu etkinlik: uyarı ve "Yedek listeye katıl" butonu
    Etkinlik dolu = etkinlikler.firstWhere((e) => kontenjanDoluMu(e));
    await tester.pumpWidget(
      uygulamaIcinde(KatilimFormuEkrani(key: const ValueKey('dolu'), etkinlik: dolu)),
    );
    expect(find.text('Kontenjan dolu'), findsOneWidget);
    expect(find.text('Yedek listeye katıl'), findsOneWidget);
  });

  // Her ekran 3 farklı telefon boyutunda taşma hatası vermeden açılmalı
  Map<String, Widget Function()> ekranlar = {
    'Giriş': () => const GirisEkrani(),
    'Kayıt': () => const KayitEkrani(),
    'Hesap açıldı': () =>
        const EpostaBekleniyorEkrani(eposta: 'uzun.bir.adres@kampus360.edu.tr', gonderildi: true),
    'Şu an grup sohbeti': () {
      Aktivite a = aktiviteAkisi().firstWhere((a) => a.katilanlar.contains(aktifKullanici?.eposta),
          orElse: () => aktiviteAkisi().first);
      return SuAnSohbetEkrani(aktiviteId: a.id);
    },
    'Ana ekran (Akış)': () => const AnaEkran(),
    'Kulüpler': () => const AnaEkran(baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetKulupler),
    'Etkinlikler': () => const AnaEkran(baslangicSekmesi: sekmeKesfet),
    'Bildirimler': () => const BildirimlerSayfasi(),
    'Mesajlar': () {
      aktifKullanici = kullanicilar[1];
      return const AnaEkran(baslangicSekmesi: sekmeMesajlar);
    },
    'Sohbet': () {
      aktifKullanici = kullanicilar[1];
      return SohbetEkrani(sohbet: sohbetlerim().first);
    },
    'Sohbet (fotoğraf, uzun mesaj, yazıyor, sayfalı geçmiş)': () {
      aktifKullanici = kullanicilar[1];
      DateTime an = DateTime(2030, 1, 1, 12);
      mesajSaati = () => an;
      Sohbet s = sohbetlerim().first;
      for (int i = 0; i < 34; i++) {
        an = an.add(const Duration(minutes: 2));
        mesajGonder(s, 'Mesaj ', yapan: kullanicilar[i.isEven ? 0 : 1]);
      }
      mesajGonder(s, '', yapan: kullanicilar[0], gorsel: 'Kamera');
      mesajGonder(s, 'Çok uzun bir mesaj ' * 20, yapan: kullanicilar[1]);
      mesajGonder(s, 'a' * 300, yapan: kullanicilar[0]);
      mesajGonder(s, 'Yazılı fotoğraf', yapan: kullanicilar[1], gorsel: 'Galeri');
      yaziyorBildir(s, yapan: kullanicilar[0]);
      return SohbetEkrani(sohbet: s);
    },
    'Sohbet (eşleşme)': () {
      aktifKullanici = kullanicilar[0];
      begen(kullanicilar[1].eposta, yapan: kullanicilar[0]);
      return SohbetEkrani(sohbet: sohbetler.first);
    },
    'Sohbet (yazamıyor)': () {
      aktifKullanici = kullanicilar[0];
      kullaniciyiEngelle(kullanicilar[0].eposta, yapan: kullanicilar[1]);
      return SohbetEkrani(sohbet: sohbetler.first);
    },
    'Mesajlar (eşleşme, fotoğraf)': () {
      aktifKullanici = kullanicilar[0];
      begen(kullanicilar[1].eposta, yapan: kullanicilar[0]);
      mesajGonder(sohbetler.first, '', yapan: kullanicilar[0], gorsel: 'Kamera');
      return const AnaEkran(baslangicSekmesi: sekmeMesajlar);
    },
    'Profil sekmesi': () {
      aktifKullanici = kullanicilar[1];
      return const AnaEkran(baslangicSekmesi: sekmeProfil);
    },
    'Duyurular': () => const AnaEkran(baslangicSekmesi: sekmeKesfet, kesfetBolumu: kesfetDuyurular),
    'Kulüp detayı': () => KulupDetayEkrani(kulup: kulupler[0]),
    'Üyelik başvurusu': () => UyelikBasvurusuEkrani(kulup: kulupler[0]),
    'Başvuru değerlendirme': () {
      aktifKullanici = kullanicilar[1]; // Yazılım kulübü başkanı
      return BasvuruDegerlendirmeEkrani(kulup: kulupler[0]);
    },
    'Kulübü yönet': () {
      aktifKullanici = kullanicilar[1];
      return KulupYonetimEkrani(kulup: kulupler[0]);
    },
    'Üyeler': () {
      aktifKullanici = kullanicilar[1];
      return UyeYonetimiEkrani(kulup: kulupler[0]);
    },
    'Kulüp profili': () {
      aktifKullanici = kullanicilar[1];
      return KulupProfiliEkrani(kulup: kulupler[0]);
    },
    'Kulübü yönet (yardımcı)': () {
      aktifKullanici = kullanicilar[3]; // Elif: başkan yardımcısı
      return KulupYonetimEkrani(kulup: kulupler[0]);
    },
    'Etkinlik detayı': () => EtkinlikDetayEkrani(etkinlik: etkinlikler[1]),
    'Etkinlik oluştur': () {
      aktifKullanici = kullanicilar[1];
      return const EtkinlikOlusturEkrani();
    },
    'Katılım formu': () => KatilimFormuEkrani(etkinlik: etkinlikler[2]),
    'Katılımcı listesi': () {
      aktifKullanici = kullanicilar[1];
      return KatilimciListesiEkrani(etkinlik: etkinlikler[0]);
    },
    'Duyuru detayı': () => DuyuruDetayEkrani(duyuru: duyurular[0]),
    'Duyuru yayımla': () => const DuyuruOlusturEkrani(),
    'Kulüp istatistikleri': () {
      aktifKullanici = kullanicilar[1];
      return KulupIstatistikEkrani(kulup: kulupler[0]);
    },
    'Kulüp duyurusu yayımla': () {
      aktifKullanici = kullanicilar[1];
      return DuyuruOlusturEkrani(kulup: kulupler[0]);
    },
    'Kulüp duyurusu (yönetici)': () {
      aktifKullanici = kullanicilar[1];
      return DuyuruDetayEkrani(
        duyuru: duyurular.firstWhere((d) => d.anket != null),
      );
    },
    'Kulüp doğrulama': () => const KulupDogrulamaEkrani(),
    'Rol yönetimi': () => const RolYonetimiEkrani(),
    'Etkinlik onayları': () {
      aktifKullanici = kullanicilar[2];
      return const EtkinlikOnayEkrani();
    },
    'Etkinliği düzenle': () {
      aktifKullanici = kullanicilar[1];
      return EtkinlikOlusturEkrani(duzenlenecek: etkinlikler[0]);
    },
    'Etkinlik detayı (yönetici)': () {
      aktifKullanici = kullanicilar[1];
      return EtkinlikDetayEkrani(etkinlik: etkinlikler[0]);
    },
    'Etkinlik detayı (kategori, katılımcılar, vazgeç)': () {
      aktifKullanici = kullanicilar[0]; // Deniz: Flutter Atölyesi'ne katılıyor
      return EtkinlikDetayEkrani(etkinlik: etkinlikler[0]);
    },
    'Etkinlik detayı (öğrenci etkinliği, uzun metin)': () {
      aktifKullanici = kullanicilar[0];
      return EtkinlikDetayEkrani(etkinlik: _uzunOgrenciEtkinligi());
    },
    'Katılımcı listesi (öğrenci etkinliği)': () {
      aktifKullanici = kullanicilar[0];
      return KatilimciListesiEkrani(etkinlik: _uzunOgrenciEtkinligi());
    },
    'Etkinlik oluştur (öğrenci)': () {
      aktifKullanici = kullanicilar[0];
      return const EtkinlikOlusturEkrani();
    },
    'Etkinliği düzenle (öğrenci etkinliği)': () {
      aktifKullanici = kullanicilar[0];
      return EtkinlikOlusturEkrani(duzenlenecek: _uzunOgrenciEtkinligi());
    },
    'Kulüp başkanlığı': () {
      aktifKullanici = kullanicilar[2];
      return const BaskanlikOnayEkrani();
    },
    'Profilim': () => const ProfilEkrani(),
    'Profili düzenle': () => const ProfilDuzenleEkrani(),
    'Şifre değiştir': () => const SifreDegistirEkrani(),
    'Bildirim tercihleri': () => const BildirimTercihleriEkrani(),
    'Kayıp eşya': () => const KayipEsyaEkrani(),
    'Kayıp eşya detayı': () => KayipEsyaDetayEkrani(esya: kayipEsyalar[1]),
    'Kayıp eşya duyurusu': () => const KayipEsyaFormuEkrani(),
    'İndirimler': () => const IndirimlerEkrani(),
    'Kampanya detayı (kod)': () => IndirimDetayEkrani(kampanya: kampanyalar[1]),
    'Kampanya detayı (kart)': () => IndirimDetayEkrani(kampanya: kampanyalar[0]),
    'Üniversite doğrulaması': () {
      aktifKullanici = kullanicilar[3]; // Elif: doğrulanmamış
      return const UniversiteDogrulamaEkrani();
    },
    'Üniversite doğrulaması (kod)': () {
      Kullanici can = kullanicilar[4];
      dogrulamaKayitlariniSifirla();
      dogrulamaKoduGonder('can.demir@ogr.kampus360.edu.tr', yapan: can);
      addTearDown(() {
        dogrulamaKayitlariniSifirla();
        can.universiteDogrulama = dogrulamaYok;
      });
      aktifKullanici = can;
      return const UniversiteDogrulamaEkrani();
    },
    'Üniversite doğrulaması (onaylı)': () {
      aktifKullanici = kullanicilar[0]; // Deniz: doğrulanmış
      return const UniversiteDogrulamaEkrani();
    },
    'Üniversiteler': () => const UniversiteYonetimiEkrani(),
    'Üniversite düzenle': () => UniversiteFormuEkrani(universite: universiteler.first),
    'Gönderi paylaş': () {
      aktifKullanici = kullanicilar[0];
      return const GonderiOlusturEkrani();
    },
    'Gönderi paylaş (doğrulanmamış)': () {
      aktifKullanici = kullanicilar[4]; // Can: doğrulanmamış
      return const GonderiOlusturEkrani();
    },
    'Gönderi düzenle': () {
      aktifKullanici = kullanicilar[0];
      return GonderiOlusturEkrani(
          gonderi: gonderiler.firstWhere((g) => g.yazarEposta == kullanicilar[0].eposta));
    },
    'Gönderi detayı': () {
      aktifKullanici = kullanicilar[0];
      return GonderiDetayEkrani(gonderi: gonderiler.firstWhere((g) => g.yorumSayisi > 0));
    },
    'Gönderi detayı (yorum yok, doğrulanmamış)': () {
      aktifKullanici = kullanicilar[4];
      return GonderiDetayEkrani(
          gonderi:
              gonderiler.firstWhere((g) => g.yorumSayisi == 0 && g.gorunurluk == gorunurlukHerkes));
    },
    'Gönderi paylaş (anonim)': () {
      aktifKullanici = kullanicilar[0];
      return const GonderiOlusturEkrani(anonimBaslat: true);
    },
    'Gönderi düzenle (anonim)': () {
      aktifKullanici = kullanicilar[0];
      return GonderiOlusturEkrani(gonderi: gonderiler.firstWhere((g) => g.anonim));
    },
    'Gönderi detayı (anonim)': () {
      aktifKullanici = kullanicilar[1]; // Mert: gönderinin sahibi değil
      return GonderiDetayEkrani(gonderi: gonderiler.firstWhere((g) => g.anonim));
    },
    'Gönderi detayı (anonim, sahibi)': () {
      aktifKullanici = kullanicilar[0];
      return GonderiDetayEkrani(gonderi: gonderiler.firstWhere((g) => g.anonim));
    },
    'Kişi profili': () {
      aktifKullanici = kullanicilar[1]; // Mert, Deniz'in profiline bakar
      return KisiProfiliEkrani(eposta: kullanicilar[0].eposta);
    },
    'Kişi profili (kendi)': () {
      aktifKullanici = kullanicilar[0];
      return KisiProfiliEkrani(eposta: kullanicilar[0].eposta);
    },
    'Kişi profili (görüntülenemiyor)': () {
      aktifKullanici = kullanicilar[5]; // Ayşe (başka üniversite)
      kullanicilar[0].profilGorunurlugu = profilUniversiteyeAcik;
      return KisiProfiliEkrani(eposta: kullanicilar[0].eposta);
    },
    'Takipçiler': () {
      aktifKullanici = kullanicilar[1];
      return TakipListesiEkrani(eposta: kullanicilar[0].eposta);
    },
    'Takipçilerim (çıkar düğmeli)': () {
      aktifKullanici = kullanicilar[0];
      return TakipListesiEkrani(eposta: kullanicilar[0].eposta);
    },
    'Takip edilenler': () {
      aktifKullanici = kullanicilar[0];
      return TakipListesiEkrani(eposta: kullanicilar[0].eposta, takipciler: false);
    },
    'Takip listesi (gizli)': () {
      aktifKullanici = kullanicilar[1];
      kullanicilar[0].takipListesiniGoster = false;
      return TakipListesiEkrani(eposta: kullanicilar[0].eposta);
    },
    'Gizlilik': () {
      aktifKullanici = kullanicilar[0];
      return const GizlilikEkrani();
    },
    'Anonim gönderilerim': () {
      aktifKullanici = kullanicilar[0];
      return const AnonimGonderilerimEkrani();
    },
    'Engellediğim kişiler (anonim)': () {
      aktifKullanici = kullanicilar[1];
      anonimYazariEngelle(gonderiler.firstWhere((g) => g.anonim).id, yapan: kullanicilar[1]);
      return const EngellenenlerEkrani();
    },
    'Kaydettiklerim': () {
      aktifKullanici = kullanicilar[0];
      return const KaydedilenlerEkrani();
    },
    'Engellediğim kişiler': () {
      aktifKullanici = kullanicilar[0];
      kullaniciyiEngelle(kullanicilar[1].eposta, yapan: kullanicilar[0]);
      return const EngellenenlerEkrani();
    },
    'Keşfet · Kişiler': () {
      aktifKullanici = kullanicilar[0];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetKisiler)));
    },
    'Keşfet · Kişiler (uzun metinli aday)': () {
      aktifKullanici = kullanicilar[0];
      kullanicilar[1]
        ..adSoyad = 'Çok Uzun Adlı Bir Öğrenci Kullanıcı Soyadı Çok Uzun'
        ..fakulte = 'Uluslararası İlişkiler ve Çok Uzun Bir Fakülte Adı'
        ..bolum = 'Çok Uzun Bir Bölüm Adı Gösterimi İçin Deneme'
        ..sinif = '3. sınıf'
        ..biyografi = 'Uzun bir biyografi ' * 20
        ..ilgiAlanlari = List.of(ilgiAlaniSecenekleri);
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetKisiler)));
    },
    'Keşfet · Kişiler (öneri yok)': () {
      aktifKullanici = kullanicilar[0];
      kullanicilar[1].kesfedilebilir = false;
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetKisiler)));
    },
    'Keşfet · Kişiler (doğrulanmamış)': () {
      aktifKullanici = kullanicilar[3];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetKisiler)));
    },
    'Keşfet · Kişiler (yönetim)': () {
      aktifKullanici = kullanicilar[2];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetKisiler)));
    },
    'Eşleşmelerim': () {
      aktifKullanici = kullanicilar[0];
      begen(kullanicilar[1].eposta, yapan: kullanicilar[0]);
      return const EslesmelerimEkrani();
    },
    'Eşleşmelerim (boş)': () {
      aktifKullanici = kullanicilar[0];
      return const EslesmelerimEkrani();
    },
    'Keşfet · Gruplar': () {
      aktifKullanici = kullanicilar[0];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetGruplar)));
    },
    'Keşfet · Gruplar (doğrulanmamış)': () {
      aktifKullanici = kullanicilar[3];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetGruplar)));
    },
    'Keşfet · Gruplar (yönetim)': () {
      aktifKullanici = kullanicilar[2];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetGruplar)));
    },
    'Keşfet · Pazar': () {
      aktifKullanici = kullanicilar[0];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetPazar)));
    },
    'Keşfet · Pazar (doğrulanmamış)': () {
      aktifKullanici = kullanicilar[3];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetPazar)));
    },
    'Pazar ilanı (alıcı, uzun başlık)': () {
      aktifKullanici = kullanicilar[0];
      PazarIlani ilan = ilanBul('ilan-1')!
        ..baslik = 'Çok uzun başlıklı bir ikinci el kitap ilanı ' * 2
        ..aciklama = 'Uzun açıklama ' * 40;
      return PazarIlanDetayEkrani(ilan: ilan);
    },
    'Pazar ilanı (sahip)': () {
      aktifKullanici = kullanicilar[0];
      return PazarIlanDetayEkrani(ilan: ilanBul('ilan-2')!);
    },
    'Pazar ilanı (yönetim, incelemede)': () {
      aktifKullanici = kullanicilar[2];
      PazarIlani ilan = ilanBul('ilan-1')!;
      ilaniIncelemeyeAl(ilan);
      return PazarIlanDetayEkrani(ilan: ilan);
    },
    'Pazar ilan formu': () {
      aktifKullanici = kullanicilar[0];
      return const PazarIlanFormuEkrani();
    },
    'Keşfet · Ders arkadaşı': () {
      aktifKullanici = kullanicilar[0];
      return const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetDersArkadasi)));
    },
    'Ders ilanı (ziyaretçi)': () {
      aktifKullanici = kullanicilar[0];
      return DersIlaniDetayEkrani(ilan: dersIlaniBul('ders-1')!);
    },
    'Ders ilanı (sahip, istekler)': () {
      aktifKullanici = kullanicilar[1];
      DersIlani ilan = dersIlaniBul('ders-1')!;
      katilmaIstegiGonder(ilan, mesaj: 'Uzun bir not ' * 10, yapan: kullanicilar[0]);
      return DersIlaniDetayEkrani(ilan: ilan);
    },
    'Ders ilanı formu': () {
      aktifKullanici = kullanicilar[0];
      return const DersIlaniFormuEkrani();
    },
    'Moderasyon · Şikâyetler (sohbet, uzun metin)': () {
      aktifKullanici = kullanicilar[2];
      Sohbet s = sohbetBaslat(kullanicilar[0], yapan: kullanicilar[1]);
      mesajGonder(s, 'Uzun rahatsız edici mesaj ' * 10, yapan: kullanicilar[1]);
      sikayetEt(hedefSohbet, '${s.no}', 'Diğer',
          aciklama: 'Açıklama ' * 20, yapan: kullanicilar[0]);
      sikayetEt(hedefIlan, 'ilan-1', 'Yanlış bilgi', yapan: kullanicilar[0]);
      return const ModerasyonEkrani();
    },
    'Moderasyon · İncelemede': () {
      aktifKullanici = kullanicilar[2];
      ilaniIncelemeyeAl(ilanBul('ilan-1')!);
      return const ModerasyonEkrani(baslangic: bolumInceleme);
    },
    'Moderasyon · Anonim': () {
      aktifKullanici = kullanicilar[2];
      return const ModerasyonEkrani(baslangic: bolumAnonim);
    },
    'Moderasyon · Kullanıcılar (askıda)': () {
      aktifKullanici = kullanicilar[2];
      hesabiAskiyaAl(kullanicilar[4].eposta, 'Uzun gerekçe ' * 10, yapan: kullanicilar[2]);
      return const ModerasyonEkrani(baslangic: bolumKullanicilar);
    },
    'Moderasyon · Gruplar': () {
      aktifKullanici = kullanicilar[2];
      return const ModerasyonEkrani(baslangic: bolumGruplar);
    },
    'Moderasyon · Kayıtlar': () {
      aktifKullanici = kullanicilar[2];
      hesabiAskiyaAl(kullanicilar[4].eposta, 'Deneme', yapan: kullanicilar[2]);
      return const ModerasyonEkrani(baslangic: bolumKayitlar);
    },
    'Moderasyon · İstatistik': () {
      aktifKullanici = kullanicilar[2];
      return const ModerasyonEkrani(baslangic: bolumIstatistik);
    },
    'Grup sayfası (üye)': () {
      aktifKullanici = kullanicilar[0];
      return GrupDetayEkrani(grup: grupBul(1)!);
    },
    'Grup sayfası (sahip, uzun ad ve açıklama)': () {
      aktifKullanici = kullanicilar[1];
      grupBul(1)!
        ..ad = 'Çok Uzun Adlı Bir Topluluk Grubu Adı Gösterimi İçin Deneme'
        ..aciklama = 'Uzun bir açıklama ' * 15;
      return GrupDetayEkrani(grup: grupBul(1)!);
    },
    'Grup sayfası (üye olmayan, açık)': () {
      kullanicilar[3]
        ..universiteDogrulama = dogrulamaOnayli
        ..universiteId = 'kampus360-universitesi';
      aktifKullanici = kullanicilar[3];
      return GrupDetayEkrani(grup: grupBul(1)!);
    },
    'Grup sayfası (onaylı, başvurulmuş)': () {
      kullanicilar[3]
        ..universiteDogrulama = dogrulamaOnayli
        ..universiteId = 'kampus360-universitesi';
      aktifKullanici = kullanicilar[3];
      grubaKatil(grupBul(2)!);
      return GrupDetayEkrani(grup: grupBul(2)!);
    },
    'Grup sayfası (özel, davetli)': () {
      aktifKullanici = kullanicilar[0];
      return GrupDetayEkrani(grup: grupBul(3)!);
    },
    'Grup sayfası (özel, erişimsiz)': () {
      aktifKullanici = kullanicilar[1];
      return GrupDetayEkrani(grup: grupBul(2)!);
    },
    'Grup oluştur': () {
      aktifKullanici = kullanicilar[0];
      return const GrupFormEkrani();
    },
    'Grup düzenle (uzun metin)': () {
      aktifKullanici = kullanicilar[0];
      grupBul(2)!.aciklama = 'Uzun bir açıklama ' * 15;
      return GrupFormEkrani(grup: grupBul(2)!);
    },
    'Grup yönetimi': () {
      aktifKullanici = kullanicilar[1];
      kullanicilar[3]
        ..universiteDogrulama = dogrulamaOnayli
        ..universiteId = 'kampus360-universitesi';
      grubaKatil(grupBul(1)!, yapan: kullanicilar[3]);
      kullanicilar[4]
        ..universiteDogrulama = dogrulamaOnayli
        ..universiteId = 'kampus360-universitesi';
      grupKisiyiDavetEt(grupBul(1)!, kullanicilar[4].eposta, yapan: kullanicilar[1]);
      return GrupYonetimEkrani(grup: grupBul(1)!);
    },
    'Grup yönetimi (başvurular)': () {
      aktifKullanici = kullanicilar[0];
      kullanicilar[3]
        ..adSoyad = 'Çok Uzun Adlı Başvuran Kullanıcı Soyadı Çok Uzun'
        ..universiteDogrulama = dogrulamaOnayli
        ..universiteId = 'kampus360-universitesi';
      grubaKatil(grupBul(2)!, yapan: kullanicilar[3]);
      return GrupYonetimEkrani(grup: grupBul(2)!);
    },
    'Grup yönetimi (yetkisiz)': () {
      aktifKullanici = kullanicilar[0];
      return GrupYonetimEkrani(grup: grupBul(1)!);
    },
  };

  for (Size boyut in telefonBoyutlari) {
    ekranlar.forEach((ad, ekranOlustur) {
      testWidgets('$ad ekranı ${boyut.width.toInt()}x${boyut.height.toInt()} boyutunda taşmıyor',
          (tester) async {
        tester.view.physicalSize = boyut;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        aktifKullanici = kullanicilar[2]; // admin: en kalabalık görünüm
        await tester.pumpWidget(uygulamaIcinde(ekranOlustur()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        // Başlık parçası geri düğmesini kendi çizer; ekran ikincisini eklememeli
        expect(find.byType(GeriButonu).evaluate().length, lessThanOrEqualTo(1));
      });
    });
  }

  // Karanlık modda her ekran taşmadan açılmalı ve bütün yazılar zemininde okunmalı
  ekranlar.forEach((ad, ekranOlustur) {
    testWidgets('$ad ekranı karanlık modda okunur', (tester) async {
      tester.view.physicalSize = const Size(412, 3000); // alttaki parçalar da çizilsin
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      aktifKullanici = kullanicilar[2];
      // Veriden gelen süs ve marka renkleri iki modda da aynıdır; yalnızca karanlıkta
      // ortaya çıkanlar hatadır
      Widget ekran = ekranOlustur(); // bir kez: bazı ekranlar örnek kayıt da ekler
      await tester.pumpWidget(uygulamaIcinde(ekran));
      await tester.pumpAndSettle();
      List<String> acikta = okunmayanlar(tester);
      Renkler.karanlik = true;
      addTearDown(() => Renkler.karanlik = false);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(uygulamaIcinde(ekran));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(okunmayanlar(tester).where((yazi) => !acikta.contains(yazi)), isEmpty);
    });
  });

  // Her ekranda metinler Inter, başlıklar Bricolage Grotesque olmalı ve yalnızca standart
  // kalınlıkları (400/500/600/700) kullanmalı. Başlık yazı tipinin yalnızca 600 ve 700
  // dosyası var. İkonlar (MaterialIcons) hariç.
  const izinliKalinliklar = [
    FontWeight.w400,
    FontWeight.w500,
    FontWeight.w600,
    FontWeight.w700,
  ];

  ekranlar.forEach((ad, ekranOlustur) {
    testWidgets('$ad ekranındaki yazı tipleri ve kalınlıklar standart', (tester) async {
      telefonBoyutuAyarla(tester);
      aktifKullanici = kullanicilar[2];
      await tester.pumpWidget(uygulamaIcinde(ekranOlustur()));
      await tester.pumpAndSettle();

      int yaziSayisi = 0;
      void kontrolEt(InlineSpan span, TextStyle? ust) {
        TextStyle? stil = ust?.merge(span.style) ?? span.style;
        if (span is TextSpan && (span.text ?? '').trim().isNotEmpty) {
          if (stil?.fontFamily == 'MaterialIcons') return; // ikon
          if (stil?.fontFamily?.startsWith('packages/phosphor_flutter/') ?? false) return;
          yaziSayisi++;
          bool baslik = stil?.fontFamily == 'BricolageGrotesque';
          if (!baslik) {
            expect(stil?.fontFamily, 'Inter', reason: '"${span.text}" Inter değil');
          }
          expect(baslik ? izinliKalinliklar.skip(2) : izinliKalinliklar,
              contains(stil?.fontWeight ?? FontWeight.w400),
              reason: '"${span.text}" kalınlığı ${stil?.fontWeight}');
        }
        if (span is TextSpan) {
          for (InlineSpan alt in span.children ?? const []) {
            kontrolEt(alt, stil);
          }
        }
      }

      for (RenderObject nesne in tester.allRenderObjects) {
        if (nesne is RenderParagraph) kontrolEt(nesne.text, null);
        if (nesne is RenderEditable && nesne.text != null) kontrolEt(nesne.text!, null);
      }
      expect(yaziSayisi, greaterThan(0));
    });
  });
}
