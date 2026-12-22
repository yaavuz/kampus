// KULÜP YETKİ SİSTEMİ — AŞAMA 3: ETKİNLİK YÖNETİMİ TESTLERİ
// Etkinlik talebi + üniversite onayı, düzenleme, iptal, katılım kararı, yoklama ve
// etkinlik sonrası paylaşım farklı rollerle denenir. Kişiler: kulup_test_ortak.dart
//   (Elif'in Yazılım kulübünde etkinlik yetkisi YOK; Can hiçbir kulübü yönetmez)
// Çalıştırmak için: flutter test test/etkinlik_yonetimi_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_listesi_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_olustur_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilimci_listesi_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/etkinlik_onay_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'kulup_test_ortak.dart';

Matcher get yetkiHatasi => throwsA(isA<YetkiHatasi>());

Etkinlik get flutter => etkinlikler.firstWhere((e) => e.ad == 'Flutter Atölyesi');
Etkinlik get hackathon => etkinlikler.firstWhere((e) => e.ad == 'Mobil Uygulama Hackathonu');
Etkinlik get safranbolu => etkinlikler.firstWhere((e) => e.ad == 'Safranbolu Kültür Gezisi');
Etkinlik get kariyer => etkinlikler.firstWhere((e) => e.ad == 'Kariyer Söyleşisi');

EtkinlikBilgisi bilgi({
  String ad = 'Dart Semineri',
  DateTime? tarih,
  int kontenjan = 20,
  bool katilimOnayli = false,
}) =>
    EtkinlikBilgisi(
      ad: ad,
      tur: 'Etkinlik',
      tarih: tarih ?? DateTime(2026, 12, 10, 15, 0),
      yer: 'Amfi 3',
      kontenjan: kontenjan,
      aciklama: 'Dart dilinin temellerini anlatacağız.',
      katilimOnayli: katilimOnayli,
    );

Katilim katil(Etkinlik etkinlik, Kullanici kisi) {
  Katilim katilim =
      katilimOlustur(etkinlik, kisi.adSoyad, kisi.ogrenciNo, '05550000000', kisi.eposta);
  katilimlar.add(katilim);
  return katilim;
}

