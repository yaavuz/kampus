// Giriş ekranı video arka planı: poster, karartma katmanı, video açılamazsa statik arka plan
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/ortak/giris_arka_plani.dart';
import 'package:kampus360/ortak/giris_ekrani.dart';
import 'package:kampus360/ortak/kampus360_logo.dart';
import 'package:video_player/video_player.dart';

import 'kulup_test_ortak.dart';

void main() {
  testWidgets('poster ve degrade katmanı her zaman var; video açılamazsa poster kalır',
      (tester) async {
    await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: GirisArkaPlani())));
    await tester.pump(const Duration(seconds: 1));
    expect(find.image(const AssetImage(girisPosteri)), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).gradient is LinearGradient),
      findsOneWidget,
    );
    // Test ortamında video oynatıcı yok: video katmanı eklenmez, hata da fırlatılmaz
    expect(find.byType(VideoPlayer), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hareketi azalt açıksa video hiç başlatılmaz', (tester) async {
    await tester.pumpWidget(uygulamaIcinde(const MediaQuery(
      data: MediaQueryData(disableAnimations: true),
      child: Scaffold(body: GirisArkaPlani()),
    )));
    await tester.pump();
    expect(find.image(const AssetImage(girisPosteri)), findsOneWidget);
    expect(find.byType(VideoPlayer), findsNothing);
  });

  testWidgets('dikey ekranda (telefon) dikey poster ve video sürümü seçilir', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: GirisArkaPlani())));
    await tester.pump(const Duration(seconds: 1));
    expect(find.image(const AssetImage(girisPosteriDikey)), findsOneWidget);
    expect(find.image(const AssetImage(girisPosteri)), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('giriş ekranı video arka planın üstünde; form alanları ve bağlantılar yerinde',
      (tester) async {
    await tester.pumpWidget(uygulamaIcinde(const GirisEkrani()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GirisArkaPlani), findsOneWidget);
    expect(find.byType(Kampus360Logo), findsOneWidget);
    expect(find.bySemanticsLabel('Kampüs360 logosu'), findsOneWidget);
    expect(find.text('Kampüs360'), findsOneWidget);
    expect(find.text('E-posta'), findsOneWidget);
    expect(find.text('Şifre'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.text('Şifremi unuttum'), findsOneWidget);
  });

  for (Size boyut in const [Size(280, 600), Size(375, 812), Size(1920, 1080), Size(1024, 600)]) {
    testWidgets('${boyut.width.toInt()}x${boyut.height.toInt()} taşma yok', (tester) async {
      tester.view.physicalSize = boyut;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(uygulamaIcinde(const GirisEkrani()));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}
