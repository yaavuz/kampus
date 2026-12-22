// ÖĞRENCİ PAZARI VE DERS ARKADAŞI TESTLERİ (Modül M ve N, Faz 12)
//   Pazar örnekleri: ilan-1 Calculus (Mert) · ilan-2 Ders notları (Deniz, ücretsiz)
//                    ilan-3 Hesap makinesi (Mert, rezerve) · ilan-4 Lamba (Mert, ücretsiz)
//                    ilan-5 Erasmus kitabı (Ayşe, Yeşilvadi)
//   Ders örnekleri:  ders-1 BIL204 (Mert, 4 kişi) · ders-2 MAT 201 (Deniz, 3 kişi)
//                    ders-3 IKT101 (Ayşe, Yeşilvadi)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sosyal_tasima.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_m_pazar/pazar_ilan_detay_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_ilan_formu_ekrani.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_ilani_detay_ekrani.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_verileri.dart';
import 'package:kampus360/ortak/kesfet_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

void dogrula(Kullanici k) => k
  ..universiteDogrulama = dogrulamaOnayli
  ..universiteId = 'kampus360-universitesi'
  ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';

IlanBilgisi kitap({String baslik = 'Fizik 1 kitabı', int fiyat = 150, String? kategori}) =>
    IlanBilgisi(
      baslik: baslik,
      aciklama: 'Temiz, notsuz, son baskı.',
      kategori: kategori ?? pazarKitap,
      fiyat: fiyat,
    );

DersIlaniBilgisi ders({String kod = 'fiz 101', int kontenjan = 3, String tercih = tercihYuzYuze}) =>
    DersIlaniBilgisi(
      fakulte: 'Mühendislik Fakültesi',
      bolum: 'Bilgisayar Mühendisliği',
      dersAdi: 'Fizik 1',
      dersKodu: kod,
      sinif: '1. sınıf',
      calismaTercihi: tercih,
      kontenjan: kontenjan,
    );

Iterable<Bildirim> kaynakla(Kullanici k, String onEk) => bildirimler.where(
      (b) => (b.kaynak ?? '').startsWith(onEk) && (b.alicilar?.contains(k.eposta) ?? false),
    );

