import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/ortak/kampus_motifi.dart';
import 'package:kampus360/ortak/ortak_widgetlar.dart';
import 'package:kampus360/ortak/tema.dart';

// İki rengin WCAG kontrast oranı
double _kontrast(Color a, Color b) {
  double x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

void main() {
  group('Renk token\'ları', () {
    test('istenen değerler', () {
      expect(Renkler.petrol, const Color(0xFF0F5E6E));
      expect(Renkler.mandalina, const Color(0xFFE8622C));
      expect(Renkler.siyah, const Color(0xFF17212B));
      expect(Renkler.yaziGrisi, const Color(0xFF5B6672));
      expect(Renkler.kartZemini, const Color(0xFFF4F6F7));
      expect(Renkler.kirmizi, const Color(0xFFD92D43));
    });

    test('küçük yazılar zeminlerinde okunur (en az 4,5)', () {
      Map<String, (Color, Color)> ciftler = {
        'metin / yüzey': (Renkler.siyah, Renkler.kartZemini),
        'ikincil / beyaz': (Renkler.yaziGrisi, Colors.white),
        'ikincil / yüzey': (Renkler.yaziGrisi, Renkler.kartZemini),
        'ikincil / çip': (Renkler.yaziGrisi, Renkler.acikGri),
        'beyaz / petrol': (Colors.white, Renkler.petrol),
        'petrol / açık petrol': (Renkler.petrol, Renkler.petrolAcik),
        'ikincil / açık petrol': (Renkler.yaziGrisi, Renkler.petrolAcik),
        'beyaz / basılı buton': (Colors.white, DurumRenkleri.basiliButon),
        'pasif buton': (DurumRenkleri.pasifButonYazisi, DurumRenkleri.pasifButon),
        'hata / beyaz': (Renkler.kirmizi, Colors.white),
        'hata kutusu': (DurumRenkleri.hataYazisi, DurumRenkleri.hataZemini),
        'uyarı': (DurumRenkleri.uyariYazisi, DurumRenkleri.uyariZemini),
        'başarı': (Renkler.yesil, DurumRenkleri.basariZemini),
        'resmî duyuru soluk yazı': (
          Color.alphaBlend(Colors.white70, Renkler.petrol),
          Renkler.petrol
        ),
        for (final (int i, Color t) in Renkler.avatarTonlari.indexed)
          'avatar $i': (Colors.white, t),
      };
      ciftler
          .forEach((ad, c) => expect(_kontrast(c.$1, c.$2), greaterThanOrEqualTo(4.5), reason: ad));
    });
  });

  // Mandalina yalnızca "şu an" demek: başka bir ekran kullanırsa bu sınama uyarır
  test('mandalina yalnızca şu an ve hikâye dosyalarında kullanılır', () {
    List<String> kullananlar = [
      for (FileSystemEntity f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            f.readAsStringSync().contains('Renkler.mandalina'))
          f.path.replaceAll('\\', '/'),
    ];
    expect(kullananlar, isNotEmpty);
    for (String yol in kullananlar) {
      expect(yol, anyOf(contains('modul_q_su_an'), contains('modul_p_hikayeler')));
    }
  });

  test('başlıklar Bricolage Grotesque, metinler Inter', () {
    expect(YaziStilleri.sayfaBasligi.fontFamily, YaziTipi.baslik);
    expect(YaziStilleri.bolumBasligi.fontFamily, YaziTipi.baslik);
    expect(YaziStilleri.metin.fontFamily, YaziTipi.ana);
    expect(uygulamaTemasi().textTheme.titleLarge!.fontFamily, YaziTipi.baslik);
    expect(uygulamaTemasi().textTheme.bodyMedium!.fontFamily, YaziTipi.ana);
  });

  testWidgets('boş ekran ve bilet dar ekranda, büyük yazıda taşmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: uygulamaTemasi(),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(320, 900), textScaler: TextScaler.linear(1.6)),
        child: Scaffold(
          body: ListView(
            children: const [
              BosDurum(ikon: Icons.event, baslik: 'Yaklaşan etkinlik yok', aciklama: 'Açıklama'),
              EtkinlikBileti(
                durum: 'Katılıyorsun',
                baslik: 'Uzun Adlı Kampüs Fotoğraf Yürüyüşü ve Sergi Açılışı',
                zaman: '31 Aralık 2026 · 13:30',
                yer: 'Kongre Merkezi',
                kod: 'K7M2QX',
              ),
            ],
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.byType(KampusMotifi), findsNWidgets(2));
    expect(find.text('K7M2QX'), findsOneWidget);
  });
}
