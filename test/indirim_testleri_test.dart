// İNDİRİMLER MODÜLÜ TESTLERİ (Modül G): liste sıralaması, filtreler, kaydetme,
// kodlu kampanya ve öğrenci kartı ile kullanım.
// Çalıştırmak için: flutter test test/indirim_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_g_indirimler/indirim_detay_ekrani.dart';
import 'package:kampus360/modul_g_indirimler/indirim_verileri.dart';
import 'package:kampus360/modul_g_indirimler/indirimler_ekrani.dart';
import 'package:kampus360/modul_g_indirimler/kampanya_karti.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/tema.dart';

Widget uygulamaIcinde(Widget ekran) => MaterialApp(theme: uygulamaTemasi(), home: ekran);

// Büyük ekran, öğrenci hesabı; test bitince kayıtlar temizlenir
void hazirla(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  aktifKullanici = kullanicilar[0];
  addTearDown(() {
    for (Kampanya kampanya in kampanyalar) {
      kampanya.kaydedenler.clear();
    }
  });
}

Kampanya kampanyaBul(String isletme) => kampanyalar.firstWhere((k) => k.isletme == isletme);

void main() {
  testWidgets('Akış: Kampüs servisleri kartı İndirimler ekranını açar', (tester) async {
    hazirla(tester);
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Kampüs')); // Akış'ın kampüs görünümü
    await tester.pumpAndSettle();
    expect(find.text('${gecerliKampanyaSayisi()} öğrenci kampanyası'), findsOneWidget);
    await tester.tap(find.text('İndirimler'));
    await tester.pumpAndSettle();
    expect(find.byType(IndirimlerEkrani), findsOneWidget);
  });

  testWidgets('Liste: en yakında biten üstte, sona eren altta; kategori ve arama', (tester) async {
    hazirla(tester);
    await tester.pumpWidget(uygulamaIcinde(const IndirimlerEkrani()));
    List<KampanyaKarti> kartlar =
        tester.widgetList<KampanyaKarti>(find.byType(KampanyaKarti)).toList();
    expect(kartlar.length, kampanyalar.length);
    expect(kartlar.first.kampanya.isletme, 'Lezzet Durağı'); // 3 gün kaldı
    expect(kartlar.last.kampanya.sonaErdi, isTrue);
    expect(find.text('3 gün kaldı'), findsOneWidget);
    expect(find.text('Sona erdi'), findsOneWidget);

    await tester.ensureVisible(find.text('Kafe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kafe'));
    await tester.pump();
    expect(find.byType(KampanyaKarti), findsOneWidget);
    expect(find.text('Köşe Kahve'), findsOneWidget);

    await tester.ensureVisible(find.text('Tümü'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tümü'));
    await tester.enterText(find.byType(TextField), 'kitabevi');
    await tester.pump();
    expect(find.byType(KampanyaKarti), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('Bu aramaya uyan kampanya yok'), findsOneWidget);
  });

  testWidgets('Kaydet: yer işareti kampanyayı Kaydettiklerim listesine ekler', (tester) async {
    hazirla(tester);
    await tester.pumpWidget(uygulamaIcinde(const IndirimlerEkrani()));
    await tester.tap(find.text('Kaydettiklerim'));
    await tester.pump();
    expect(find.text('Henüz kampanya kaydetmedin'), findsOneWidget);

    await tester.tap(find.text('Tümü'));
    await tester.pump();
    await tester.tap(find.byTooltip('Kaydet').first);
    await tester.pump();
    expect(find.text('Kampanya kaydedildi'), findsOneWidget);

    await tester.tap(find.text('Kaydettiklerim'));
    await tester.pump();
    expect(find.byType(KampanyaKarti), findsOneWidget);
    expect(kampanyaBul('Lezzet Durağı').kaydedildi, isTrue);
  });

  testWidgets('Kodlu kampanya: kod önce gizli, "Kodu göster" ile açılır', (tester) async {
    hazirla(tester);
    Kampanya kampanya = kampanyaBul('Köşe Kahve');
    await tester.pumpWidget(uygulamaIcinde(IndirimDetayEkrani(kampanya: kampanya)));
    expect(find.text(kampanya.kod!), findsNothing);
    expect(find.text('İndirim kodu ile'), findsOneWidget);

    await tester.tap(find.text('Kodu göster'));
    await tester.pumpAndSettle();
    expect(find.text(kampanya.kod!), findsOneWidget);
    expect(find.text('Kopyala'), findsOneWidget);
  });

  testWidgets('Öğrenci kartı ile kampanya: dijital kart açılır', (tester) async {
    hazirla(tester);
    Kampanya kampanya = kampanyaBul('Lezzet Durağı');
    await tester.pumpWidget(uygulamaIcinde(IndirimDetayEkrani(kampanya: kampanya)));
    await tester.tap(find.text('Öğrenci kartımı göster'));
    await tester.pumpAndSettle();
    expect(find.text('Kampüs360 Öğrenci Kartı'), findsOneWidget);
    expect(find.text(aktifKullanici!.ogrenciNo), findsOneWidget);
    expect(find.text(aktifKullanici!.adSoyad), findsOneWidget);
  });

  testWidgets('Sona eren kampanya: kullanım butonu yok, bilgi kutusu var', (tester) async {
    hazirla(tester);
    Kampanya kampanya = kampanyalar.firstWhere((k) => k.sonaErdi);
    await tester.pumpWidget(uygulamaIcinde(IndirimDetayEkrani(kampanya: kampanya)));
    expect(find.text('Bu kampanya sona erdi'), findsOneWidget);
    expect(find.text('Öğrenci kartımı göster'), findsNothing);
    expect(find.text('Kodu göster'), findsNothing);
  });
}
