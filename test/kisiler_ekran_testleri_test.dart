// KİŞİLER VE EŞLEŞMELERİM EKRAN TESTLERİ (Modül K, Faz 7)
// Keşfet → Kişiler: aday kartı, Beğen / Geç, eşleşme penceresi, filtre, boş durumlar,
// doğrulanmamış ve yönetim hesabı, Eşleşmelerim ve Profil'deki satır.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili_ekrani.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesmelerim_ekrani.dart';
import 'package:kampus360/ortak/kesfet_ekrani.dart';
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

  Future<void> kisilerAc(WidgetTester tester) async {
    uzunEkran(tester);
    await tester.pumpWidget(
      uygulamaIcinde(
        const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetKisiler))),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('Keşfet → Kişiler', () {
    testWidgets('Keşfet\'te dördüncü sekme olarak görünür', (tester) async {
      uzunEkran(tester);
      await tester.pumpWidget(
        uygulamaIcinde(const Scaffold(body: SafeArea(child: KesfetEkrani()))),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kişiler'), findsOneWidget);
      await tester.ensureVisible(find.text('Kişiler')); // dar ekranda segment yana kayar
      await tester.tap(find.text('Kişiler'));
      await tester.pumpAndSettle();
      expect(find.text('Arkadaş, ders arkadaşı ve sosyal çevre'), findsOneWidget);
    });

    testWidgets('aday kartı: ad, üniversite, akademik bilgi, ilgi alanları; kişisel veri yok',
        (tester) async {
      mert
        ..fakulte = 'Mühendislik Fakültesi'
        ..bolum = 'Bilgisayar Mühendisliği'
        ..sinif = '3. sınıf'
        ..ilgiAlanlari = ['Teknoloji', 'Spor'];
      await kisilerAc(tester);

      expect(find.text('Sana önerilenler'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.text('Kampüs360 Üniversitesi'), findsOneWidget);
      expect(
        find.text('Mühendislik Fakültesi · Bilgisayar Mühendisliği · 3. sınıf'),
        findsOneWidget,
      );
      expect(find.text('Spor'), findsOneWidget);
      expect(find.text('Teknoloji'), findsOneWidget);
      expect(find.text('Beğen'), findsOneWidget);
      expect(find.text('Geç'), findsOneWidget);
      // Ortak ilgi alanı (Teknoloji) işaretli
      expect(find.byIcon(Icons.check), findsWidgets);
      // E-posta ve numara ekranda yok; kimin kimi beğendiği de yok
      expect(find.textContaining('@'), findsNothing);
      expect(find.textContaining('seni beğendi'), findsNothing);
    });

    testWidgets('Beğen: tek taraflı beğeni listeden kalkar, eşleşme penceresi çıkmaz',
        (tester) async {
      ayse.universiteId = deniz.universiteId; // Ayşe de aynı üniversitede olsun
      await kisilerAc(tester);
      expect(find.text('Ayşe Tekin'), findsOneWidget);

      // Ayşe'nin kartındaki Beğen (kartlar puana göre sıralı; ada göre bulalım)
      Finder kart = find.ancestor(of: find.text('Ayşe Tekin'), matching: find.byType(InkWell));
      Finder begenDugmesi = find.descendant(of: kart.first, matching: find.text('Beğen'));
      await tester.ensureVisible(begenDugmesi);
      await tester.tap(begenDugmesi);
      await tester.pumpAndSettle();

      expect(find.text('Eşleştiniz!'), findsNothing);
      expect(find.text('Ayşe Tekin'), findsNothing); // karar verilen tekrar önerilmez
      expect(eslesmelerim(deniz), isEmpty);
    });

    testWidgets('Beğen: karşılıklı beğeni "Eşleştiniz!" penceresini açar', (tester) async {
      await kisilerAc(tester);
      Finder begenDugmesi = find.text('Beğen');
      await tester.ensureVisible(begenDugmesi);
      await tester.tap(begenDugmesi); // Mert zaten Deniz'i beğenmişti
      await tester.pumpAndSettle();

      expect(find.text('Eşleştiniz!'), findsOneWidget);
      expect(find.textContaining('Mert Aydın de seni beğenmişti'), findsOneWidget);
      expect(eslesmelerim(deniz), hasLength(1));

      await tester.tap(find.text('Devam et'));
      await tester.pumpAndSettle();
      expect(find.text('Eşleştiniz!'), findsNothing);
      expect(find.text('Eşleşmelerim'), findsOneWidget);
      expect(find.text('1 eşleşme'), findsOneWidget);
    });

    testWidgets('eşleşme penceresinden profile gidilir', (tester) async {
      await kisilerAc(tester);
      await tester.ensureVisible(find.text('Beğen'));
      await tester.tap(find.text('Beğen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profilini gör'));
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
    });

    testWidgets('Geç: kişi listeden kalkar; "Geçtiklerimi yeniden göster" geri getirir',
        (tester) async {
      await kisilerAc(tester);
      expect(find.text('Mert Aydın'), findsOneWidget);
      await tester.ensureVisible(find.text('Geç'));
      await tester.tap(find.text('Geç'));
      await tester.pumpAndSettle();

      expect(find.text('Mert Aydın'), findsNothing);
      expect(find.text('Şimdilik öneri yok'), findsOneWidget);
      expect(eslesmelerim(deniz), isEmpty);

      await tester.tap(find.text('Geçtiklerimi yeniden göster'));
      await tester.pumpAndSettle();
      expect(find.text('Mert Aydın'), findsOneWidget);
    });

    testWidgets('karta dokununca kişinin profili açılır', (tester) async {
      await kisilerAc(tester);
      await tester.tap(find.text('Mert Aydın'));
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
    });

    testWidgets('limit aşıldığında hata mesajı görünür, liste bozulmaz', (tester) async {
      DateTime saat = DateTime(2030, 1, 1);
      eslesmeSaati = () => saat;
      for (int i = 0; i < gunlukBegeniSiniri; i++) {
        tepkiler.add(
          Tepki(
            kimEposta: deniz.eposta,
            kimeEposta: 'baska$i@kampus360.edu.tr',
            tur: tepkiBegen,
            zaman: saat,
          ),
        );
      }
      await kisilerAc(tester);
      await tester.ensureVisible(find.text('Beğen'));
      await tester.tap(find.text('Beğen'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bugünlük beğeni sınırına'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(eslesmelerim(deniz), isEmpty);
    });
  });

  group('Filtre', () {
    testWidgets('Filtrele penceresi açılır; sınıf filtresi listeyi daraltır', (tester) async {
      mert
        ..sinif = '2. sınıf'
        ..ilgiAlanlari = ['Spor'];
      await kisilerAc(tester);
      expect(find.text('Filtrele'), findsOneWidget);

      await tester.tap(find.text('Filtrele'));
      await tester.pumpAndSettle();
      expect(find.text('Kimleri görmek istediğini seç.'), findsOneWidget);
      expect(find.text('Kampüsüm'), findsOneWidget);
      expect(find.text('Ortak topluluğumuz olsun'), findsOneWidget);

      await tester.tap(find.text('3. sınıf'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Uygula'));
      await tester.pumpAndSettle();

      expect(find.text('Filtrele (1)'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsNothing);
      expect(find.text('Bu ölçütlere uyan kimse kalmadı. Filtreleri değiştirmeyi dene.'),
          findsOneWidget);

      await tester.tap(find.text('Filtreleri temizle'));
      await tester.pumpAndSettle();
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.text('Filtrele'), findsOneWidget);
    });

    testWidgets('"Tüm üniversiteler" başka üniversiteden kişileri de getirir', (tester) async {
      await kisilerAc(tester);
      expect(find.text('Ayşe Tekin'), findsNothing);
      await tester.tap(find.text('Filtrele'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tüm üniversiteler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Uygula'));
      await tester.pumpAndSettle();
      expect(find.text('Ayşe Tekin'), findsOneWidget);
      expect(find.text('Mert Aydın'), findsOneWidget);
    });

    testWidgets('Temizle varsayılan filtreyi geri getirir', (tester) async {
      await kisilerAc(tester);
      await tester.tap(find.text('Filtrele'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tüm üniversiteler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Temizle'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrele'), findsOneWidget); // rozet yok
      expect(find.text('Ayşe Tekin'), findsNothing);
    });
  });

  group('Durumlar', () {
    testWidgets('keşfedilebilirliği kapatınca uyarı görünür ve kimse seni görmez', (tester) async {
      deniz.kesfedilebilir = false;
      await kisilerAc(tester);
      expect(find.text('Keşfedilebilir kapalı'), findsOneWidget);
      expect(adlar(adaylar(izleyen: mert)), isNot(contains('Deniz Yaman')));
    });

    testWidgets('üniversitesi doğrulanmamış kullanıcıya doğrulama yönlendirmesi çıkar',
        (tester) async {
      aktifKullanici = elif;
      await kisilerAc(tester);
      expect(find.text('Önce üniversiteni doğrula'), findsOneWidget);
      expect(find.text('Üniversiteni doğrula'), findsOneWidget);
      expect(find.text('Beğen'), findsNothing);
      expect(find.text('Mert Aydın'), findsNothing);
    });

    testWidgets('yönetim hesabı kişileri keşfedemez', (tester) async {
      aktifKullanici = admin;
      await kisilerAc(tester);
      expect(find.text('Yönetim hesabı kişileri keşfedemez'), findsOneWidget);
      expect(find.text('Beğen'), findsNothing);
    });

    testWidgets('engellenen kişi listede görünmez', (tester) async {
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      await kisilerAc(tester);
      expect(find.text('Mert Aydın'), findsNothing);
      expect(find.text('Şimdilik öneri yok'), findsOneWidget);
    });
  });

  group('Eşleşmelerim', () {
    testWidgets('boşken açıklama gösterir', (tester) async {
      uzunEkran(tester);
      await ustundeAc(tester, const EslesmelerimEkrani());
      expect(find.text('Henüz eşleşmen yok'), findsOneWidget);
    });

    testWidgets('eşleşme listelenir, profile gidilir', (tester) async {
      begen(mert.eposta, yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, const EslesmelerimEkrani());
      expect(find.text('Mert Aydın'), findsOneWidget);
      expect(find.textContaining('Eşleştiniz'), findsOneWidget);
      await tester.tap(find.text('Mert Aydın'));
      await tester.pumpAndSettle();
      expect(find.byType(KisiProfiliEkrani), findsOneWidget);
    });

    testWidgets('eşleşmeyi sonlandır: onay ister, sonra listeden kalkar', (tester) async {
      begen(mert.eposta, yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, const EslesmelerimEkrani());

      await tester.tap(find.text('Eşleşmeyi sonlandır'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ile eşleşme sonlansın mı?'), findsOneWidget);

      // Vazgeç: eşleşme sürer
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();
      expect(eslesmelerim(deniz), hasLength(1));

      await tester.tap(find.text('Eşleşmeyi sonlandır'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sonlandır'));
      await tester.pumpAndSettle();
      expect(eslesmelerim(deniz), isEmpty);
      expect(find.text('Henüz eşleşmen yok'), findsOneWidget);
    });

    testWidgets('engellenen kişiyle eşleşme listede görünmez', (tester) async {
      begen(mert.eposta, yapan: deniz);
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      uzunEkran(tester);
      await ustundeAc(tester, const EslesmelerimEkrani());
      expect(find.text('Mert Aydın'), findsNothing);
      expect(find.text('Henüz eşleşmen yok'), findsOneWidget);
    });
  });

  group('Kod güvencesi', () {
    test('Kişiler ekranları e-posta, telefon, öğrenci no ya da şifre alanlarını kullanmaz', () {
      for (String dosya in [
        'lib/modul_k_kisiler/kisiler_ekrani.dart',
        'lib/modul_k_kisiler/eslesmelerim_ekrani.dart',
      ]) {
        String kaynak = File(dosya).readAsStringSync();
        expect(kaynak.contains('.telefon'), isFalse, reason: dosya);
        expect(kaynak.contains('.ogrenciNo'), isFalse, reason: dosya);
        expect(kaynak.contains('.universiteEpostasi'), isFalse, reason: dosya);
        expect(kaynak.contains('.sifre'), isFalse, reason: dosya);
        // Beğeni kayıtları ekrana hiç açılmaz: ekran ham listeyi okumaz
        expect(kaynak.contains('tepkiler'), isFalse, reason: dosya);
      }
    });
  });
}

List<String> adlar(List<Aday> liste) => liste.map((a) => a.adSoyad).toList();
