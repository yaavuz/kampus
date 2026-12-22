// KULÜP YETKİ SİSTEMİ — AŞAMA 2: ÜYELİK VE YÖNETİM EKİBİ TESTLERİ
// Kurallar önce doğrudan (arayüzden bağımsız), sonra ekranlarla farklı rollerle denenir.
// Kişiler ve veri geri alma: kulup_test_ortak.dart
// Çalıştırmak için: flutter test test/kulup_uyelik_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/basvuru_degerlendirme_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_detay_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_profili_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yonetim_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/uye_yonetimi_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/baskanlik_onay_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_bilesenleri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'kulup_test_ortak.dart';

Matcher get yetkiHatasi => throwsA(isA<YetkiHatasi>());

Basvuru yeniBasvuru(Kulup kulup, Kullanici kullanici) => Basvuru(
      kulupAdi: kulup.ad,
      adSoyad: kullanici.adSoyad,
      ogrenciNo: kullanici.ogrenciNo,
      bolum: kullanici.bolum,
      neden: 'Kulübün etkinliklerine katılmak istiyorum.',
      durum: durumBeklemede,
      tarih: '24 Kasım',
      basvuranEposta: kullanici.eposta,
    );

void main() {
  group('Üyelik başvurusu kuralları', () {
    test('Üye, bekleyen başvurusu olan ve alım kapalıyken başvuru yapılamaz', () {
      veriyiKoru();
      expect(() => uyelikBasvurusuYap(yazilim, yeniBasvuru(yazilim, elif), yapan: elif),
          yetkiHatasi); // zaten üye
      expect(() => uyelikBasvurusuYap(yazilim, yeniBasvuru(yazilim, can), yapan: can), yetkiHatasi);
      fotograf.uyelikAcik = false;
      expect(() => uyelikBasvurusuYap(fotograf, yeniBasvuru(fotograf, deniz), yapan: deniz),
          yetkiHatasi);
      // Başkasının adına başvuru yapılamaz
      expect(() => uyelikBasvurusuYap(fotograf, yeniBasvuru(fotograf, can), yapan: deniz),
          yetkiHatasi);
    });

    test('Otomatik onayda başvuru hemen kabul edilir ve kaydedilir', () {
      veriyiKoru();
      fotograf.otomatikOnay = true;
      int sayi = fotograf.uyeSayisi;
      String durum = uyelikBasvurusuYap(fotograf, yeniBasvuru(fotograf, can), yapan: can);
      expect(durum, durumKabul);
      expect(kulupUyesiMi(fotograf, can), isTrue);
      expect(fotograf.uyeSayisi, sayi + 1);
      expect(kulupIslemGecmisi(fotograf).first.islem, islemOtomatikOnay);
    });

    test('Başvuruya not eklenir; ret nedeni öğrenciye bildirimle gider', () {
      veriyiKoru();
      Basvuru basvuru = bekleyenBasvuru(yazilim);
      basvuruNotuEkle(yazilim, basvuru, 'Mülakata çağrılacak', yapan: elif);
      expect(basvuru.yoneticiNotu, 'Mülakata çağrılacak');
      expect(() => basvuruNotuEkle(yazilim, basvuru, 'x', yapan: deniz), yetkiHatasi);

      basvuruyuSonuclandir(yazilim, basvuru, false, not: 'Kontenjan doldu', yapan: mert);
      expect(bildirimler.first.aciklama, contains('Kontenjan doldu'));
    });
  });

  group('Üye yönetimi kuralları', () {
    test('Başkan görev verir; yetkisi olmayan yardımcı veremez ve denemesi kaydedilir', () {
      veriyiKoru();
      uyeGoreviBelirle(yazilim, 'Zeynep Arslan', 'Sayman', yapan: mert);
      expect(uyeBilgisi(yazilim, 'Zeynep Arslan').gorev, 'Sayman');
      expect(() => uyeGoreviBelirle(yazilim, 'Zeynep Arslan', 'X', yapan: elif), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
      expect(() => uyeGoreviBelirle(yazilim, 'Olmayan Kişi', 'X', yapan: mert), yetkiHatasi);
    });

    test('Askıya alma ve kaldırma; yönetici ve kendisi askıya alınamaz', () {
      veriyiKoru();
      uyeyiAskiyaAl(yazilim, 'Zeynep Arslan', 7, 'Kural ihlali', yapan: mert);
      expect(uyeBilgisi(yazilim, 'Zeynep Arslan').askida, isTrue);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemUyeAskiya);
      askiyiKaldir(yazilim, 'Zeynep Arslan', yapan: mert);
      expect(uyeBilgisi(yazilim, 'Zeynep Arslan').askida, isFalse);

      expect(() => uyeyiAskiyaAl(yazilim, 'Elif Kaya', 7, '', yapan: mert), yetkiHatasi);
      expect(() => uyeyiAskiyaAl(yazilim, 'Mert Aydın', 7, '', yapan: mert), yetkiHatasi);
      expect(() => uyeyiAskiyaAl(yazilim, 'Zeynep Arslan', 0, '', yapan: mert), yetkiHatasi);
      expect(() => uyeyiAskiyaAl(yazilim, 'Zeynep Arslan', 7, '', yapan: elif), yetkiHatasi);
    });

    test('Üye çıkarılır; yönetici, kendisi ve başka kulübün üyesi çıkarılamaz', () {
      veriyiKoru();
      int sayi = yazilim.uyeSayisi;
      uyeyiCikar(yazilim, 'Zeynep Arslan', yapan: mert);
      expect(yazilim.uyeler.contains('Zeynep Arslan'), isFalse);
      expect(yazilim.uyeSayisi, sayi - 1);
      expect(kulupIslemGecmisi(yazilim).first.ayrinti, 'Zeynep Arslan');

      expect(() => uyeyiCikar(yazilim, 'Elif Kaya', yapan: mert), yetkiHatasi);
      expect(() => uyeyiCikar(yazilim, 'Mert Aydın', yapan: mert), yetkiHatasi);
      expect(() => uyeyiCikar(gezi, 'Elif Kaya', yapan: mert), yetkiHatasi);
      expect(gezi.uyeler.contains('Elif Kaya'), isTrue);
    });

    test('Davet: kayıtlı kişiye bir kez gönderilir, yalnızca davet edilen yanıtlar', () {
      veriyiKoru();
      uyeDavetEt(yazilim, deniz.eposta, yapan: mert);
      KulupDaveti davet = bekleyenDavet(yazilim, deniz)!;
      expect(() => uyeDavetEt(yazilim, deniz.eposta, yapan: mert), yetkiHatasi); // tekrar
      expect(() => uyeDavetEt(yazilim, elif.eposta, yapan: mert), yetkiHatasi); // zaten üye
      expect(() => uyeDavetEt(yazilim, 'yok@kampus360.edu.tr', yapan: mert), yetkiHatasi);
      expect(() => uyeDavetEt(yazilim, can.eposta, yapan: elif), yetkiHatasi); // yetkisi yok

      expect(() => davetiYanitla(yazilim, davet, true, yapan: can), yetkiHatasi);
      davetiYanitla(yazilim, davet, true, yapan: deniz);
      expect(kulupUyesiMi(yazilim, deniz), isTrue);
      expect(() => davetiYanitla(yazilim, davet, true, yapan: deniz), yetkiHatasi);
    });

    test('Yönetim ekibine yalnızca kulüp üyesi eklenir', () {
      veriyiKoru();
      expect(() => yoneticiEkle(yazilim, can.eposta, 'Sayman', {}, yapan: mert), yetkiHatasi);
      yazilim.uyeler.add(can.adSoyad);
      yoneticiEkle(yazilim, can.eposta, 'Sayman', {yetkiUyeYonet}, yapan: mert);
      expect(kulupYetkisiVarMi(yazilim, yetkiUyeYonet, can), isTrue);
    });
  });

  group('Kulüp profili kuralları', () {
    test('Ad değişince başvuru, etkinlik ve işlem geçmişi yeni ada taşınır', () {
      veriyiKoru();
      Basvuru basvuru = bekleyenBasvuru(yazilim);
      Etkinlik etkinlik = etkinlikler.firstWhere((e) => e.duzenleyen == yazilim.ad);
      Kulup kulup = yazilim;
      kulupProfiliniGuncelle(
        kulup,
        ad: 'Yazılım Kulübü',
        kategori: 'Teknoloji',
        aciklama: kulup.aciklama,
        toplanti: kulup.toplanti,
        yer: kulup.yer,
        eposta: kulup.eposta,
        instagram: kulup.instagram,
        uyelikAcik: false,
        otomatikOnay: true,
        yapan: mert,
      );
      expect(kulup.ad, 'Yazılım Kulübü');
      expect(basvuru.kulupAdi, 'Yazılım Kulübü');
      expect(etkinlik.duzenleyen, 'Yazılım Kulübü');
      expect(kulupIslemGecmisi(kulup).first.islem, islemProfilGuncellendi);
      expect(kulup.otomatikOnay, isFalse); // alım kapalıyken otomatik onay olmaz
      // Yetkiler yeni adla çalışmaya devam eder
      expect(kulupBaskaniMi(kulup, mert), isTrue);
    });

    test('Yetkisiz düzenleme ve başka kulübün adını alma reddedilir', () {
      veriyiKoru();
      Kulup kulup = yazilim;
      void guncelle(String ad, Kullanici yapan) => kulupProfiliniGuncelle(
            kulup,
            ad: ad,
            kategori: kulup.kategori,
            aciklama: kulup.aciklama,
            toplanti: kulup.toplanti,
            yer: kulup.yer,
            eposta: '',
            instagram: '',
            uyelikAcik: true,
            otomatikOnay: false,
            yapan: yapan,
          );
      expect(() => guncelle(kulup.ad, elif), yetkiHatasi);
      expect(() => guncelle(kulup.ad, deniz), yetkiHatasi);
      expect(() => guncelle('Fotoğrafçılık Kulübü', mert), yetkiHatasi);
      expect(() => guncelle('AB', mert), yetkiHatasi);
    });
  });

  group('Başkanlık devri', () {
    test('Talep başkanlığı değiştirmez; yalnızca admin onaylar', () {
      veriyiKoru();
      expect(() => baskanlikDevriTalebi(yazilim, elif.eposta, 'Mezun oluyorum', yapan: elif),
          yetkiHatasi); // yardımcı talep edemez
      expect(() => baskanlikDevriTalebi(yazilim, can.eposta, 'Mezun oluyorum', yapan: mert),
          yetkiHatasi); // üye değil
      expect(() => baskanlikDevriTalebi(yazilim, elif.eposta, 'kısa', yapan: mert), yetkiHatasi);

      baskanlikDevriTalebi(yazilim, elif.eposta, 'Mezun oluyorum, Elif devralacak', yapan: mert);
      BaskanlikTalebi talep = bekleyenBaskanlikTalebi(yazilim)!;
      expect(yazilim.baskanEposta, mert.eposta); // hâlâ Mert
      expect(() => baskanlikDevriTalebi(yazilim, elif.eposta, 'İkinci talep deneme', yapan: mert),
          yetkiHatasi);

      // Başkan ya da öğrenci kendi talebini onaylayamaz
      expect(() => baskanlikTalebiniSonuclandir(talep, true, yapan: mert), yetkiHatasi);
      expect(() => baskanlikTalebiniSonuclandir(talep, true, yapan: elif), yetkiHatasi);
      expect(yazilim.baskanEposta, mert.eposta);

      baskanlikTalebiniSonuclandir(talep, true, yapan: admin);
      expect(yazilim.baskanEposta, elif.eposta);
      expect(kulupYetkileri(yazilim, elif), tumYetkiler.toSet());
      expect(kulupYetkileri(yazilim, mert), isEmpty);
      expect(kulupUyesiMi(yazilim, mert), isTrue); // üye olarak kalır
      expect(ekipUyesi(yazilim, elif.eposta), isNull); // ekipten başkanlığa geçti
      expect(elif.rol, rolKulupYoneticisi);
      expect(mert.rol, rolOgrenci);
      expect(talep.durum, talepOnay);
    });

    test('Reddedilen talepte başkan değişmez', () {
      veriyiKoru();
      baskanlikDevriTalebi(yazilim, elif.eposta, 'Mezun oluyorum, Elif devralacak', yapan: mert);
      BaskanlikTalebi talep = bekleyenBaskanlikTalebi(yazilim)!;
      baskanlikTalebiniSonuclandir(talep, false, yapan: admin);
      expect(yazilim.baskanEposta, mert.eposta);
      expect(talep.durum, talepRet);
      expect(() => baskanlikTalebiniSonuclandir(talep, true, yapan: admin), yetkiHatasi);
    });

    test('Başkanı olmayan kulübe yalnızca admin, üyelerden başkan atar', () {
      veriyiKoru();
      expect(gezi.baskanEposta, isNull);
      expect(() => baskanAta(gezi, elif.eposta, yapan: mert), yetkiHatasi);
      expect(() => baskanAta(gezi, can.eposta, yapan: admin), yetkiHatasi); // üye değil
      expect(() => baskanAta(yazilim, elif.eposta, yapan: admin), yetkiHatasi); // başkanı var
      baskanAta(gezi, elif.eposta, yapan: admin);
      expect(kulupBaskaniMi(gezi, elif), isTrue);
      expect(kulupYetkileri(gezi, mert), isEmpty);
    });

    test('Profilde e-posta değişince başkanlık ve ekip bağı korunur', () {
      veriyiKoru();
      String eski = elif.eposta;
      addTearDown(() {
        profilBaglantilariniGuncelle(
            eskiEposta: 'elif.kaya@kampus360.edu.tr',
            yeniEposta: eski,
            eskiAd: elif.adSoyad,
            yeniAd: elif.adSoyad);
      });
      Kullanici e = elif;
      e.eposta = 'elif.kaya@kampus360.edu.tr';
      profilBaglantilariniGuncelle(
          eskiEposta: eski, yeniEposta: e.eposta, eskiAd: e.adSoyad, yeniAd: e.adSoyad);
      expect(kulupYetkisiVarMi(yazilim, yetkiUyeBasvuruOnayla, e), isTrue);
      e.eposta = eski;
    });
  });

  group('Ekranlar rolüne göre', () {
    testWidgets('Kulüp detayı: üye, bekleyen başvuru, kapalı alım ve davet', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      Future<void> ac(Kullanici kullanici, Kulup kulup) async {
        aktifKullanici = kullanici;
        await tester.pumpWidget(uygulamaIcinde(KulupDetayEkrani(kulup: kulup, key: UniqueKey())));
        await tester.pumpAndSettle();
      }

      await ac(elif, yazilim);
      expect(find.text('Bu kulübün üyesisin'), findsOneWidget);
      expect(find.text('Üyelik başvurusu yap'), findsNothing);
      await ac(can, yazilim);
      expect(find.text('Başvurun değerlendiriliyor'), findsOneWidget);
      await ac(deniz, yazilim);
      expect(find.text('Üyelik başvurusu yap'), findsOneWidget);

      yazilim.uyelikAcik = false;
      await ac(deniz, yazilim);
      expect(find.text('Üye alımı şu an kapalı'), findsOneWidget);

      uyeDavetEt(yazilim, deniz.eposta, yapan: mert);
      await ac(deniz, yazilim);
      await tester.tap(find.text('Daveti kabul et'));
      await tester.pumpAndSettle();
      expect(find.text('Bu kulübün üyesisin'), findsOneWidget);
      expect(kulupUyesiMi(yazilim, deniz), isTrue);
    });

    testWidgets('Üyeler: arama, onaylı çıkarma; yardımcı yalnızca görür', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(UyeYonetimiEkrani(kulup: yazilim)));
      expect(find.text('Zeynep Arslan'), findsOneWidget);
      expect(find.text('Askıda'), findsWidgets); // Burak Şahin askıda (+ filtre)

      await tester.enterText(find.byType(TextField).first, 'sosyal');
      await tester.pump();
      expect(find.text('Selin Aksoy'), findsOneWidget);
      expect(find.text('Zeynep Arslan'), findsNothing);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.pump();

      await tester.tap(find.text('Zeynep Arslan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kulüpten çıkar'));
      await tester.pumpAndSettle();
      // Onay penceresi
      await tester.tap(find.text('Kulüpten çıkar').last);
      await tester.pumpAndSettle();
      expect(yazilim.uyeler.contains('Zeynep Arslan'), isFalse);
      expect(find.text('Zeynep Arslan'), findsNothing);

      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(UyeYonetimiEkrani(kulup: yazilim, key: UniqueKey())));
      expect(find.text('Üye davet et'), findsNothing);
      await tester.tap(find.text('Selin Aksoy'));
      await tester.pumpAndSettle();
      expect(find.text('İşlem yetkin yok'), findsOneWidget);

      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(UyeYonetimiEkrani(kulup: yazilim, key: UniqueKey())));
      expect(find.text('Bu kulübün üyelerini yönetme yetkin yok'), findsOneWidget);
    });

    testWidgets('Panel: başkan yetkiyle yönetici ekler; yardımcı ekibi düzenleyemez',
        (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      yazilim.uyeler.add(can.adSoyad);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      await tester.tap(find.text('Yönetici ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Can Demir'));
      await tester.tap(find.text('Genel sekreter'));
      await tester.pump();
      // Başkana özel yetkiler listede yok
      expect(find.text('Yetki verme'), findsNothing);
      await tester.ensureVisible(find.text('Etkinlik yönetme'));
      await tester.tap(find.text('Etkinlik yönetme'));
      await tester.pump();
      await tester.ensureVisible(find.text('Ekibe ekle'));
      await tester.tap(find.text('Ekibe ekle'));
      await tester.pumpAndSettle();
      KulupYonetici yeni = ekipUyesi(yazilim, can.eposta)!;
      expect(yeni.gorev, 'Genel sekreter');
      expect(yeni.yetkiler, {yetkiEtkinlikYonet});
      expect(find.text('Can Demir'), findsOneWidget); // ekip listesinde

      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim, key: UniqueKey())));
      expect(find.text('Yönetici ekle'), findsNothing);
      expect(find.text('Kulüp profili'), findsNothing);
      expect(find.text('Başkanlık devri talebi'), findsNothing);
      await tester.pumpWidget(uygulamaIcinde(KulupProfiliEkrani(kulup: yazilim)));
      expect(find.text('Kulüp profilini düzenleme yetkin yok'), findsOneWidget);
    });

    testWidgets('Kulüp profili: alım kapatılıp kaydedilir', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupProfiliEkrani(kulup: yazilim)));
      await tester.ensureVisible(find.text('Üye alımı açık'));
      await tester.tap(find.text('Üye alımı açık'));
      await tester.pump();
      expect(find.text('Otomatik onay'), findsNothing);
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(yazilim.uyelikAcik, isFalse);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemProfilGuncellendi);
    });

    testWidgets('Başvurular: ret nedeni sorulur ve öğrenciye bildirilir', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = elif;
      Basvuru basvuru = bekleyenBasvuru(yazilim);
      await tester.pumpWidget(uygulamaIcinde(BasvuruDegerlendirmeEkrani(kulup: yazilim)));
      await tester.tap(find.text('Reddet').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Bu dönem kontenjan doldu');
      await tester.tap(find.text('Başvuruyu reddet'));
      await tester.pumpAndSettle();
      expect(basvuru.durum, durumRet);
      expect(bildirimler.first.aciklama, contains('kontenjan doldu'));
      await tester.tap(find.textContaining('Sonuçlanan'));
      await tester.pumpAndSettle();
      expect(find.text('Bu dönem kontenjan doldu'), findsOneWidget);
    });

    testWidgets('Başkanlık devri arayüzden talep edilir, admin onaylar', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      await tester.ensureVisible(find.text('Başkanlık devri talebi'));
      await tester.tap(find.text('Başkanlık devri talebi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Elif Kaya').last);
      await tester.enterText(find.byType(TextFormField).last, 'Mezun oluyorum, Elif devralacak');
      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Talebi gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Devir talebi onay bekliyor'), findsOneWidget);
      expect(yazilim.baskanEposta, mert.eposta);

      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(const BaskanlikOnayEkrani()));
      expect(find.text('Bu sayfa üniversite yönetimine açık'), findsOneWidget);

      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(const BaskanlikOnayEkrani(key: ValueKey(2))));
      expect(find.text('Mert Aydın → Elif Kaya'), findsOneWidget);
      await tester.tap(find.text('Onayla'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Onayla').last);
      await tester.pumpAndSettle();
      expect(yazilim.baskanEposta, elif.eposta);
      expect(find.text('Başkan: Elif Kaya'), findsOneWidget);
    });
  });
}
