// PROFİL MODÜLÜ TESTLERİ (Modül E): profil ekranı, düzenleme, kaydedilmemiş
// değişiklik uyarısı, şifre değiştirme ve bildirim tercihleri.
// Çalıştırmak için: flutter test test/profil_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_e_profil/bildirim_tercihleri_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_duzenle_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_e_profil/sifre_degistir_ekrani.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/giris_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/tema.dart';

Widget uygulamaIcinde(Widget ekran) => MaterialApp(theme: uygulamaTemasi(), home: ekran);

// Ekranı bir "önceki sayfa" üstüne açar; böylece geri butonu gerçekten geri döner
Widget ustundeAc(Widget ekran) {
  return MaterialApp(
    theme: uygulamaTemasi(),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ekran)),
            child: const Text('AÇ'),
          ),
        ),
      ),
    ),
  );
}

void buyukEkran(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

// Her test temiz bir öğrenci hesabıyla başlar (diğer testleri etkilemesin)
Kullanici yeniOgrenci() {
  Kullanici kullanici = Kullanici(
    adSoyad: 'Test Öğrenci',
    ogrenciNo: '100000099',
    eposta: 'test@kampus360.edu.tr',
    sifre: '123456',
    rol: rolOgrenci,
    bolum: 'Fizik',
    sinif: '2. sınıf',
  );
  kullanicilar.add(kullanici);
  addTearDown(() => kullanicilar.remove(kullanici));
  aktifKullanici = kullanici;
  return kullanici;
}

void main() {
  testWidgets('Profil sekmesi Profil ekranını açar, çıkış onayla yapılır', (tester) async {
    buyukEkran(tester);
    yeniOgrenci();
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    expect(find.byIcon(Icons.logout), findsNothing); // çıkış profilde

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('TÖ'), findsOneWidget); // baş harfler
    expect(find.byType(ProfilEkrani), findsOneWidget);
    expect(find.text('Fizik · 2. sınıf'), findsOneWidget);

    // Çıkış: önce onay penceresi, vazgeçince ekranda kalınır
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yapılsın mı?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilEkrani), findsOneWidget);

    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap').last); // penceredeki kırmızı buton
    await tester.pumpAndSettle();
    expect(find.byType(GirisEkrani), findsOneWidget);
    expect(aktifKullanici, isNull);
  });

  testWidgets('Profil: ayarlar üç grupta, hepsi yerinde; Düzenle sağ üstte', (tester) async {
    buyukEkran(tester);
    yeniOgrenci();
    await tester.pumpWidget(uygulamaIcinde(const ProfilEkrani()));
    for (String yazi in [
      'Hesap',
      'Profilim nasıl görünüyor?',
      'Üniversite doğrulaması',
      'Bildirim tercihleri',
      'Görünüm',
      'Gizlilik ve güvenlik',
      'Gizlilik',
      'Engellediğim kişiler',
      'Şifre değiştir',
      'İçeriklerim',
      'Kaydettiklerim',
      'Anonim gönderilerim',
      'Eşleşmelerim',
    ]) {
      expect(find.text(yazi), findsOneWidget, reason: yazi);
    }
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilDuzenleEkrani), findsOneWidget);
  });

  testWidgets('Profili düzenle: Kaydet değişiklik olunca etkinleşir, kayıt bağlantıları taşır',
      (tester) async {
    buyukEkran(tester);
    Kullanici kullanici = yeniOgrenci();
    kulupler[0].uyeler.add('Test Öğrenci');
    addTearDown(() => kulupler[0].uyeler.remove('Test Öğrenci Yeni'));

    await tester.pumpWidget(ustundeAc(const ProfilDuzenleEkrani()));
    await tester.tap(find.text('AÇ'));
    await tester.pumpAndSettle();
    ElevatedButton kaydet() => tester.widget<ElevatedButton>(
        find.ancestor(of: find.text('Kaydet'), matching: find.byType(ElevatedButton)));
    expect(kaydet().onPressed, isNull); // değişiklik yok → pasif

    // Öğrenci numarası salt okunur
    TextFormField ogrenciNo = tester.widget<TextFormField>(find.byType(TextFormField).at(1));
    expect(ogrenciNo.enabled, isFalse);

    // Ad değişince Kaydet etkinleşir ve uyarı kutusu çıkar
    await tester.enterText(find.byType(TextFormField).at(0), 'Test Öğrenci Yeni');
    await tester.pump();
    expect(kaydet().onPressed, isNotNull);
    expect(find.text('Kaydedilmemiş değişiklikler var'), findsOneWidget);

    // Geçersiz e-posta kaydedilmez
    await tester.enterText(find.byType(TextFormField).at(4), 'yanlis-eposta');
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(find.text('Geçerli bir e-posta yaz'), findsOneWidget);
    expect(kullanici.adSoyad, 'Test Öğrenci');

    // Başka hesabın e-postası da kabul edilmez
    await tester.enterText(find.byType(TextFormField).at(4), 'elif@kampus360.edu.tr');
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(find.text('Bu e-posta başka bir hesapta kayıtlı'), findsOneWidget);

    // Geçerli bilgilerle kaydedilir; kulüp üye listesi de yeni ada geçer
    await tester.enterText(find.byType(TextFormField).at(4), 'yeni@kampus360.edu.tr');
    await tester.tap(find.text('Teknoloji'));
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    expect(kullanici.adSoyad, 'Test Öğrenci Yeni');
    expect(kullanici.eposta, 'yeni@kampus360.edu.tr');
    expect(kullanici.ilgiAlanlari, ['Teknoloji']);
    expect(kulupler[0].uyeler.contains('Test Öğrenci Yeni'), isTrue);
    await tester.pumpAndSettle(); // ekran kapanır, mesaj çıkar
    expect(find.byType(ProfilDuzenleEkrani), findsNothing);
    expect(find.text('Profilin kaydedildi'), findsOneWidget);
  });

  testWidgets('Profili düzenle: kaydetmeden çıkarken onay sorulur', (tester) async {
    buyukEkran(tester);
    yeniOgrenci();
    await tester.pumpWidget(ustundeAc(const ProfilDuzenleEkrani()));
    await tester.tap(find.text('AÇ'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(3), 'Kimya');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.undo)); // geri butonu
    await tester.pumpAndSettle();
    expect(find.text('Değişiklikler kaydedilmedi'), findsOneWidget);

    // "Düzenlemeye devam et" → ekranda kalınır
    await tester.tap(find.text('Düzenlemeye devam et'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilDuzenleEkrani), findsOneWidget);

    // "Değişiklikleri sil" → ekran kapanır, bilgi değişmez
    await tester.tap(find.byIcon(Icons.undo));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Değişiklikleri sil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilDuzenleEkrani), findsNothing);
    expect(aktifKullanici!.bolum, 'Fizik');
  });

  testWidgets('Profili düzenle: en fazla 5 ilgi alanı seçilebilir', (tester) async {
    buyukEkran(tester);
    Kullanici kullanici = yeniOgrenci();
    await tester.pumpWidget(uygulamaIcinde(const ProfilDuzenleEkrani()));
    for (String alan in ilgiAlaniSecenekleri.take(6)) {
      await tester.tap(find.text(alan));
      await tester.pump();
    }
    expect(find.text('5/5 seçildi'), findsOneWidget);
    expect(find.text('En fazla 5 ilgi alanı seçebilirsin'), findsOneWidget);
    expect(kullanici.ilgiAlanlari, isEmpty); // kaydedilmeden değişmez
  });

  testWidgets('Şifre değiştir: yanlış mevcut şifre, eşleşmeyen tekrar ve başarılı değişiklik',
      (tester) async {
    buyukEkran(tester);
    Kullanici kullanici = yeniOgrenci();
    await tester.pumpWidget(ustundeAc(const SifreDegistirEkrani()));
    await tester.tap(find.text('AÇ'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'yanlis');
    await tester.enterText(find.byType(TextFormField).at(1), 'yenisifre1');
    await tester.enterText(find.byType(TextFormField).at(2), 'baskasifre');
    await tester.tap(find.text('Şifreyi değiştir'));
    await tester.pump();
    expect(find.text('Mevcut şifre yanlış'), findsOneWidget);
    expect(find.text('Şifreler aynı değil'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '123456');
    await tester.enterText(find.byType(TextFormField).at(2), 'yenisifre1');
    await tester.tap(find.text('Şifreyi değiştir'));
    await tester.pumpAndSettle();
    expect(kullanici.sifre, 'yenisifre1');
    expect(find.byType(SifreDegistirEkrani), findsNothing);
  });

  testWidgets('Bildirim tercihleri: anahtar tercihi hemen değiştirir', (tester) async {
    buyukEkran(tester);
    Kullanici kullanici = yeniOgrenci();
    await tester.pumpWidget(uygulamaIcinde(const BildirimTercihleriEkrani()));
    expect(find.byType(Switch), findsNWidgets(12)); // 6 sosyal + 4 kampüs + 2 servis
    expect(kullanici.bildirimTercihleri[bildirimKampanya], isTrue);

    await tester.ensureVisible(find.text('İndirim ve kampanyalar'));
    await tester.tap(find.text('İndirim ve kampanyalar')); // bütün satır dokunulabilir
    await tester.pump();
    expect(kullanici.bildirimTercihleri[bildirimKampanya], isFalse);
  });
}
