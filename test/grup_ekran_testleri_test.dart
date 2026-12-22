// GRUP EKRAN TESTLERİ (Modül L, Faz 9)
// Keşfet → Gruplar: listeler, katılma/başvuru/davet, grup sayfası (gönderiler, duyurular,
// üyeler), paylaşma, yönetim ekranı ve erişim kısıtları.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_karti.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_olustur_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_detay_ekrani.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_yonetim_ekrani.dart';
import 'package:kampus360/ortak/kesfet_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

void uzunEkran(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void dogrulaKampus(Kullanici k) {
  k
    ..universiteDogrulama = dogrulamaOnayli
    ..universiteId = 'kampus360-universitesi'
    ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';
}

Grup get flutterGrubu => grupBul(1)!;
Grup get yzGrubu => grupBul(2)!;
Grup get kariyerGrubu => grupBul(3)!;

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  Future<void> gruplarAc(WidgetTester tester) async {
    uzunEkran(tester);
    await tester.pumpWidget(
      uygulamaIcinde(
        const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetGruplar))),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> detayAc(WidgetTester tester, Grup grup) async {
    uzunEkran(tester);
    await ustundeAc(tester, GrupDetayEkrani(grup: grup));
  }

  Future<void> dokun(WidgetTester tester, Finder bul) async {
    await tester.ensureVisible(bul);
    await tester.tap(bul);
    await tester.pumpAndSettle();
  }

  group('Keşfet → Gruplar', () {
    testWidgets('Keşfet\'te Gruplar sekmesi görünür ve açılır', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(
        uygulamaIcinde(const Scaffold(body: SafeArea(child: KesfetEkrani()))),
      );
      await tester.pumpAndSettle();
      await dokun(tester, find.text('Gruplar'));
      expect(find.text('İlgi alanına göre topluluklar'), findsOneWidget);
    });

    testWidgets('Gruplarım: üye olunan gruplar, sahip etiketi ve türleri', (tester) async {
      await gruplarAc(tester);
      expect(find.text('Yapay Zekâ Okuma Grubu'), findsOneWidget);
      expect(find.text('Flutter Çalışma Grubu'), findsOneWidget);
      expect(find.text('Sahip'), findsOneWidget); // Deniz yalnızca YZ grubunun sahibi
      expect(find.text('Onaylı katılım'), findsOneWidget);
      expect(find.text('Açık grup'), findsOneWidget);
      // Özel grup (yalnızca davetli) ve başka üniversitenin grubu görünmez
      expect(find.text('Mezunlarla Kariyer'), findsNothing);
      expect(find.text('Erasmus Buluşması'), findsNothing);
    });

    testWidgets('Davetler sekmesi bekleyen daveti gösterir; kabulle gruba girilir', (tester) async {
      await gruplarAc(tester);
      expect(find.text('Davetler (1)'), findsOneWidget);
      await dokun(tester, find.text('Davetler (1)'));
      expect(find.text('Mezunlarla Kariyer'), findsOneWidget);
      await dokun(tester, find.text('Mezunlarla Kariyer'));
      expect(find.text('Bu gruba davet edildin'), findsOneWidget);
      await dokun(tester, find.text('Daveti kabul et'));
      expect(grupUyesiMi(kariyerGrubu, deniz), isTrue);
      expect(find.text('Gruptan ayrıl'), findsOneWidget);
    });

    testWidgets('daveti reddedince grup davetlerden ve erişimden kalkar', (tester) async {
      await detayAc(tester, kariyerGrubu);
      await dokun(tester, find.text('Daveti reddet'));
      expect(kariyerGrubu.davetler, isEmpty);
      expect(grupGorunurMu(kariyerGrubu, deniz), isFalse);
    });

    testWidgets('Keşfet sekmesi: doğrulanmış yeni öğrenci açık ve onaylı grupları görür',
        (tester) async {
      dogrulaKampus(elif);
      aktifKullanici = elif;
      await gruplarAc(tester);
      await dokun(tester, find.text('Keşfet').last);
      expect(find.text('Flutter Çalışma Grubu'), findsOneWidget);
      expect(find.text('Yapay Zekâ Okuma Grubu'), findsOneWidget);
      expect(find.text('Mezunlarla Kariyer'), findsNothing); // özel
      expect(find.text('Erasmus Buluşması'), findsNothing); // başka üniversite

      await tester.enterText(find.byType(TextField).first, 'makale');
      await tester.pumpAndSettle();
      expect(find.text('Yapay Zekâ Okuma Grubu'), findsOneWidget);
      expect(find.text('Flutter Çalışma Grubu'), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'yok böyle bir şey');
      await tester.pumpAndSettle();
      expect(find.text('Sonuç bulunamadı'), findsOneWidget);
    });

    testWidgets('Keşfet: kategori süzgeci', (tester) async {
      dogrulaKampus(elif);
      aktifKullanici = elif;
      await gruplarAc(tester);
      await dokun(tester, find.text('Keşfet').last);
      await dokun(tester, find.text('Yapay zekâ'));
      expect(find.text('Yapay Zekâ Okuma Grubu'), findsOneWidget);
      expect(find.text('Flutter Çalışma Grubu'), findsNothing);
    });

    testWidgets('doğrulanmamış öğrenci doğrulamaya, yönetim hesabı bilgiye yönlendirilir',
        (tester) async {
      aktifKullanici = elif;
      await gruplarAc(tester);
      expect(find.text('Önce üniversiteni doğrula'), findsOneWidget);
      expect(find.text('Flutter Çalışma Grubu'), findsNothing);
      expect(find.byTooltip('Grup oluştur'), findsOneWidget);
    });

    testWidgets('yönetim hesabı gruplara katılamaz bilgisini görür', (tester) async {
      aktifKullanici = admin;
      await gruplarAc(tester);
      expect(find.text('Yönetim hesabı gruplara katılamaz'), findsOneWidget);
      expect(find.byTooltip('Grup oluştur'), findsNothing);
    });
  });

  group('Grup oluşturma', () {
    testWidgets('form doldurulur, grup oluşur ve Gruplarım\'da sahip etiketiyle görünür',
        (tester) async {
      await gruplarAc(tester);
      await dokun(tester, find.byTooltip('Grup oluştur'));
      expect(find.text('Grup oluştur'), findsWidgets);
      expect(find.text('Açık grup'), findsWidgets);

      await tester.enterText(
          find.widgetWithText(TextField, 'Örn. Flutter Çalışma Grubu'), 'Gitar Kulübü');
      await tester.pumpAndSettle();
      await dokun(tester, find.text('Müzik'));
      await dokun(tester, find.text('Onaylı katılım'));
      expect(find.textContaining('başvurulur ve sahip onaylar'), findsOneWidget);
      await dokun(tester, find.text('Grubu oluştur'));

      Grup yeni = gruplar.first;
      expect(yeni.ad, 'Gitar Kulübü');
      expect(yeni.kategori, 'Müzik');
      expect(yeni.tur, grupOnayli);
      expect(yeni.sahipEposta, deniz.eposta);
      expect(find.text('Gitar Kulübü'), findsOneWidget);
    });

    testWidgets('kısa ad uyarı verir; grup oluşmaz', (tester) async {
      int once = gruplar.length;
      await gruplarAc(tester);
      await dokun(tester, find.byTooltip('Grup oluştur'));
      await tester.enterText(find.widgetWithText(TextField, 'Örn. Flutter Çalışma Grubu'), 'ab');
      await dokun(tester, find.text('Grubu oluştur'));
      expect(find.textContaining('en az 3 karakter'), findsOneWidget);
      expect(gruplar.length, once);
    });
  });

  group('Grup sayfası: üye', () {
    testWidgets('başlık, sabit duyuru, gönderiler ve paylaşma kutusu görünür', (tester) async {
      await detayAc(tester, flutterGrubu);
      expect(find.text('Flutter Çalışma Grubu'), findsOneWidget);
      expect(find.textContaining('Yazılım · 2 üye'), findsOneWidget);
      expect(find.text('Sabit gönderiler'), findsOneWidget);
      expect(find.textContaining('Çalışma saatimiz her Perşembe'), findsOneWidget);
      expect(find.textContaining('Provider mı Riverpod mu'), findsOneWidget);
      expect(find.text('Gruba bir şey paylaş'), findsOneWidget);
      expect(find.text('Gruptan ayrıl'), findsOneWidget);
      // Sabit gönderi aynı sekmede ikinci kez tekrarlanmaz
      expect(find.textContaining('Çalışma saatimiz'), findsOneWidget);
      // Üyeler sekmesi yalnızca üyelere görünür
      expect(find.text('Üyeler'), findsOneWidget);
    });

    testWidgets('Gruptan ayrıl: onaydan sonra üyelik biter', (tester) async {
      await detayAc(tester, flutterGrubu);
      await dokun(tester, find.text('Gruptan ayrıl'));
      expect(find.text('Flutter Çalışma Grubu grubundan ayrılacaksın'), findsOneWidget);
      await dokun(tester, find.text('Ayrıl'));
      expect(grupUyesiMi(flutterGrubu, deniz), isFalse);
      expect(find.text('Gruba katıl'), findsOneWidget);
    });

    testWidgets('sahip, ayrıl yerine düzenle düğmesini görür', (tester) async {
      await detayAc(tester, yzGrubu);
      expect(find.text('Gruptan ayrıl'), findsNothing);
      expect(find.text('Grubu düzenle'), findsOneWidget);
      expect(find.byTooltip('Grubu yönet'), findsOneWidget);
    });

    testWidgets('Duyurular sekmesi: üye duyuruyu okur ama yayımlayamaz', (tester) async {
      await detayAc(tester, flutterGrubu);
      await dokun(tester, find.text('Duyurular'));
      expect(find.textContaining('Çalışma saatimiz'), findsOneWidget);
      expect(find.text('Duyuru yayımla'), findsNothing);
      expect(find.textContaining('Duyuru ·'), findsOneWidget); // kartın alt satırında etiket
    });

    testWidgets('Üyeler sekmesi: sahip etiketi ve üyeler listelenir', (tester) async {
      await detayAc(tester, flutterGrubu);
      await dokun(tester, find.text('Üyeler'));
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsOneWidget);
      expect(find.text('Sahip'), findsOneWidget);
    });

    testWidgets('paylaşma: form grup bilgisini gösterir, anonim ve görünürlük seçimi yoktur',
        (tester) async {
      await detayAc(tester, flutterGrubu);
      await dokun(tester, find.text('Gruba bir şey paylaş'));
      expect(find.byType(GonderiOlusturEkrani), findsOneWidget);
      expect(find.text('Gruba paylaş'), findsOneWidget);
      expect(find.text('Flutter Çalışma Grubu'), findsOneWidget);
      expect(find.text('Anonim paylaş'), findsNothing);
      expect(find.text('Kimler görsün'), findsNothing);

      await tester.enterText(
          find.widgetWithText(TextField, 'Kampüste neler oluyor? #etiket ekleyebilirsin'),
          'Hafta sonu hackathon var mı?');
      await tester.pump(); // yazı girilince Paylaş açılır
      await dokun(tester, find.text('Paylaş'));
      expect(find.textContaining('Hafta sonu hackathon'), findsOneWidget);
      Gonderi yeni = gonderiler.first;
      expect(yeni.grupNo, flutterGrubu.no);
      expect(yeni.anonim, isFalse);
    });
  });

  group('Grup sayfası: üye olmayan', () {
    setUp(() {
      dogrulaKampus(elif);
      aktifKullanici = elif;
    });

    testWidgets('açık grup: gönderiler okunur, paylaşılamaz; Gruba katıl düğmesi vardır',
        (tester) async {
      await detayAc(tester, flutterGrubu);
      expect(find.text('Gruba katıl'), findsOneWidget);
      expect(find.text('Gönderileri okuyabilirsin'), findsOneWidget);
      expect(find.textContaining('Provider mı Riverpod mu'), findsOneWidget);
      expect(find.text('Gruba bir şey paylaş'), findsNothing);
      expect(find.text('Üyeler'), findsNothing);
      expect(find.byTooltip('Grubu yönet'), findsNothing);
      await dokun(tester, find.text('Gruba katıl'));
      expect(grupUyesiMi(flutterGrubu, elif), isTrue);
      expect(find.text('Gruba bir şey paylaş'), findsOneWidget);
    });

    testWidgets('açık grup gönderisini beğenmek katılmayı ister', (tester) async {
      await detayAc(tester, flutterGrubu);
      await dokun(tester, find.byTooltip('Beğen').first);
      expect(find.textContaining('gruba katılmalısın'), findsOneWidget);
    });

    testWidgets('onaylı grup: içerik gizli; başvuru gönderilir ve geri çekilir', (tester) async {
      await detayAc(tester, yzGrubu);
      expect(find.text('İçerik yalnızca üyelere açık'), findsOneWidget);
      expect(find.textContaining('dikkat mekanizmasına giriş'), findsNothing);
      await dokun(tester, find.text('Katılma başvurusu gönder'));
      expect(find.text('Başvurun inceleniyor'), findsOneWidget);
      expect(bekleyenGrupIstegi(yzGrubu, elif), isNotNull);
      await dokun(tester, find.text('Başvuruyu geri çek'));
      expect(bekleyenGrupIstegi(yzGrubu, elif), isNull);
      expect(find.text('Katılma başvurusu gönder'), findsOneWidget);
    });

    testWidgets('özel grup: davetsiz kişi "ulaşamıyorsun" ekranını görür, içerik sızmaz',
        (tester) async {
      await detayAc(tester, kariyerGrubu);
      expect(find.text('Bu gruba ulaşamıyorsun'), findsOneWidget);
      expect(find.text('Mezunlarla Kariyer'), findsNothing);
      expect(find.textContaining('staj fırsatları'), findsNothing);
    });

    testWidgets('yasaklı kişi grubu göremez', (tester) async {
      flutterGrubu.yasaklilar.add(elif.eposta);
      await detayAc(tester, flutterGrubu);
      expect(find.text('Bu gruba ulaşamıyorsun'), findsOneWidget);
    });
  });

  group('Yönetim', () {
    testWidgets('sahip duyuru yayımlar; duyuru Duyurular sekmesinde ve üyelere bildirimde çıkar',
        (tester) async {
      aktifKullanici = mert;
      await detayAc(tester, flutterGrubu);
      await dokun(tester, find.text('Duyurular'));
      await dokun(tester, find.text('Duyuru yayımla'));
      expect(find.text('Duyuru yayımla'), findsWidgets);
      await tester.enterText(
        find.widgetWithText(TextField, 'Kampüste neler oluyor? #etiket ekleyebilirsin'),
        'Yarınki oturum iptal edildi.',
      );
      await tester.pump();
      await dokun(tester, find.text('Paylaş'));
      expect(find.textContaining('Yarınki oturum iptal'), findsOneWidget);
      expect(gonderiler.first.grupDuyurusu, isTrue);
    });

    testWidgets('yönetim ekranı: başvuru kabulü üyeliği başlatır', (tester) async {
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      aktifKullanici = deniz;
      await detayAc(tester, yzGrubu);
      await dokun(tester, find.byTooltip('Grubu yönet'));
      expect(find.text('Grubu yönet'), findsWidgets);
      expect(find.text('Katılma başvuruları'), findsOneWidget);
      expect(find.text('Elif Kaya'), findsOneWidget);
      await dokun(tester, find.text('Kabul et'));
      expect(grupUyesiMi(yzGrubu, elif), isTrue);
      expect(find.text('Katılma başvuruları'), findsNothing);
    });

    testWidgets('yönetim ekranı: red başvuruyu kaldırır, üyelik olmaz', (tester) async {
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      await ustundeAc(tester, GrupYonetimEkrani(grup: yzGrubu));
      await dokun(tester, find.text('Reddet'));
      expect(grupUyesiMi(yzGrubu, elif), isFalse);
      expect(yzGrubu.istekler, isEmpty);
    });

    testWidgets('üye yönetimi menüsü: moderatör yap, çıkar ve yasakla', (tester) async {
      dogrulaKampus(elif);
      grubaKatil(flutterGrubu, yapan: elif);
      aktifKullanici = mert;
      await ustundeAc(tester, GrupYonetimEkrani(grup: flutterGrubu));
      // Sahibin satırında işlem menüsü yok; Deniz ve Elif için var
      expect(find.byTooltip('Üye işlemleri'), findsNWidgets(2));

      await dokun(tester, find.byTooltip('Üye işlemleri').first);
      await dokun(tester, find.text('Moderatör yap'));
      expect(grupYoneticisiMi(flutterGrubu, deniz), isTrue);
      expect(find.text('Moderatör'), findsOneWidget);

      await dokun(tester, find.byTooltip('Üye işlemleri').last);
      await dokun(tester, find.text('Yasakla'));
      expect(find.textContaining('yasaklansın mı'), findsOneWidget);
      await dokun(tester, find.text('Yasakla').last);
      expect(flutterGrubu.yasaklilar, contains(elif.eposta));
      expect(find.text('Yasaklılar'), findsOneWidget);

      await dokun(tester, find.text('Yasağı kaldır'));
      expect(flutterGrubu.yasaklilar, isEmpty);
    });

    testWidgets('moderatör, sahibin ya da başka moderatörün satırında işlem göremez',
        (tester) async {
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      await ustundeAc(tester, GrupYonetimEkrani(grup: flutterGrubu));
      expect(find.byTooltip('Üye işlemleri'), findsNothing); // yalnızca sahip ve kendisi var
      expect(find.text('Grubu kapat'), findsNothing); // kapatma yalnızca sahipte
    });

    testWidgets('yönetici olmayan yönetim ekranına giremez', (tester) async {
      await ustundeAc(tester, GrupYonetimEkrani(grup: flutterGrubu));
      expect(find.text('Grubu yönetemezsin'), findsOneWidget);
      expect(find.text('Üye davet et'), findsNothing);
    });

    testWidgets('davet: aday listesinden seçilen kişiye davet gider', (tester) async {
      dogrulaKampus(elif);
      aktifKullanici = mert;
      await ustundeAc(tester, GrupYonetimEkrani(grup: flutterGrubu));
      await dokun(tester, find.text('Üye davet et'));
      Finder pencere = find.byType(BottomSheet);
      expect(find.descendant(of: pencere, matching: find.text('Elif Kaya')), findsOneWidget);
      expect(find.descendant(of: pencere, matching: find.text('Deniz Yaman')), findsNothing);
      await tester.tap(find.descendant(of: pencere, matching: find.text('Elif Kaya')));
      await tester.pumpAndSettle();
      expect(bekleyenGrupDaveti(flutterGrubu, elif), isNotNull);
      expect(find.text('Bekleyen davetler'), findsOneWidget);
      await dokun(tester, find.text('Geri al'));
      expect(flutterGrubu.davetler, isEmpty);
    });

    testWidgets('sahip grubu kapatır: onay ister, grup kapanır', (tester) async {
      await ustundeAc(tester, GrupYonetimEkrani(grup: yzGrubu));
      await dokun(tester, find.text('Grubu kapat'));
      expect(find.textContaining('geri alınamaz'), findsOneWidget);
      await dokun(tester, find.text('Grubu kapat').last);
      expect(yzGrubu.aktif, isFalse);
    });
  });

  group('Grup gönderisi kartı', () {
    testWidgets('moderatör üyenin gönderisini kaldırır ve sabitler', (tester) async {
      aktifKullanici = mert;
      await detayAc(tester, flutterGrubu);
      expect(find.byType(GonderiKarti), findsNWidgets(3)); // sabit duyuru + 2 gönderi
      Finder soruKarti = find.ancestor(
        of: find.textContaining('Provider mı Riverpod mu'),
        matching: find.byType(GonderiKarti),
      );
      await dokun(tester, find.descendant(of: soruKarti, matching: find.byTooltip('Daha fazla')));
      expect(find.text('Grupta sabitle'), findsOneWidget);
      expect(find.text('Gönderiyi kaldır'), findsOneWidget);
      await dokun(tester, find.text('Grupta sabitle'));
      expect(flutterGrubu.sabitGonderiler, hasLength(2));
    });

    testWidgets('kartın alt satırında Sabit ve Duyuru etiketleri görünür', (tester) async {
      await detayAc(tester, flutterGrubu);
      expect(find.textContaining('Duyuru · Sabit'), findsOneWidget);
    });

    testWidgets('sıradan üye başkasının gönderisinde kaldır/sabitle seçeneği görmez',
        (tester) async {
      await detayAc(tester, flutterGrubu);
      Finder mertKarti = find.ancestor(
        of: find.textContaining('widget ağacı ve yeniden çizim'),
        matching: find.byType(GonderiKarti),
      );
      await dokun(tester, find.descendant(of: mertKarti, matching: find.byTooltip('Daha fazla')));
      expect(find.text('Grupta sabitle'), findsNothing);
      expect(find.text('Gönderiyi kaldır'), findsNothing);
      expect(find.text('Şikâyet et'), findsOneWidget);
    });
  });

  group('Genel akışa etkisi', () {
    test('grup gönderileri genel akış sayfasında hiç çıkmaz', () {
      for (String sekme in [akisSanaOzel, akisUniversitem, akisEnYeniler]) {
        for (Gonderi g in gonderiAkisi(sekme, izleyen: deniz, adet: 200).gonderiler) {
          expect(g.grupNo, isNull, reason: sekme);
        }
      }
    });
  });

  group('Kod güvencesi', () {
    test('grup ekranları e-posta, telefon, öğrenci no ya da şifre alanlarını kullanmaz', () {
      for (String dosya in [
        'lib/modul_l_gruplar/gruplar_ekrani.dart',
        'lib/modul_l_gruplar/grup_detay_ekrani.dart',
        'lib/modul_l_gruplar/grup_form_ekrani.dart',
        'lib/modul_l_gruplar/grup_yonetim_ekrani.dart',
      ]) {
        String kaynak = File(dosya).readAsStringSync();
        expect(kaynak.contains('.telefon'), isFalse, reason: dosya);
        expect(kaynak.contains('.ogrenciNo'), isFalse, reason: dosya);
        expect(kaynak.contains('.universiteEpostasi'), isFalse, reason: dosya);
        expect(kaynak.contains('.sifre'), isFalse, reason: dosya);
        // Ekranlar yetki kararını kendileri vermez: ham üye/yasak listesi yazmaz
        expect(kaynak.contains('.yasaklilar.add'), isFalse, reason: dosya);
        expect(kaynak.contains('.uyeler.add'), isFalse, reason: dosya);
        expect(kaynak.contains('.uyeler.remove'), isFalse, reason: dosya);
      }
    });
  });
}