void main() {
  group('Talep ve üniversite onayı', () {
    test('Talep onay bekler; öğrenci görmez, kulüp yöneticisi ve admin görür', () {
      veriyiKoru();
      Etkinlik yeni = etkinlikTalebiOlustur(yazilim, bilgi(), yapan: mert);
      expect(yeni.onayDurumu, etkinlikOnayBekliyor);
      expect(katilimaAcikMi(yeni), isFalse);
      expect(etkinlikGorunurMu(yeni, deniz), isFalse);
      expect(etkinlikGorunurMu(yeni, mert), isTrue);
      expect(etkinlikGorunurMu(yeni, admin), isTrue);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemEtkinlikOlusturuldu);
      expect(onayBekleyenEtkinlikler(), contains(yeni));
    });

    test('Yetkisiz kişi, başka kulüp ve geçmiş tarih reddedilir', () {
      veriyiKoru();
      int sayi = etkinlikler.length;
      expect(() => etkinlikTalebiOlustur(yazilim, bilgi(), yapan: elif), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
      expect(() => etkinlikTalebiOlustur(yazilim, bilgi(), yapan: deniz), yetkiHatasi);
      expect(() => etkinlikTalebiOlustur(gezi, bilgi(), yapan: mert), yetkiHatasi);
      expect(
        () => etkinlikTalebiOlustur(yazilim, bilgi(tarih: DateTime(2026, 11, 1)), yapan: mert),
        yetkiHatasi,
      );
      expect(etkinlikler.length, sayi);
    });

    test('Yalnızca admin onaylar; ret nedeni zorunlu, düzeltilen talep tekrar onaya gider', () {
      veriyiKoru();
      Etkinlik yeni = etkinlikTalebiOlustur(yazilim, bilgi(), yapan: mert);
      expect(() => etkinlikTalebiniSonuclandir(yeni, true, yapan: mert), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
      expect(() => etkinlikTalebiniSonuclandir(yeni, false, yapan: admin), yetkiHatasi);

      etkinlikTalebiniSonuclandir(yeni, false, neden: 'Salon o gün dolu', yapan: admin);
      expect(yeni.onayDurumu, etkinlikReddedildi);
      expect(yeni.redNedeni, 'Salon o gün dolu');

      etkinligiDuzenle(yeni, bilgi(tarih: DateTime(2026, 12, 11, 15, 0)), yapan: mert);
      expect(yeni.onayDurumu, etkinlikOnayBekliyor);
      expect(yeni.tarih, DateTime(2026, 12, 11, 15, 0));

      etkinlikTalebiniSonuclandir(yeni, true, yapan: admin);
      expect(yeni.yayinda, isTrue);
      expect(etkinlikGorunurMu(yeni, deniz), isTrue);
      expect(bildirimler.first.baslik, 'Yeni etkinlik yayımlandı');
    });

    test('Yayındaki etkinlikte değişiklik onaylanana kadar eski bilgiler geçerli', () {
      veriyiKoru();
      Etkinlik etkinlik = flutter;
      expect(
        () => etkinligiDuzenle(etkinlik, bilgi(ad: 'Flutter Atölyesi', kontenjan: 10), yapan: mert),
        yetkiHatasi,
      ); // 32 katılımcı var, kontenjan 10 olamaz
      etkinligiDuzenle(etkinlik, bilgi(ad: 'Flutter Atölyesi 2', kontenjan: 50), yapan: mert);
      expect(etkinlik.ad, 'Flutter Atölyesi'); // henüz değişmedi
      expect(etkinlik.bekleyenDegisiklik, isNotNull);
      expect(onayBekleyenEtkinlikler(), contains(etkinlik));
      expect(() => etkinligiDuzenle(etkinlik, bilgi(), yapan: elif), yetkiHatasi);

      etkinlikTalebiniSonuclandir(etkinlik, true, yapan: admin);
      expect(etkinlik.ad, 'Flutter Atölyesi 2');
      expect(etkinlik.kontenjan, 50);
      expect(etkinlik.bekleyenDegisiklik, isNull);
      expect(bildirimler.first.baslik, 'Etkinlik güncellendi');
    });

    test('Reddedilen değişiklikte etkinlik aynı kalır', () {
      veriyiKoru();
      Etkinlik etkinlik = flutter;
      etkinligiDuzenle(etkinlik, bilgi(ad: 'Başka Ad', kontenjan: 40), yapan: mert);
      etkinlikTalebiniSonuclandir(etkinlik, false, neden: 'Tarih uygun değil', yapan: admin);
      expect(etkinlik.ad, 'Flutter Atölyesi');
      expect(etkinlik.bekleyenDegisiklik, isNull);
      expect(etkinlik.yayinda, isTrue);
    });

    test('Kulübe ait olmayan etkinlik kulüp yöneticisince yönetilemez', () {
      veriyiKoru();
      expect(() => etkinligiIptalEt(kariyer, 'Deneme iptali', yapan: mert), yetkiHatasi);
      expect(() => etkinligiDuzenle(safranbolu, bilgi(), yapan: mert), yetkiHatasi);
    });
  });

  group('İptal', () {
    test('Yetkili iptal eder, nedeni katılımcılara gider; tekrar ve geçmiş iptal yok', () {
      veriyiKoru();
      expect(() => etkinligiIptalEt(flutter, 'Hoca rahatsız', yapan: elif), yetkiHatasi);
      expect(() => etkinligiIptalEt(flutter, 'kısa', yapan: mert), yetkiHatasi);
      etkinligiIptalEt(flutter, 'Konuşmacı gelemiyor', yapan: mert);
      expect(flutter.iptalEdildi, isTrue);
      expect(katilimaAcikMi(flutter), isFalse);
      expect(bildirimler.first.aciklama, contains('Konuşmacı gelemiyor'));
      expect(kulupIslemGecmisi(yazilim).first.islem, islemEtkinlikIptal);
      expect(() => etkinligiIptalEt(flutter, 'Tekrar iptal', yapan: mert), yetkiHatasi);
      expect(() => etkinligiDuzenle(flutter, bilgi(), yapan: mert), yetkiHatasi);

      flutter.tarih = DateTime(2026, 11, 20);
      flutter.iptalEdildi = false;
      expect(() => etkinligiIptalEt(flutter, 'Geçmiş etkinlik', yapan: mert), yetkiHatasi);
    });
  });

  group('Katılım onayı ve yoklama', () {
    test('Onaylı etkinlikte katılım bekler; kabul kontenjana göre katılımcı ya da yedek', () {
      veriyiKoru();
      etkinlikTalebiniSonuclandir(hackathon, true, yapan: admin);
      hackathon.kontenjan = 1;
      Katilim denizKatilimi = katil(hackathon, deniz);
      Katilim canKatilimi = katil(hackathon, can);
      expect(denizKatilimi.durum, durumKatilimOnayBekliyor);
      expect(hackathon.katilimciSayisi, 0);

      expect(() => katilimKarariVer(denizKatilimi, true, yapan: elif), yetkiHatasi);
      katilimKarariVer(denizKatilimi, true, yapan: mert);
      expect(denizKatilimi.durum, durumKatiliyor);
      expect(hackathon.katilimciSayisi, 1);
      katilimKarariVer(canKatilimi, true, yapan: mert);
      expect(canKatilimi.durum, durumYedek); // kontenjan doldu
      expect(canKatilimi.yedekSirasi, 1);
      expect(() => katilimKarariVer(canKatilimi, false, yapan: mert), yetkiHatasi);

      Katilim elifKatilimi = katil(hackathon, elif);
      katilimKarariVer(elifKatilimi, false, yapan: mert);
      expect(elifKatilimi.durum, durumKatilimRet);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemKatilimKarari);
    });

    test('Yoklama: doğru kod girişi işaretler; tekrar, yanlış kod ve yetkisiz reddedilir', () {
      veriyiKoru();
      Katilim denizKatilimi = katilimBul(flutter, deniz.eposta)!;
      expect(denizKatilimi.kod.length, 6);

      expect(() => yoklamaAl(flutter, denizKatilimi.kod, yapan: can), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
      expect(() => yoklamaAl(flutter, 'YANLIS', yapan: mert), yetkiHatasi);
      // Başka etkinliğin kodu bu etkinlikte geçmez
      Katilim mertGezi = katilimBul(safranbolu, mert.eposta)!;
      expect(() => yoklamaAl(flutter, mertGezi.kod, yapan: mert), yetkiHatasi);

      Katilim gelen = yoklamaAl(flutter, denizKatilimi.kod.toLowerCase(), yapan: mert);
      expect(gelen, denizKatilimi);
      expect(denizKatilimi.geldi, isTrue);
      expect(() => yoklamaAl(flutter, denizKatilimi.kod, yapan: mert), yetkiHatasi);

      etkinligiIptalEt(flutter, 'Konuşmacı gelemiyor', yapan: mert);
      Katilim elifKatilimi = katilimBul(flutter, elif.eposta)!;
      expect(() => yoklamaAl(flutter, elifKatilimi.kod, yapan: mert), yetkiHatasi);
    });

    test('Katılım kodları birbirinden farklı', () {
      Set<String> kodlar = {for (Katilim k in katilimlar) k.kod};
      expect(kodlar.length, katilimlar.length);
    });
  });

  group('Etkinlik sonrası paylaşım', () {
    test('Yalnızca biten etkinlikte ve yetkiliyle yapılır', () {
      veriyiKoru();
      expect(
        () => etkinlikSonrasiPaylas(flutter, 'Harika bir atölyeydi, teşekkürler!', yapan: mert),
        yetkiHatasi,
      ); // henüz bitmedi
      flutter.tarih = DateTime(2026, 11, 20, 14, 0);
      expect(() => etkinlikSonrasiPaylas(flutter, 'kısa', yapan: mert), yetkiHatasi);
      expect(
        () => etkinlikSonrasiPaylas(flutter, 'Harika bir atölyeydi, teşekkürler!', yapan: elif),
        yetkiHatasi,
      );
      etkinlikSonrasiPaylas(flutter, 'Harika bir atölyeydi, teşekkürler!',
          fotograf: 'Galeri', yapan: mert);
      expect(flutter.sonrasiPaylasim, 'Harika bir atölyeydi, teşekkürler!');
      expect(flutter.sonrasiFotograf, 'Galeri');
      expect(kulupIslemGecmisi(yazilim).first.islem, islemEtkinlikPaylasim);
    });
  });

  group('Ekranlar rolüne göre', () {
    testWidgets('Form: başkan talep gönderir; yetkisi olmayan formu açamaz', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await ustundeAc(tester, const EtkinlikOlusturEkrani());
      expect(find.text('Etkinlik talebi'), findsOneWidget);
      expect(find.text('Üniversite onayı gerekir'), findsOneWidget);
      Finder alanlar = find.byType(TextFormField);
      await tester.enterText(alanlar.at(0), 'Dart Semineri');
      await tester.enterText(alanlar.at(1), '10.12.2026');
      await tester.enterText(alanlar.at(2), '15:00');
      await tester.enterText(alanlar.at(3), 'Amfi 3');
      await tester.enterText(alanlar.at(4), '20');
      await tester.enterText(alanlar.at(5), 'Dart dilinin temellerini anlatacağız.');
      await tester.ensureVisible(find.text('Onaya gönder'));
      await tester.tap(find.text('Onaya gönder'));
      await tester.pumpAndSettle();
      Etkinlik yeni = etkinlikler.last;
      expect(yeni.ad, 'Dart Semineri');
      expect(yeni.onayDurumu, etkinlikOnayBekliyor);
      expect(yeni.duzenleyen, yazilim.ad);

      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(const EtkinlikOlusturEkrani(key: ValueKey(2))));
      expect(find.text('Etkinlik oluşturma yetkin yok'), findsOneWidget);
    });

    testWidgets('Onay bekleyen etkinlik öğrenci listesinde yok, başkanda etiketli', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani())));
      expect(find.text('Mobil Uygulama Hackathonu'), findsNothing);
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: hackathon)));
      expect(find.text('Henüz yayımlanmadı'), findsOneWidget);
      expect(find.text('Etkinlik yönetimi'), findsNothing);

      aktifKullanici = mert;
      await tester.pumpWidget(
          uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani(key: ValueKey(2)))));
      expect(find.text('Mobil Uygulama Hackathonu'), findsOneWidget);
      expect(find.text('Onay bekliyor'), findsOneWidget);
    });

    testWidgets('Admin etkinliği onay ekranından yayımlar; başkan bu ekranı açamaz',
        (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(const EtkinlikOnayEkrani()));
      expect(find.text('Bu sayfa üniversite yönetimine açık'), findsOneWidget);

      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(const EtkinlikOnayEkrani(key: ValueKey(2))));
      expect(find.text('Mobil Uygulama Hackathonu'), findsOneWidget);
      await tester.tap(find.text('Onayla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Onayla').last); // onay penceresi
      await tester.pumpAndSettle();
      expect(hackathon.yayinda, isTrue);
      expect(find.text('Bekleyen talep yok'), findsOneWidget);
    });

    testWidgets('Detay: yönetim bölümü yetkiye göre; iptal neden sorarak yapılır', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = elif; // Yazılım'da etkinlik yetkisi yok
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: flutter)));
      expect(find.text('Etkinliği iptal et'), findsNothing);

      aktifKullanici = mert;
      await tester.pumpWidget(
          uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: flutter, key: const ValueKey(2))));
      expect(find.text('Katılımcı listesi'), findsOneWidget);
      expect(find.text('Etkinliği düzenle'), findsOneWidget);
      await tester.ensureVisible(find.text('Etkinliği iptal et'));
      await tester.tap(find.text('Etkinliği iptal et'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Konuşmacı gelemiyor');
      await tester.tap(find.text('Etkinliği iptal et').last);
      await tester.pumpAndSettle();
      expect(flutter.iptalEdildi, isTrue);
      expect(find.text('Etkinlik iptal edildi'), findsWidgets);
      expect(find.text('Etkinliği iptal et'), findsNothing);
    });

    testWidgets('Öğrenci katılım kodunu görür; yönetici koda göre yoklama alır', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      Katilim denizKatilimi = katilimBul(flutter, deniz.eposta)!;
      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: flutter)));
      expect(find.text(denizKatilimi.kod), findsOneWidget);

      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KatilimciListesiEkrani(etkinlik: flutter)));
      await tester.tap(find.text('Yoklama al'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, denizKatilimi.kod);
      await tester.tap(find.text('Girişi onayla'));
      await tester.pumpAndSettle();
      expect(denizKatilimi.geldi, isTrue);
      expect(find.text('Geldi'), findsOneWidget);
    });

    testWidgets('Katılımcı listesinde bekleyen katılım kabul edilir', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      etkinlikTalebiniSonuclandir(hackathon, true, yapan: admin);
      Katilim katilim = katil(hackathon, deniz);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KatilimciListesiEkrani(etkinlik: hackathon)));
      expect(find.text('Onay bekleyenler · 1'), findsOneWidget);
      await tester.tap(find.text('Kabul et'));
      await tester.pumpAndSettle();
      expect(katilim.durum, durumKatiliyor);
      expect(find.text('Katılanlar · 1'), findsOneWidget);
    });
  });
}
