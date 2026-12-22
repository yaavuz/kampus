// YÖNETİM VE MODERASYON TESTLERİ (Modül O, Faz 13)
// Yalnızca yönetim yetkisi, şikâyet kuyruğu (gruplama, anonimlik), kararlar (kaldır / ihlal
// yok), hesap askıya alma ve giriş engeli, moderasyon kayıtları, istatistikler ve ekranlar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_a_kulupler/yonetim_bilesenleri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_ekrani.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_verileri.dart';
import 'package:kampus360/ortak/giris_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/ortak_widgetlar.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

// Veritabanı yerine çağrıları sayan sahte kaydedici
class _SayanKaydedici implements HesapKaydedici {
  final List<String> olaylar = [];
  @override
  void aski(Kullanici kisi, {required String? onceki}) =>
      olaylar.add('aski:${kisi.askiNedeni}<$onceki');
  @override
  void rol(Kullanici kisi, {required String onceki}) => olaylar.add('rol:${kisi.rol}<$onceki');
}

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

void dogrula(Kullanici k) => k
  ..universiteDogrulama = dogrulamaOnayli
  ..universiteId = 'kampus360-universitesi'
  ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';

int _sayac = 0;
Gonderi denizGonderisi({bool anonim = false}) => gonderiPaylas(
      GonderiBilgisi(metin: 'Moderasyon deneme ${_sayac++}', anonim: anonim),
      yapan: deniz,
    );

SikayetGrubu grubu(String tur, String id) => sikayetKuyrugu(yapan: admin, yalnizcaBekleyen: false)
    .firstWhere((g) => g.hedefTuru == tur && g.hedefId == id);

