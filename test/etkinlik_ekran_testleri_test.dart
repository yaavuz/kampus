// ETKİNLİK EKRAN TESTLERİ (Faz 10): kategori süzgeci, detay sayfası, tek dokunuşla katılım,
// vazgeçme, paylaşım, öğrenci etkinliği formu ve sahip yönetimi.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_listesi_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_olustur_ekrani.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Etkinlik get flutter => etkinlikler.firstWhere((e) => e.ad == 'Flutter Atölyesi');

EtkinlikBilgisi bilgi() => EtkinlikBilgisi(
      ad: 'Kampüs Pikniği',
      tur: 'Etkinlik',
      kategori: kategoriSosyal,
      tarih: DateTime(2026, 12, 5, 15, 0),
      yer: 'Kampüs Göleti',
      kontenjan: 20,
      aciklama: 'Hep birlikte piknik yapıyoruz, herkes gelsin.',
    );

void main() {
  gonderiVerisiniKoru();

  testWidgets('Liste: kategori süzgeci etkinlikleri daraltır, + butonu doğrulanmış öğrenciye', (
    tester,
  ) async {
    buyukEkran(tester);
    veriyiKoru();
    aktifKullanici = deniz;
    await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani())));
    expect(find.text('Flutter Atölyesi'), findsOneWidget);
    expect(find.text('Fotoğraf Yürüyüşü'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    await tester.tap(find.text(kategoriWorkshop));
    await tester.pumpAndSettle();
    expect(find.text('Flutter Atölyesi'), findsOneWidget);
    expect(find.text('Fotoğraf Yürüyüşü'), findsNothing);

    await tester.tap(find.text(kategoriKonser));
    await tester.pumpAndSettle();
    expect(find.text('Sonuç bulunamadı'), findsOneWidget);

    await tester.tap(find.text('Tümü'));
    await tester.pumpAndSettle();
    expect(find.text('Fotoğraf Yürüyüşü'), findsOneWidget);
  });

  testWidgets('Detay: kategori, üniversite, katılımcılar, vazgeç ve paylaş', (tester) async {
    buyukEkran(tester);
    veriyiKoru();
    aktifKullanici = deniz;
    await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: flutter)));
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Workshop'), findsWidgets);
    expect(find.text('Üniversite'), findsOneWidget);
    expect(find.text('Kampüs360 Üniversitesi'), findsOneWidget);
    expect(find.text('Katılımcılar'), findsOneWidget);
    // Profil resimlerine dokununca adlar açılır; telefon ve numara yoktur
    expect(find.text('Deniz Yaman (sen)'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('katilimcilar')));
    await tester.tap(find.byKey(const ValueKey('katilimcilar')));
    await tester.pumpAndSettle();
    expect(find.text('Deniz Yaman (sen)'), findsOneWidget);
    expect(find.textContaining(deniz.ogrenciNo), findsNothing);
    Navigator.pop(tester.element(find.text('Deniz Yaman (sen)')));
    await tester.pumpAndSettle();
    expect(find.text('Katılım bildirdin'), findsOneWidget);
    expect(find.text('Katılımdan vazgeç'), findsOneWidget);

    // Paylaş: kampüs akışında
    await tester.tap(find.byTooltip('Etkinliği paylaş'));
    await tester.pumpAndSettle();
    expect(find.text('Kampüs akışında paylaş'), findsOneWidget);
    expect(find.text('Metni kopyala'), findsOneWidget);
    int onceki = gonderiler.length;
    await tester.tap(find.text('Kampüs akışında paylaş'));
    await tester.pumpAndSettle();
    expect(gonderiler.length, onceki + 1);
    expect(gonderiler.any((g) => g.kategori == 'Etkinlik' && g.metin.contains('Flutter Atölyesi')),
        isTrue);

    // Vazgeç: onay istenir, yer boşalır
    int sayac = flutter.katilimciSayisi;
    await tester.ensureVisible(find.text('Katılımdan vazgeç'));
    await tester.tap(find.text('Katılımdan vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Katılımdan vazgeçilsin mi?'), findsOneWidget);
    await tester.tap(find.text('Katılımı bırak'));
    await tester.pumpAndSettle();
    expect(flutter.katilimciSayisi, sayac - 1);
    expect(katilimVarMi(flutter, deniz.eposta), isFalse);
    expect(find.text('Katılacağım'), findsOneWidget);
  });

  testWidgets('Öğrenci etkinliği: tek dokunuşla katılım (form yok), sahibi yönetir', (
    tester,
  ) async {
    buyukEkran(tester);
    veriyiKoru();
    Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: deniz);

    aktifKullanici = mert;
    await tester.pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(etkinlik: e)));
    expect(find.text('Etkinlik yönetimi'), findsNothing); // sahibi değil, kulüp başkanı olsa da
    await tester.ensureVisible(find.text('Katılacağım'));
    await tester.tap(find.text('Katılacağım'));
    await tester.pumpAndSettle();
    expect(find.text('Katılım bildirimi'), findsNothing); // form açılmadı
    expect(katilimBul(e, mert.eposta)!.durum, durumKatiliyor);
    expect(e.katilimciSayisi, 1);

    aktifKullanici = deniz;
    await tester
        .pumpWidget(uygulamaIcinde(EtkinlikDetayEkrani(key: const ValueKey(2), etkinlik: e)));
    expect(find.text('Etkinlik yönetimi'), findsOneWidget);
    expect(find.text('Katılımcı listesi'), findsOneWidget);
    expect(find.text('Etkinliği düzenle'), findsOneWidget);
    expect(find.text('Etkinliği iptal et'), findsOneWidget);
  });

  testWidgets('Başka üniversitenin öğrencisi kulüp etkinliğini listede görmez', (tester) async {
    buyukEkran(tester);
    veriyiKoru();
    aktifKullanici = ayse;
    await tester.pumpWidget(uygulamaIcinde(const Scaffold(body: EtkinlikListesiEkrani())));
    expect(find.text('Flutter Atölyesi'), findsNothing);
    expect(find.text('Yaklaşan etkinlik yok'), findsOneWidget);
  });

  testWidgets('Form: öğrenci kendi adına küçük etkinliği onaysız yayımlar', (tester) async {
    buyukEkran(tester);
    veriyiKoru();
    aktifKullanici = deniz;
    await ustundeAc(tester, const EtkinlikOlusturEkrani());
    expect(find.text('Yeni etkinlik'), findsOneWidget);
    expect(find.text('Kendi adına'), findsOneWidget);
    expect(find.text('Onay gerekmez'), findsOneWidget);
    expect(find.text('Gezi'), findsNothing); // tür seçimi yalnızca kulüplerde
    expect(find.text('Katılımları onayla'), findsNothing);
    expect(find.text(kategoriKonser), findsNothing); // resmî kategoriler kulüplere
    expect(find.text(kategoriSpor), findsOneWidget);

    Finder alanlar = find.byType(TextFormField);
    await tester.enterText(alanlar.at(0), 'Kampüs Pikniği');
    await tester.enterText(alanlar.at(1), '05.12.2026');
    await tester.enterText(alanlar.at(2), '15:00');
    await tester.enterText(alanlar.at(3), 'Kampüs Göleti');
    await tester.enterText(alanlar.at(4), '45');
    await tester.pump();
    expect(find.text('Üniversite onayı gerekir'), findsOneWidget); // 30 kişiyi aştı
    await tester.enterText(alanlar.at(4), '20');
    await tester.enterText(alanlar.at(5), 'Hep birlikte piknik yapıyoruz.');
    await tester.pump();
    expect(find.text('Onay gerekmez'), findsOneWidget);
    await tester.ensureVisible(find.text('Etkinliği yayımla'));
    await tester.tap(find.text('Etkinliği yayımla'));
    await tester.pumpAndSettle();
    Etkinlik yeni = etkinlikler.last;
    expect(yeni.ad, 'Kampüs Pikniği');
    expect(yeni.yayinda, isTrue);
    expect(yeni.olusturanEposta, deniz.eposta);
    expect(yeni.kategori, kategoriSosyal);
  });

  testWidgets('Form: doğrulanmamış öğrenci formu açamaz; kulüp başkanı düzenleyen seçer', (
    tester,
  ) async {
    buyukEkran(tester);
    veriyiKoru();
    aktifKullanici = can;
    await tester.pumpWidget(uygulamaIcinde(const EtkinlikOlusturEkrani()));
    expect(find.text('Etkinlik oluşturma yetkin yok'), findsOneWidget);

    aktifKullanici = mert;
    await tester.pumpWidget(uygulamaIcinde(const EtkinlikOlusturEkrani(key: ValueKey(2))));
    expect(find.text('Düzenleyen'), findsOneWidget);
    expect(find.text('Kendi adıma'), findsOneWidget);
    expect(find.text('Yazılım ve Mobil Kulübü adına'), findsOneWidget);
    expect(find.text(kategoriKonser), findsOneWidget); // kulüp tüm kategorileri kullanır
    await tester.ensureVisible(find.text('Kendi adıma'));
    await tester.tap(find.text('Kendi adıma'));
    await tester.pumpAndSettle();
    expect(find.text('Kendi adına'), findsOneWidget);
    expect(find.text(kategoriKonser), findsNothing);
  });
}
