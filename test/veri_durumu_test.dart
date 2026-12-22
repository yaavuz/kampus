// Ekran durumları: boş, yükleniyor, hata, internet yok (ortak/veri/veri_durumu.dart)
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_listesi_ekrani.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/yonetim_bilesenleri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_listesi_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_c_katilim/bildirim_esitlemesi.dart';
import 'package:kampus360/modul_c_katilim/bildirimler_ekrani.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyurular_ekrani.dart';
import 'package:kampus360/modul_e_profil/profil_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesajlar_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_akisi.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_k_kisiler/kisiler_ekrani.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_l_gruplar/gruplar_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_arkadasi_ekrani.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_verileri.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_ekrani.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_verileri.dart';
import 'package:kampus360/modul_q_su_an/su_an_ekrani.dart';
import 'package:kampus360/modul_q_su_an/su_an_verileri.dart';
import 'package:kampus360/ortak/durum_bilesenleri.dart';
import 'package:kampus360/ortak/kampus_akisi_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/veri/esitleme.dart';
import 'package:kampus360/ortak/veri/veri_durumu.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

final VeriDurumu durum = VeriDurumu.ornek;

Widget bantli(Widget ekran) => MaterialApp(
      builder: (context, ic) => BaglantiBandi(child: ic!),
      home: Scaffold(body: ekran),
    );

const Widget bosListe = BosDurum(
  ikon: Icons.inbox_outlined,
  baslik: 'Henüz gönderi yok',
  veri: ['gonderiler'],
);

