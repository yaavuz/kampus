// KULÜP YETKİ SİSTEMİ — AŞAMA 4: İÇERİK YÖNETİMİ TESTLERİ
// Kulüp duyurusu + anket, düzenleme / silme, yorum denetimi ve toplu bildirim farklı
// rollerle denenir. Kişiler: kulup_test_ortak.dart
//   (Elif Yazılım'da duyuru yayımlayabilir ama gönderi yönetemez, yorum denetleyemez,
//    toplu bildirim gönderemez; Deniz ve Can öğrenci; admin kulüp içeriğini yönetmez)
// Çalıştırmak için: flutter test test/icerik_yonetimi_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yonetim_ekrani.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_detay_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_olustur_ekrani.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/modul_d_duyurular/icerik_yonetimi.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'kulup_test_ortak.dart';

Matcher get yetkiHatasi => throwsA(isA<YetkiHatasi>());

Duyuru get hackathonDuyurusu =>
    duyurular.firstWhere((d) => d.baslik == 'Hackathon Takımları Kuruluyor');
Duyuru get sergiDuyurusu => duyurular.firstWhere((d) => d.baslik == 'Fotoğraf Sergisi Açılıyor');
Duyuru get resmiDuyuru => duyurular.firstWhere((d) => d.resmi);

DuyuruBilgisi bilgi({String? anketSorusu, List<String> secenekler = const []}) => DuyuruBilgisi(
      baslik: 'Haftalık toplantı',
      ozet: 'Perşembe 17:00 · Amfi 3',
      metin: 'Bu hafta Dart dilinde asenkron programlamayı konuşacağız.',
      anketSorusu: anketSorusu,
      anketSecenekleri: secenekler,
    );

