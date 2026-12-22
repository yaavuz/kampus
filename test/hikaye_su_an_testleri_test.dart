// Kampüs Hikâyeleri ve Kampüste Şu An (ön yüz prototipi) testleri
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_verileri.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_ekle_ekrani.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_goruntuleyici.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_seridi.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_verileri.dart';
import 'package:kampus360/modul_q_su_an/su_an_ekrani.dart';
import 'package:kampus360/modul_q_su_an/su_an_sohbet_ekrani.dart';
import 'package:kampus360/modul_q_su_an/su_an_verileri.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

// Görseller testte yüklenmediğinden yükleniyor göstergesi döner; pumpAndSettle yerine sabit bekleme
Future<void> bekle(WidgetTester tester) async {
  for (int i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Matcher hata(String parca) =>
    throwsA(isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)));

void main() {
  gonderiVerisiniKoru();
  late DateTime simdi;
  setUp(() {
    veriyiKoru();
    simdi = DateTime(2026, 12, 20, 12);
    hikayeSaati = () => simdi;
    hikayeler = ornekHikayeler();
    aktiviteler = ornekAktiviteler();
    aktifKullanici = deniz;
    addTearDown(() => hikayeSaati = DateTime.now);
  });

  group('Hikâye kuralları', () {
    test('24 saati dolan hikâye görünmez; şerit sırası: sen, görülmemiş, görülmüş', () {
      List<HikayeGrubu> gruplar = hikayeGruplari(deniz);
      expect(gruplar.expand((g) => g.hikayeler).where((h) => hikayeSuresiDolduMu(h)), isEmpty);
      expect(hikayeler.where((h) => hikayeSuresiDolduMu(h)), hasLength(1));
      List<bool> goruldu = [for (HikayeGrubu g in gruplar) g.gorulduMu(deniz)];
      expect(goruldu.indexOf(true), greaterThan(goruldu.lastIndexOf(false)));

      Hikaye benim = hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Merhaba'));
      expect(hikayeGruplari(deniz).first.yazarEposta, deniz.eposta);
      simdi = simdi.add(const Duration(hours: 24));
      expect(hikayeGorunurMu(benim, deniz), isFalse);
      expect(kendiHikayelerim(deniz), isNull);
    });

    test('paylaşma doğrulaması ve yönetim hesabı', () {
      expect(() => hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: '  ')), hata('yaz'));
      expect(() => hikayePaylas(const HikayeBilgisi(tur: hikayeFoto)), hata('fotoğraf'));
      expect(() => hikayePaylas(const HikayeBilgisi(tur: hikayeVideo)), hata('video'));
      expect(
        () => hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'x'), yapan: admin),
        hata('yönetimi'),
      );
      Hikaye h = hikayePaylas(
          HikayeBilgisi(tur: hikayeFoto, gorsel: ornekGaleri.first, metin: ' Kampüs '));
      expect(h.metin, 'Kampüs');
      expect(h.yazarEposta, deniz.eposta);
    });

    test('görüldü, tepki (değiştir/geri al), yanıt ve silme yetkisi', () {
      Hikaye h = hikayeGruplari(deniz)[0].hikayeler.first;
      hikayeyiGorulduYap(h, deniz);
      expect(h.gorenler, contains(deniz.eposta));
      expect(hikayeyeTepkiVer(h, '❤️'), '❤️');
      expect(hikayeyeTepkiVer(h, '🔥'), '🔥');
      expect(h.tepkiler[deniz.eposta], '🔥');
      expect(hikayeyeTepkiVer(h, '🔥'), isNull);
      expect(h.tepkiler, isEmpty);
      expect(() => hikayeyeYanitVer(h, '   '), hata('boş'));
      hikayeyeYanitVer(h, 'Harika!');
      expect(h.yanitlar.single.yazarEposta, deniz.eposta);
      expect(() => hikayeyiSil(h), hata('kendi'));

      Hikaye benim = hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Ben'));
      hikayeyiGorulduYap(benim, deniz);
      expect(benim.gorenler, isEmpty); // kendi görmen sayılmaz
      expect(() => hikayeyeTepkiVer(benim, '❤️'), hata('Kendi'));
      expect(() => hikayeyeYanitVer(benim, 'x'), hata('Kendi'));
      hikayeyiSil(benim);
      expect(hikayeler, isNot(contains(benim)));
    });

    test('engellenen kişinin hikâyesi görünmez', () {
      String zeynep = ornekOgrenciler.first.eposta;
      expect(hikayeGruplari(deniz).any((g) => g.yazarEposta == zeynep), isTrue);
      engellemeler.add(Engelleme(
          engelleyenEposta: deniz.eposta, engellenenEposta: zeynep, zaman: DateTime.now()));
      expect(hikayeGruplari(deniz).any((g) => g.yazarEposta == zeynep), isFalse);
    });
  });

  group('Kampüste şu an kuralları', () {
    test('en yeni üstte, süresi dolan yok, kategori süzgeci', () {
      List<Aktivite> liste = aktiviteAkisi();
      for (int i = 1; i < liste.length; i++) {
        expect(liste[i - 1].olusturma.isAfter(liste[i].olusturma), isTrue);
      }
      expect(liste.any(aktiviteSuresiDolduMu), isFalse);
      expect(aktiviteAkisi(kategori: 'Kahve içiyorum').every((a) => a.kategori == 'Kahve içiyorum'),
          isTrue);
      Aktivite yeni = aktivitePaylas(
          const AktiviteBilgisi(kategori: 'Spor yapıyorum', konum: 'Spor Salonu', metin: 'Basket'));
      expect(aktiviteAkisi().first, same(yeni));
      simdi = simdi.add(aktiviteOmru);
      expect(aktiviteAkisi(), isNot(contains(yeni)));
    });

    test('paylaşma doğrulaması, katılım değiştirme ve silme', () {
      expect(() => aktivitePaylas(const AktiviteBilgisi(kategori: 'Uçmak', konum: 'Yemekhane')),
          hata('kategori'));
      expect(() => aktivitePaylas(const AktiviteBilgisi(kategori: 'Diğer', konum: 'Mars')),
          hata('konum'));
      expect(
        () => aktivitePaylas(const AktiviteBilgisi(kategori: 'Diğer', konum: 'Yemekhane'),
            yapan: admin),
        hata('yönetimi'),
      );
      Aktivite benim =
          aktivitePaylas(const AktiviteBilgisi(kategori: 'Kahve içiyorum', konum: 'Kampüs Kafe'));
      expect(() => aktiviteKatiliminiDegistir(benim), hata('Kendi'));
      expect(aktiviteKatiliminiDegistir(benim, yapan: mert), isTrue);
      expect(benim.katilanlar, {mert.eposta});
      expect(aktiviteKatiliminiDegistir(benim, yapan: mert), isFalse);
      expect(benim.katilanlar, isEmpty);
      expect(() => aktiviteyiSil(benim, yapan: mert), hata('kendi'));
      aktiviteyiSil(benim);
      expect(aktiviteler, isNot(contains(benim)));
    });
  });

  group('Şu an: kalan süre ve grup sohbeti', () {
    Aktivite yeni() =>
        aktivitePaylas(const AktiviteBilgisi(kategori: 'Kahve içiyorum', konum: 'Kampüs Kafe'));

    test('kalan süre yazısı', () {
      Aktivite a = yeni();
      expect(kalanSure(a), '4 sa kaldı');
      simdi = simdi.add(const Duration(minutes: 50));
      expect(kalanSure(a), '3 sa kaldı');
      simdi = simdi.add(const Duration(hours: 2, minutes: 45));
      expect(kalanSure(a), '25 dk kaldı');
    });

    test('yalnızca sahibi ve katılanlar yazışır; vazgeçen ve süresi dolan yazamaz', () {
      Aktivite a = yeni();
      expect(suAnSohbetindeMi(a), isFalse); // henüz kimse katılmadı
      expect(() => suAnMesajiGonder(a, 'x', yapan: mert), hata('katılanlar'));
      aktiviteKatiliminiDegistir(a, yapan: mert);
      suAnMesajiGonder(a, '  Geliyorum  ', yapan: mert);
      suAnMesajiGonder(a, 'Bekliyorum');
      expect([for (Mesaj m in suAnMesajlari(a)) m.metin], ['Geliyorum', 'Bekliyorum']);
      expect(suAnMesajlari(a, admin), isEmpty);
      expect(() => suAnMesajiGonder(a, '  '), hata('Boş'));
      expect(() => suAnMesajiGonder(a, 'a' * 501), hata('500'));
      aktiviteKatiliminiDegistir(a, yapan: mert);
      expect(() => suAnMesajiGonder(a, 'x', yapan: mert), hata('katılanlar'));
      aktiviteKatiliminiDegistir(a, yapan: mert);
      simdi = simdi.add(aktiviteOmru);
      expect(() => suAnMesajiGonder(a, 'x'), hata('süresi doldu'));
    });

    test('dakikada en çok $mesajDakikaSiniri mesaj; engellenen katılımcının mesajı görünmez', () {
      Aktivite a = yeni();
      String zeynep = ornekOgrenciler.first.eposta;
      a.katilanlar.addAll([mert.eposta, zeynep]);
      a.mesajlar.add(Mesaj(gonderenEposta: zeynep, metin: 'Selam', zaman: simdi));
      for (int i = 0; i < mesajDakikaSiniri; i++) {
        suAnMesajiGonder(a, '$i', yapan: mert);
      }
      expect(() => suAnMesajiGonder(a, 'fazla', yapan: mert), hata('hızlı'));
      expect(suAnMesajlari(a).any((m) => m.metin == 'Selam'), isTrue);
      engellemeler.add(Engelleme(
          engelleyenEposta: deniz.eposta, engellenenEposta: zeynep, zaman: DateTime.now()));
      expect(suAnMesajlari(a).any((m) => m.metin == 'Selam'), isFalse);
    });

    testWidgets('katılınca sohbet açılır, mesaj yazılır; vazgeçince kapanır', (tester) async {
      buyukEkran(tester);
      Aktivite selin = aktiviteAkisi().firstWhere((a) => a.yazarEposta.startsWith('selin'));
      Finder dugme = find.byKey(ValueKey('su-an-sohbet-${selin.id}'));
      await tester.pumpWidget(uygulamaIcinde(const SuAnEkrani()));
      expect(dugme, findsNothing);
      await tester.tap(find.byKey(ValueKey('katil-${selin.id}')));
      await tester.pump();
      await tester.tap(dugme);
      await bekle(tester);
      expect(find.byType(SuAnSohbetEkrani), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Yoldayım');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pump();
      expect(find.text('Yoldayım'), findsOneWidget);
      expect(selin.mesajlar.single.gonderenEposta, deniz.eposta);
      aktiviteKatiliminiDegistir(selin);
      await tester.pump(const Duration(minutes: 1)); // ekran dakikada bir yenilenir
      expect(find.text('Sohbet kapandı'), findsOneWidget);
      expect(find.text('Yoldayım'), findsNothing);
    });
  });

  group('Arayüz', () {
    testWidgets('akışta hikâye şeridi ve Kampüste şu an görünür', (tester) async {
      await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
      await tester.pump();
      expect(find.byType(HikayeSeridi), findsOneWidget);
      expect(find.text('Hikâye ekle'), findsOneWidget);
      expect(find.byType(SuAnBolumu), findsOneWidget);
      expect(find.text('Kampüste şu an'), findsOneWidget);
    });

    testWidgets('görüntüleyici: ilerleme, sonraki hikâye, tepki, yanıt, görüldü', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: HikayeSeridi())));
      HikayeGrubu ilk = hikayeGruplari(deniz).first; // Deniz'in hikâyesi yok: ilk başkası
      expect(ilk.yazarEposta, isNot(deniz.eposta));
      expect(ilk.gorulduMu(deniz), isFalse);
      await tester.tap(find.byKey(ValueKey('hikaye-grup-${ilk.yazarEposta}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HikayeGoruntuleyici), findsOneWidget);
      expect(ilk.hikayeler.first.gorenler, contains(deniz.eposta));

      await tester.tap(find.byKey(const ValueKey('tepki-🔥')));
      await tester.pump();
      expect(ilk.hikayeler.first.tepkiler[deniz.eposta], '🔥');
      await tester.pump(const Duration(seconds: 1)); // uçan emoji biter

      await tester.enterText(find.byKey(const ValueKey('hikaye-yanit')), 'Çok güzel');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();
      expect(ilk.hikayeler.first.yanitlar.single.metin, 'Çok güzel');
      expect(find.textContaining('gönderildi'), findsOneWidget);

      // Süre dolunca sıradaki hikâyeye geçer
      await tester.pump(fotoHikayeSuresi);
      await tester.pump(const Duration(milliseconds: 300));
      expect(ilk.hikayeler.every((h) => h.gorenler.contains(deniz.eposta)), isTrue);

      await tester.tap(find.byTooltip('Kapat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HikayeGoruntuleyici), findsNothing);
    });

    testWidgets('hikâye ekle: fotoğraf seç, paylaş; kendi hikâyeni sil', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: HikayeSeridi())));
      await tester.tap(find.byKey(const ValueKey('hikaye-ekle')));
      await bekle(tester);
      expect(find.byType(HikayeEkleEkrani), findsOneWidget);
      FilledButton paylas() =>
          tester.widget<FilledButton>(find.byKey(const ValueKey('hikaye-paylas')));
      expect(paylas().onPressed, isNull); // medya seçilmeden pasif
      await tester.tap(find.byKey(ValueKey('hikaye-galeri-${ornekGaleri[2]}')));
      await tester.pump();
      expect(paylas().onPressed, isNotNull);
      await tester.tap(find.byKey(const ValueKey('hikaye-paylas')));
      await tester.pump(const Duration(milliseconds: 500));
      await bekle(tester);
      expect(find.byType(HikayeEkleEkrani), findsNothing);
      expect(find.text('Hikâyen'), findsOneWidget);
      Hikaye benim = kendiHikayelerim(deniz)!.hikayeler.single;
      expect(benim.gorsel, ornekGaleri[2]);

      await tester.tap(find.byKey(const ValueKey('hikaye-ekle')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('hikaye-gorenler')), findsOneWidget);
      await tester.tap(find.byTooltip('Sil'));
      await bekle(tester);
      await tester.tap(find.text('Sil').last);
      await bekle(tester);
      expect(hikayeler, isNot(contains(benim)));
      expect(find.byType(HikayeGoruntuleyici), findsNothing);
      expect(find.text('Hikâye ekle'), findsOneWidget);
    });

    testWidgets('yazı hikâyesi paylaşılır', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const HikayeEkleEkrani()));
      await tester.tap(find.byKey(const ValueKey('hikaye-tur-$hikayeYazi')));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('hikaye-metni')), 'Final haftası!');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('hikaye-paylas')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(hikayeler.last.tur, hikayeYazi);
      expect(hikayeler.last.metin, 'Final haftası!');
    });

    testWidgets('Kampüste şu an: paylaş, katıl, sil, boş durum', (tester) async {
      buyukEkran(tester);
      aktifKullanici = mert;
      await tester.pumpWidget(uygulamaIcinde(const SuAnEkrani()));
      Aktivite selin = aktiviteAkisi().firstWhere((a) => a.yazarEposta.startsWith('selin'));
      await tester.tap(find.byKey(ValueKey('katil-${selin.id}')));
      await tester.pump();
      expect(selin.katilanlar, contains(mert.eposta));
      expect(find.text('Katıldın'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('su-an-yeni')));
      await bekle(tester);
      await tester.tap(find.byKey(const ValueKey('kategori-Ders çalışıyorum')));
      await tester.tap(find.byKey(const ValueKey('konum-Merkez Kütüphane')));
      await tester.enterText(find.byKey(const ValueKey('aktivite-metni')), 'Final çalışması');
      await tester.pump();
      await tester.tap(find.text('Paylaş').last);
      await bekle(tester);
      Aktivite yeni = aktiviteAkisi().first;
      expect(yeni.yazarEposta, mert.eposta);
      expect(yeni.metin, 'Final çalışması');
      expect(find.text('Final çalışması'), findsOneWidget);

      await tester.tap(find.byKey(ValueKey('sil-${yeni.id}')));
      await bekle(tester);
      await tester.tap(find.text('Sil').last);
      await bekle(tester);
      expect(aktiviteler, isNot(contains(yeni)));

      aktiviteler.clear();
      await tester.pumpWidget(uygulamaIcinde(const SuAnEkrani(key: ValueKey('bos'))));
      expect(find.text('Şu an sessiz'), findsOneWidget);
    });

    testWidgets('hikâyede seçenekler: şikâyet et, sonra kişiyi engelle', (tester) async {
      buyukEkran(tester);
      simdi = simdi.add(const Duration(minutes: 1));
      hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Selam'), yapan: mert);
      List<HikayeGrubu> gruplar = hikayeGruplari(deniz);
      String yazar = mert.eposta;
      expect(gruplar.first.yazarEposta, yazar);
      String id = gruplar.first.hikayeler[gruplar.first.ilkGorulmemis(deniz)].id;
      await tester.pumpWidget(uygulamaIcinde(HikayeGoruntuleyici(gruplar: gruplar)));
      await bekle(tester);

      await tester.tap(find.byKey(const ValueKey('hikaye-secenekler')));
      await bekle(tester);
      await tester.tap(find.text('Şikâyet et'));
      await bekle(tester);
      await tester.tap(find.text('Spam veya reklam'));
      await bekle(tester);
      expect(sikayetEttiMi(hedefHikaye, id), isTrue);

      await tester.pump(const Duration(seconds: 5)); // bilgi mesajı kapansın
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(uygulamaIcinde(HikayeGoruntuleyici(gruplar: gruplar)));
      await bekle(tester);
      await tester.tap(find.byKey(const ValueKey('hikaye-secenekler')));
      await bekle(tester);
      await tester.tap(find.text('Kişiyi engelle'));
      await bekle(tester);
      await tester.tap(find.text('Engelle').last);
      await bekle(tester);
      expect(engelledimMi(deniz.eposta, yazar), isTrue);
      expect(hikayeGruplari(deniz).any((g) => g.yazarEposta == yazar), isFalse);
      expect(find.byType(HikayeGoruntuleyici), findsOneWidget); // sıradaki kişiye geçti
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('Kampüste şu an: başkasının paylaşımını şikâyet et ve engelle', (tester) async {
      buyukEkran(tester);
      Aktivite a = aktivitePaylas(
          AktiviteBilgisi(kategori: aktiviteKategorileri.first.ad, konum: kampusKonumlari.first),
          yapan: mert);
      await tester.pumpWidget(uygulamaIcinde(const SuAnEkrani()));
      Finder dugme = find.byKey(ValueKey('secenekler-${a.id}'));
      await tester.tap(dugme);
      await bekle(tester);
      await tester.tap(find.text('Şikâyet et'));
      await bekle(tester);
      await tester.tap(find.text('Uygunsuz içerik'));
      await bekle(tester);
      expect(sikayetEttiMi(hedefSuAn, a.id), isTrue);
      await tester.tap(dugme);
      await bekle(tester);
      expect(find.text('Şikâyet edildi'), findsOneWidget);
      await tester.tap(find.text('Kişiyi engelle'));
      await bekle(tester);
      await tester.tap(find.text('Engelle').last);
      await bekle(tester);
      expect(dugme, findsNothing);
      await tester.pump(const Duration(seconds: 5));
    });

    test('hikâye ve şu an şikâyeti: kurallar, inceleme ve kaldırma', () {
      Hikaye h = hikayeler.firstWhere((h) => hikayeGorunurMu(h, deniz));
      Aktivite a = aktiviteAkisi().firstWhere((a) => a.yazarEposta != deniz.eposta);
      Hikaye benim = hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Benim'));
      expect(() => sikayetEt(hedefHikaye, benim.id, 'Diğer'), hata('Kendi'));
      expect(() => sikayetEt(hedefHikaye, 'hikaye-yok', 'Diğer'), hata('ulaşamıyorsun'));
      expect(() => hikayeyiSil(h), hata('Yalnızca kendi'));
      sikayetEt(hedefHikaye, h.id, 'Diğer');
      sikayetEt(hedefSuAn, a.id, 'Diğer');
      expect(() => sikayetEt(hedefSuAn, a.id, 'Diğer'), hata('zaten'));

      SikayetGrubu hikayeSikayeti = sikayetKuyrugu(hedefTuru: hedefHikaye, yapan: admin).single;
      expect(hikayeSikayeti.kanit, isNotEmpty);
      sikayetiSonuclandir(hikayeSikayeti, kararKaldir, neden: 'Kural ihlali', yapan: admin);
      expect(hikayeler, isNot(contains(h)));
      expect(sikayetHedefOzeti(hikayeSikayeti), contains('artık yayında değil'));

      // Süresi dolup kaybolmuş paylaşımın şikâyeti de sonuçlandırılabilir
      SikayetGrubu suAn = sikayetKuyrugu(hedefTuru: hedefSuAn, yapan: admin).single;
      aktiviteler.remove(a);
      expect(suAn.kanit.single, contains(a.konum));
      sikayetiSonuclandir(suAn, kararKaldir, neden: 'Kural ihlali', yapan: admin);
      expect(sikayetKuyrugu(yapan: admin).where((g) => g.hedefTuru == hedefSuAn), isEmpty);
    });

    testWidgets('görüntüleyici klavyeyle: sağ ok sonraki, Esc kapatır', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: HikayeSeridi())));
      HikayeGrubu ilk = hikayeGruplari(deniz).first;
      await tester.tap(find.byKey(ValueKey('hikaye-grup-${ilk.yazarEposta}')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(ilk.hikayeler[1].gorenler, contains(deniz.eposta));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(HikayeGoruntuleyici), findsNothing);
    });

    for (Size boyut in const [Size(320, 568), Size(375, 812), Size(1280, 800)]) {
      testWidgets('${boyut.width.toInt()} px: ekranlar taşmaz', (tester) async {
        tester.view.physicalSize = boyut;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for ((Kullanici, Widget) ekran in [
          (deniz, const AnaEkran()),
          (admin, const AnaEkran(key: ValueKey('admin'))),
          (deniz, const SuAnEkrani()),
          (deniz, const HikayeEkleEkrani()),
          (deniz, HikayeGoruntuleyici(gruplar: hikayeGruplari(deniz))),
        ]) {
          aktifKullanici = ekran.$1;
          await tester.pumpWidget(uygulamaIcinde(ekran.$2));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull, reason: ekran.$2.runtimeType.toString());
        }
        await tester.pumpWidget(const SizedBox()); // görüntüleyicinin sayacı dursun
      });
    }
  });
}
