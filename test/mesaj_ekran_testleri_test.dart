// MESAJLAŞMA EKRAN TESTLERİ (Modül H, Faz 8)
// Sohbet ekranı (gönderme, fotoğraf, okundu işareti, yazıyor, sayfalı geçmiş, seçenekler,
// şikâyet, engel, yazamama durumu), Mesajlar listesi ve eşleşmeden sohbete geçiş.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesajlar_ekrani.dart';
import 'package:kampus360/modul_h_mesajlar/sohbet_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesmelerim_ekrani.dart';
import 'package:kampus360/ortak/fotograf.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

void uzunEkran(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 4000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();
  fotografiTaklitEt();

  Sohbet denizMert() => sohbetBaslat(mert, yapan: deniz);

  group('Sohbet ekranı', () {
    testWidgets('başlık, mesajlar ve okundu işareti görünür', (tester) async {
      final semantik = tester.ensureSemantics();
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: denizMert()));

      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.textContaining('Flutter Atölyesi için'), findsOneWidget);
      expect(find.textContaining('Evet, Flutter kurulu'), findsOneWidget);
      // Deniz'in tek mesajını Mert okumuş (okunan: 2)
      expect(find.byIcon(Icons.done_all), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Okundu')), findsOneWidget);
      expect(find.byTooltip('Fotoğraf gönder'), findsOneWidget);
      expect(find.byTooltip('Sohbet seçenekleri'), findsOneWidget);
      semantik.dispose();
    });

    testWidgets('mesaj gönderilir; karşı taraf okumadıkça tek tik kalır', (tester) async {
      final semantik = tester.ensureSemantics();
      uzunEkran(tester);
      Sohbet s = denizMert();
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.enterText(find.byType(TextField), 'Teşekkürler, getireceğim!');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pumpAndSettle();

      expect(find.text('Teşekkürler, getireceğim!'), findsOneWidget);
      expect(s.mesajlar.last.gonderenEposta, deniz.eposta);
      expect(find.byIcon(Icons.done), findsOneWidget); // yeni mesaj henüz okunmadı
      expect(find.byIcon(Icons.done_all), findsOneWidget); // eski mesaj okundu
      expect(find.bySemanticsLabel(RegExp('Gönderildi')), findsOneWidget);
      // Alan temizlendi
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      semantik.dispose();
    });

    testWidgets('gün değişince araya tarih girer, aynı günde tek kez yazar', (tester) async {
      Sohbet s = denizMert(); // iki örnek mesaj da 23 Kasım 2026
      DateTime saat = DateTime(2026, 11, 24, 23, 50);
      mesajSaati = () => saat;
      mesajGonder(s, 'dünkü', yapan: deniz);
      saat = DateTime(2026, 11, 25, 0, 10);
      mesajGonder(s, 'bugünkü', yapan: deniz);
      mesajGonder(s, 'bugünkü ikinci', yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      for (String gun in ['23 Kasım', 'Dün', 'Bugün']) {
        expect(find.text(gun), findsOneWidget, reason: gun);
      }
      expect(tester.getTopLeft(find.text('Dün')).dy,
          lessThan(tester.getTopLeft(find.text('dünkü')).dy));
      expect(tester.getTopLeft(find.text('Bugün')).dy,
          greaterThan(tester.getTopLeft(find.text('dünkü')).dy));
      expect(mesajGunu(DateTime(2025, 11, 23)), '23 Kasım 2025');
    });

    testWidgets('boş mesaj gönderilmez', (tester) async {
      uzunEkran(tester);
      Sohbet s = denizMert();
      int adet = s.mesajlar.length;
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pumpAndSettle();
      expect(s.mesajlar.length, adet);
    });

    testWidgets('fotoğraf gönderilir ve balonda görünür', (tester) async {
      uzunEkran(tester);
      Sohbet s = denizMert();
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.tap(find.byTooltip('Fotoğraf gönder'));
      await tester.pumpAndSettle();
      expect(find.text('Kamerayla çek'), findsOneWidget);
      await tester.tap(find.text('Galeriden seç'));
      await tester.pumpAndSettle();

      expect(yuklenenFotografMi(s.mesajlar.last.gorsel), isTrue);
      expect(s.mesajlar.last.metin, isEmpty);
      expect(find.byType(Fotograf), findsOneWidget);
      await tester.tap(find.byType(Fotograf)); // tam ekran açılır
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
    });

    testWidgets('gönderim sınırı aşılınca uyarı görünür', (tester) async {
      DateTime saat = DateTime(2030, 1, 1, 12);
      mesajSaati = () => saat;
      Sohbet s = denizMert();
      for (int i = 0; i < mesajDakikaSiniri; i++) {
        mesajGonder(s, 'm$i', yapan: deniz);
      }
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.enterText(find.byType(TextField), 'fazla');
      await tester.tap(find.byTooltip('Gönder'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Çok hızlı mesaj gönderiyorsun'), findsOneWidget);
      expect(s.mesajlar.last.metin, isNot('fazla')); // mesaj gitmedi (yazı alanında kalır)
    });

    testWidgets('karşı taraf yazarken "yazıyor…" görünür, süre dolunca kalkar', (tester) async {
      DateTime saat = DateTime(2030, 1, 1, 12);
      mesajSaati = () => saat;
      Sohbet s = denizMert();
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      expect(find.text('yazıyor…'), findsNothing);

      yaziyorBildir(s, yapan: mert);
      await tester.pump(const Duration(seconds: 1)); // ekran saniyede bir kontrol eder
      expect(find.text('yazıyor…'), findsOneWidget);

      saat = saat.add(yaziyorSuresi + const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('yazıyor…'), findsNothing);
    });

    testWidgets('yazarken benim "yazıyor" bilgim işaretlenir; ekrandan çıkınca silinir',
        (tester) async {
      uzunEkran(tester);
      Sohbet s = denizMert();
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.enterText(find.byType(TextField), 'ya');
      expect(s.yaziyor.containsKey(deniz.eposta), isTrue);
      await tester.enterText(find.byType(TextField), '');
      expect(s.yaziyor.containsKey(deniz.eposta), isFalse);
      await tester.enterText(find.byType(TextField), 'yaz');
      expect(s.yaziyor.containsKey(deniz.eposta), isTrue);
      await tester.tap(find.byIcon(Icons.undo)); // geri
      await tester.pumpAndSettle();
      expect(s.yaziyor.containsKey(deniz.eposta), isFalse);
    });

    testWidgets('eşleşilen kişinin başlığında "Eşleştiniz" yazar', (tester) async {
      begen(mert.eposta, yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: denizMert()));
      expect(find.text('Eşleştiniz'), findsOneWidget);
    });

    testWidgets('mesaj geçmişi sayfa sayfa yüklenir', (tester) async {
      Sohbet s = denizMert();
      DateTime saat = DateTime(2030, 1, 1);
      for (int i = 0; i < 40; i++) {
        saat = saat.add(const Duration(minutes: 2));
        mesajSaati = () => saat;
        mesajGonder(s, 'ileti$i', yapan: i.isEven ? deniz : mert);
      }
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: s));

      // Son 30 mesaj: en eski seed mesajları ve ileti0..ileti9 henüz yok
      expect(find.text('ileti39'), findsOneWidget);
      expect(find.text('ileti9'), findsNothing);
      expect(find.textContaining('Flutter Atölyesi için'), findsNothing);
      expect(find.text('Önceki mesajları göster'), findsOneWidget);

      await tester.tap(find.text('Önceki mesajları göster'));
      await tester.pumpAndSettle();
      expect(find.text('ileti9'), findsOneWidget);
      expect(find.textContaining('Flutter Atölyesi için'), findsOneWidget);
      expect(find.text('Önceki mesajları göster'), findsNothing); // hepsi yüklendi
    });
  });

  group('Seçenekler, şikâyet ve engel', () {
    testWidgets('menüde profil, şikâyet ve engelleme seçenekleri var', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: denizMert()));
      await tester.tap(find.byTooltip('Sohbet seçenekleri'));
      await tester.pumpAndSettle();
      expect(find.text('Profili gör'), findsOneWidget);
      expect(find.text('Sohbeti şikâyet et'), findsOneWidget);
      expect(find.text('Kullanıcıyı engelle'), findsOneWidget);
    });

    testWidgets('Profili gör kişinin profilini açar', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: denizMert()));
      await tester.tap(find.byTooltip('Sohbet seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profili gör'));
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
    });

    testWidgets('sohbeti şikâyet et: neden seçilir, şikâyet kanıtla kaydedilir', (tester) async {
      uzunEkran(tester);
      Sohbet s = denizMert();
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.tap(find.byTooltip('Sohbet seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sohbeti şikâyet et'));
      await tester.pumpAndSettle();
      expect(find.textContaining('son mesajları yönetime iletilir'), findsWidgets);
      await tester.tap(find.text('Taciz veya hakaret'));
      await tester.pumpAndSettle();

      expect(find.text('Şikâyetin alındı, teşekkürler'), findsOneWidget);
      Sikayet k = sikayetler.singleWhere((x) => x.hedefTuru == hedefSohbet);
      expect(k.hedefId, '${s.no}');
      expect(k.bildirenEposta, deniz.eposta);
      expect(k.kanit.last, contains('Evet, Flutter kurulu'));
    });

    testWidgets('engelle: onay ister, engeller ve sohbetten çıkar', (tester) async {
      uzunEkran(tester);
      Sohbet s = denizMert();
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.tap(find.byTooltip('Sohbet seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kullanıcıyı engelle'));
      await tester.pumpAndSettle();
      expect(find.text('Mert Aydın engellensin mi?'), findsOneWidget);

      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(engelVarMi(deniz.eposta, mert.eposta), isFalse);
      expect(find.byType(SohbetEkrani), findsOneWidget);

      await tester.tap(find.byTooltip('Sohbet seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kullanıcıyı engelle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Engelle'));
      await tester.pumpAndSettle();
      expect(engelVarMi(deniz.eposta, mert.eposta), isTrue);
      expect(find.byType(SohbetEkrani), findsNothing); // sohbetten çıkıldı
      expect(sohbetlerim(deniz), isEmpty);
    });

    testWidgets('üniversite yönetimiyle sohbette engel ve profil seçeneği yok', (tester) async {
      Sohbet s = sohbetBaslat(admin, yapan: deniz);
      mesajGonder(s, 'Merhaba', yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      await tester.tap(find.byTooltip('Sohbet seçenekleri'));
      await tester.pumpAndSettle();
      expect(find.text('Sohbeti şikâyet et'), findsOneWidget);
      expect(find.text('Kullanıcıyı engelle'), findsNothing);
      expect(find.text('Profili gör'), findsNothing);
    });

    testWidgets('engel varsa yazma alanı yerine uyarı görünür', (tester) async {
      Sohbet s = denizMert();
      kullaniciyiEngelle(deniz.eposta, yapan: mert); // Mert, Deniz'i engelledi
      uzunEkran(tester);
      await ustundeAc(tester, SohbetEkrani(sohbet: s));
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Mesaj gönderemezsin'), findsOneWidget);
      expect(find.byTooltip('Fotoğraf gönder'), findsNothing);
    });
  });

  group('Mesajlar listesi ve eşleşme', () {
    Future<void> listeAc(WidgetTester tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(
        uygulamaIcinde(Scaffold(body: SafeArea(child: MesajlarEkrani(degisti: () {})))),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('fotoğraf mesajı listede "Fotoğraf" olarak önizlenir', (tester) async {
      mesajGonder(denizMert(), '', yapan: deniz, gorsel: 'Kamera');
      await listeAc(tester);
      expect(find.text('Sen: Fotoğraf'), findsOneWidget);
    });

    testWidgets('eşleşilen kişinin satırında eşleşme işareti var', (tester) async {
      await listeAc(tester);
      expect(find.byTooltip('Eşleşme'), findsNothing);
      begen(mert.eposta, yapan: deniz);
      await listeAc(tester);
      expect(find.byTooltip('Eşleşme'), findsOneWidget);
    });

    testWidgets('engellenen kişi sohbet listesinde ve "Yeni mesaj" seçiminde görünmez',
        (tester) async {
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      await listeAc(tester);
      expect(find.text('Henüz mesajın yok'), findsOneWidget);
      await tester.tap(find.byTooltip('Yeni mesaj'));
      await tester.pumpAndSettle();
      expect(find.text('Kime yazmak istiyorsun?'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsNothing);
      expect(find.text('Elif Kaya'), findsOneWidget);
    });

    testWidgets('Eşleşmelerim → Mesaj gönder sohbeti açar', (tester) async {
      begen(mert.eposta, yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, const EslesmelerimEkrani());
      expect(find.text('Mesaj gönder'), findsOneWidget);
      await tester.tap(find.text('Mesaj gönder'));
      await tester.pumpAndSettle();
      expect(find.byType(SohbetEkrani), findsOneWidget);
      expect(find.text('Eşleştiniz'), findsOneWidget);
    });
  });

  group('Kod güvencesi', () {
    test('sohbet ekranı kişisel veri alanlarını kullanmaz ve ham mesaj listesini okumaz', () {
      String kaynak = File('lib/modul_h_mesajlar/sohbet_ekrani.dart').readAsStringSync();
      expect(kaynak.contains('.telefon'), isFalse);
      expect(kaynak.contains('.ogrenciNo'), isFalse);
      expect(kaynak.contains('.universiteEpostasi'), isFalse);
      expect(kaynak.contains('.sifre'), isFalse);
      // Mesajlar yalnızca kural fonksiyonu üzerinden (katılımcı denetimiyle) okunur
      expect(kaynak.contains('sohbet.mesajlar'), isFalse);
      expect(kaynak.contains('mesajSayfasi('), isTrue);
    });
  });
}
