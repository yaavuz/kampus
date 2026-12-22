import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_e_profil/gorunum_penceresi.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/ortak/gorunum.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/ortak_widgetlar.dart';
import 'package:kampus360/ortak/tema.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kontrast_ortak.dart';

// Karanlık mod: renklerin karşılıkları, seçimin saklanması ve açık ekranda uygulanması
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() {
    gorunumSecimi.value = GorunumSecimi.acik;
    Renkler.karanlik = false;
  });

  test('karanlık modda yazılar zeminlerinde okunur', () {
    Renkler.karanlik = true;
    for (Color zemin in [Renkler.zemin, Renkler.kartZemini, Renkler.acikGri]) {
      for (Color yazi in [
        Renkler.siyah,
        Renkler.yaziGrisi,
        Renkler.petrolYazi,
        Renkler.kirmiziYazi,
        Renkler.yesilYazi,
      ]) {
        expect(kontrast(yazi, zemin), greaterThanOrEqualTo(4.5), reason: '$yazi / $zemin');
      }
    }
    expect(kontrast(Colors.white, Renkler.petrol), greaterThanOrEqualTo(4.5));
    expect(kontrast(Colors.white, DurumRenkleri.basiliButon), greaterThanOrEqualTo(4.5));
    expect(kontrast(Colors.white, Renkler.kirmizi), greaterThanOrEqualTo(4.5));
    expect(kontrast(Renkler.siyah, Renkler.petrolAcik), greaterThanOrEqualTo(4.5));
    expect(kontrast(Renkler.petrolYazi, Renkler.petrolAcik), greaterThanOrEqualTo(4.5));
    expect(kontrast(DurumRenkleri.hataYazisi, DurumRenkleri.hataZemini), greaterThanOrEqualTo(4.5));
    expect(kontrast(Renkler.yesilYazi, DurumRenkleri.basariZemini), greaterThanOrEqualTo(4.5));
    expect(
        kontrast(DurumRenkleri.uyariYazisi, DurumRenkleri.uyariZemini), greaterThanOrEqualTo(4.5));
    // Düğme, üstünde durduğu zeminden ayrılmalı
    expect(kontrast(Renkler.petrol, Renkler.zemin), greaterThanOrEqualTo(3));
    expect(kontrast(Renkler.petrol, Renkler.kartZemini), greaterThanOrEqualTo(3));
  });

  test('açık modun renkleri değişmedi', () {
    expect(Renkler.zemin, Colors.white);
    expect(Renkler.siyah, const Color(0xFF17212B));
    expect(Renkler.yaziGrisi, const Color(0xFF5B6672));
    expect(Renkler.kartZemini, const Color(0xFFF4F6F7));
    expect(Renkler.acikGri, const Color(0xFFEBEFF1));
    expect(Renkler.gri, const Color(0xFFD5DCE0));
    expect(Renkler.petrol, const Color(0xFF0F5E6E));
    expect(Renkler.petrolYazi, Renkler.petrol);
    expect(Renkler.petrolAcik, const Color(0xFFE1EEF0));
    expect(Renkler.kirmiziYazi, Renkler.kirmizi);
    expect(Renkler.yesilYazi, Renkler.yesil);
    expect(DurumRenkleri.basiliButon, DurumRenkleri.basiliButonAcik);
  });

  test('seçim yapılmadıysa açık mod; seçim telefonda saklanır', () async {
    await gorunumuYukle();
    expect(gorunumSecimi.value, GorunumSecimi.acik);

    await gorunumSec(GorunumSecimi.karanlik);
    gorunumSecimi.value = GorunumSecimi.acik; // uygulama yeniden açılmış gibi
    await gorunumuYukle();
    expect(gorunumSecimi.value, GorunumSecimi.karanlik);
  });

  test('saklanan değer tanınmazsa açık modla açılır', () async {
    SharedPreferences.setMockInitialValues({'gorunum': 'mor'});
    await gorunumuYukle();
    expect(gorunumSecimi.value, GorunumSecimi.acik);
  });

  test('"Telefona uy" telefonun ayarını izler, diğerleri izlemez', () {
    expect(karanlikMi(GorunumSecimi.telefon, Brightness.dark), isTrue);
    expect(karanlikMi(GorunumSecimi.telefon, Brightness.light), isFalse);
    expect(karanlikMi(GorunumSecimi.acik, Brightness.dark), isFalse);
    expect(karanlikMi(GorunumSecimi.karanlik, Brightness.light), isTrue);
  });

  Widget uygulama() => GorunumKapsami(
        builder: (context) => MaterialApp(
          theme: uygulamaTemasi(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute<void>(builder: (_) => const _Sayfa())),
                child: const Text('İleri'),
              ),
            ),
          ),
        ),
      );

  Color kartRengi(WidgetTester tester) => tester
      .widget<Material>(find.descendant(of: find.byType(Kart), matching: find.byType(Material)))
      .color!;

  testWidgets('seçim açık sayfayı kapatmadan, yazılanı silmeden uygulanır', (tester) async {
    await tester.pumpWidget(uygulama());
    await tester.tap(find.text('İleri'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'yarım kalan yazı');
    Color acik = kartRengi(tester);

    await tester.tap(find.text('Görünüm aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karanlık'));
    await tester.pumpAndSettle();

    expect(Renkler.karanlik, isTrue);
    expect(find.text('yarım kalan yazı'), findsOneWidget);
    expect(kartRengi(tester), isNot(acik)); // const parça da yenilendi
    expect(kartRengi(tester), Renkler.kartZemini);
    expect(okunmayanlar(tester), isEmpty);

    // Pencere karanlıkta da okunur ve geçerli seçimi işaretler
    await tester.tap(find.text('Görünüm aç'));
    await tester.pumpAndSettle();
    expect(okunmayanlar(tester), isEmpty);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    await tester.tap(find.text('Açık'));
    await tester.pumpAndSettle();
    expect(kartRengi(tester), acik);
  });

  testWidgets('Profil → Görünüm: seçim satırda yazar ve saklanır', (tester) async {
    tester.view.physicalSize = const Size(412, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    aktifKullanici = kullanicilar[0];
    addTearDown(() => aktifKullanici = null);
    await tester.pumpWidget(GorunumKapsami(
      builder: (context) => MaterialApp(theme: uygulamaTemasi(), home: const ProfilEkrani()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Açık'), findsOneWidget); // varsayılan
    await tester.tap(find.text('Görünüm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karanlık'));
    await tester.pumpAndSettle();
    expect(find.text('Karanlık'), findsOneWidget); // pencere kapandı, satır güncel
    expect((await SharedPreferences.getInstance()).getString('gorunum'), 'karanlik');
  });

  testWidgets('"Telefona uy" seçiliyken telefonun ayarı değişince uygulama da değişir',
      (tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    gorunumSecimi.value = GorunumSecimi.telefon;
    await tester.pumpWidget(uygulama());
    expect(Renkler.karanlik, isFalse);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(Renkler.karanlik, isTrue);
    expect(Theme.of(tester.element(find.text('İleri'))).brightness, Brightness.dark);
  });
}

class _Sayfa extends StatelessWidget {
  const _Sayfa();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            const TextField(),
            const Kart(child: Text('Kart')),
            TextButton(
              onPressed: () => gorunumPenceresiAc(context),
              child: const Text('Görünüm aç'),
            ),
          ],
        ),
      );
}
