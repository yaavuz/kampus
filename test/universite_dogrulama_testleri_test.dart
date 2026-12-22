// ÜNİVERSİTE DOĞRULAMA TESTLERİ (Modül I)
// Kod güvenliği (süre, tek kullanım, deneme ve sıklık sınırı), alan adı kontrolü,
// admin yetkileri ve ekran akışları.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_i_universite/universite_dogrulama.dart';
import 'package:kampus360/modul_i_universite/universite_dogrulama_ekrani.dart';
import 'package:kampus360/modul_i_universite/universite_verileri.dart';
import 'package:kampus360/modul_i_universite/universite_yonetimi_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/yonetim_bilesenleri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'kulup_test_ortak.dart';

const String elifOkul = 'elif.kaya@ogr.kampus360.edu.tr';
const String denizOkul = 'deniz.yaman@ogr.kampus360.edu.tr';

// Demo e-posta kutusundaki son kod
String sonKod(String eposta) => RegExp(r'\d{6}').firstMatch(sonEposta(eposta)!.metin)!.group(0)!;

// Hatanın mesajı belirli bir metni içeriyor mu?
Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

void main() {
  late DateTime simdi;
  late List<Universite> universiteYedegi;
  late Map<Universite, List<Object>> universiteAlanlari;
  late Map<Kullanici, List<Object?>> dogrulamaAlanlari;
  late List<IslemKaydi> gecmisYedegi;

  setUp(() {
    universiteYedegi = List.of(universiteler);
    universiteAlanlari = {
      for (Universite u in universiteler) u: [u.ad, u.sehir, List.of(u.alanAdlari), u.aktif],
    };
    dogrulamaAlanlari = {
      for (Kullanici k in kullanicilar)
        k: [k.universiteDogrulama, k.universiteId, k.universiteEpostasi, k.dogrulamaTarihi],
    };
    gecmisYedegi = List.of(islemGecmisi);
    dogrulamaKayitlariniSifirla();
    simdi = DateTime(2026, 11, 24, 10);
    dogrulamaSaati = () => simdi;
  });

  tearDown(() {
    universiteler
      ..clear()
      ..addAll(universiteYedegi);
    universiteAlanlari.forEach((u, a) {
      u
        ..ad = a[0] as String
        ..sehir = a[1] as String
        ..alanAdlari = a[2] as List<String>
        ..aktif = a[3] as bool;
    });
    dogrulamaAlanlari.forEach((k, a) {
      k
        ..universiteDogrulama = a[0] as String
        ..universiteId = a[1] as String?
        ..universiteEpostasi = a[2] as String?
        ..dogrulamaTarihi = a[3] as DateTime?;
    });
    islemGecmisi
      ..clear()
      ..addAll(gecmisYedegi);
    dogrulamaKayitlariniSifirla();
    aktifKullanici = null;
  });

  group('Doğrulama kodu', () {
    test('kod doğru girilince üniversite hesaba yazılır; öncesinde yazılmaz', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      expect(elif.universiteDogrulama, dogrulamaBekliyor);
      expect(elif.universiteId, isNull); // kod girilmeden onaylı sayılmaz
      expect(universiteDogrulandiMi(elif), isFalse);
      expect(bekleyenDogrulamaEpostasi(elif), elifOkul);

      dogrulamaKodunuOnayla(sonKod(elifOkul), yapan: elif);
      expect(elif.universiteDogrulama, dogrulamaOnayli);
      expect(kullaniciUniversitesi(elif)?.ad, 'Kampüs360 Üniversitesi');
      expect(elif.universiteEpostasi, elifOkul);
      expect(elif.dogrulamaTarihi, simdi);
      expect(alanIslemGecmisi(alanUniversiteYonetimi).first.islem, islemDogrulamaOnaylandi);
    });

    test('giriş e-postası ve şifre doğrulamadan etkilenmez', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      dogrulamaKodunuOnayla(sonKod(elifOkul), yapan: elif);
      expect(elif.eposta, 'elif@kampus360.edu.tr');
      expect(girisKontrol('elif@kampus360.edu.tr', '123456'), same(elif));
    });

    test('kod tek kullanımlık; doğrulanan hesap tekrar kod isteyemez', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      String kod = sonKod(elifOkul);
      dogrulamaKodunuOnayla(kod, yapan: elif);
      expect(() => dogrulamaKodunuOnayla(kod, yapan: elif), hataIcerir('Önce doğrulama kodu'));
      expect(() => dogrulamaKoduGonder(elifOkul, yapan: elif), hataIcerir('zaten doğrulanmış'));
    });

    test('kod 10 dakika sonra geçersiz olur', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      String kod = sonKod(elifOkul);
      simdi = simdi.add(kodGecerlilikSuresi);
      expect(bekleyenDogrulamaEpostasi(elif), isNull);
      expect(() => dogrulamaKodunuOnayla(kod, yapan: elif), hataIcerir('süresi doldu'));
      expect(elif.universiteDogrulama, dogrulamaYok);
      expect(elif.universiteId, isNull);
    });

    test('5 yanlış denemede kod iptal edilir; doğru kod da artık çalışmaz', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      String kod = sonKod(elifOkul);
      String yanlis = kod == '000000' ? '111111' : '000000';
      for (int kalan = 4; kalan >= 1; kalan--) {
        expect(() => dogrulamaKodunuOnayla(yanlis, yapan: elif), hataIcerir('$kalan deneme'));
      }
      expect(() => dogrulamaKodunuOnayla(yanlis, yapan: elif), hataIcerir('iptal edildi'));
      expect(() => dogrulamaKodunuOnayla(kod, yapan: elif), hataIcerir('Önce doğrulama kodu'));
      expect(elif.universiteDogrulama, dogrulamaYok);
    });

    test('yeni kod eskisini geçersiz kılar', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      String eski = sonKod(elifOkul);
      simdi = simdi.add(yenidenGondermeBeklemesi);
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      String yeni = sonKod(elifOkul);
      if (eski != yeni) {
        expect(() => dogrulamaKodunuOnayla(eski, yapan: elif), hataIcerir('Kod hatalı'));
      }
      dogrulamaKodunuOnayla(yeni, yapan: elif);
      expect(universiteDogrulandiMi(elif), isTrue);
    });

    test('60 sn bekleme ve saatte en fazla 5 kod', () {
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      expect(() => dogrulamaKoduGonder(elifOkul, yapan: elif), hataIcerir('saniye bekle'));
      expect(yenidenGondermeyeKalanSaniye(elif), 60);
      for (int i = 0; i < saatlikKodSiniri - 1; i++) {
        simdi = simdi.add(yenidenGondermeBeklemesi);
        dogrulamaKoduGonder(elifOkul, yapan: elif);
      }
      simdi = simdi.add(yenidenGondermeBeklemesi);
      expect(() => dogrulamaKoduGonder(elifOkul, yapan: elif), hataIcerir('Çok fazla kod'));
      simdi = simdi.add(const Duration(hours: 1));
      dogrulamaKoduGonder(elifOkul, yapan: elif); // bir saat sonra yeniden açılır
    });

    test('kod 6 haneli ve her istekte rastgele üretilir', () {
      Set<String> kodlar = {};
      // Doğrulanmamış iki kişiden dört istek (aynı kişi 60 sn sonra yeniden ister)
      for (int tur = 0; tur < 2; tur++) {
        for (Kullanici kisi in [elif, can]) {
          String eposta = '${kisi.ogrenciNo}@ogr.kampus360.edu.tr';
          dogrulamaKoduGonder(eposta, yapan: kisi);
          String kod = sonKod(eposta);
          expect(kod, matches(RegExp(r'^\d{6}$')));
          kodlar.add(kod);
        }
        simdi = simdi.add(yenidenGondermeBeklemesi);
      }
      expect(kodlar.length, greaterThan(1));
    });
  });

  group('Alan adı ve hesap kuralları', () {
    test('kayıtlı olmayan, genel veya alt alan adları kabul edilmez', () {
      expect(() => dogrulamaKoduGonder('elif@gmail.com', yapan: elif), hataIcerir('gmail.com'));
      expect(
        () => dogrulamaKoduGonder('elif@bilgisayar.ogr.kampus360.edu.tr', yapan: elif),
        hataIcerir('kayıtlı bir üniversitenin alan adı değil'),
      );
      expect(() => dogrulamaKoduGonder('elif kaya', yapan: elif), hataIcerir('Geçerli'));
      expect(gonderilenEpostalar, isEmpty);
      expect(elif.universiteDogrulama, dogrulamaYok);
    });

    test('büyük harf ve boşluk fark etmez', () {
      dogrulamaKoduGonder('  Elif.Kaya@OGR.Kampus360.edu.tr ', yapan: elif);
      expect(bekleyenDogrulamaEpostasi(elif), elifOkul);
    });

    test('aynı üniversite e-postası iki hesapta doğrulanamaz', () {
      expect(deniz.universiteEpostasi, denizOkul); // örnek veride doğrulanmış
      expect(() => dogrulamaKoduGonder(denizOkul, yapan: elif), hataIcerir('başka bir hesapta'));

      // Kod gönderildikten sonra başka hesap doğrularsa onay reddedilir
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      String elifinKodu = sonKod(elifOkul);
      dogrulamaKoduGonder(elifOkul, yapan: can);
      String caninKodu = sonKod(elifOkul);
      dogrulamaKodunuOnayla(elifinKodu, yapan: elif);
      // Can'ın kodu da aynı adrese gitti; Elif'in onayından sonra kullanılamaz
      expect(
        () => dogrulamaKodunuOnayla(caninKodu, yapan: can),
        hataIcerir('başka bir hesapta'),
      );
      expect(universiteDogrulandiMi(can), isFalse);
    });

    test('giriş yapmadan kod istenemez', () {
      aktifKullanici = null;
      expect(() => dogrulamaKoduGonder(elifOkul), hataIcerir('giriş yapmalısın'));
    });

    test('pasif üniversite yeni doğrulama kabul etmez, mevcut doğrulamalar korunur', () {
      Universite kampus = universiteBul('kampus360-universitesi')!;
      dogrulamaKoduGonder(elifOkul, yapan: elif);
      universiteDurumunuDegistir(kampus, false, yapan: admin);

      expect(
        () => dogrulamaKodunuOnayla(sonKod(elifOkul), yapan: elif),
        hataIcerir('doğrulama kabul etmiyor'),
      );
      expect(() => dogrulamaKoduGonder(elifOkul, yapan: can), hataIcerir('alan adı değil'));
      expect(universiteDogrulandiMi(deniz), isTrue);
    });
  });

  group('Admin: üniversite yönetimi', () {
    test('admin olmayan üniversite ekleyemez, deneme kayda geçer', () {
      const bilgi = UniversiteBilgisi(ad: 'Yeni Üniversite', sehir: '', alanAdlari: 'yeni.edu.tr');
      expect(() => universiteEkle(bilgi, yapan: mert), hataIcerir('üniversite yönetimi'));
      expect(universiteler.length, 2);
      IslemKaydi kayit = alanIslemGecmisi(alanUniversiteYonetimi).first;
      expect(kayit.yetkisiz, isTrue);
      expect(kayit.yapanEposta, mert.eposta);
    });

    test('admin üniversite ekler; alan adları temizlenir ve denetlenir', () {
      Universite yeni = universiteEkle(
        const UniversiteBilgisi(
          ad: 'Çamlık Üniversitesi',
          sehir: 'Zonguldak',
          alanAdlari: '@OGR.camlik.edu.tr, camlik.edu.tr camlik.edu.tr',
        ),
        yapan: admin,
      );
      expect(yeni.id, 'camlik-universitesi');
      expect(yeni.alanAdlari, ['ogr.camlik.edu.tr', 'camlik.edu.tr']);
      expect(epostaUniversitesi('ali@ogr.camlik.edu.tr'), same(yeni));
      expect(alanIslemGecmisi(alanUniversiteYonetimi).first.islem, islemUniversiteEklendi);

      UniversiteBilgisi bilgi(String alan) =>
          UniversiteBilgisi(ad: 'Başka Üniversite', sehir: '', alanAdlari: alan);
      expect(() => universiteEkle(bilgi('gmail.com'), yapan: admin), hataIcerir('genel'));
      expect(() => universiteEkle(bilgi('kampus360.edu.tr'), yapan: admin), hataIcerir('zaten'));
      expect(() => universiteEkle(bilgi('edu'), yapan: admin), hataIcerir('geçerli bir alan'));
      expect(() => universiteEkle(bilgi(''), yapan: admin), hataIcerir('En az bir'));
      expect(
        () => universiteEkle(
          const UniversiteBilgisi(ad: 'çamlık üniversitesi', sehir: '', alanAdlari: 'x.edu.tr'),
          yapan: admin,
        ),
        hataIcerir('zaten var'),
      );
    });

    test('düzenleme ve durum değişikliği kaydedilir; kimlik değişmez', () {
      Universite yesilvadi = universiteBul('yesilvadi-universitesi')!;
      universiteyiDuzenle(
        yesilvadi,
        const UniversiteBilgisi(
          ad: 'Yeşilvadi Teknik Üniversitesi',
          sehir: 'Bartın',
          alanAdlari: 'ogr.yesilvadi.edu.tr, yesilvadi.edu.tr',
        ),
        yapan: admin,
      );
      universiteDurumunuDegistir(yesilvadi, false, yapan: admin);
      expect(yesilvadi.id, 'yesilvadi-universitesi');
      expect(yesilvadi.alanAdlari, contains('yesilvadi.edu.tr'));
      expect(epostaUniversitesi('a@yesilvadi.edu.tr'), isNull); // pasif
      List<String> islemler = [
        for (IslemKaydi k in alanIslemGecmisi(alanUniversiteYonetimi).take(2)) k.islem,
      ];
      expect(islemler, [islemUniversiteDurumu, islemUniversiteDuzenlendi]);
      expect(
        () => universiteDurumunuDegistir(yesilvadi, true, yapan: elif),
        hataIcerir('üniversite yönetimi'),
      );
    });

    test('admin gerekçeyle doğrulamayı geri alır', () {
      expect(() => dogrulamayiGeriAl(deniz, 'Mezun oldu', yapan: mert), hataIcerir('yönetimi'));
      expect(() => dogrulamayiGeriAl(deniz, 'yok', yapan: admin), hataIcerir('en az 5'));
      dogrulamayiGeriAl(deniz, 'Mezun oldu', yapan: admin);
      expect(universiteDogrulandiMi(deniz), isFalse);
      expect(deniz.universiteEpostasi, isNull);
      expect(alanIslemGecmisi(alanUniversiteYonetimi).first.ayrinti, contains('Mezun oldu'));
      expect(() => dogrulamayiGeriAl(deniz, 'Mezun oldu', yapan: admin), hataIcerir('onaylı'));
      // Geri alınan adresle yeniden doğrulama yapılabilir
      dogrulamaKoduGonder(denizOkul, yapan: deniz);
      dogrulamaKodunuOnayla(sonKod(denizOkul), yapan: deniz);
      expect(universiteDogrulandiMi(deniz), isTrue);
    });

    test('e-posta başkalarına gizlenir', () {
      expect(gizliEposta('deniz.yaman@ogr.kampus360.edu.tr'), 'de•••@ogr.kampus360.edu.tr');
      expect(gizliEposta('a@x.edu.tr'), 'a•••@x.edu.tr');
    });
  });

  group('Ekranlar', () {
    void buyukEkran(WidgetTester tester) {
      tester.view.physicalSize = const Size(412, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }

    testWidgets('profil: doğrulanmış rozeti yalnızca doğrulananda görünür', (tester) async {
      buyukEkran(tester);
      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(const ProfilEkrani()));
      expect(find.text('Doğrulanmış öğrenci'), findsOneWidget);
      expect(find.text('Kampüs360 Üniversitesi · doğrulandı'), findsOneWidget);

      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(const ProfilEkrani(key: ValueKey('e'))));
      expect(find.text('Doğrulanmış öğrenci'), findsNothing);
      expect(find.text('Üniversite e-postanla öğrenci olduğunu doğrula'), findsOneWidget);

      aktifKullanici = admin; // admin hesabında doğrulama satırı yok
      await tester.pumpWidget(uygulamaIcinde(const ProfilEkrani(key: ValueKey('a'))));
      expect(find.text('Üniversite doğrulaması'), findsNothing);
    });

    testWidgets('doğrulama akışı: e-posta → kod → onaylı', (tester) async {
      buyukEkran(tester);
      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(const UniversiteDogrulamaEkrani()));

      await tester.enterText(find.byType(TextField), 'elif@gmail.com');
      await tester.pump();
      expect(find.text('Bu alan adı kayıtlı bir üniversiteye ait değil'), findsOneWidget);
      await tester.tap(find.text('Kod gönder'));
      await tester.pump();
      expect(find.textContaining('gmail.com'), findsWidgets); // hata mesajı
      expect(find.text('Doğrulama kodu'), findsNothing);

      await tester.enterText(find.byType(TextField), elifOkul);
      await tester.pump();
      expect(find.text('Kampüs360 Üniversitesi'), findsOneWidget);
      await tester.tap(find.text('Kod gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Demo e-posta kutusu'), findsOneWidget);
      expect(find.text(elifOkul), findsOneWidget);
      expect(find.text('Kodu yeniden gönder (60 sn)'), findsOneWidget);

      // Yanlış kod: hata, ekranda kalınır
      String kod = sonKod(elifOkul);
      await tester.enterText(find.byType(TextField), kod == '000000' ? '111111' : '000000');
      await tester.tap(find.text('Doğrula'));
      await tester.pumpAndSettle();
      expect(find.text('Kod hatalı. 4 deneme hakkın kaldı.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), kod);
      await tester.tap(find.text('Doğrula'));
      await tester.pumpAndSettle();
      expect(universiteDogrulandiMi(elif), isTrue);
      expect(find.text('Doğrulanmış öğrencisin'), findsOneWidget);
      expect(find.text(elifOkul), findsOneWidget);
    });

    testWidgets('e-postayı değiştir bekleyen kodu iptal eder', (tester) async {
      buyukEkran(tester);
      aktifKullanici = elif;
      dogrulamaKoduGonder(elifOkul);
      await tester.pumpWidget(uygulamaIcinde(const UniversiteDogrulamaEkrani()));
      await tester.tap(find.text('E-postayı değiştir'));
      await tester.pump();
      expect(find.text('Kod gönder'), findsOneWidget);
      expect(bekleyenDogrulamaEpostasi(elif), isNull);
      expect(elif.universiteDogrulama, dogrulamaYok);
    });

    testWidgets('üniversiteler ekranı yalnızca admine açık', (tester) async {
      buyukEkran(tester);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(const UniversiteYonetimiEkrani()));
      expect(find.byType(YetkisizEkran), findsOneWidget);

      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(const UniversiteYonetimiEkrani(key: ValueKey(2))));
      expect(find.text('Kampüs360 Üniversitesi'), findsWidgets);
      expect(find.text('@ogr.kampus360.edu.tr'), findsOneWidget);
      expect(find.text(denizOkul), findsOneWidget); // admin tam adresi görür
    });

    testWidgets('admin formdan üniversite ekler', (tester) async {
      buyukEkran(tester);
      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(const UniversiteYonetimiEkrani()));
      await tester.tap(find.text('Üniversite ekle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Çamlık Üniversitesi');
      await tester.enterText(find.byType(TextField).at(1), 'Zonguldak');
      await tester.enterText(find.byType(TextField).at(2), 'gmail.com');
      await tester.tap(find.text('Ekle'));
      await tester.pump();
      expect(find.textContaining('genel bir e-posta servisi'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(2), 'ogr.camlik.edu.tr');
      await tester.tap(find.text('Ekle'));
      await tester.pumpAndSettle();
      expect(find.byType(UniversiteFormuEkrani), findsNothing);
      expect(find.text('Çamlık Üniversitesi'), findsOneWidget);
      expect(find.text('@ogr.camlik.edu.tr'), findsOneWidget);
      expect(find.text('Çamlık Üniversitesi (ogr.camlik.edu.tr)'), findsOneWidget); // son işlemler
    });

    testWidgets('pasife alma onay ister', (tester) async {
      buyukEkran(tester);
      aktifKullanici = admin;
      Universite yesilvadi = universiteBul('yesilvadi-universitesi')!;
      await tester.pumpWidget(uygulamaIcinde(UniversiteFormuEkrani(universite: yesilvadi)));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(find.text('Doğrulama durdurulsun mu?'), findsOneWidget);
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(yesilvadi.aktif, isTrue);
    });
  });
}