void main() {
  gonderiVerisiniKoru();
  setUp(() => aktifKullanici = admin);

  group('Yetki', () {
    test('yönetim dışındaki herkes reddedilir ve deneme kayda geçer', () {
      int once = moderasyonKayitlari(yapan: admin, yalnizcaYetkisiz: true).length;
      expect(() => sikayetKuyrugu(yapan: deniz), hataIcerir('yalnızca üniversite yönetimi'));
      expect(() => hesabiAskiyaAl(can.eposta, 'Deneme', yapan: mert), hataIcerir('yönetimi'));
      expect(() => yonetimIstatistikleri(yapan: mert), throwsA(isA<YetkiHatasi>()));
      expect(moderasyonKayitlari(yapan: admin, yalnizcaYetkisiz: true).length, once + 3);
    });
  });

  group('Şikâyet kuyruğu', () {
    test('aynı hedefin şikâyetleri tek kartta toplanır; şikâyet edenler sayı olarak görünür', () {
      dogrula(elif);
      Gonderi g = denizGonderisi();
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: mert);
      sikayetEt(hedefGonderi, g.id, 'Taciz veya hakaret', yapan: elif);
      SikayetGrubu s = grubu(hedefGonderi, g.id);
      expect(s.kisiSayisi, 2);
      expect(s.nedenler, {'Spam veya reklam': 1, 'Taciz veya hakaret': 1});
      expect(sikayetHedefOzeti(s), startsWith(deniz.adSoyad));
      expect(sikayetKuyrugu(yapan: admin, hedefTuru: hedefIlan).any((x) => x.hedefId == g.id),
          isFalse);
      expect(bekleyenSikayetSayisi(), greaterThanOrEqualTo(1));
    });

    test('anonim gönderinin özeti sahibini göstermez', () {
      Gonderi g = denizGonderisi(anonim: true);
      sikayetEt(hedefGonderi, g.id, 'Uygunsuz içerik', yapan: mert);
      String ozet = sikayetHedefOzeti(grubu(hedefGonderi, g.id));
      expect(ozet, startsWith('Anonim gönderi'));
      expect(ozet, isNot(contains(deniz.adSoyad)));
    });

    test('"kaldır" kararı gönderiyi kaldırır, şikâyetleri kapatır ve kayda geçer', () {
      Gonderi g = denizGonderisi();
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: mert);
      SikayetGrubu s = grubu(hedefGonderi, g.id);
      int once = moderasyonKayitlari(yapan: admin, alan: alanSikayetler).length;
      sikayetiSonuclandir(s, kararKaldir, neden: 'Reklam', yapan: admin);
      expect(g.durum, gonderiSilindi);
      expect(s.bekliyor, isFalse);
      expect(moderasyonKayitlari(yapan: admin, alan: alanSikayetler).length, once + 1);
      expect(() => sikayetiSonuclandir(s, kararYoksay, yapan: admin), hataIcerir('zaten'));
      expect(sikayetKuyrugu(yapan: admin).any((x) => x.hedefId == g.id), isFalse);
    });

    test('"ihlal yok" kararı şikâyetle gizlenen gönderiyi geri açar', () {
      dogrula(elif);
      dogrula(can);
      Gonderi g = denizGonderisi();
      for (Kullanici k in [mert, elif, can]) {
        sikayetEt(hedefGonderi, g.id, 'Yanlış bilgi', yapan: k);
      }
      expect(g.durum, gonderiGizli);
      expect(incelemedekiGonderiler(yapan: admin), contains(g));
      sikayetiSonuclandir(grubu(hedefGonderi, g.id), kararYoksay, yapan: admin);
      expect(g.durum, gonderiAktif);
    });

    test('pazar ilanı: kaldır ve ihlal yok kararları', () {
      dogrula(elif);
      dogrula(can);
      PazarIlani ilan = ilanBul('ilan-2')!; // Deniz'in
      for (Kullanici k in [mert, elif, can]) {
        sikayetEt(hedefIlan, ilan.id, 'Spam veya reklam', yapan: k);
      }
      expect(incelemedekiIlanlar(yapan: admin), contains(ilan));
      sikayetiSonuclandir(grubu(hedefIlan, ilan.id), kararYoksay, yapan: admin);
      expect(ilan.durum, ilanSatista);

      PazarIlani diger = ilanBul('ilan-1')!;
      sikayetEt(hedefIlan, diger.id, 'Yanlış bilgi', yapan: deniz);
      sikayetiSonuclandir(grubu(hedefIlan, diger.id), kararKaldir, neden: 'Sahte', yapan: admin);
      expect(diger.durum, ilanKaldirildi);
    });

    test('sohbet şikâyetinde şikâyet edilen kişi askıya alınır', () {
      Sohbet s = sohbetBaslat(deniz, yapan: mert);
      mesajGonder(s, 'Rahatsız edici mesaj', yapan: mert);
      sikayetEt(hedefSohbet, '${s.no}', 'Taciz veya hakaret', yapan: deniz);
      SikayetGrubu g = grubu(hedefSohbet, '${s.no}');
      expect(sikayetEdilenKisi(g), same(mert));
      expect(g.kanit, isNotEmpty);
      sikayetiSonuclandir(g, kararKaldir, neden: 'Taciz', yapan: admin);
      expect(mert.askiNedeni, 'Taciz');
    });
  });

  group('Kullanıcı yönetimi', () {
    test('askıya alma: gerekçe şart, yönetim hesabı ve çift işlem engellenir', () {
      expect(() => hesabiAskiyaAl(can.eposta, '', yapan: admin), hataIcerir('gerekçe'));
      expect(() => hesabiAskiyaAl(admin.eposta, 'Deneme', yapan: admin), hataIcerir('Yönetim'));
      hesabiAskiyaAl(can.eposta, 'Spam hesap', yapan: admin);
      expect(can.askiNedeni, 'Spam hesap');
      expect(() => hesabiAskiyaAl(can.eposta, 'Tekrar', yapan: admin), hataIcerir('zaten'));
      expect(yonetimKullanicilari(yapan: admin).first, same(can)); // askıdakiler önce
      expect(yonetimKullanicilari(yapan: admin, yalnizcaAskida: true), [can]);
      hesabiAc(can.eposta, yapan: admin);
      expect(can.askiNedeni, isNull);
      expect(() => hesabiAc(can.eposta, yapan: admin), hataIcerir('askıda değil'));
    });

    test('askıya alınan kişinin açık oturumu kapanır', () {
      aktifKullanici = can;
      hesabiAskiyaAl(can.eposta, 'Kural ihlali', yapan: admin);
      expect(aktifKullanici, isNull);
    });

    test('kullanıcı özeti anonim gönderileri saymaz', () {
      int once = kullaniciOzeti(deniz).gonderi;
      denizGonderisi(anonim: true);
      expect(kullaniciOzeti(deniz).gonderi, once);
      denizGonderisi();
      expect(kullaniciOzeti(deniz).gonderi, once + 1);
    });
  });

  group('Rol ve askının kaydedilmesi', () {
    late _SayanKaydedici sayan;
    setUp(() => hesapKaydedici = sayan = _SayanKaydedici());
    tearDown(() => hesapKaydedici = null);

    test('yönetime alma ve çıkarma kaydedilir; kurala aykırı olanlar kaydedilmez', () {
      expect(() => yonetimRolunuDegistir(can.eposta, true, yapan: mert), hataIcerir('yönetimi'));
      expect(() => yonetimRolunuDegistir(admin.eposta, false, yapan: admin), hataIcerir('Kendi'));
      expect(() => yonetimRolunuDegistir(can.eposta, false, yapan: admin), hataIcerir('zaten'));
      expect(sayan.olaylar, isEmpty);

      yonetimRolunuDegistir(can.eposta, true, yapan: admin);
      expect(can.rol, rolAdmin);
      yonetimRolunuDegistir(can.eposta, false, yapan: admin);
      expect(can.rol, rolOgrenci);
      expect(sayan.olaylar, ['rol:Admin<Öğrenci', 'rol:Öğrenci<Admin']);
    });

    test('yönetimden çıkan kulüp başkanı yine Kulüp Yöneticisi olur', () {
      yonetimRolunuDegistir(mert.eposta, true, yapan: admin);
      yonetimRolunuDegistir(mert.eposta, false, yapan: admin);
      expect(mert.rol, rolKulupYoneticisi);
    });

    test('askı ve açma önceki değerle kaydedilir (yazılamazsa geri dönülür)', () {
      hesabiAskiyaAl(can.eposta, 'Spam', yapan: admin);
      expect(() => yonetimRolunuDegistir(can.eposta, true, yapan: admin), hataIcerir('Askıdaki'));
      hesabiAc(can.eposta, yapan: admin);
      expect(sayan.olaylar, ['aski:Spam<null', 'aski:null<Spam']);
    });
  });

  group('Kayıtlar ve istatistikler', () {
    test('istatistikler güncel sayıları verir', () {
      YonetimIstatistikleri once = yonetimIstatistikleri(yapan: admin);
      hesabiAskiyaAl(can.eposta, 'Deneme', yapan: admin);
      denizGonderisi();
      YonetimIstatistikleri sonra = yonetimIstatistikleri(yapan: admin);
      expect(sonra.askida, once.askida + 1);
      expect(sonra.gonderi, once.gonderi + 1);
      expect(sonra.universiteBasina.keys, isNotEmpty);
    });

    test('kayıtlar yalnızca moderasyon alanlarını içerir, en yeni en üstte', () {
      hesabiAskiyaAl(can.eposta, 'Birinci', yapan: admin);
      hesabiAc(can.eposta, yapan: admin);
      List<IslemKaydi> liste = moderasyonKayitlari(yapan: admin);
      expect(liste.first.islem, islemHesapAcildi);
      expect(liste[1].islem, islemHesapAskiyaAlindi);
      expect(liste.every((k) => moderasyonAlanlari.contains(k.kulupAdi)), isTrue);
    });
  });

  group('Ekranlar', () {
    testWidgets('öğrenci moderasyon ekranını açamaz', (tester) async {
      aktifKullanici = deniz;
      await tester.pumpWidget(uygulamaIcinde(const ModerasyonEkrani()));
      expect(find.byType(YetkisizEkran), findsOneWidget);
    });

    testWidgets('şikâyet kartından içerik kaldırılır', (tester) async {
      buyukEkran(tester);
      Gonderi g = denizGonderisi();
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: mert);
      await tester.pumpWidget(uygulamaIcinde(const ModerasyonEkrani()));
      expect(find.textContaining(g.metin), findsOneWidget);
      Finder kart = find.byKey(ValueKey('sikayet-$hedefGonderi-${g.id}'));
      await tester.ensureVisible(kart);
      await tester.tap(find.descendant(of: kart, matching: find.text('İçeriği kaldır')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Reklam içeriği');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'İçeriği kaldır').last);
      await tester.pumpAndSettle();
      expect(g.durum, gonderiSilindi);
      expect(find.textContaining(g.metin), findsNothing);
    });

    testWidgets('kullanıcılar bölümünden hesap askıya alınır', (tester) async {
      buyukEkran(tester);
      await tester.pumpWidget(uygulamaIcinde(const ModerasyonEkrani(baslangic: bolumKullanicilar)));
      Finder kart = find.byKey(ValueKey('kullanici-${can.eposta}'));
      await tester.ensureVisible(kart);
      await tester.tap(find.descendant(of: kart, matching: find.text('Askıya al')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Sahte hesap');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Askıya al').last);
      await tester.pumpAndSettle();
      expect(can.askiNedeni, 'Sahte hesap');
      expect(find.descendant(of: kart, matching: find.text('Askıda')), findsOneWidget);
    });

    testWidgets('istatistik ve kayıt bölümleri açılır', (tester) async {
      buyukEkran(tester);
      hesabiAskiyaAl(can.eposta, 'Deneme kaydı', yapan: admin);
      await tester.pumpWidget(uygulamaIcinde(const ModerasyonEkrani(baslangic: bolumIstatistik)));
      expect(find.text('askıda'), findsOneWidget);
      Finder kayitlar =
          find.descendant(of: find.byType(KompaktSegment), matching: find.text('Kayıtlar'));
      await tester.ensureVisible(kayitlar);
      await tester.pumpAndSettle();
      await tester.tap(kayitlar);
      await tester.pumpAndSettle();
      expect(find.text(islemHesapAskiyaAlindi), findsOneWidget);
    });

    testWidgets('askıdaki hesap giriş yapamaz', (tester) async {
      buyukEkran(tester);
      aktifKullanici = null;
      deniz.askiNedeni = 'Kural ihlali';
      await tester.pumpWidget(uygulamaIcinde(const GirisEkrani()));
      await tester.enterText(find.byType(TextFormField).at(0), deniz.eposta);
      await tester.enterText(find.byType(TextFormField).at(1), '123456');
      await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
      await tester.tap(find.widgetWithText(ElevatedButton, 'Giriş Yap'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Hesabın askıya alındı'), findsOneWidget);
      expect(aktifKullanici, isNull);
    });
  });
}