void main() {
  test('her bölümün listesi, sunucudan veri gelmeden bağlanırken kurulur', () {
    int okuma = 0;
    Esitleme<Bildirim>(
      ad: 'Bildirim',
      koleksiyon: 'bildirimler',
      ornekleriYukle: false,
      liste: () {
        okuma++;
        return bildirimler;
      },
      yaz: bildirimBelgesi,
      oku: bildirimOku,
      sorgular: (k, o) => [],
    );
    expect(okuma, 1);
  });

  gonderiVerisiniKoru();
  setUp(() {
    veriyiKoru();
    aktifKullanici = deniz;
    addTearDown(() {
      durum.temizle();
      durum.denemeBitince = null;
    });
  });

  group('Durum kuralları', () {
    test('kayıtlı olmayan bölüm hazır sayılır (testler, örnek verili açılış)', () {
      expect(durum.durum(['gonderiler']), BolumDurumu.hazir);
    });

    test('okurken yükleniyor, bitince hazır, hata olursa hata', () async {
      Completer<void> bekleyen = Completer();
      Future<bool> okuma = durum.oku('gonderiler', 'Gönderi', () => bekleyen.future);
      expect(durum.durum(['gonderiler']), BolumDurumu.yukleniyor);
      bekleyen.complete();
      expect(await okuma, isTrue);
      expect(durum.durum(['gonderiler']), BolumDurumu.hazir);
      expect(await durum.oku('takipler', 'Takip', () async => throw 'kota'), isFalse);
      expect(durum.durum(['gonderiler']), BolumDurumu.hazir);
      expect(durum.durum(['gonderiler', 'takipler']), BolumDurumu.hata);
      expect(durum.okunamayanlar, ['Takip']);
    });

    test('internet yokken yalnızca elinde kayıt olmayan bölüm "internet yok" der', () async {
      await durum.oku('gonderiler', 'Gönderi', () async {}, bosMu: () => false);
      await durum.oku('takipler', 'Takip', () async {}, bosMu: () => true);
      durum.cevrimdisi = true;
      expect(durum.durum(['gonderiler']), BolumDurumu.hazir);
      expect(durum.durum(['takipler']), BolumDurumu.cevrimdisi);
    });

    test('tekrar dene yalnızca okunamayanı okur; internet gelince kendiliğinden dener', () async {
      int saglam = 0, bozuk = 0, bitti = 0;
      durum.denemeBitince = () => bitti++;
      await durum.oku('gonderiler', 'Gönderi', () async => saglam++);
      await durum.oku('takipler', 'Takip', () async {
        if (++bozuk < 3) throw 'bağlantı';
      });
      await durum.tekrarDene();
      expect((saglam, bozuk, bitti), (1, 2, 1));
      expect(durum.okunamayanlar, ['Takip']);
      durum.cevrimdisi = true;
      durum.cevrimdisi = false;
      await pumpEventQueue();
      expect((saglam, bozuk), (1, 3));
      expect(durum.okunamayanlar, isEmpty);
    });

    test('açıkken okuma kesilirse hata; çıkışta her şey sıfırlanır', () async {
      await durum.oku('gonderiler', 'Gönderi', () async {});
      durum.okunamadi('gonderiler');
      expect(durum.durum(['gonderiler']), BolumDurumu.hata);
      durum
        ..cevrimdisi = true
        ..temizle();
      expect(durum.cevrimdisi, isFalse);
      expect(durum.durum(['gonderiler']), BolumDurumu.hazir);
    });
  });

  group('Görünüm', () {
    testWidgets('boş liste: yükleniyor, hata, tekrar dene, boş', (tester) async {
      Completer<void> ilk = Completer();
      int kez = 0;
      unawaited(durum.oku('gonderiler', 'Gönderi', () => ++kez == 1 ? ilk.future : Future.value()));
      await tester.pumpWidget(bantli(bosListe));
      expect(find.byType(YukleniyorIskeleti), findsOneWidget);
      expect(find.text('Henüz gönderi yok'), findsNothing);

      ilk.completeError('kota');
      await tester.pumpAndSettle();
      expect(find.text('Burası yüklenemedi'), findsOneWidget);
      expect(find.text('Yüklenemedi: Gönderi'), findsOneWidget); // üstteki bant
      expect(find.text('Henüz gönderi yok'), findsNothing);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Tekrar dene'));
      await tester.pumpAndSettle();
      expect(kez, 2);
      expect(find.text('Henüz gönderi yok'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
    });

    testWidgets('bant: internet yok, yeniden bağlandı; açık ekran sıfırlanmaz', (tester) async {
      await tester.pumpWidget(bantli(const TextField()));
      await tester.enterText(find.byType(TextField), 'yarım kalan yazı');
      durum.cevrimdisi = true;
      await tester.pumpAndSettle();
      expect(find.textContaining('İnternet yok'), findsOneWidget);
      expect(find.text('yarım kalan yazı'), findsOneWidget);
      durum.cevrimdisi = false;
      await tester.pumpAndSettle();
      expect(find.text('Yeniden bağlandın'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Yeniden bağlandın'), findsNothing);
      expect(find.text('yarım kalan yazı'), findsOneWidget);
    });

    testWidgets('internet yokken başarı mesajı gönderildi demez', (tester) async {
      await tester.pumpWidget(bantli(Builder(
        builder: (context) => TextButton(
          onPressed: () => islemYap(context, () {}, basariMesaji: 'Gönderi paylaşıldı'),
          child: const Text('Paylaş'),
        ),
      )));
      await tester.tap(find.text('Paylaş'));
      await tester.pump();
      expect(find.text('Gönderi paylaşıldı'), findsOneWidget);
      durum.cevrimdisi = true;
      await tester.pump();
      await tester.tap(find.text('Paylaş'));
      await tester.pumpAndSettle();
      expect(find.text('Gönderi paylaşıldı. İnternet gelince gönderilecek.'), findsOneWidget);
    });

    testWidgets('akış boş açıldıysa sonradan gelen gönderi görünür', (tester) async {
      buyukEkran(tester);
      List<Gonderi> gelen = List.of(gonderiler);
      gonderiler.clear();
      Widget akis() => bantli(ListView(children: [GonderiAkisi(key: const ValueKey('akis'))]));
      await tester.pumpWidget(akis());
      expect(find.text('Henüz gönderi yok'), findsOneWidget);
      gonderiler.addAll(gelen);
      await tester.pumpWidget(akis());
      expect(find.text('Henüz gönderi yok'), findsNothing);
    });

    for (Size boyut in const [Size(320, 568), Size(1280, 800)]) {
      testWidgets('${boyut.width.toInt()} px: hiç veri yokken ekranlar çökmez', (tester) async {
        tester.view.physicalSize = boyut;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for (List<Object> liste in [
          etkinlikler,
          katilimlar,
          duyurular,
          kulupler,
          gonderiler,
          gonderiYorumlari,
          gruplar,
          sohbetler,
          hikayeler,
          aktiviteler,
          kayipEsyalar,
          pazarIlanlari,
          dersIlanlari,
        ]) {
          List<Object> kopya = liste.toList();
          addTearDown(() => liste
            ..clear()
            ..addAll(kopya));
          liste.clear();
        }
        for (String b in ['gonderiler', 'etkinlikler', 'duyurular', 'kulupler', 'sohbetler']) {
          await durum.oku(b, b, () async => throw 'okunamadı');
        }
        for (bool internetYok in [false, true]) {
          durum.cevrimdisi = internetYok;
          for ((Kullanici, Widget) e in [
            (deniz, KampusAkisiEkrani(kesfeteGit: (_) {}, degisti: () {})),
            (deniz, const EtkinlikListesiEkrani()),
            (deniz, const KulupListesiEkrani()),
            (deniz, const DuyurularEkrani()),
            (deniz, const BildirimlerSayfasi()),
            (deniz, MesajlarEkrani(degisti: () {})),
            (deniz, const ProfilEkrani(sekmede: true)),
            (deniz, const KayipEsyaEkrani()),
            (deniz, const KisilerEkrani()),
            (deniz, const GruplarEkrani()),
            (deniz, const PazarEkrani()),
            (deniz, const DersArkadasiEkrani()),
            (deniz, const SuAnEkrani()),
            (admin, const ModerasyonEkrani()),
          ]) {
            aktifKullanici = e.$1;
            await tester.pumpWidget(bantli(KeyedSubtree(key: UniqueKey(), child: e.$2)));
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull,
                reason: '${e.$2.runtimeType} internetYok: $internetYok');
          }
          aktifKullanici = deniz;
          await tester.pumpWidget(bantli(KeyedSubtree(
              key: UniqueKey(), child: KampusAkisiEkrani(kesfeteGit: (_) {}, degisti: () {}))));
          await tester.tap(find.text(gorunumKampus));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull, reason: 'Kampüs görünümü');
        }
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}
