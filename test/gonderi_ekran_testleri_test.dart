// GÖNDERİ EKRAN TESTLERİ (Modül J): Akış'taki gönderi görünümü, kart etkileşimleri,
// detay ve yorumlar, paylaşma formu, şikâyet ve engelleme akışları.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/engellenenler_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_detay_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_karti.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_olustur_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kaydedilenler_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/fotograf.dart';
import 'package:kampus360/ortak/gorsel_kartlar.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

// Akıştaki bütün kartlar kaydırmadan çizilsin
void uzunEkran(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 7000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void telefon(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

// Kaydırılabilir sekme çubuğunda ekran dışında kalan sekmeyi görünür yapıp seçer
Future<void> sekmeSec(WidgetTester tester, String ad) async {
  if (akisSekmeleri.contains(ad)) {
    // Akış süzgeci başlığın altındaki açılır menüde
    await tester.ensureVisible(find.byKey(const ValueKey('akis-menusu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('akis-menusu')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PopupMenuItem<String>, ad));
    await tester.pumpAndSettle();
    return;
  }
  await tester.ensureVisible(find.text(ad));
  await tester.pumpAndSettle();
  await tester.tap(find.text(ad));
  await tester.pumpAndSettle();
}

Finder kartta(Gonderi g, Finder bulunacak) => find.descendant(
      of: find.byKey(ValueKey(g.id)),
      matching: bulunacak,
    );

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();
  fotografiTaklitEt();

  group('Akış görünümü', () {
    testWidgets('açılışta Gönderiler görünümü, altı sekme ve ilk sayfa; "Kampüs" eski akışı açar',
        (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      expect(find.text('Kampüsle bir şey paylaş'), findsOneWidget);
      // Süzgeç başlığın altındaki menüde: açılınca altı seçenek görünür
      expect(find.text(akisSanaOzel), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('akis-menusu')));
      await tester.pumpAndSettle();
      for (String sekme in akisSekmeleri) {
        expect(find.widgetWithText(PopupMenuItem<String>, sekme), findsOneWidget);
      }
      await tester.tapAt(const Offset(400, 900));
      await tester.pumpAndSettle();
      expect(find.byType(GonderiKarti), findsNWidgets(gonderiSayfaBoyutu));
      expect(find.text('Resmî duyuru'), findsNothing);

      await tester.tap(find.text('Kampüs'));
      await tester.pumpAndSettle();
      expect(find.byType(GonderiKarti), findsNothing);
      expect(find.text('Resmî duyuru'), findsOneWidget);
    });

    testWidgets('"Daha fazla göster" sıradaki sayfayı ekler; tekrar eden kart olmaz',
        (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'En Yeniler');
      expect(find.byType(GonderiKarti), findsNWidgets(gonderiSayfaBoyutu));
      await tester.ensureVisible(find.text('Daha fazla göster'));
      await tester.tap(find.text('Daha fazla göster'));
      await tester.pumpAndSettle();
      // Grup gönderileri genel akışta çıkmaz
      int gorunur = gonderiler.where((g) => g.grupNo == null && gonderiGorunurMu(g, deniz)).length;
      expect(find.byType(GonderiKarti), findsNWidgets(gorunur));
      expect(find.text('Daha fazla göster'), findsNothing);
    });

    testWidgets('sekme değişince liste değişir; arama ve boş durum', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'Takip Ettiklerim');
      expect(
          find.byType(GonderiKarti),
          findsNWidgets(
            hepsiniGetirSayisi(akisTakip),
          ));

      await tester.enterText(find.byType(TextField).first, '#flutter');
      await tester.pumpAndSettle();
      expect(find.byType(GonderiKarti), findsNothing);
      expect(find.text('Sonuç bulunamadı'), findsOneWidget);

      await sekmeSec(tester, 'En Yeniler');
      expect(find.byType(GonderiKarti), findsOneWidget);
      expect(find.textContaining('Flutter Atölyesi için'), findsOneWidget);
    });

    testWidgets('Takip Ettiklerim boşsa açıklama görünür', (tester) async {
      uzunEkran(tester);
      takiptenCik(mert.eposta, yapan: deniz);
      takiptenCik(ayse.eposta, yapan: deniz);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'Takip Ettiklerim');
      expect(find.text('Takip ettiklerinden gönderi yok'), findsOneWidget);
    });

    testWidgets('doğrulanmamış öğrencide Üniversitem sekmesi doğrulamaya yönlendirir',
        (tester) async {
      uzunEkran(tester);
      aktifKullanici = can;
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'Üniversitem');
      expect(find.text('Üniversiteni doğrula'), findsWidgets);
      expect(find.byType(GonderiKarti), findsNothing);
      // Herkese açık gönderileri yine de görebilir
      await sekmeSec(tester, 'En Yeniler');
      expect(find.byType(GonderiKarti), findsWidgets);
    });

    testWidgets('admin için paylaşma kutusu yok; her gönderiyi kaldırabilir', (tester) async {
      uzunEkran(tester);
      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      expect(find.text('Kampüsle bir şey paylaş'), findsNothing);
      await sekmeSec(tester, 'En Yeniler');
      Gonderi ilk = gonderiAkisi(akisEnYeniler, izleyen: admin).gonderiler.first;
      await tester.tap(kartta(ilk, find.byTooltip('Daha fazla')));
      await tester.pumpAndSettle();
      expect(find.text('Gönderiyi kaldır'), findsOneWidget);
      await tester.tap(find.text('Gönderiyi kaldır'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaldır'));
      await tester.pumpAndSettle();
      expect(ilk.durum, gonderiSilindi);
      expect(find.byKey(ValueKey(ilk.id)), findsNothing);
    });
  });

  group('Kart etkileşimleri', () {
    testWidgets('beğeni, kaydetme ve Kaydettiklerim', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await sekmeSec(tester, 'En Yeniler');
      Gonderi ilk = gonderiAkisi(akisEnYeniler, izleyen: deniz).gonderiler.first;
      int begeni = ilk.begeniSayisi;
      expect(kartta(ilk, find.byIcon(Icons.favorite)), findsNothing);

      await tester.tap(kartta(ilk, find.byTooltip('Beğen')));
      await tester.pump();
      expect(ilk.begeniSayisi, begeni + 1);
      expect(kartta(ilk, find.byIcon(Icons.favorite)), findsOneWidget);
      await tester.tap(kartta(ilk, find.byTooltip('Beğeniyi geri al')));
      await tester.pump();
      expect(ilk.begeniSayisi, begeni);

      await tester.tap(kartta(ilk, find.byTooltip('Kaydet')));
      await tester.pump();
      expect(kaydettiMi(ilk, deniz), isTrue);
      expect(kartta(ilk, find.byIcon(Icons.bookmark)), findsOneWidget);

      await tester.pumpWidget(uygulamaIcinde(const KaydedilenlerEkrani(key: ValueKey('k'))));
      expect(find.byType(GonderiKarti), findsNWidgets(kaydedilenGonderiler(deniz).length));
      expect(find.byKey(ValueKey(ilk.id)), findsOneWidget);
    });

    testWidgets('paylaş: bağlantıyı kopyalar, mesajla gönderir', (tester) async {
      telefon(tester);
      Gonderi g = gonderiBulMetinle('Hackathon');
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: g)));
      await tester.tap(find.byTooltip('Paylaş'));
      await tester.pumpAndSettle();
      expect(find.text('Bağlantıyı kopyala'), findsOneWidget);
      await tester.tap(find.text('Mesajla gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Kime gönderilsin?'), findsOneWidget);
      // Yönetim hesabı listede yok
      expect(find.text('Öğrenci İşleri'), findsNothing);
      await tester.tap(find.text('Elif Kaya'));
      await tester.pumpAndSettle();
      expect(find.text('Elif Kaya kişisine gönderildi'), findsOneWidget);
    });

    testWidgets('şikâyet: neden seçilir, kayıt oluşur; ikinci kez şikâyet edilemez',
        (tester) async {
      telefon(tester);
      Gonderi g = gonderiBulMetinle('Hackathon');
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: g)));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şikâyet et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spam veya reklam'));
      await tester.pumpAndSettle();
      expect(find.text('Şikâyetin alındı, teşekkürler'), findsOneWidget);
      expect(sikayetler.single.hedefId, g.id);
      expect(sikayetler.single.bildirenEposta, deniz.eposta);

      await tester.pump(const Duration(seconds: 5));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şikâyet et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Taciz veya hakaret'));
      await tester.pumpAndSettle();
      expect(find.text('Bunu zaten şikâyet ettin. İnceleniyor.'), findsOneWidget);
      expect(sikayetler.length, 1);
    });

    testWidgets(
        'engelleme: onaydan sonra gönderi kaybolur; Engellediğim kişiler ekranından kaldırılır',
        (tester) async {
      telefon(tester);
      Gonderi g = gonderiBulMetinle('Hackathon');
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: g));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kullanıcıyı engelle'));
      await tester.pumpAndSettle();
      expect(find.text('Mert Aydın engellensin mi?'), findsOneWidget);
      await tester.tap(find.text('Engelle'));
      await tester.pumpAndSettle();
      expect(engelledimMi(deniz.eposta, mert.eposta), isTrue);
      expect(
          find.byType(GonderiDetayEkrani), findsNothing); // gönderi artık görünmez, ekran kapandı

      await tester.pumpWidget(uygulamaIcinde(const EngellenenlerEkrani(key: ValueKey('e'))));
      expect(find.text('Mert Aydın'), findsOneWidget);
      await tester.tap(find.text('Engeli kaldır'));
      await tester.pumpAndSettle();
      expect(engelledimMi(deniz.eposta, mert.eposta), isFalse);
      expect(find.text('Kimseyi engellemedin'), findsOneWidget);
    });

    testWidgets('kendi gönderin: düzenle ve sil', (tester) async {
      telefon(tester);
      Gonderi g = gonderiPaylas(
        const GonderiBilgisi(metin: 'İlk metin'),
        yapan: deniz,
      );
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: g));
      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      expect(find.text('Takip et'), findsNothing); // kendi gönderinde takip/şikâyet yok
      await tester.tap(find.text('Düzenle'));
      await tester.pumpAndSettle();
      expect(find.text('Gönderiyi düzenle'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'Düzeltilmiş metin');
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(g.metin, 'Düzeltilmiş metin');
      expect(find.textContaining('düzenlendi'), findsOneWidget);

      await tester.tap(find.byTooltip('Daha fazla').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Gönderi silinsin mi?'), findsOneWidget);
      await tester.tap(find.text('Sil').last);
      await tester.pumpAndSettle();
      expect(g.durum, gonderiSilindi);
      expect(find.byType(GonderiDetayEkrani), findsNothing);
    });
  });

  group('Detay ve yorumlar', () {
    testWidgets('yorum yazılır, cevap verilir, yorum silinir', (tester) async {
      telefon(tester);
      Gonderi g = gonderiBulMetinle('Hackathon');
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: g)));
      expect(find.text('Henüz yorum yok'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Ben de katılmak istiyorum');
      await tester.tap(find.byTooltip('Yorumu gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Ben de katılmak istiyorum'), findsOneWidget);
      expect(g.yorumSayisi, 1);

      await tester.tap(find.text('Cevapla'));
      await tester.pump();
      expect(find.text('Deniz Yaman cevap veriyorsun'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Harika, yazıyorum');
      await tester.tap(find.byTooltip('Yorumu gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Harika, yazıyorum'), findsOneWidget);
      expect(gonderiYorumlari.last.ustYorumId, gonderiYorumlari[gonderiYorumlari.length - 2].id);
      expect(find.text('Cevapla'), findsOneWidget); // cevaplara "Cevapla" yok

      await tester.tap(find.byTooltip('Yorum seçenekleri').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yorumu sil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Ben de katılmak istiyorum'), findsNothing);
      expect(find.text('Harika, yazıyorum'), findsNothing); // cevap da gizlendi
      expect(g.yorumSayisi, 0);
    });

    testWidgets('doğrulanmamış öğrenci yorum yazamaz, yönlendirme görür; admin yazma alanı görmez',
        (tester) async {
      telefon(tester);
      Gonderi g = gonderiBulMetinle('Hackathon');
      aktifKullanici = can;
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: g)));
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('önce Profil → Üniversite doğrulaması'), findsOneWidget);

      aktifKullanici = admin;
      await tester
          .pumpWidget(uygulamaIcinde(GonderiDetayEkrani(key: const ValueKey('a'), gonderi: g)));
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('Üniversite doğrulaması'), findsNothing);
    });

    testWidgets('görünmeyen gönderide erişim engeli ekranı çıkar', (tester) async {
      telefon(tester);
      Gonderi ozel = gonderiPaylas(
        const GonderiBilgisi(metin: 'Özel', gorunurluk: gorunurlukUniversite),
        yapan: deniz,
      );
      aktifKullanici = ayse;
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: ozel)));
      expect(find.text('Bu gönderiye ulaşamıyorsun'), findsOneWidget);
    });

    testWidgets('incelemedeki gönderi yazarına uyarıyla görünür', (tester) async {
      telefon(tester);
      Gonderi g = gonderiPaylas(const GonderiBilgisi(metin: 'İncelenecek'), yapan: deniz);
      gonderiyiIncelemeyeAl(g);
      await tester.pumpWidget(uygulamaIcinde(GonderiDetayEkrani(gonderi: g)));
      expect(find.text('Gönderin inceleniyor'), findsOneWidget);
      expect(find.byType(TextField), findsNothing); // yorum kapalı
    });
  });

  group('Paylaşma formu', () {
    testWidgets('yeni gönderi paylaşılır ve akışın başında görünür', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await tester.tap(find.text('Kampüsle bir şey paylaş'));
      await tester.pumpAndSettle();
      expect(find.text('Gönderi paylaş'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Merhaba kampüs #selam');
      await sekmeSec(tester, 'Ders');
      expect(find.text('Uygulamadaki herkes görebilir'), findsOneWidget);
      await tester.tap(find.text('Üniversitem').last);
      await tester.pump();
      expect(find.text('Sadece Kampüs360 Üniversitesi öğrencileri görür'), findsOneWidget);
      await tester.tap(find.byTooltip('Fotoğraf ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Galeriden seç'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Paylaş').last);
      await tester.pumpAndSettle();

      Gonderi yeni = gonderiler.first;
      expect(yeni.metin, 'Merhaba kampüs #selam');
      expect(yeni.kategori, 'Ders');
      expect(yeni.gorunurluk, gorunurlukUniversite);
      expect(yuklenenFotografMi(yeni.medya.single), isTrue);
      await sekmeSec(tester, 'En Yeniler');
      expect(find.byKey(ValueKey(yeni.id)), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is KapakGorseli && w.gorsel == yeni.medya.single),
          findsOneWidget);
    });

    testWidgets('kural hatası formda mesajla gösterilir; ekran açık kalır', (tester) async {
      telefon(tester);
      await ustundeAc(tester, const GonderiOlusturEkrani());
      await tester.enterText(
          find.byType(TextField).first, List.generate(12, (i) => '#etiket$i').join(' '));
      await tester.pump();
      await tester.ensureVisible(find.text('Paylaş'));
      await tester.tap(find.text('Paylaş'));
      await tester.pumpAndSettle();
      expect(find.textContaining('etiket kullanabilirsin'), findsOneWidget);
      expect(find.byType(GonderiOlusturEkrani), findsOneWidget);
    });

    testWidgets('Paylaş: yazı da fotoğraf da yokken pasif, biri olunca açık', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const GonderiOlusturEkrani());
      bool acik() =>
          tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Paylaş')).onPressed !=
          null;
      expect(acik(), isFalse);
      await tester.enterText(find.byType(TextField).first, '   ');
      await tester.pump();
      expect(acik(), isFalse);
      await tester.enterText(find.byType(TextField).first, 'Merhaba');
      await tester.pump();
      expect(acik(), isTrue);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.tap(find.byTooltip('Fotoğraf ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Galeriden seç'));
      await tester.pumpAndSettle();
      expect(acik(), isTrue); // yalnızca fotoğraf da paylaşılabilir
    });

    testWidgets('en fazla 4 fotoğraf eklenebilir; fotoğraf kaldırılabilir', (tester) async {
      telefon(tester);
      await ustundeAc(tester, const GonderiOlusturEkrani());
      for (int i = 0; i < enFazlaMedya; i++) {
        await tester.tap(find.byTooltip('Fotoğraf ekle'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kamerayla çek'));
        await tester.pumpAndSettle();
      }
      expect(find.byTooltip('Fotoğraf ekle'), findsNothing);
      expect(find.byTooltip('Fotoğrafı kaldır'), findsNWidgets(enFazlaMedya));
      await tester.tap(find.byTooltip('Fotoğrafı kaldır').first);
      await tester.pump();
      expect(find.byTooltip('Fotoğraf ekle'), findsOneWidget);
    });

    testWidgets('doğrulanmamış öğrenci formu göremez, doğrulamaya yönlendirilir', (tester) async {
      telefon(tester);
      aktifKullanici = can;
      await tester.pumpWidget(uygulamaIcinde(const GonderiOlusturEkrani()));
      expect(find.text('Önce üniversiteni doğrula'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Üniversiteni doğrula'), findsOneWidget);
    });

    testWidgets('admin formu açamaz', (tester) async {
      telefon(tester);
      aktifKullanici = admin;
      await tester.pumpWidget(uygulamaIcinde(const GonderiOlusturEkrani()));
      expect(find.text('Gönderi paylaşamazsın'), findsOneWidget);
    });
  });

  testWidgets('Profil: Kaydettiklerim ve Engellediğim kişiler satırları sayıları gösterir',
      (tester) async {
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(uygulamaIcinde(const ProfilEkrani()));
    expect(find.text('Kaydettiklerim'), findsOneWidget);
    expect(find.text('1 gönderi'), findsOneWidget); // örnek veride Deniz 1 gönderi kaydetmiş
    expect(find.text('Engellediğim kişiler'), findsOneWidget);
    expect(find.text('0 kişi'), findsOneWidget);
  });

  testWidgets('Paylaş menüsünde Gönderi seçeneği: öğrenci görür, admin görmez', (tester) async {
    telefon(tester);
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Kampüsle bir şey paylaş, fotoğraf ekle'), findsOneWidget);
    await tester.tap(find.text('Gönderi'));
    await tester.pumpAndSettle();
    expect(find.byType(GonderiOlusturEkrani), findsOneWidget);

    aktifKullanici = admin;
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran(key: ValueKey('a'))));
    await tester.tap(find.text('Paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Kampüsle bir şey paylaş, fotoğraf ekle'), findsNothing);
  });
}

int hepsiniGetirSayisi(String sekme) {
  int sayi = 0;
  GonderiImleci? imlec;
  do {
    GonderiSayfasi s = gonderiAkisi(sekme, imlec: imlec, adet: 100);
    sayi += s.gonderiler.length;
    imlec = s.sonraki;
  } while (imlec != null);
  return sayi;
}
