// ANONİM PAYLAŞIM EKRAN TESTLERİ (Modül J, Faz 5)
// Kart ve yorumlarda takma kimlik, menüler, paylaşma formu, anonim engel, yönetim araçları,
// Anonim gönderilerim ve Engellediğim kişiler ekranları.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_e_profil/profil_bilesenleri.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_gonderilerim_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_islemleri.dart';
import 'package:kampus360/modul_j_gonderiler/engellenenler_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_detay_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_karti.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_olustur_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

void uzunEkran(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 7000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void telefon(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

Future<void> sekmeSec(WidgetTester tester, String ad) async {
  if (akisSekmeleri.contains(ad)) {
    // Akış süzgeci başlığın altındaki açılır menüde
    await tester.ensureVisible(find.byKey(const ValueKey('akis-menusu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('akis-menusu')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, ad));
    await tester.pumpAndSettle();
    return;
  }
  await tester.ensureVisible(find.text(ad));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ad));
  await tester.pumpAndSettle();
}

// Deniz'in örnek anonim gönderisi ("Sakin Baykuş")
Gonderi baykus() =>
    gonderiler.firstWhere((g) => g.anonim && g.anonimKimlik!.takmaAd == 'Sakin Baykuş');

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  group('Kart ve yorumlarda anonim kimlik', () {
    testWidgets('takma ad, avatar ve Anonim etiketi görünür; gerçek isim, fotoğraf ve rozet yoktur',
        (tester) async {
      telefon(tester);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: baykus())));
      Finder kart = find.byType(GonderiKarti);
      expect(find.descendant(of: kart, matching: find.text('Sakin Baykuş')), findsOneWidget);
      expect(find.descendant(of: kart, matching: find.text('Anonim')), findsOneWidget);
      expect(find.descendant(of: kart, matching: find.text('🦉')), findsOneWidget);
      expect(find.descendant(of: kart, matching: find.text('Deniz Yaman')), findsNothing);
      expect(find.descendant(of: kart, matching: find.byType(ProfilFotografi)), findsNothing);
      expect(find.descendant(of: kart, matching: find.byIcon(Icons.verified)), findsNothing);
      expect(find.text('Deniz Yaman'), findsNothing); // ekranın hiçbir yerinde
    });

    testWidgets('yorumlar: başkası gerçek adıyla, gönderi sahibi takma adla ve "Yazar" etiketiyle',
        (tester) async {
      telefon(tester);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: baykus())));
      await tester.scrollUntilVisible(
        find.text('Deneyeceğim, teşekkürler!'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
          find.text('Pomodoro tekniği bana çok yardımcı oldu, denemeni öneririm.'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.text('Sakin Baykuş'), findsNWidgets(2)); // kart başlığı + sahibin yorumu
      expect(find.text('Yazar'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsNothing);
    });

    testWidgets('sahibi yorum yazınca takma adla görünür', (tester) async {
      telefon(tester);
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: baykus())));
      await tester.enterText(find.byType(TextField), 'Güncelleme: pomodoro işe yaradı');
      await tester.tap(find.byTooltip('Yorumu gönder'));
      await tester.pumpAndSettle();
      GonderiYorumu yeni = gonderiYorumlari.last;
      expect(yeni.anonim, isTrue);
      expect(yeni.yazarEposta, isEmpty);
      await tester.scrollUntilVisible(
        find.text('Güncelleme: pomodoro işe yaradı'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Deniz Yaman'), findsNothing);
    });

    testWidgets(
        'yorum menüsü: sahibi kendi anonim yorumunu siler; başkası anonim kişiyi engelleyebilir',
        (tester) async {
      telefon(tester);
      aktifKullanici = mert;
      Gonderi g = baykus();
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: g));
      await tester.scrollUntilVisible(
        find.text('Deneyeceğim, teşekkürler!'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // İkinci yorum satırının (sahibin anonim yorumu) menüsü
      await tester.tap(find.byTooltip('Yorum seçenekleri').last);
      await tester.pumpAndSettle();
      expect(find.text('Bu anonim kişiyi engelle'), findsOneWidget);
      expect(find.text('Şikâyet et'), findsOneWidget);
      expect(find.text('Yorumu sil'), findsNothing);
      await tester.tap(find.text('Bu anonim kişiyi engelle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Engelle'));
      await tester.pumpAndSettle();
      expect(benimAnonimEngellerim(mert), hasLength(1));
      expect(find.byType(GonderiDetayEkrani), findsNothing); // gönderi artık görünmez
    });
  });

  group('Gönderi menüsü', () {
    testWidgets(
        'başkasının anonim gönderisi: takip yok; şikâyet ve anonim engel var; engelleyince ekran kapanır',
        (tester) async {
      telefon(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: baykus()));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      expect(find.text('Takip et'), findsNothing);
      expect(find.text('Şikâyet et'), findsOneWidget);
      expect(find.text('Düzenle'), findsNothing);
      await tester.tap(find.text('Bu anonim kişiyi engelle'));
      await tester.pumpAndSettle();
      expect(find.text('Sakin Baykuş engellensin mi?'), findsOneWidget);
      await tester.tap(find.text('Engelle'));
      await tester.pumpAndSettle();
      expect(benimAnonimEngellerim(mert).single.kimlik.takmaAd, 'Sakin Baykuş');
      expect(find.byType(GonderiDetayEkrani), findsNothing);
    });

    testWidgets('sahibi: Düzenle ve Sil var; Şikâyet ve engel yok', (tester) async {
      telefon(tester);
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: baykus())));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      expect(find.text('Düzenle'), findsOneWidget);
      expect(find.text('Sil'), findsOneWidget);
      expect(find.text('Şikâyet et'), findsNothing);
      expect(find.text('Bu anonim kişiyi engelle'), findsNothing);
    });

    testWidgets('yönetim: sahibini göster yalnızca şikâyetli gönderide; kayda geçer',
        (tester) async {
      telefon(tester);
      aktifKullanici = admin;
      Gonderi g = baykus();
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: g));

      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sahibini göster'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Göster'));
      await tester.pumpAndSettle();
      expect(find.textContaining('yalnızca şikâyet edilmiş'), findsOneWidget);
      expect(find.text('Gönderi sahibi'), findsNothing);

      sikayetEt(hedefGonderi, g.id, 'Taciz veya hakaret', yapan: mert);
      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sahibini göster'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Göster'));
      await tester.pumpAndSettle();
      expect(find.text('Gönderi sahibi'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsOneWidget);
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.islem, islemAnonimSahipGoruldu);
    });

    testWidgets('yönetim: anonim paylaşım yasağı kimlik görülmeden verilir', (tester) async {
      telefon(tester);
      aktifKullanici = admin;
      Gonderi g = baykus();
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: mert);
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: g));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Anonim paylaşımı yasakla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yasakla'));
      await tester.pumpAndSettle();
      expect(find.text('Anonim paylaşım yasağı verildi'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsNothing);
      expect(() => gonderiPaylas(const GonderiBilgisi(metin: 'Yeni', anonim: true), yapan: deniz),
          hataIcerir('kapatıldı'));
    });
  });

  group('Paylaşma formu', () {
    testWidgets(
        'Anonim paylaş: fotoğraf bölümü kapanır, görünürlük sabitlenir, önizleme anonim olur',
        (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const GonderiOlusturEkrani());
      expect(find.text('Fotoğraflar'), findsOneWidget);
      expect(find.text('Kimler görsün'), findsOneWidget);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(find.text('Fotoğraflar'), findsNothing);
      expect(find.text('Kimler görsün'), findsNothing);
      expect(find.text('Anonim kullanıcı'), findsOneWidget);
      expect(find.text('Yalnızca üniversitenin doğrulanmış öğrencileri görür'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsNothing); // önizlemede gerçek isim yok
    });

    testWidgets('anonim gönderi paylaşılır: akışta takma adla görünür', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await tester.tap(find.text('Kampüsle bir şey paylaş'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();

      // Kimlik ifşası reddedilir, form açık kalır
      await tester.enterText(find.byType(TextField).first, 'Bana 0555 123 45 67 den ulaşın');
      await tester.pump();
      await tester.tap(find.text('Paylaş').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Anonim paylaşımda telefon, e-posta, bağlantı ya da kullanıcı adı yazılamaz.'),
        findsOneWidget,
      );
      expect(find.byType(GonderiOlusturEkrani), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.enterText(find.byType(TextField).first, 'Sınav haftasında uyuyamıyorum');
      await tester.tap(find.text('Paylaş').last);
      await tester.pumpAndSettle();

      Gonderi yeni = gonderiler.first;
      expect(yeni.anonim, isTrue);
      expect(yeni.yazarEposta, isEmpty);
      expect(yeni.gorunurluk, gorunurlukUniversite);
      await sekmeSec(tester, 'En Yeniler');
      expect(find.byKey(ValueKey(yeni.id)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ValueKey(yeni.id)),
          matching: find.text(yeni.anonimKimlik!.takmaAd),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byKey(ValueKey(yeni.id)), matching: find.text('Deniz Yaman')),
        findsNothing,
      );
    });

    testWidgets('anonim gönderiyi düzenlerken anonimlik değiştirilemez', (tester) async {
      uzunEkran(tester);
      Gonderi g = baykus();
      await ustundeAc(tester, GonderiOlusturEkrani(gonderi: g));
      expect(find.text('Gönderiyi düzenle'), findsOneWidget);
      expect(find.text('Bu gönderi anonim'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'Motivasyonum biraz düzeldi');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(g.metin, 'Motivasyonum biraz düzeldi');
      expect(g.anonim, isTrue);
      expect(g.yazarEposta, isEmpty);
    });
  });

  testWidgets(
      'Paylaş menüsündeki "Anonim gönderi" kısayolu formu anonim açık getirir; admin görmez',
      (tester) async {
    telefon(tester);
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anonim gönderi'));
    await tester.pumpAndSettle();
    expect(find.byType(GonderiOlusturEkrani), findsOneWidget);
    expect(find.text('Anonim kullanıcı'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);

    aktifKullanici = admin;
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey('a'))));
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Anonim gönderi'), findsNothing);
  });

  group('Akış', () {
    testWidgets('Üniversitem sekmesinde anonim gönderi görünür; başka üniversite görmez',
        (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'Üniversitem');
      expect(find.text('Sakin Baykuş'), findsOneWidget);
      expect(find.text('Meraklı Tilki'), findsNothing); // Yeşilvadi'nin anonim gönderisi

      aktifKullanici = ayse;
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey('ayse'))));
      await sekmeSec(tester, 'Üniversitem');
      expect(find.text('Meraklı Tilki'), findsOneWidget);
      expect(find.text('Sakin Baykuş'), findsNothing);
    });

    testWidgets('Yakın Kampüsler sekmesinde anonim gönderi çıkmaz', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'Yakın Kampüsler');
      expect(find.text('Anonim'), findsNothing);
    });
  });

  group('Profil ve listeler', () {
    testWidgets('Anonim gönderilerim yalnızca kendi anonim gönderilerini gösterir', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnonimGonderilerimEkrani()));
      expect(find.byType(GonderiKarti), findsNWidgets(benimAnonimGonderilerim().length));
      expect(find.text('Sakin Baykuş'), findsOneWidget);

      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(const AnonimGonderilerimEkrani(key: ValueKey('m'))));
      expect(find.text('Anonim gönderin yok'), findsOneWidget);
      expect(find.byType(GonderiKarti), findsNothing);
    });

    testWidgets('Engellediğim kişiler: anonim kişiler takma adla listelenir, engel kaldırılır',
        (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      anonimYazariEngelle(baykus().id);
      await tester.pumpWidget(uygulamaIcinde(const EngellenenlerEkrani()));
      expect(find.text('Anonim kişiler'), findsOneWidget);
      expect(find.text('Sakin Baykuş'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsNothing); // gerçek kimlik yok
      await tester.tap(find.text('Engeli kaldır'));
      await tester.pumpAndSettle();
      expect(benimAnonimEngellerim(mert), isEmpty);
      expect(find.text('Kimseyi engellemedin'), findsOneWidget);
      expect(gonderiGorunurMu(baykus(), mert), isTrue);
    });

    testWidgets('Profil: Anonim gönderilerim satırı sayıyı gösterir ve ekranı açar',
        (tester) async {
      tester.view.physicalSize = const Size(412, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(uygulamaIcinde(const ProfilEkrani()));
      expect(find.text('Anonim gönderilerim'), findsOneWidget);
      expect(find.text('1 anonim gönderi · yalnızca sen görürsün'), findsOneWidget);
      await tester.tap(find.text('Anonim gönderilerim'));
      await tester.pumpAndSettle();
      expect(find.byType(AnonimGonderilerimEkrani), findsOneWidget);
    });
  });
}