void main() {
  group('Duyuru yayımlama', () {
    test('Yetkili yayımlar; kulübe bağlanır, kaydedilir ve bildirim gider', () {
      veriyiKoru();
      Duyuru duyuru = kulupDuyurusuYayimla(
        yazilim,
        bilgi(anketSorusu: 'Hangi gün uygun?', secenekler: ['Salı', 'Perşembe', '']),
        yapan: mert,
      );
      expect(duyurular.first, duyuru);
      expect(duyuru.kulupDuyurusu, isTrue);
      expect(duyuru.birim, yazilim.ad);
      expect(duyuru.anket!.secenekler, ['Salı', 'Perşembe']);
      expect(kulubunDuyurulari(yazilim), contains(duyuru));
      expect(kulupIslemGecmisi(yazilim).first.islem, islemDuyuruYayimlandi);
      expect(bildirimler.first.aciklama, contains('Haftalık toplantı'));

      // Elif'in "Duyuru yayımlama" yetkisi var
      expect(() => kulupDuyurusuYayimla(yazilim, bilgi(), yapan: elif), returnsNormally);
    });

    test('Yetkisiz kişi, başka kulüp ve admin yayımlayamaz', () {
      veriyiKoru();
      int sayi = duyurular.length;
      expect(() => kulupDuyurusuYayimla(yazilim, bilgi(), yapan: deniz), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
      expect(() => kulupDuyurusuYayimla(yazilim, bilgi(), yapan: admin), yetkiHatasi);
      expect(() => kulupDuyurusuYayimla(gezi, bilgi(), yapan: mert), yetkiHatasi);
      expect(duyurular.length, sayi);
    });

    test('Anket kuralları: soru, en az iki ve birbirinden farklı seçenek', () {
      veriyiKoru();
      expect(
        () => kulupDuyurusuYayimla(yazilim, bilgi(anketSorusu: 'Ne?', secenekler: ['A', 'B']),
            yapan: mert),
        yetkiHatasi,
      );
      expect(
        () => kulupDuyurusuYayimla(
            yazilim, bilgi(anketSorusu: 'Hangi gün uygun?', secenekler: ['Salı', '  ']),
            yapan: mert),
        yetkiHatasi,
      );
      expect(
        () => kulupDuyurusuYayimla(
            yazilim, bilgi(anketSorusu: 'Hangi gün uygun?', secenekler: ['Salı', 'salı']),
            yapan: mert),
        yetkiHatasi,
      );
    });
  });

  group('Düzenleme ve silme', () {
    test('Yalnızca "Gönderi yönetme" yetkisiyle ve kendi kulübünde', () {
      veriyiKoru();
      Duyuru duyuru = hackathonDuyurusu;
      expect(() => kulupDuyurusunuDuzenle(duyuru, bilgi(), yapan: elif), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);
      expect(() => kulupDuyurusunuSil(duyuru, yapan: elif), yetkiHatasi);
      expect(() => kulupDuyurusunuDuzenle(sergiDuyurusu, bilgi(), yapan: mert), yetkiHatasi);
      expect(() => kulupDuyurusunuSil(resmiDuyuru, yapan: admin), yetkiHatasi);

      kulupDuyurusunuDuzenle(duyuru, bilgi(), yapan: mert);
      expect(duyuru.baslik, 'Haftalık toplantı');
      expect(duyuru.duzenlendi, isTrue);
      expect(duyuru.anket, isNotNull); // anket korunur
      expect(kulupIslemGecmisi(yazilim).first.islem, islemDuyuruDuzenlendi);

      kulupDuyurusunuSil(duyuru, yapan: mert);
      expect(duyurular, isNot(contains(duyuru)));
      expect(kulupIslemGecmisi(yazilim).first.islem, islemDuyuruSilindi);
      expect(() => kulupDuyurusunuSil(duyuru, yapan: mert), yetkiHatasi);
    });
  });

  group('Anket', () {
    test('Herkes bir kez oy verir; kapanınca oy verilmez', () {
      veriyiKoru();
      Duyuru duyuru = hackathonDuyurusu;
      Anket anket = duyuru.anket!;
      anketeOyVer(duyuru, 1, yapan: deniz);
      expect(anket.oylar[deniz.eposta], 1);
      expect(anket.toplamOy, 3);
      expect(anket.oySayisi(0), 2);
      expect(() => anketeOyVer(duyuru, 0, yapan: deniz), yetkiHatasi); // ikinci oy
      expect(() => anketeOyVer(duyuru, 1, yapan: elif), yetkiHatasi); // zaten oy vermiş
      expect(() => anketeOyVer(duyuru, 7, yapan: can), yetkiHatasi);

      expect(() => anketiKapat(duyuru, yapan: elif), yetkiHatasi);
      anketiKapat(duyuru, yapan: mert);
      expect(anket.kapali, isTrue);
      expect(kulupIslemGecmisi(yazilim).first.ayrinti, contains('3 oy'));
      expect(() => anketeOyVer(duyuru, 0, yapan: can), yetkiHatasi);
      expect(() => anketiKapat(duyuru, yapan: mert), yetkiHatasi);
    });
  });

  group('Yorumlar', () {
    test('Kişi yorum yazar ve kendi yorumunu siler', () {
      veriyiKoru();
      Duyuru duyuru = hackathonDuyurusu;
      expect(() => yorumYap(duyuru, ' a ', yapan: can), yetkiHatasi);
      expect(() => yorumYap(resmiDuyuru, 'Teşekkürler', yapan: can), yetkiHatasi);
      Yorum yorum = yorumYap(duyuru, 'Ben de takım arıyorum', yapan: can);
      expect(duyuru.gorunurYorumlar.length, 3);
      expect(yorumuKaldirabilirMi(duyuru, yorum, can), isTrue);
      yorumuKaldir(duyuru, yorum, yapan: can);
      expect(duyuru.yorumlar, isNot(contains(yorum)));
    });

    test('Başkasının yorumunu yalnızca yorum denetleyicisi kaldırır', () {
      veriyiKoru();
      Duyuru duyuru = hackathonDuyurusu;
      Yorum zeynep = duyuru.yorumlar.first;
      expect(yorumuKaldirabilirMi(duyuru, zeynep, deniz), isFalse);
      expect(yorumuKaldirabilirMi(duyuru, zeynep, elif), isFalse);
      expect(yorumuKaldirabilirMi(duyuru, zeynep, mert), isTrue);
      expect(() => yorumuKaldir(duyuru, zeynep, yapan: deniz), yetkiHatasi);
      expect(() => yorumuKaldir(duyuru, zeynep, yapan: elif), yetkiHatasi);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemYetkisizDeneme);

      yorumuKaldir(duyuru, zeynep, yapan: mert);
      expect(zeynep.kaldirildi, isTrue);
      expect(duyuru.gorunurYorumlar.length, 1);
      expect(kulupIslemGecmisi(yazilim).first.ayrinti, contains('Zeynep Arslan'));
      expect(() => yorumuKaldir(duyuru, zeynep, yapan: mert), yetkiHatasi);
    });

    test('Yorumlar kapatılınca yeni yorum yazılamaz', () {
      veriyiKoru();
      Duyuru duyuru = hackathonDuyurusu;
      expect(() => yorumlariAcKapat(duyuru, false, yapan: elif), yetkiHatasi);
      yorumlariAcKapat(duyuru, false, yapan: mert);
      expect(() => yorumYap(duyuru, 'Merhaba herkese', yapan: deniz), yetkiHatasi);
      yorumlariAcKapat(duyuru, true, yapan: mert);
      expect(() => yorumYap(duyuru, 'Merhaba herkese', yapan: deniz), returnsNormally);
    });
  });

  group('Toplu bildirim', () {
    test('Yalnızca kulüp üyelerine gider; yetki ve günlük sınır var', () {
      veriyiKoru();
      expect(() => topluBildirimGonder(yazilim, 'Toplantı Amfi 3\'te', yapan: elif), yetkiHatasi);
      expect(() => topluBildirimGonder(yazilim, 'kısa', yapan: mert), yetkiHatasi);

      int sayi = topluBildirimGonder(yazilim, 'Toplantı Amfi 3\'te yapılacak', yapan: mert);
      expect(sayi, 2); // kayıtlı üyeler: Mert ve Elif
      Bildirim bildirim = bildirimler.first;
      expect(bildirimBanaMi(bildirim, elif), isTrue);
      expect(bildirimBanaMi(bildirim, deniz), isFalse);
      expect(kulupIslemGecmisi(yazilim).first.islem, islemTopluBildirim);

      topluBildirimGonder(yazilim, 'İkinci hatırlatma mesajı', yapan: mert);
      topluBildirimGonder(yazilim, 'Üçüncü hatırlatma mesajı', yapan: mert);
      expect(bugunkuTopluBildirimSayisi(yazilim), 3);
      expect(() => topluBildirimGonder(yazilim, 'Dördüncü hatırlatma', yapan: mert), yetkiHatasi);
    });

    test('Askıdaki üye toplu bildirim almaz', () {
      veriyiKoru();
      yazilim.uyeBilgileri['Elif Kaya'] = UyeBilgisi(
        askiBitis: DateTime(2026, 12, 30),
        askiNedeni: 'Test',
      );
      int sayi = topluBildirimGonder(yazilim, 'Toplantı Amfi 3\'te yapılacak', yapan: mert);
      expect(sayi, 1);
      expect(bildirimBanaMi(bildirimler.first, elif), isFalse);
    });
  });

  group('Ekranlar rolüne göre', () {
    testWidgets('Form: başkan anketli duyuru yayımlar', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await ustundeAc(tester, DuyuruOlusturEkrani(kulup: yazilim));
      expect(find.text('Yazılım ve Mobil Kulübü adına'), findsOneWidget);
      Finder alanlar = find.byType(TextFormField);
      await tester.enterText(alanlar.at(0), 'Haftalık toplantı');
      await tester.enterText(alanlar.at(1), 'Perşembe 17:00');
      await tester.enterText(alanlar.at(2), 'Bu hafta Dart dilinde asenkron programlama.');
      await tester.ensureVisible(find.text('Anket ekle'));
      await tester.tap(find.text('Anket ekle'));
      await tester.pumpAndSettle();
      alanlar = find.byType(TextFormField);
      await tester.enterText(alanlar.at(3), 'Hangi gün uygun?');
      await tester.enterText(alanlar.at(4), 'Salı');
      await tester.enterText(alanlar.at(5), 'Perşembe');
      await tester.ensureVisible(find.text('Yayımla'));
      await tester.tap(find.text('Yayımla'));
      await tester.pumpAndSettle();
      Duyuru yeni = duyurular.first;
      expect(yeni.baslik, 'Haftalık toplantı');
      expect(yeni.birim, yazilim.ad);
      expect(yeni.anket!.secenekler, ['Salı', 'Perşembe']);
    });

    testWidgets('Form: gönderi yönetme yetkisi olmayan düzenleyemez', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = elif;
      await tester.pumpWidget(
        uygulamaIcinde(DuyuruOlusturEkrani(duzenlenecek: hackathonDuyurusu)),
      );
      expect(find.text('Bu duyuruyu düzenleme yetkin yok'), findsOneWidget);
    });

    testWidgets('Öğrenci ankete oy verir ve yorum yazar; yönetim bölümünü görmez', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = can;
      await tester.pumpWidget(uygulamaIcinde(DuyuruDetayEkrani(duyuru: hackathonDuyurusu)));
      expect(find.text('Yorumlar · 2'), findsOneWidget);
      expect(find.text('Duyuru yönetimi'), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      await tester.ensureVisible(find.text('Kotlin'));
      await tester.tap(find.text('Kotlin'));
      await tester.pumpAndSettle();
      expect(find.text('3 oy · oy verdin'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Ben de katılmak istiyorum');
      await tester.ensureVisible(find.text('Gönder'));
      await tester.tap(find.text('Gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Yorumlar · 3'), findsOneWidget);
      expect(find.text('Ben de katılmak istiyorum'), findsOneWidget);
    });

    testWidgets('Başkan uygunsuz yorumu onaylayarak kaldırır', (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(DuyuruDetayEkrani(duyuru: hackathonDuyurusu)));
      expect(find.text('Duyuru yönetimi'), findsOneWidget);
      await tester.ensureVisible(find.byTooltip('Kaldır').first);
      await tester.tap(find.byTooltip('Kaldır').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaldır').last);
      await tester.pumpAndSettle();
      expect(find.text('Bu yorum kulüp yönetimince kaldırıldı'), findsOneWidget);
      expect(find.text('Yorumlar · 1'), findsOneWidget);
    });

    testWidgets('Panel: içerik bölümü yetkiye göre; başkan üyelere bildirim gönderir',
        (tester) async {
      buyukEkran(tester);
      veriyiKoru();
      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim)));
      expect(find.text('Duyuru yayımla'), findsOneWidget);
      expect(find.text('Üyelere bildirim gönder'), findsNothing);

      aktifKullanici = mert;
      await tester.pumpWidget(
        uygulamaIcinde(KulupYonetimEkrani(kulup: yazilim, key: const ValueKey(2))),
      );
      await tester.ensureVisible(find.text('Üyelere bildirim gönder'));
      await tester.tap(find.text('Üyelere bildirim gönder'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).last, 'Toplantı Amfi 3\'te yapılacak');
      await tester.tap(find.text('Gönder').last);
      await tester.pumpAndSettle();
      expect(find.text('Bildirim 2 üyeye gönderildi'), findsOneWidget);
      expect(bugunkuTopluBildirimSayisi(yazilim), 1);
    });
  });
}
