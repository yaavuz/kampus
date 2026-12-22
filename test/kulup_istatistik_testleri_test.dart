// KULÜP YETKİ SİSTEMİ — AŞAMA 5: İSTATİSTİK TESTLERİ
// İstatistikler yalnızca "İstatistikleri görme" yetkisiyle ve yalnızca kendi kulübü için
// görülür; sayılar başvuru, etkinlik, yoklama ve içerik işlemleriyle birlikte değişir.
// Kişiler: kulup_test_ortak.dart (Elif'in Yazılım'da istatistik yetkisi VAR)
// Çalıştırmak için: flutter test test/kulup_istatistik_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_istatistik_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_istatistikleri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yonetim_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/modul_d_duyurular/icerik_yonetimi.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'kulup_test_ortak.dart';

Matcher get yetkiHatasi => throwsA(isA<YetkiHatasi>());

Etkinlik get flutter => etkinlikler.firstWhere((e) => e.ad == 'Flutter Atölyesi');

void main() {
  group('Yetki', () {
    test('Başkan ve yetki verilen yönetici görür; diğerleri göremez ve kaydedilir', () {
      veriyiKoru();
      expect(() => kulupIstatistikleri(yazilim, yapan: mert), returnsNormally);
      expect(() => kulupIstatistikleri(yazilim, yapan: elif), returnsNormally);

      for (Kullanici kisi in [deniz, can, admin]) {
        expect(() => kulupIstatistikleri(yazilim, yapan: kisi), yetkiHatasi);
        expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
        expect(kulupIslemGecmisi(yazilim).first.ayrinti, contains(islemIstatistikGoruntuleme));
      }
      // Mert Gezi kulübünde sıradan üye: o kulübün istatistiklerini göremez
      expect(() => kulupIstatistikleri(gezi, yapan: mert), yetkiHatasi);
    });

    test('Yetkisi geri alınan yönetici artık göremez', () {
      veriyiKoru();
      yazilim.yonetimEkibi.first.yetkiler.remove(yetkiIstatistikGor);
      expect(() => kulupIstatistikleri(yazilim, yapan: elif), yetkiHatasi);
    });
  });

  group('Sayılar', () {
    test('Örnek veriden doğru hesaplanır', () {
      veriyiKoru();
      KulupIstatistikleri s = kulupIstatistikleri(yazilim, yapan: mert);
      expect(s.toplamUye, 214);
      expect(s.listelenenUye, 5);
      expect(s.askidaUye, 1); // Burak
      expect(s.ekipSayisi, 2); // Mert + Elif
      expect(s.bekleyenBasvuru, 1); // Can
      expect(s.kabulBasvuru, 1);
      expect(yuzdeYazisi(s.kabulOrani), '%100');

      expect(s.yayindakiEtkinlik, 1); // Flutter Atölyesi
      expect(s.onayBekleyenEtkinlik, 1); // Hackathon
      expect(s.toplamKatilimci, 32);
      expect(yuzdeYazisi(s.ortalamaDoluluk), '%80');
      expect(s.gelmeOrani, isNull);
      expect(s.enCokKatilan.single.etkinlik, flutter);

      expect(s.duyuruSayisi, 1);
      expect(s.yorumSayisi, 2);
      expect(s.anketSayisi, 1);
      expect(s.toplamOy, 2);
    });

    test('Yönetim işlemleriyle birlikte güncellenir', () {
      veriyiKoru();
      // Başvuru reddi → kabul oranı yarıya iner
      Basvuru basvuru = basvurular.firstWhere(
        (b) => b.kulupAdi == yazilim.ad && b.durum == durumBeklemede,
      );
      basvuruyuSonuclandir(yazilim, basvuru, false, yapan: mert);

      // Yoklama → gelme oranı
      Katilim deniz1 = katilimBul(flutter, deniz.eposta)!;
      yoklamaAl(flutter, deniz1.kod, yapan: mert);
      int kesin =
          katilimlar.where((k) => k.etkinlik == flutter && k.durum == durumKatiliyor).length;

      // Yorum kaldırma
      Duyuru duyuru = kulubunDuyurulari(yazilim).first;
      yorumuKaldir(duyuru, duyuru.yorumlar.first, yapan: mert);

      KulupIstatistikleri s = kulupIstatistikleri(yazilim, yapan: mert);
      expect(s.retBasvuru, 1);
      expect(yuzdeYazisi(s.kabulOrani), '%50');
      expect(s.gelenKisi, 1);
      expect(s.yoklamaKaydi, kesin);
      expect(s.yorumSayisi, 1);
      expect(s.kaldirilanYorum, 1);
      expect(s.yonetimIslemi, greaterThanOrEqualTo(3));

      // İptal edilen etkinlik katılım sayılarından çıkar
      etkinligiIptalEt(flutter, 'Konuşmacı gelemiyor', yapan: mert);
      s = kulupIstatistikleri(yazilim, yapan: mert);
      expect(s.iptalEtkinlik, 1);
      expect(s.yayindakiEtkinlik, 0);
      expect(s.toplamKatilimci, 0);
      expect(s.ortalamaDoluluk, isNull);
    });
  });

  group('Ekranlar rolüne göre', () {
    testWidgets('Başkan istatistikleri görür; öğrenci göremez', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupIstatistikEkrani(kulup: yazilim)));
      expect(find.text('214'), findsOneWidget);
      expect(find.text('%80'), findsOneWidget);
      expect(find.text('Henüz yoklama alınmadı'), findsOneWidget);
      expect(find.text('Flutter Atölyesi'), findsOneWidget);

      aktifKullanici = deniz;
      await tester.pumpWidget(
        uygulamaIcinde(KulupIstatistikEkrani(kulup: yazilim, key: const ValueKey(2))),
      );
      expect(find.text('İstatistikleri görme yetkin yok'), findsOneWidget);
      expect(find.text('214'), findsNothing);
    });

    testWidgets('Panelde istatistik satırı yalnızca yetkisi olana görünür', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      expect(find.text('Kulüp istatistikleri'), findsOneWidget);

      yazilim.yonetimEkibi.first.yetkiler.remove(yetkiIstatistikGor);
      await tester.pumpWidget(
        uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim, key: const ValueKey(2))),
      );
      expect(find.text('Kulüp istatistikleri'), findsNothing);
    });
  });
}
