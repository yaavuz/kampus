// KAMPÜS PROGRAMI, DUYURU SÜRESİ VE BİLDİRİM BÖLÜMLERİ
// Yaklaşanlar / Takvim / Katılımlarım, yedek liste düğmeleri, kontenjan artınca yedeklerin
// geçmesi, süresi dolan duyuru, Bugün / Daha önce ve kaydırılabilen kapsüller.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_sosyal.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/bildirimler_ekrani.dart';
import 'package:kampus360/modul_c_katilim/katilim_karti.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_esitlemesi.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_olustur_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyurular_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/icerik_yonetimi.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/ortak_widgetlar.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Etkinlik get kariyer => etkinlikler.firstWhere((e) => e.ad == 'Kariyer Söyleşisi');

DuyuruBilgisi bilgi({DateTime? bitis}) => DuyuruBilgisi(
      baslik: 'Süreli duyuru',
      ozet: 'Kısa özet',
      metin: 'Bu duyuru belirli bir güne kadar geçerlidir.',
      bitis: bitis,
    );

void main() {
  gonderiVerisiniKoru();

  Future<void> kampus(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    aktifKullanici = deniz;
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Kampüs'));
    await tester.pumpAndSettle();
  }

  group('Kampüs programı', () {
    testWidgets('takvimde güne dokununca o günün etkinlikleri gelir', (tester) async {
      veriyiKoru();
      await kampus(tester);
      await tester.tap(find.text('Takvim'));
      await tester.pumpAndSettle();
      expect(find.text('Kasım 2026'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('gun-2026-11-24')));
      await tester.pumpAndSettle();
      expect(find.text('24 Kasım 2026'), findsOneWidget);
      DateTime gun = kariyer.tarih;
      if (gun.month != 11) {
        await tester.tap(find.byTooltip('Sonraki ay'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(ValueKey('gun-${gun.year}-${gun.month}-${gun.day}')));
      await tester.pumpAndSettle();
      expect(find.text('Kariyer Söyleşisi'), findsWidgets);
      expect(find.text('Bu günde etkinlik yok'), findsNothing);
    });

    testWidgets('Katılımlarım yalnızca benim kayıtlarımı, yedek sıramla gösterir', (tester) async {
      veriyiKoru();
      await kampus(tester);
      await tester.tap(find.text('Katılımlarım'));
      await tester.pumpAndSettle();
      expect(find.byType(KatilimKarti), findsWidgets);
      for (KatilimKarti k in tester.widgetList<KatilimKarti>(find.byType(KatilimKarti))) {
        expect(k.katilim.eposta, deniz.eposta);
        expect(k.katilim.etkinlik.tarih.isAfter(bugun), isTrue);
      }
      int sira = katilimBul(kariyer, deniz.eposta)!.yedekSirasi;
      expect(find.text('Yedek · $sira. sıra'), findsOneWidget);
    });
  });

  group('Yedek liste', () {
    testWidgets('dolu etkinlikte katıl / sıra / ayrıl', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = can;
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: kariyer)));
      expect(find.text('Yedek listeye katıl'), findsOneWidget);
      expect(find.text('Katılacağım'), findsNothing);

      aktifKullanici = deniz;
      int sira = katilimBul(kariyer, deniz.eposta)!.yedekSirasi;
      await tester.pumpWidget(
          uygulamaIcinde(EtkinlikDetayEkrani(key: const ValueKey('d'), etkinlik: kariyer)));
      expect(find.text('Yedek listedesin · $sira. sıra'), findsOneWidget);
      await tester.ensureVisible(find.text('Yedek listeden ayrıl'));
      await tester.tap(find.text('Yedek listeden ayrıl'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Listeden ayrıl'));
      await tester.pumpAndSettle();
      expect(katilimBul(kariyer, deniz.eposta), isNull);
      expect(find.text('Yedek listeye katıl'), findsOneWidget);
    });

    test('kontenjan artınca sıradakiler geçer ve bildirim alır, kontenjan aşılmaz', () {
      veriyiKoru();
      Etkinlik e = etkinlikler.firstWhere((e) => e.ad == 'Flutter Atölyesi');
      List<int> eski = [e.kontenjan, e.katilimciSayisi];
      addTearDown(() => e
        ..kontenjan = eski[0]
        ..katilimciSayisi = eski[1]);
      e.kontenjan = e.katilimciSayisi;
      katilimlar.removeWhere(
          (k) => k.etkinlik == e && (k.eposta == can.eposta || k.eposta == elif.eposta));
      List<Katilim> yedekler = [
        etkinligeKatil(e, yapan: can),
        etkinligeKatil(e, yapan: elif),
      ];
      expect(yedekler.map((k) => k.yedekSirasi), [1, 2]);
      e.bekleyenDegisiklik = EtkinlikBilgisi(
        ad: e.ad,
        tur: e.tur,
        kategori: e.kategori,
        tarih: e.tarih,
        yer: e.yer,
        kontenjan: e.kontenjan + 1,
        aciklama: e.aciklama,
      );
      etkinlikTalebiniSonuclandir(e, true, yapan: admin);
      expect(yedekler.first.durum, durumKatiliyor);
      expect(yedekler[1].durum, durumYedek);
      expect(yedekler[1].yedekSirasi, 1);
      expect(e.katilimciSayisi, e.kontenjan);
      expect(
        bildirimler.where((b) =>
            b.baslik == 'Yedek listeden katılımcı oldun' &&
            b.alicilar!.contains(yedekler.first.eposta)),
        isNotEmpty,
      );
    });
  });

  group('Duyuru süresi', () {
    test('seçilen gün geçerli, ertesi gün değil; süresiz hep geçerli', () {
      veriyiKoru();
      Duyuru d = kulupDuyurusuYayimla(yazilim, bilgi(bitis: DateTime(2026, 11, 24)), yapan: mert);
      expect(duyuruGecerliMi(d), isTrue);
      expect(gecerliDuyurular, contains(d));
      DateTime Function() eski = bugunSaati;
      addTearDown(() => bugunSaati = eski);
      bugunSaati = () => DateTime(2026, 11, 25);
      expect(duyuruGecerliMi(d), isFalse);
      expect(gecerliDuyurular, isNot(contains(d)));
      expect(() => yorumYap(d, 'Geç kaldım', yapan: deniz), throwsA(isA<YetkiHatasi>()));
      // Yazısı düzeltilebilir ama geçmiş bir güne ayarlanamaz
      expect(() => kulupDuyurusunuDuzenle(d, bilgi(bitis: d.bitis), yapan: mert), returnsNormally);
      expect(
        () => kulupDuyurusunuDuzenle(d, bilgi(bitis: DateTime(2026, 11, 20)), yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      kulupDuyurusunuDuzenle(d, bilgi(), yapan: mert);
      expect(duyuruGecerliMi(d), isTrue);
    });

    test('veritabanı: süresizde ileri tarih yazılır, alanı olmayan eski kayıt süresiz okunur', () {
      veriyiKoru();
      Duyuru d = kulupDuyurusuYayimla(yazilim, bilgi(), yapan: mert);
      Map<String, dynamic> belge = Map.of(duyuruBelgesi(d));
      expect(belge['bitis'], isNotNull);
      Duyuru okunan = duyuruOku('x', belge, null);
      expect([okunan.bitis, okunan.bitisEksik], [null, false]);
      belge.remove('bitis');
      okunan = duyuruOku('x', belge, null);
      expect([okunan.bitis, okunan.bitisEksik], [null, true]);
      expect(duyuruGecerliMi(okunan), isTrue);
    });

    testWidgets('süresi dolanı öğrenci görmez, kulübün yöneticisi görür', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      Duyuru d = kulupDuyurusuYayimla(yazilim, bilgi(), yapan: mert);
      d.bitis = DateTime(2026, 11, 20);
      for (Kullanici kisi in [deniz, mert]) {
        aktifKullanici = kisi;
        await tester.pumpWidget(
            uygulamaIcinde(Scaffold(key: ValueKey(kisi.eposta), body: const DuyurularEkrani())));
        await tester.tap(find.text('Kulüp duyuruları'));
        await tester.pumpAndSettle();
        expect(find.text('Süreli duyuru'), kisi == mert ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('formda gün takvimden seçilir, geçmiş gün seçilemez', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(DuyuruOlusturEkrani(kulup: yazilim)));
      await tester.ensureVisible(find.text('Son geçerlilik günü'));
      await tester.tap(find.text('Son geçerlilik günü'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('gun-2026-11-20')));
      await tester.pumpAndSettle();
      expect(find.text('Kasım 2026'), findsOneWidget); // geçmiş gün: pencere açık kalır
      await tester.tap(find.byKey(const ValueKey('gun-2026-11-27')));
      await tester.pumpAndSettle();
      expect(find.text('27 Kasım 2026'), findsOneWidget);
      await tester.ensureVisible(find.text('Süresiz yap'));
      await tester.tap(find.text('Süresiz yap'));
      await tester.pumpAndSettle();
      expect(find.text('27 Kasım 2026'), findsNothing);
    });
  });

  group('Bildirimler', () {
    Bildirim yeni(String baslik, DateTime an) => Bildirim(
          baslik: baslik,
          aciklama: '',
          zaman: '',
          ikon: Icons.info,
          tur: 'genel',
          alicilar: {deniz.eposta},
        )..an = an;

    test('bugün gelen: gün değişince "Daha önce"ye geçer', () {
      expect(bildirimBugunMu(yeni('a', DateTime(2026, 11, 24, 0, 1))), isTrue);
      expect(bildirimBugunMu(yeni('b', DateTime(2026, 11, 23, 23, 59))), isFalse);
    });

    testWidgets('Bugün / Daha önce; tümünü okundu sayınca bağlantı kalkar', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = deniz;
      List<Bildirim> onceki = List.of(bildirimler);
      addTearDown(() => bildirimler
        ..clear()
        ..addAll(onceki));
      bildirimler
        ..clear()
        ..add(yeni('Bugünkü', DateTime(2026, 11, 24)))
        ..add(yeni('Dünkü', DateTime(2026, 11, 23)));
      await tester.pumpWidget(uygulamaIcinde(const BildirimlerSayfasi()));
      double y(String yazi) => tester.getTopLeft(find.text(yazi)).dy;
      expect(y('Bugün') < y('Bugünkü'), isTrue);
      expect(y('Bugünkü') < y('Daha önce'), isTrue);
      expect(y('Daha önce') < y('Dünkü'), isTrue);
      expect(find.text('Tümünü okundu say'), findsOneWidget);
      await tester.tap(find.text('Tümünü okundu say'));
      await tester.pumpAndSettle();
      expect(okunmamisBildirimSayisi(), 0);
      expect(find.text('Tümünü okundu say'), findsNothing);
    });

    testWidgets('sığmayan kapsüllerde ok görünür, sona kaydırınca kalkar', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      Finder ok = find.descendant(
          of: find.byType(KompaktSegment), matching: find.byIcon(Icons.chevron_right));
      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(const BildirimlerSayfasi()));
      await tester.pumpAndSettle();
      expect(ok, findsOneWidget);
      await tester.drag(find.byType(KompaktSegment), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(ok, findsNothing);
      await tester.tap(find.text('Uygulama'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
