// KULÜP YETKİ SİSTEMİ TESTLERİ
// Aynı işlemler farklı rollerle denenir (kişiler: kulup_test_ortak.dart):
//   Mert Aydın  → Yazılım ve Mobil Kulübü başkanı (tam yetki), Gezi kulübünde sıradan üye
//   Elif Kaya   → Yazılım kulübünde başkan yardımcısı (sınırlı yetki)
//   Deniz Yaman → öğrenci (yönetim yetkisi yok)
//   Admin       → üniversite yönetimi (kulüp içi yönetim yetkisi yok)
// Çalıştırmak için: flutter test test/kulup_yetki_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/basvuru_degerlendirme_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_detay_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yonetim_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_listesi_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_olustur_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilimci_listesi_ekrani.dart';
import 'package:kampus360/ortak/kayit_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'kulup_test_ortak.dart';

void main() {
  group('Yetki sorguları', () {
    test('Başkan kendi kulübünde 15 yetkinin hepsine sahip', () {
      expect(tumYetkiler.length, 15);
      expect(kulupYetkileri(yazilim, mert), tumYetkiler.toSet());
      expect(kulupGorevi(yazilim, mert), 'Kulüp başkanı');
    });

    test('Başkanın yetkisi başka kulübe geçmez (üyesi olduğu kulüpte bile)', () {
      expect(gezi.uyeler.contains('Mert Aydın'), isTrue);
      expect(kulupYetkileri(gezi, mert), isEmpty);
      expect(kulupYoneticisiMi(fotograf, mert), isFalse);
      expect(yonetilenKulupler(kullanici: mert), [yazilim]);
    });

    test('Başkan yardımcısı yalnızca verilen yetkilere sahip', () {
      expect(kulupYetkisiVarMi(yazilim, yetkiUyeBasvuruOnayla, elif), isTrue);
      expect(kulupYetkisiVarMi(yazilim, yetkiEtkinlikYonet, elif), isFalse);
      expect(kulupYetkisiVarMi(yazilim, yetkiYetkiAta, elif), isFalse);
      expect(islemGecmisiniGorebilirMi(yazilim, elif), isFalse);
    });

    test('Öğrenci ve üniversite admininin kulüp içi yetkisi yok', () {
      for (Kulup kulup in kulupler) {
        expect(kulupYetkileri(kulup, deniz), isEmpty);
        expect(kulupYetkileri(kulup, admin), isEmpty);
      }
      expect(etkinligiYonetebilirMi('Yazılım ve Mobil Kulübü', deniz), isFalse);
      expect(etkinligiYonetebilirMi('Yazılım ve Mobil Kulübü', mert), isTrue);
      expect(etkinligiYonetebilirMi('Gezi ve Kültür Kulübü', mert), isFalse);
    });
  });

  group('Yönetim işlemleri (asıl kontrol arayüzden bağımsız)', () {
    test('Başkan kendi kulübünün başvurusunu kabul eder; kayıt ve bildirim oluşur', () {
      veriyiKoru();
      Basvuru basvuru = bekleyenBasvuru(yazilim);
      int uye = yazilim.uyeSayisi;
      basvuruyuSonuclandir(yazilim, basvuru, true, yapan: mert);
      expect(basvuru.durum, durumKabul);
      expect(yazilim.uyeSayisi, uye + 1);
      IslemKaydi kayit = islemGecmisi.first;
      expect(kayit.islem, islemBasvuruKabul);
      expect(kayit.yapanEposta, mert.eposta);
      expect(kayit.kulupAdi, yazilim.ad);
      expect(kayit.ayrinti, basvuru.adSoyad);
    });

    test('Başka kulübün başvurusu sonuçlandırılamaz, deneme kaydedilir', () {
      veriyiKoru();
      Basvuru digerKulup = bekleyenBasvuru(kulupBul('Dağcılık ve Doğa Sporları')!);
      // 1) Kendi kulübünün yetkisiyle başka kulübün başvurusu
      expect(
        () => basvuruyuSonuclandir(yazilim, digerKulup, true, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      // 2) Yönetmediği kulübün adına
      expect(
        () => basvuruyuSonuclandir(
          kulupBul('Dağcılık ve Doğa Sporları')!,
          digerKulup,
          true,
          yapan: mert,
        ),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(digerKulup.durum, durumBeklemede);
      expect(islemGecmisi.first.islem, islemYetkisizDeneme);
    });

    test('Öğrenci ve admin başvuru kararı veremez', () {
      veriyiKoru();
      Basvuru basvuru = bekleyenBasvuru(yazilim);
      for (Kullanici yapan in [deniz, admin]) {
        expect(
          () => basvuruyuSonuclandir(yazilim, basvuru, false, yapan: yapan),
          throwsA(isA<YetkiHatasi>()),
        );
      }
      expect(basvuru.durum, durumBeklemede);
    });

    test('Başkan yardımcısı başvuruyu onaylar ama ekip kuramaz', () {
      veriyiKoru();
      basvuruyuSonuclandir(yazilim, bekleyenBasvuru(yazilim), false, yapan: elif);
      expect(islemGecmisi.first.islem, islemBasvuruRet);
      expect(
        () => yoneticiEkle(yazilim, can.eposta, 'Etkinlik sorumlusu', {}, yapan: elif),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(ekipUyesi(yazilim, can.eposta), isNull);
    });

    test('Başkan yönetici ekler, yetkisini günceller ve çıkarır', () {
      veriyiKoru();
      yazilim.uyeler.add(can.adSoyad); // yönetici olmak için önce üye olmalı
      yoneticiEkle(yazilim, can.eposta, 'Etkinlik sorumlusu', {yetkiEtkinlikYonet}, yapan: mert);
      expect(kulupYetkisiVarMi(yazilim, yetkiEtkinlikYonet, can), isTrue);
      expect(islemGecmisi.first.islem, islemYoneticiEklendi);

      yoneticiyiGuncelle(
        yazilim,
        can.eposta,
        {yetkiEtkinlikYonet, yetkiEtkinlikIptal},
        yapan: mert,
      );
      expect(kulupYetkileri(yazilim, can), {yetkiEtkinlikYonet, yetkiEtkinlikIptal});

      yoneticiCikar(yazilim, can.eposta, yapan: mert);
      expect(kulupYetkileri(yazilim, can), isEmpty);
      expect(islemGecmisi.first.islem, islemYoneticiCikarildi);
    });

    test('Başkana özel yetkiler (ekip ve yetki verme) kimseye verilemez', () {
      veriyiKoru();
      yazilim.uyeler.add(can.adSoyad);
      for (String yetki in devredilemezYetkiler) {
        expect(
          () => yoneticiEkle(yazilim, can.eposta, 'Yardımcı', {yetki}, yapan: mert),
          throwsA(isA<YetkiHatasi>()),
        );
      }
      expect(ekipUyesi(yazilim, can.eposta), isNull);
    });

    test('Başkan devredilemez, kendi yetkisini ya da başkanı değiştiremez', () {
      veriyiKoru();
      expect(
        () => yoneticiCikar(yazilim, mert.eposta, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(
        () => yoneticiyiGuncelle(yazilim, mert.eposta, {}, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(
        () => yoneticiEkle(yazilim, mert.eposta, 'Üye', {}, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(yazilim.baskanEposta, mert.eposta);
    });

    test('Başka kulübün ekibine yönetici eklenemez', () {
      veriyiKoru();
      expect(
        () => yoneticiEkle(gezi, can.eposta, 'Yardımcı', {}, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(gezi.yonetimEkibi, isEmpty);
      expect(kulupIslemGecmisi(gezi).first.islem, islemYetkisizDeneme);
    });

    test('Tanımsız yetki ve kayıtsız kullanıcı reddedilir', () {
      veriyiKoru();
      expect(
        () => yoneticiEkle(yazilim, can.eposta, 'X', {'delete_university'}, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      expect(
        () => yoneticiEkle(yazilim, 'yok@kampus360.edu.tr', 'X', {}, yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
    });
  });

  group('Ekranlar rolüne göre', () {
    testWidgets('Kulübü yönet butonu yalnızca o kulübün yöneticisine görünür', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      Map<Kullanici, bool> beklenen = {mert: true, elif: true, deniz: false, admin: false};
      for (MapEntry<Kullanici, bool> durum in beklenen.entries) {
        aktifKullanici = durum.key;
        await tester.pumpWidget(uygulamaIcinde(KulupDetayEkrani(kulup: yazilim)));
        await tester.pumpAndSettle();
        expect(find.text('Kulübü yönet'), durum.value ? findsOneWidget : findsNothing,
            reason: durum.key.adSoyad);
      }
      // Başkan başka kulüpte buton görmez
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupDetayEkrani(kulup: gezi)));
      await tester.pumpAndSettle();
      expect(find.text('Kulübü yönet'), findsNothing);
    });

    testWidgets('Panel: başkan işlem geçmişini görür, yardımcı görmez', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      expect(find.text('Tam yetki'), findsOneWidget);
      expect(find.text('Üyelik başvuruları'), findsOneWidget);
      expect(find.text('İşlem geçmişi'), findsOneWidget);
      expect(find.text('Elif Kaya'), findsOneWidget); // yönetim ekibi

      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      expect(find.text('3 yetki'), findsWidgets);
      expect(find.text('Üyelik başvuruları'), findsOneWidget);
      expect(find.text('İşlem geçmişi'), findsNothing);
    });

    testWidgets('Panel: bekleyen başvuru sayısı yalnızca başvuru yetkisi olana', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      expect(find.text('bekleyen başvuru'), findsOneWidget);
      expect(find.text('${yazilim.uyeSayisi}'), findsOneWidget);

      yazilim.yonetimEkibi.firstWhere((y) => y.eposta == elif.eposta).yetkiler
        ..remove(yetkiUyeBasvuruOnayla)
        ..add(yetkiIstatistikGor);
      aktifKullanici = elif;
      await tester
          .pumpWidget(uygulamaIcinde(KulupYonetimEkrani(key: const ValueKey(2), kulup: yazilim)));
      expect(find.text('bekleyen başvuru'), findsNothing);
      expect(find.text('üye'), findsOneWidget);
      expect(find.text('Üyelik başvuruları'), findsNothing);
    });

    testWidgets('Panel ve başvurular doğrudan açılsa bile yetkisize kilitli', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      expect(find.text('Bu kulübü yönetme yetkin yok'), findsOneWidget);
      await tester.pumpWidget(uygulamaIcinde(BasvuruDegerlendirmeEkrani(kulup: yazilim)));
      expect(find.text('Bu kulübün başvurularını görme yetkin yok'), findsOneWidget);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(BasvuruDegerlendirmeEkrani(kulup: gezi)));
      expect(find.text('Bu kulübün başvurularını görme yetkin yok'), findsOneWidget);
    });

    testWidgets('Başvuru kabulü panelden yapılır ve işlem geçmişine düşer', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      Basvuru basvuru = bekleyenBasvuru(yazilim);
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      await tester.tap(find.text('Üyelik başvuruları'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kabul et').first);
      await tester.pumpAndSettle();
      expect(basvuru.durum, durumKabul);
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();
      expect(find.text(islemBasvuruKabul), findsOneWidget);
    });

    testWidgets(
        'Etkinlik oluşturma: + butonu ve form yetkili kulüp yöneticisine ve doğrulanmış öğrenciye',
        (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      for (Kullanici kullanici in [can, admin, elif]) {
        aktifKullanici = kullanici;
        await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani())));
        expect(find.byType(FloatingActionButton), findsNothing, reason: kullanici.adSoyad);
      }
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani())));
      expect(find.byType(FloatingActionButton), findsOneWidget);

      await tester.pumpWidget(uygulamaIcinde(const EtkinlikOlusturEkrani()));
      expect(find.text('Yazılım ve Mobil Kulübü adına'), findsOneWidget);
      aktifKullanici = can; // doğrulanmamış, kulüp yetkisi yok
      await tester.pumpWidget(uygulamaIcinde(const EtkinlikOlusturEkrani(key: ValueKey(2))));
      expect(find.text('Etkinlik oluşturma yetkin yok'), findsOneWidget);

      // Doğrulanmış öğrenci kendi adına etkinlik açabilir
      aktifKullanici = deniz;
      await tester.pumpWidget(
          uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani(key: ValueKey(3)))));
      expect(find.byType(FloatingActionButton), findsOneWidget);
      await tester.pumpWidget(uygulamaIcinde(const EtkinlikOlusturEkrani(key: ValueKey(4))));
      expect(find.text('Kendi adına'), findsOneWidget);
    });

    testWidgets('Katılımcı listesi yalnızca düzenleyen kulübün yöneticisine', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      Etkinlik yazilimEtkinligi =
          etkinlikler.firstWhere((e) => e.duzenleyen == 'Yazılım ve Mobil Kulübü');
      Etkinlik geziEtkinligi =
          etkinlikler.firstWhere((e) => e.duzenleyen == 'Gezi ve Kültür Kulübü');

      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: yazilimEtkinligi)));
      expect(find.text('Katılımcı listesi'), findsOneWidget);
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: geziEtkinligi)));
      expect(find.text('Katılımcı listesi'), findsNothing);
      await tester.pumpWidget(uygulamaIcinde(KatilimciListesiEkrani(etkinlik: geziEtkinligi)));
      expect(find.text('Katılımcı listesini görme yetkin yok'), findsOneWidget);

      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: yazilimEtkinligi)));
      expect(find.text('Katılımcı listesi'), findsNothing);
    });

    testWidgets('Kayıt: rol seçilemez, yeni hesap öğrenci olarak açılır', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const KayitEkrani()));
      expect(find.text('Kulüp Yöneticisi'), findsNothing);
      expect(find.text('Öğrenci hesabı oluşturuyorsun'), findsOneWidget);
    });
  });
}
