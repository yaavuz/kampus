// KİŞİ PROFİLİ EKRAN TESTLERİ (Modül J, Faz 6)
// Kişi profili, takipçi listeleri, gizlilik ekranı, profildeki sayaçlar, fakülte alanı ve
// gönderi/yorum üzerinden profile geçiş.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_e_profil/gizlilik_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_duzenle_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_detay_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_karti.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/sohbet_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/takip_listesi_ekrani.dart';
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

  Gonderi denizinGonderisi() =>
      gonderiler.firstWhere((g) => !g.anonim && g.yazarEposta == deniz.eposta);

  group('Kişi profili', () {
    testWidgets('başkasının profili: ad, akademik bilgi, hakkında, sayaçlar; kişisel veri yok',
        (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));

      expect(find.text('Deniz Yaman'), findsWidgets); // başlık + gönderi kartları
      expect(find.text('Kampüs360 Üniversitesi'), findsWidgets);
      expect(
        find.text('Mühendislik Fakültesi · Bilgisayar Mühendisliği · 3. sınıf'),
        findsOneWidget,
      );
      expect(find.textContaining('Mobil uygulama'), findsOneWidget);
      expect(find.text('Teknoloji'), findsOneWidget);
      expect(find.text('Takipçi'), findsOneWidget);
      expect(find.text('Takip'), findsOneWidget);
      expect(find.byIcon(Icons.verified), findsWidgets);
      // E-posta, telefon, öğrenci numarası ve anonim gönderi ekranda yok
      expect(find.textContaining('ogrenci@'), findsNothing);
      expect(find.textContaining('0555'), findsNothing);
      expect(find.textContaining('100000001'), findsNothing);
      expect(find.text('Sakin Baykuş'), findsNothing);
      expect(find.byType(GonderiKarti), findsWidgets);
    });

    testWidgets('Takip et / Takibi bırak sayacı günceller', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      // Deniz zaten Mert'i takip ediyor
      expect(find.text('Seni takip ediyor'), findsOneWidget);
      await tester.tap(find.text('Sen de takip et'));
      await tester.pumpAndSettle();
      expect(takipEdiyorMu(mert.eposta, deniz.eposta), isTrue);
      expect(find.text('Takibi bırak'), findsOneWidget);
      expect(find.text('2'), findsWidgets); // Elif + Mert = 2 takipçi

      await tester.tap(find.text('Takibi bırak'));
      await tester.pumpAndSettle();
      expect(takipEdiyorMu(mert.eposta, deniz.eposta), isFalse);
      expect(find.text('Sen de takip et'), findsOneWidget);
    });

    testWidgets('engelli ya da gizli profil: "görüntülenemiyor" ve eylem yok', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      kullaniciyiEngelle(deniz.eposta, yapan: mert);
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      expect(find.text('Profil görüntülenemiyor'), findsOneWidget);
      expect(find.text('Bu profil görüntülenemiyor.'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsNothing);
      expect(find.text('Takip et'), findsNothing);
    });

    testWidgets('üniversiteye kapalı profil başka üniversiteden açılamaz', (tester) async {
      uzunEkran(tester);
      deniz.profilGorunurlugu = profilUniversiteyeAcik;
      aktifKullanici = ayse;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      expect(find.text('Profil görüntülenemiyor'), findsOneWidget);
      expect(find.text('Deniz Yaman'), findsNothing);
    });

    testWidgets('⋯ menüsü: engelleyince profil kapanır ve engel kaydedilir', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      await tester.tap(find.byTooltip('Profil seçenekleri'));
      await tester.pumpAndSettle();
      expect(find.text('Şikâyet et'), findsOneWidget);
      await tester.tap(find.text('Kullanıcıyı engelle'));
      await tester.pumpAndSettle();
      expect(find.text('Deniz Yaman engellensin mi?'), findsOneWidget);
      await tester.tap(find.text('Engelle'));
      await tester.pumpAndSettle();
      expect(engelledimMi(mert.eposta, deniz.eposta), isTrue);
      expect(find.byType(KisiProfiliEkrani), findsNothing);
    });

    testWidgets('⋯ menüsü: kullanıcı şikâyeti kaydedilir', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      await tester.tap(find.byTooltip('Profil seçenekleri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şikâyet et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Taciz veya hakaret'));
      await tester.pumpAndSettle();
      expect(sikayetEttiMi(hedefKullanici, deniz.eposta, mert), isTrue);
    });

    testWidgets('Mesaj düğmesi var olan sohbeti açar, ikincisini oluşturmaz', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      Sohbet mevcut = sohbetBaslat(deniz, yapan: mert);
      int adet = sohbetler.length;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      await tester.tap(find.text('Mesaj'));
      await tester.pumpAndSettle();
      expect(tester.widget<SohbetEkrani>(find.byType(SohbetEkrani)).sohbet, same(mevcut));
      expect(sohbetler.length, adet);
    });

    testWidgets('Mesaj düğmesi kendi profilimde, yönetimde ve engelde yok', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(
          KisiProfiliEkrani(key: const ValueKey(1), eposta: deniz.eposta))); // kendi profili
      expect(find.text('Mesaj'), findsNothing);
      aktifKullanici = admin;
      await tester.pumpWidget(
          uygulamaIcinde(KisiProfiliEkrani(key: const ValueKey(2), eposta: deniz.eposta)));
      expect(find.text('Mesaj'), findsNothing);
      aktifKullanici = mert;
      kullaniciyiEngelle(deniz.eposta);
      await tester.pumpWidget(
          uygulamaIcinde(KisiProfiliEkrani(key: const ValueKey(3), eposta: deniz.eposta)));
      expect(find.text('Mesaj'), findsNothing);
    });

    testWidgets('kendi profilim: düzenle düğmesi var, takip ve menü yok', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      expect(find.text('Profili düzenle'), findsOneWidget);
      expect(find.text('Takip et'), findsNothing);
      expect(find.byTooltip('Profil seçenekleri'), findsNothing);
    });

    testWidgets('yönetim hesabı profili açar ama takip edemez, menü görmez', (tester) async {
      uzunEkran(tester);
      aktifKullanici = admin;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      expect(find.text('Deniz Yaman'), findsWidgets);
      expect(find.text('Takip et'), findsNothing);
      expect(find.text('Sen de takip et'), findsNothing);
      expect(find.byTooltip('Profil seçenekleri'), findsNothing);
    });

    testWidgets('akademik bilgi kapalıysa başkası fakülte, bölüm ve sınıfı görmez', (tester) async {
      uzunEkran(tester);
      deniz.akademikBilgiGoster = false;
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      expect(find.textContaining('Mühendislik'), findsNothing);
      expect(find.textContaining('3. sınıf'), findsNothing);
      expect(find.text('Deniz Yaman'), findsWidgets);
    });
  });

  group('Profile geçiş', () {
    testWidgets('gönderi sahibine dokununca profili açılır', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: denizinGonderisi()));
      await tester.tap(
        find.descendant(of: find.byType(GonderiKarti), matching: find.text('Deniz Yaman')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
      expect(find.text('Gönderiler'), findsOneWidget);
    });

    testWidgets('anonim gönderide yazara dokunmak hiçbir profili açmaz', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      Gonderi baykus = gonderiler.firstWhere((g) => g.anonim && gonderiSahibiMi(g, deniz));
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: baykus));
      await tester.tap(
        find.descendant(of: find.byType(GonderiKarti), matching: find.text('Sakin Baykuş')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsNothing);
    });

    testWidgets('yorumcuya dokununca profili açılır; anonim yorumcuya dokunmak açmaz',
        (tester) async {
      uzunEkran(tester);
      aktifKullanici = deniz;
      Gonderi mertinki = gonderiler.firstWhere((g) => !g.anonim && g.yazarEposta == mert.eposta);
      GonderiYorumu? yorum = gonderiYorumlari
          .where((y) => y.gonderiId == mertinki.id && y.yazarEposta.isNotEmpty)
          .firstOrNull;
      expect(yorum, isNotNull, reason: 'örnek veride Mert gönderisine yorum var');
      Kullanici yazar = kisi(yorum!.yazarEposta);
      await ustundeAc(tester, GonderiDetayEkrani(gonderi: mertinki));
      // Yorum satırındaki ad (kartın başlığındaki ad değil)
      await tester.tap(
        find
            .descendant(
              of: find.byType(Scrollable).first,
              matching: find.text(yazar.adSoyad),
            )
            .last,
      );
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
    });

    testWidgets('profildeki gönderi kartı yeniden profile gitmez, detayı açar', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      await tester.tap(
        find.descendant(of: find.byType(GonderiKarti).first, matching: find.text('Deniz Yaman')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GonderiDetayEkrani), findsOneWidget); // gövdeye dokunmak detayı açar
      expect(
          find.byType(KisiProfiliEkrani, skipOffstage: false), findsOneWidget); // ikinci profil yok
    });
  });

  group('Takipçi listeleri', () {
    testWidgets('profildeki sayıya dokununca liste açılır; satıra dokununca profil',
        (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      await tester.tap(find.text('Takipçi'));
      await tester.pumpAndSettle();
      expect(find.byType(TakipListesiEkrani), findsOneWidget);
      expect(find.text('Takipçiler'), findsOneWidget);
      expect(find.text('Elif Kaya'), findsOneWidget);
      expect(find.text('Takipçilerden çıkar'), findsNothing); // başkasının listesi

      await tester.tap(find.text('Elif Kaya'));
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsWidgets);
      expect(find.text('Elif Kaya'), findsOneWidget);
    });

    testWidgets('takip edilenler listesi', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      await ustundeAc(tester, TakipListesiEkrani(eposta: deniz.eposta, takipciler: false));
      expect(find.text('Takip edilenler'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.text('Ayşe Tekin'), findsOneWidget);
      expect(find.text('(sen)'), findsOneWidget); // Mert kendini listede görür
    });

    testWidgets('kendi takipçi listemde takipçiyi çıkarabilirim', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, TakipListesiEkrani(eposta: deniz.eposta));
      await tester.tap(find.text('Takipçilerden çıkar'));
      await tester.pumpAndSettle();
      expect(find.text('Elif Kaya takipçilerinden çıkarılsın mı?'), findsOneWidget);
      await tester.tap(find.text('Çıkar'));
      await tester.pumpAndSettle();
      expect(takipEdiyorMu(elif.eposta, deniz.eposta), isFalse);
      expect(find.text('Henüz takipçi yok'), findsOneWidget);
    });

    testWidgets('kendi takip listemde takibi bırakabilirim', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, TakipListesiEkrani(eposta: deniz.eposta, takipciler: false));
      expect(find.text('Takibi bırak'), findsNWidgets(2));
      await tester.tap(find.text('Takibi bırak').first);
      await tester.pumpAndSettle();
      expect(takipEdilenSayisi(deniz.eposta), 1);
      expect(find.text('Takibi bırak'), findsOneWidget);
    });

    testWidgets('liste gizliyse sayılar görünür ama dokunulmaz; doğrudan açılırsa hata gösterir',
        (tester) async {
      uzunEkran(tester);
      deniz.takipListesiniGoster = false;
      aktifKullanici = mert;
      await ustundeAc(tester, KisiProfiliEkrani(eposta: deniz.eposta));
      expect(find.text('Takipçi'), findsOneWidget);
      await tester.tap(find.text('Takipçi'));
      await tester.pumpAndSettle();
      expect(find.byType(TakipListesiEkrani), findsNothing);
    });

    testWidgets('liste gizliyse doğrudan açılırsa hata mesajı gösterir', (tester) async {
      uzunEkran(tester);
      deniz.takipListesiniGoster = false;
      aktifKullanici = mert;
      await ustundeAc(tester, TakipListesiEkrani(eposta: deniz.eposta));
      expect(find.text('Liste görüntülenemiyor'), findsOneWidget);
      expect(find.text('Bu kişi takip listelerini gizlemiş.'), findsOneWidget);
    });

    testWidgets('engellediğim kişi listede görünmez', (tester) async {
      uzunEkran(tester);
      aktifKullanici = mert;
      kullaniciyiEngelle(elif.eposta, yapan: mert);
      await ustundeAc(tester, TakipListesiEkrani(eposta: deniz.eposta));
      expect(find.text('Elif Kaya'), findsNothing);
      expect(find.text('Henüz takipçi yok'), findsOneWidget);
    });
  });

  group('Profilim ve gizlilik', () {
    testWidgets('Profil: sayaçlar, "Profilim nasıl görünüyor?" ve Gizlilik satırı', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const ProfilEkrani());
      expect(find.text('Gönderi'), findsOneWidget);
      expect(find.text('Takipçi'), findsOneWidget);
      expect(find.text('Profilim nasıl görünüyor?'), findsOneWidget);
      expect(find.text('Herkese açık · Keşfedilebilir'), findsOneWidget);

      await tester.tap(find.text('Takipçi'));
      await tester.pumpAndSettle();
      expect(find.byType(TakipListesiEkrani), findsOneWidget);
      await tester.tap(find.byIcon(Icons.undo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profilim nasıl görünüyor?'));
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
      expect(find.text('Profili düzenle'), findsOneWidget);
    });

    testWidgets('yönetim hesabında sayaç ve gizlilik satırları yoktur', (tester) async {
      uzunEkran(tester);
      aktifKullanici = admin;
      await ustundeAc(tester, const ProfilEkrani());
      expect(find.text('Takipçi'), findsNothing);
      expect(find.text('Gizlilik'), findsNothing);
      expect(find.text('Profilim nasıl görünüyor?'), findsNothing);
    });

    testWidgets('Gizlilik: anahtarlar ve görünürlük seçimi anında kaydedilir', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const GizlilikEkrani());
      expect(find.text('Gizlilik'), findsOneWidget);
      expect(find.textContaining('hiçbir ayarda'.replaceFirst('hiçbir', 'Hiçbir')), findsOneWidget);

      await tester.tap(find.byType(Switch).at(0)); // Keşfedilebilir
      await tester.pumpAndSettle();
      expect(deniz.kesfedilebilir, isFalse);
      expect(find.text('Keşfet ve önerilerde görünmezsin'), findsOneWidget);

      await tester.tap(find.byType(Switch).at(1)); // Akademik bilgilerim
      await tester.pumpAndSettle();
      expect(deniz.akademikBilgiGoster, isFalse);

      await tester.tap(find.byType(Switch).at(2)); // Takipçi ve takip listem
      await tester.pumpAndSettle();
      expect(deniz.takipListesiniGoster, isFalse);

      await tester.tap(find.text('Yalnızca üniversitem'));
      await tester.pumpAndSettle();
      expect(deniz.profilGorunurlugu, profilUniversiteyeAcik);
      expect(find.textContaining('senin üniversitendeki öğrenciler'), findsOneWidget);

      await tester.tap(find.text('Herkes'));
      await tester.pumpAndSettle();
      expect(deniz.profilGorunurlugu, profilHerkeseAcik);
    });

    testWidgets('doğrulanmamış kişi profilini üniversiteye kapatamaz', (tester) async {
      uzunEkran(tester);
      aktifKullanici = elif;
      await ustundeAc(tester, const GizlilikEkrani());
      await tester.tap(find.text('Yalnızca üniversitem'));
      await tester.pumpAndSettle();
      expect(elif.profilGorunurlugu, profilHerkeseAcik);
      expect(find.textContaining('önce üniversiteni doğrulamalısın'), findsOneWidget);
    });

    testWidgets('yönetim hesabı gizlilik ekranını açamaz', (tester) async {
      uzunEkran(tester);
      aktifKullanici = admin;
      await ustundeAc(tester, const GizlilikEkrani());
      expect(find.text('Gizlilik ayarı yok'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('Profili düzenle: Fakülte kaydedilir', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const ProfilDuzenleEkrani());
      await tester.enterText(find.byType(TextFormField).at(2), 'Fen Fakültesi');
      await tester.pump();
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(deniz.fakulte, 'Fen Fakültesi');
    });

    testWidgets('Profili düzenle: çok uzun fakülte adı kabul edilmez', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const ProfilDuzenleEkrani());
      await tester.enterText(find.byType(TextFormField).at(2), 'F' * 61);
      await tester.pump();
      await tester.ensureVisible(find.text('Kaydet'));
      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      expect(find.text('Fakülte adı en fazla 60 karakter olabilir'), findsOneWidget);
      expect(deniz.fakulte, 'Mühendislik Fakültesi');
    });
  });

  group('Kişisel verilerin ekrana ulaşmaması', () {
    test('kişi profili ekranları e-posta, telefon, öğrenci no ve üniversite e-postasını okumaz',
        () {
      for (String dosya in [
        'lib/modul_j_gonderiler/kisi_profili_ekrani.dart',
        'lib/modul_j_gonderiler/takip_listesi_ekrani.dart',
      ]) {
        String kaynak = File(dosya).readAsStringSync();
        for (String yasak in ['.telefon', '.ogrenciNo', '.universiteEpostasi', '.sifre']) {
          expect(kaynak.contains(yasak), isFalse, reason: '$dosya → $yasak');
        }
        // Kimliği e-postayla karşılaştıran kural ekranlarda değil kurallarda olmalı
        expect(kaynak.contains('yazarEposta =='), isFalse, reason: dosya);
      }
    });
  });
}