void main() {
  gonderiVerisiniKoru();
  setUp(() => aktifKullanici = deniz);

  group('Pazar kuralları', () {
    test('ilan doğrulanmış üniversiteye bağlanır ve yalnızca orada görünür', () {
      PazarIlani ilan = ilanOlustur(kitap(), yapan: deniz);
      expect(ilan.universiteId, 'kampus360-universitesi');
      expect(ilan.saticiEposta, deniz.eposta);
      expect(ilanGorunurMu(ilan, mert), isTrue);
      expect(ilanGorunurMu(ilan, ayse), isFalse); // başka üniversite
      expect(ilanGorunurMu(ilan, elif), isFalse); // doğrulanmamış
      expect(ilanGorunurMu(ilan, admin), isTrue);
      expect(ilanGorunurMu(ilanBul('ilan-5')!, deniz), isFalse);
    });

    test('doğrulanmamış öğrenci ve yönetim ilan veremez', () {
      expect(() => ilanOlustur(kitap(), yapan: elif), hataIcerir('doğrulamalısın'));
      expect(() => ilanOlustur(kitap(), yapan: admin), hataIcerir('Yönetim'));
      expect(ilanVerebilirMi(elif), isFalse);
      expect(ilanVerebilirMi(deniz), isTrue);
    });

    test('alan doğrulaması: başlık, açıklama, fiyat ve ücretsiz paylaşım', () {
      expect(() => ilanOlustur(kitap(baslik: 'ab'), yapan: deniz), hataIcerir('Başlık'));
      expect(() => ilanOlustur(kitap(fiyat: -1), yapan: deniz), hataIcerir('Fiyat'));
      expect(() => ilanOlustur(kitap(fiyat: 100001), yapan: deniz), hataIcerir('Fiyat'));
      expect(
          () => ilanOlustur(kitap(kategori: pazarUcretsiz), yapan: deniz), hataIcerir('Ücretsiz'));
      expect(
        () => ilanOlustur(
            const IlanBilgisi(baslik: 'Kitap', aciklama: 'kısa', kategori: pazarKitap),
            yapan: deniz),
        hataIcerir('Açıklama'),
      );
      PazarIlani bedava = ilanOlustur(kitap(kategori: pazarUcretsiz, fiyat: 0), yapan: deniz);
      expect(fiyatYazisi(bedava), 'Ücretsiz');
    });

    test('yalnızca sahibi düzenler ve durumunu değiştirir', () {
      PazarIlani ilan = ilanBul('ilan-1')!; // Mert'in
      expect(() => ilaniDuzenle(ilan, kitap(), yapan: deniz), hataIcerir('sahibi'));
      expect(() => ilanDurumunuDegistir(ilan, ilanSatildi, yapan: deniz), hataIcerir('sahibi'));
      ilaniDuzenle(ilan, kitap(baslik: 'Calculus, yeni fiyat', fiyat: 200), yapan: mert);
      expect(ilan.fiyat, 200);
      ilanDurumunuDegistir(ilan, ilanSatildi, yapan: mert);
      expect(ilan.acik, isFalse);
      expect(ilanGorunurMu(ilan, deniz), isTrue); // satıldı yine görünür
      expect(() => ilanDurumunuDegistir(ilan, ilanKaldirildi, yapan: mert), hataIcerir('Geçersiz'));
    });

    test('kaldırılan ilan kimseye görünmez; yönetimin kaldırması kayda geçer', () {
      PazarIlani ilan = ilanBul('ilan-1')!;
      expect(() => ilaniKaldir(ilan, yapan: deniz), hataIcerir('sahibi'));
      int once = alanIslemGecmisi(alanPazarModerasyonu).length;
      ilaniKaldir(ilan, yapan: admin, neden: 'Kural dışı');
      expect(ilanGorunurMu(ilan, deniz), isFalse);
      expect(ilanGorunurMu(ilan, mert), isFalse);
      expect(alanIslemGecmisi(alanPazarModerasyonu).length, once + 1);
      expect(() => ilaniKaldir(ilan, yapan: mert), hataIcerir('zaten'));
      expect(() => ilaniDuzenle(ilan, kitap(), yapan: mert), hataIcerir('düzenlenemez'));
    });

    test('engelleşenler birbirinin ilanını görmez', () {
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(ilanGorunurMu(ilanBul('ilan-1')!, deniz), isFalse);
      expect(ilanGorunurMu(ilanBul('ilan-2')!, mert), isFalse);
    });

    test('liste: kategori, arama ve "ilanlarım" süzgeci', () {
      expect(pazarListesi(izleyen: deniz, kategori: pazarElektronik).single.no, 3);
      expect(pazarListesi(izleyen: deniz, arama: 'calculus').single.no, 1);
      expect(pazarListesi(izleyen: deniz, yalnizcaBenim: true).single.no, 2);
      expect(pazarListesi(izleyen: deniz).any((i) => i.no == 5), isFalse);
      // Açık ilanlar önce gelir
      ilanDurumunuDegistir(ilanBul('ilan-1')!, ilanSatildi, yapan: mert);
      expect(pazarListesi(izleyen: deniz).last.no, 1);
    });

    test('üç farklı kişi şikâyet edince ilan incelemeye alınır; yönetim geri açar', () {
      dogrula(elif);
      dogrula(can);
      PazarIlani ilan = ilanBul('ilan-2')!; // Deniz'in
      expect(() => sikayetEt(hedefIlan, ilan.id, 'Spam veya reklam', yapan: deniz),
          hataIcerir('Kendi'));
      for (Kullanici k in [mert, elif]) {
        sikayetEt(hedefIlan, ilan.id, 'Spam veya reklam', yapan: k);
      }
      expect(ilan.durum, ilanSatista);
      expect(() => sikayetEt(hedefIlan, ilan.id, 'Spam veya reklam', yapan: mert),
          hataIcerir('zaten'));
      sikayetEt(hedefIlan, ilan.id, 'Uygunsuz içerik', yapan: can);
      expect(ilan.durum, ilanIncelemede);
      expect(ilanGorunurMu(ilan, mert), isFalse);
      expect(ilanGorunurMu(ilan, deniz), isTrue); // sahibi durumu görür
      expect(() => ilaniIncelemedenCikar(ilan, yapan: deniz), hataIcerir('yönetim'));
      ilaniIncelemedenCikar(ilan, yapan: admin);
      expect(ilan.durum, ilanSatista);
    });

    test('başka üniversitenin ilanı şikâyet edilemez', () {
      expect(
          () => sikayetEt(hedefIlan, 'ilan-5', 'Diğer', yapan: deniz), hataIcerir('ulaşamıyorsun'));
    });

    test('satıcı profili gizlilik kuralına göre açılır', () {
      PazarIlani ilan = ilanBul('ilan-1')!;
      expect(saticiProfiliAcilirMi(ilan, deniz), isTrue);
      mert.profilGorunurlugu = profilUniversiteyeAcik;
      expect(saticiProfiliAcilirMi(ilan, deniz), isTrue); // aynı üniversite
      expect(saticiProfiliAcilirMi(ilan, elif), isFalse); // doğrulanmamış
    });

    test('e-posta değişince satıcı adresi taşınır', () {
      sosyalVerileriTasi(mert.eposta, 'mert.yeni@kampus360.edu.tr');
      expect(ilanBul('ilan-1')!.saticiEposta, 'mert.yeni@kampus360.edu.tr');
      expect(dersIlaniBul('ders-1')!.sahipEposta, 'mert.yeni@kampus360.edu.tr');
    });
  });

  group('Ders arkadaşı kuralları', () {
    test('ilan doğrulanmış üniversiteye bağlanır, ders kodu düzenlenir', () {
      DersIlani ilan = dersIlaniOlustur(ders(), yapan: deniz);
      expect(ilan.universiteId, 'kampus360-universitesi');
      expect(ilan.dersKodu, 'FIZ 101');
      expect(dersIlaniGorunurMu(ilan, mert), isTrue);
      expect(dersIlaniGorunurMu(ilan, ayse), isFalse);
      expect(dersIlaniGorunurMu(ilan, elif), isFalse);
      expect(() => dersIlaniOlustur(ders(kod: 'fizik'), yapan: deniz), hataIcerir('Ders kodu'));
      expect(() => dersIlaniOlustur(ders(kontenjan: 1), yapan: deniz), hataIcerir('Kişi sayısı'));
      expect(() => dersIlaniOlustur(ders(), yapan: elif), hataIcerir('doğrulamalısın'));
      expect(() => dersIlaniOlustur(ders(), yapan: admin), hataIcerir('Yönetim'));
    });

    test('katılma isteği: sahibine bildirim, tekrar istek ve kendi ilanı engellenir', () {
      DersIlani ilan = dersIlaniBul('ders-2')!; // Deniz'in, 3 kişilik
      katilmaIstegiGonder(ilan, mesaj: 'Ben de çalışıyorum', yapan: mert);
      expect(kaynakla(deniz, 'dersistek:2:${mert.eposta}').single.olay, olayDersIstegi);
      expect(() => katilmaIstegiGonder(ilan, yapan: mert), hataIcerir('zaten'));
      expect(() => katilmaIstegiGonder(ilan, yapan: deniz), hataIcerir('Kendi'));
      expect(() => katilmaIstegiGonder(ilan, yapan: ayse), hataIcerir('ulaşamıyorsun'));
      katilmaIsteginiGeriCek(ilan, yapan: mert);
      expect(ilan.istekler, isEmpty);
      expect(kaynakla(deniz, 'dersistek:2:'), isEmpty); // okunmamış bildirim de kalktı
    });

    test('kabul ve red: katılımcı olur, isteyene sonuç bildirimi gider', () {
      dogrula(elif);
      DersIlani ilan = dersIlaniBul('ders-2')!;
      katilmaIstegiGonder(ilan, yapan: mert);
      katilmaIstegiGonder(ilan, yapan: elif);
      expect(() => katilmaIsteginiSonuclandir(ilan, mert.eposta, true, yapan: mert),
          hataIcerir('ilan sahibi'));
      katilmaIsteginiSonuclandir(ilan, mert.eposta, true, yapan: deniz);
      katilmaIsteginiSonuclandir(ilan, elif.eposta, false, yapan: deniz);
      expect(ilan.katilimcilar, {mert.eposta});
      expect(ilan.istekler, isEmpty);
      expect(kaynakla(mert, 'derssonuc:2:').single.aciklama, contains('kabul edildi'));
      expect(kaynakla(elif, 'derssonuc:2:').single.aciklama, contains('kabul edilmedi'));
    });

    test('kontenjan dolunca yeni istek gönderilemez', () {
      dogrula(elif);
      dogrula(can);
      DersIlani ilan = dersIlaniBul('ders-2')!; // 3 kişi: Deniz + 2
      for (Kullanici k in [mert, elif]) {
        katilmaIstegiGonder(ilan, yapan: k);
        katilmaIsteginiSonuclandir(ilan, k.eposta, true, yapan: deniz);
      }
      expect(ilan.dolu, isTrue);
      expect(() => katilmaIstegiGonder(ilan, yapan: can), hataIcerir('dolu'));
      expect(() => dersIlaniniDuzenle(ilan, ders(kontenjan: 2), yapan: deniz),
          hataIcerir('Kişi sayısı'));
    });

    test('gizlilik: akademik bilgi ve katılımcı adları', () {
      DersIlani ilan = dersIlaniBul('ders-2')!;
      expect(dersAkademikBilgisiGorunurMu(ilan, mert), isTrue);
      deniz.akademikBilgiGoster = false;
      expect(dersAkademikBilgisiGorunurMu(ilan, mert), isFalse);
      expect(dersAkademikBilgisiGorunurMu(ilan, deniz), isTrue);
      expect(dersAkademikBilgisiGorunurMu(ilan, admin), isTrue);
      // Bölüm süzgeci gizlenen bilgiye göre eşleşmez
      expect(dersIlaniListesi(izleyen: mert, yalnizcaBolumum: true).any((i) => i.no == 2), isFalse);

      expect(dersKatilimciAdlari(ilan, mert), isNull); // dışarıdan yalnızca sayı
      katilmaIstegiGonder(ilan, yapan: mert);
      katilmaIsteginiSonuclandir(ilan, mert.eposta, true, yapan: deniz);
      expect(dersKatilimciAdlari(ilan, mert), [deniz.adSoyad, '${mert.adSoyad} (sen)']);
    });

    test('çalışma grubu: özel grup kurulur, katılımcılar ve sonra kabul edilenler davet edilir',
        () {
      dogrula(elif);
      DersIlani ilan = dersIlaniBul('ders-2')!;
      katilmaIstegiGonder(ilan, yapan: mert);
      katilmaIsteginiSonuclandir(ilan, mert.eposta, true, yapan: deniz);
      expect(() => calismaGrubuOlustur(ilan, yapan: mert), hataIcerir('ilan sahibi'));
      Grup grup = calismaGrubuOlustur(ilan, yapan: deniz);
      expect(grup.tur, grupOzel);
      expect(grup.ad, 'MAT 201 çalışma grubu');
      expect(ilan.grupNo, grup.no);
      expect(grup.davetler.map((d) => d.eposta), contains(mert.eposta));
      expect(() => calismaGrubuOlustur(ilan, yapan: deniz), hataIcerir('zaten'));

      katilmaIstegiGonder(ilan, yapan: elif);
      katilmaIsteginiSonuclandir(ilan, elif.eposta, true, yapan: deniz);
      expect(grup.davetler.map((d) => d.eposta), contains(elif.eposta));
    });

    test('kapatılan ilan listeden çıkar, istekler düşer; katılımcı görmeye devam eder', () {
      dogrula(elif);
      DersIlani ilan = dersIlaniBul('ders-2')!;
      katilmaIstegiGonder(ilan, yapan: mert);
      katilmaIsteginiSonuclandir(ilan, mert.eposta, true, yapan: deniz);
      katilmaIstegiGonder(ilan, yapan: elif);
      expect(() => dersIlaniniKapat(ilan, yapan: mert), hataIcerir('sahibi'));
      dersIlaniniKapat(ilan, yapan: deniz);
      expect(ilan.istekler, isEmpty);
      expect(dersIlaniGorunurMu(ilan, elif), isFalse);
      expect(dersIlaniGorunurMu(ilan, mert), isTrue);
      expect(() => katilmaIstegiGonder(ilan, yapan: can), throwsA(isA<YetkiHatasi>()));
      dersIlanindanAyril(ilan, yapan: mert);
      expect(ilan.katilimcilar, isEmpty);
    });

    test('liste: ders kodu araması boşluktan bağımsız, tercih ve sınıf süzgeci', () {
      expect(dersIlaniListesi(izleyen: mert, arama: 'mat201').single.no, 2);
      expect(dersIlaniListesi(izleyen: mert, arama: 'veri').single.no, 1);
      expect(dersIlaniListesi(izleyen: mert, tercih: tercihCevrimIci).single.no, 2);
      expect(dersIlaniListesi(izleyen: mert, sinif: '2. sınıf').single.no, 1);
      expect(dersIlaniListesi(izleyen: deniz, yalnizcaBenim: true).single.no, 2);
      expect(dersIlaniListesi(izleyen: deniz).any((i) => i.no == 3), isFalse);
    });

    test('ders ilanı şikâyet edilebilir, kendi ilanı edilemez', () {
      sikayetEt(hedefDersIlani, 'ders-1', 'Spam veya reklam', yapan: deniz);
      expect(sikayetEttiMi(hedefDersIlani, 'ders-1', deniz), isTrue);
      expect(() => sikayetEt(hedefDersIlani, 'ders-2', 'Diğer', yapan: deniz), hataIcerir('Kendi'));
    });
  });

  group('Ekranlar', () {
    testWidgets('Keşfet · Pazar ilanları listeler, ilan detayı mesaj butonu gösterir',
        (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(
          const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetPazar)))));
      expect(find.textContaining('Calculus'), findsOneWidget);
      expect(find.textContaining('Erasmus'), findsNothing);
      await tester.tap(find.textContaining('Calculus'));
      await tester.pumpAndSettle();
      expect(find.byType(PazarIlanDetayEkrani), findsOneWidget);
      expect(find.text('Satıcıya mesaj gönder'), findsOneWidget);
      expect(find.text('İlanı şikâyet et'), findsOneWidget);
    });

    testWidgets('doğrulanmamış öğrenciye pazar kapalı', (tester) async {
      buyukEkran(tester);
      aktifKullanici = elif;
      await tester.pumpWidget(uygulamaIcinde(
          const Scaffold(body: SafeArea(child: KesfetEkrani(baslangic: kesfetPazar)))));
      expect(find.text('Önce üniversiteni doğrula'), findsOneWidget);
      expect(find.textContaining('Calculus'), findsNothing);
    });

    testWidgets('ilan formu yeni ilan yayımlar', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const PazarIlanFormuEkrani()));
      await tester.enterText(find.byType(TextFormField).at(0), 'Kimya kitabı');
      await tester.enterText(find.byType(TextFormField).at(1), 'Az kullanılmış, temiz.');
      await tester.enterText(find.byType(TextFormField).at(2), '90');
      await tester.ensureVisible(find.text('İlanı yayımla'));
      await tester.tap(find.text('İlanı yayımla'));
      await tester.pump();
      PazarIlani ilan = pazarIlanlari.firstWhere((i) => i.baslik == 'Kimya kitabı');
      expect(ilan.fiyat, 90);
      expect(ilan.saticiEposta, deniz.eposta);
    });

    testWidgets('sahip ilanın durumunu ekrandan değiştirir', (tester) async {
      buyukEkran(tester);
      PazarIlani ilan = ilanBul('ilan-2')!;
      await tester.pumpWidget(uygulamaIcinde(PazarIlanDetayEkrani(ilan: ilan)));
      expect(find.text('Satıcıya mesaj gönder'), findsNothing);
      await tester.tap(find.text(ilanRezerve));
      await tester.pump();
      expect(ilan.durum, ilanRezerve);
    });

    testWidgets('ders ilanına katılma isteği ekrandan gönderilir', (tester) async {
      buyukEkran(tester);
      DersIlani ilan = dersIlaniBul('ders-1')!;
      await tester.pumpWidget(uygulamaIcinde(DersIlaniDetayEkrani(ilan: ilan)));
      await tester.ensureVisible(find.text('Katılma isteği gönder'));
      await tester.tap(find.text('Katılma isteği gönder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İsteği gönder'));
      await tester.pumpAndSettle();
      expect(bekleyenDersIstegi(ilan, deniz), isNotNull);
      expect(find.text('İsteği geri çek'), findsOneWidget);
    });

    testWidgets('ders ilanı sahibi isteği kabul eder ve grup kurar', (tester) async {
      buyukEkran(tester);
      aktifKullanici = mert;
      DersIlani ilan = dersIlaniBul('ders-1')!;
      katilmaIstegiGonder(ilan, yapan: deniz);
      await tester.pumpWidget(uygulamaIcinde(DersIlaniDetayEkrani(ilan: ilan)));
      await tester.ensureVisible(find.text('Kabul et'));
      await tester.tap(find.text('Kabul et'));
      await tester.pumpAndSettle();
      expect(ilan.katilimcilar, contains(deniz.eposta));
      await tester.ensureVisible(find.text('Çalışma grubu oluştur'));
      await tester.tap(find.text('Çalışma grubu oluştur'));
      await tester.pumpAndSettle();
      expect(ilan.grupNo, isNotNull);
      expect(find.text('Çalışma grubunu aç'), findsOneWidget);
    });
  });
}
