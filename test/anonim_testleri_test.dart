// ANONİM PAYLAŞIM TESTLERİ (Modül J, Faz 5)
// Kimlik gizliliği, sunucu tarafı kararlar, sınırlar, denetim, şikâyet, anonim engel,
// yönetim araçları ve kısıtlı kayıtların ekranlardan uzak tutulması.
//   Deniz, Mert → Kampüs360 (doğrulanmış); Ayşe → Yeşilvadi (doğrulanmış)
//   Elif, Can   → doğrulanmamış (testlerde gerektiğinde doğrulanır)
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_islemleri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_sahipler.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

GonderiBilgisi anonimBilgi(String metin) => GonderiBilgisi(metin: metin, anonim: true);
GonderiBilgisi normalBilgi(String metin) => GonderiBilgisi(metin: metin);

// Gönderinin herkese açık belgesinde görünen her şey tek metinde
String herkeseAcikMetin(Gonderi g) => [
      g.id,
      g.yazarEposta,
      g.universiteId,
      g.metin,
      ...g.medya,
      g.kategori,
      g.gorunurluk,
      g.durum,
      g.anonimKimlik?.takmaAd ?? '',
      g.anonimKimlik?.avatar ?? '',
      ...g.begenenler,
    ].join('|');

String herkeseAcikYorum(GonderiYorumu y) => [
      y.id,
      y.gonderiId,
      y.yazarEposta,
      y.metin,
      y.anonimKimlik?.takmaAd ?? '',
      y.ustYorumId ?? '',
    ].join('|');

DateTime saat = DateTime(2030, 1, 1, 10);
void saatiSabitle() {
  saat = DateTime(2030, 1, 1, 10);
  gonderiSaati = () => saat;
}

// Kampüs360'ta doğrulanmış yapar (testten sonra kullanıcı verisi geri yüklenir)
void dogrula(Kullanici k) {
  k
    ..universiteDogrulama = dogrulamaOnayli
    ..universiteId = 'kampus360-universitesi'
    ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';
}

// Gönderiyi görebilen üç farklı kişiden şikâyet ettirir
void ucKisiSikayetEtsin(Gonderi g) {
  dogrula(elif);
  dogrula(can);
  for (Kullanici k in [mert, elif, can]) {
    sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: k);
  }
}

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  group('Anonim paylaşma', () {
    test('herkese açık belgede gerçek kimlik yoktur; sahip yalnızca kısıtlı kayıttadır', () {
      Gonderi g =
          gonderiPaylas(anonimBilgi('Kimse bilmesin ama sınavdan korkuyorum'), yapan: deniz);
      expect(g.anonim, isTrue);
      expect(g.yazarEposta, isEmpty);
      expect(g.anonimKimlik!.takmaAd, isNotEmpty);
      expect(g.anonimKimlik!.avatar, isNotEmpty);
      expect(gonderiYazari(g.yazarEposta), isNull);

      String acik = herkeseAcikMetin(g);
      expect(acik, isNot(contains(deniz.eposta)));
      expect(acik, isNot(contains('Deniz')));
      expect(acik, isNot(contains(deniz.eposta.split('@').first)));

      // Sahiplik yalnızca "bu kişi mi?" sorusuna evet/hayır cevabıdır
      expect(gonderiSahibiMi(g, deniz), isTrue);
      expect(gonderiSahibiMi(g, mert), isFalse);
      expect(gonderiSahibiMi(g, admin), isFalse);
    });

    test('takma kimlik sistemin biçimindedir ve her gönderide yeniden üretilir', () {
      anonimRastgele = Random(7);
      Gonderi a = gonderiPaylas(anonimBilgi('Birinci'), yapan: deniz);
      expect(a.anonimKimlik!.takmaAd, matches(RegExp(r'^\S+ \S+$')));
      expect(a.anonimKimlik!.takmaAd.contains('Deniz'), isFalse);
      // Kimlik üreticisi kişiyi hiç almaz: yalnızca rastgelelikten üretir ve çeşitlidir
      Set<String> adlar = {for (int i = 0; i < 40; i++) anonimKimlikUret().takmaAd};
      expect(adlar.length, greaterThan(5));
    });

    test('istemcinin istediği görünürlük yok sayılır: anonim gönderi yalnızca üniversiteye açık',
        () {
      Gonderi g = gonderiPaylas(
        const GonderiBilgisi(metin: 'Herkese açık demeyi dene', anonim: true),
        yapan: deniz,
      );
      expect(g.gorunurluk, gorunurlukUniversite);
      expect(gonderiGorunurMu(g, mert), isTrue);
      expect(gonderiGorunurMu(g, ayse), isFalse); // başka üniversite
      expect(gonderiGorunurMu(g, can), isFalse); // doğrulanmamış
    });

    test('doğrulanmamış ve yönetim hesabı anonim paylaşamaz', () {
      expect(() => gonderiPaylas(anonimBilgi('Merhaba'), yapan: can), hataIcerir('doğrulamalısın'));
      expect(() => gonderiPaylas(anonimBilgi('Merhaba'), yapan: admin), hataIcerir('yönetimi'));
    });

    test('fotoğraf, telefon, e-posta, bağlantı, kullanıcı adı ve hakaret reddedilir', () {
      expect(
        () => gonderiPaylas(
          const GonderiBilgisi(metin: 'Fotoğraflı', anonim: true, medya: ['Galeri']),
          yapan: deniz,
        ),
        hataIcerir('fotoğraf'),
      );
      for (String metin in [
        'Beni 0555 123 45 67 numarasından ara',
        'Bana ali.veli@gmail.com adresinden yaz',
        'Şuraya bak https://ornek.com/yazi',
        'Siteyi gör: www.ornek.org',
        'İnstagram hesabım @gizlikisi_34',
        'Bu hoca tam bir aptal',
        'Seni gebertecem demiyorum ama geberesin',
        'ŞEREFSİZ biri bu',
      ]) {
        expect(
          () => gonderiPaylas(anonimBilgi(metin), yapan: deniz),
          throwsA(isA<YetkiHatasi>()),
          reason: metin,
        );
      }
      // Masum metin geçer; "salaksı" gibi kelimeleri ve kısa sayıları engellemez
      gonderiPaylas(anonimBilgi('Final 2026 tarihinde, 14:30\'da başlıyor mu?'), yapan: deniz);
    });

    test('günlük 3 anonim gönderi sınırı ve iki gönderi arasında 15 dakika bekleme', () {
      saatiSabitle();
      gonderiPaylas(anonimBilgi('Birinci anonim'), yapan: mert);
      expect(
          () => gonderiPaylas(anonimBilgi('İkinci anonim'), yapan: mert), hataIcerir('en az 15'));
      for (String metin in ['İkinci anonim', 'Üçüncü anonim']) {
        saat = saat.add(const Duration(minutes: 16));
        gonderiPaylas(anonimBilgi(metin), yapan: mert);
      }
      saat = saat.add(const Duration(minutes: 16));
      expect(
        () => gonderiPaylas(anonimBilgi('Dördüncü anonim'), yapan: mert),
        hataIcerir('en fazla $gunlukAnonimGonderiSiniri anonim'),
      );
      // Normal paylaşım bu sınırdan etkilenmez
      gonderiPaylas(normalBilgi('Bu normal bir gönderi'), yapan: mert);
    });

    test('anonim gönderi sahibinin genel günlük sınırına da sayılır', () {
      saatiSabitle();
      gonderiPaylas(anonimBilgi('Gizli bir tanesi'), yapan: mert);
      saat = saat.add(const Duration(minutes: 20));
      for (int i = 1; i < gunlukGonderiSiniri; i++) {
        gonderiPaylas(normalBilgi('Normal gönderi $i'), yapan: mert);
      }
      expect(
        () => gonderiPaylas(normalBilgi('Bir tane daha'), yapan: mert),
        hataIcerir('Bugünlük en fazla $gunlukGonderiSiniri'),
      );
    });

    test('aynı metin anonim ile normal arasında da kısa sürede tekrarlanamaz', () {
      saatiSabitle();
      gonderiPaylas(normalBilgi('Aynı cümle'), yapan: mert);
      expect(() => gonderiPaylas(anonimBilgi('aynı CÜMLE'), yapan: mert), hataIcerir('tekrar'));
    });

    test('düzenleme: yalnızca sahibi; anonimlik sonradan değişmez; kurallar yine uygulanır', () {
      Gonderi g = gonderiPaylas(anonimBilgi('İlk hali'), yapan: deniz);
      gonderiyiDuzenle(g, anonimBilgi('İkinci hali'), yapan: deniz);
      expect(g.metin, 'İkinci hali');
      expect(g.duzenlendi, isTrue);
      expect(g.yazarEposta, isEmpty);
      expect(g.gorunurluk, gorunurlukUniversite);

      expect(() => gonderiyiDuzenle(g, anonimBilgi('Hack'), yapan: mert), hataIcerir('kendi'));
      expect(() => gonderiyiDuzenle(g, normalBilgi('Kimliğimi aç'), yapan: deniz),
          hataIcerir('değiştirilemez'));
      expect(() => gonderiyiDuzenle(g, anonimBilgi('Ara bana 05551234567'), yapan: deniz),
          throwsA(isA<YetkiHatasi>()));

      Gonderi normal = gonderiPaylas(normalBilgi('Normal gönderi'), yapan: deniz);
      expect(() => gonderiyiDuzenle(normal, anonimBilgi('Anonim yap'), yapan: deniz),
          hataIcerir('değiştirilemez'));
    });

    test('silme: sahibi siler, başkası silemez; yönetim silmesi sahibi ele vermeyen kayıt bırakır',
        () {
      saatiSabitle();
      Gonderi g = gonderiPaylas(anonimBilgi('Silinecek'), yapan: deniz);
      expect(() => gonderiyiSil(g, yapan: mert), hataIcerir('kendi'));
      gonderiyiSil(g, yapan: admin);
      expect(g.durum, gonderiSilindi);
      String kayit = alanIslemGecmisi(alanGonderiModerasyonu)
          .where((k) => k.islem == islemGonderiKaldirildi)
          .map((k) => k.ayrinti)
          .join();
      expect(kayit, contains('anonim gönderi'));
      expect(kayit, isNot(contains('Deniz')));

      saat = saat.add(const Duration(minutes: 20));
      Gonderi h = gonderiPaylas(anonimBilgi('Kendi silmem'), yapan: deniz);
      gonderiyiSil(h, yapan: deniz);
      expect(h.durum, gonderiSilindi);
    });
  });

  group('Akış ve görünürlük', () {
    test('takip edilen kişinin anonim gönderisi Takip Ettiklerim\'de çıkmaz, puanı da artmaz', () {
      expect(takipEdiyorMu(deniz.eposta, mert.eposta), isTrue);
      Gonderi g = gonderiPaylas(anonimBilgi('Mert anonim yazıyor'), yapan: mert);
      aktifKullanici = deniz;
      expect(gonderiAkisi(akisTakip, adet: 100).gonderiler, isNot(contains(g)));
      expect(gonderiAkisi(akisEnYeniler, adet: 100).gonderiler, contains(g));

      DateTime simdi = DateTime.now();
      double takipliyken = gonderiPuani(g, deniz, simdi);
      takiptenCik(mert.eposta, yapan: deniz);
      expect(gonderiPuani(g, deniz, simdi), takipliyken); // takip puana yansımaz (yan kanal yok)
    });

    test('normal engel anonim gönderiyi gizlemez: engelleme sonrası kaybolma kimliği ele vermez',
        () {
      Gonderi g = gonderiPaylas(anonimBilgi('Engel denemesi'), yapan: deniz);
      kullaniciyiEngelle(deniz.eposta, yapan: mert); // Mert, Deniz'i engelledi
      expect(gonderiGorunurMu(g, mert), isTrue);
      engeliKaldir(deniz.eposta, yapan: mert);
      kullaniciyiEngelle(mert.eposta, yapan: deniz); // Deniz, Mert'i engelledi
      Gonderi h = gonderiPaylas(anonimBilgi('Mert anonim'), yapan: mert);
      expect(gonderiGorunurMu(h, deniz), isTrue);
    });

    test('arama: gerçek adla bulunmaz, takma adla bulunur', () {
      Gonderi ornek =
          gonderiler.firstWhere((g) => g.anonim && g.anonimKimlik!.takmaAd == 'Sakin Baykuş');
      List<Gonderi> adla = gonderiAkisi(akisEnYeniler, arama: 'Deniz Yaman', adet: 100).gonderiler;
      expect(adla.where((g) => g.anonim), isEmpty);
      List<Gonderi> takmaAdla =
          gonderiAkisi(akisEnYeniler, arama: 'Sakin Baykuş', adet: 100).gonderiler;
      expect(takmaAdla, contains(ornek));
    });

    test('örnek veride anonim gönderi ve yorumların herkese açık alanında kimse yoktur', () {
      List<Gonderi> anonimler = gonderiler.where((g) => g.anonim).toList();
      expect(anonimler.length, greaterThanOrEqualTo(2));
      for (Gonderi g in anonimler) {
        expect(g.yazarEposta, isEmpty);
        expect(g.gorunurluk, gorunurlukUniversite);
        // Beğenenler herkese açıktır; sahibin kendisi ise hiçbir açık alanda geçmez
        Kullanici sahip = kullanicilar.singleWhere((k) => gonderiSahibiMi(g, k));
        expect(herkeseAcikMetin(g), isNot(contains(sahip.eposta)));
        expect(herkeseAcikMetin(g), isNot(contains(sahip.adSoyad)));
      }
      List<GonderiYorumu> anonimYorumlar = gonderiYorumlari.where((y) => y.anonim).toList();
      expect(anonimYorumlar, isNotEmpty);
      for (GonderiYorumu y in anonimYorumlar) {
        expect(y.yazarEposta, isEmpty);
        Kullanici sahip = kullanicilar.singleWhere((k) => yorumSahibiMi(y, k));
        expect(herkeseAcikYorum(y), isNot(contains(sahip.eposta)));
      }
    });

    test('Anonim gönderilerim yalnızca kendi anonim gönderilerini listeler', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Benim gizli gönderim'), yapan: deniz);
      List<Gonderi> benim = benimAnonimGonderilerim(deniz);
      expect(benim, contains(g));
      expect(benim.every((x) => x.anonim), isTrue);
      expect(benimAnonimGonderilerim(mert), isNot(contains(g)));
      gonderiyiSil(g, yapan: deniz);
      expect(benimAnonimGonderilerim(deniz), isNot(contains(g)));
    });
  });

  group('Beğeni ve yorum', () {
    test('sahibi kendi anonim gönderisini beğenemez; başkası beğenebilir', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Beğeni testi'), yapan: deniz);
      expect(() => begeniyiDegistir(g, yapan: deniz), hataIcerir('beğenemezsin'));
      expect(begeniyiDegistir(g, yapan: mert), isTrue);
      expect(g.begeniSayisi, 1);
      expect(herkeseAcikMetin(g), isNot(contains(deniz.eposta)));
    });

    test('sahibi kendi anonim gönderisine yazınca takma kimlikle görünür; başkaları gerçek adıyla',
        () {
      Gonderi g = gonderiPaylas(anonimBilgi('Tartışma açıyorum'), yapan: deniz);
      GonderiYorumu mertinki = yorumYap(g, 'Bence haklısın', yapan: mert);
      GonderiYorumu sahibinki = yorumYap(g, 'Teşekkür ederim', cevaplanan: mertinki, yapan: deniz);

      expect(mertinki.anonim, isFalse);
      expect(mertinki.yazarEposta, mert.eposta);
      expect(sahibinki.anonim, isTrue);
      expect(sahibinki.yazarEposta, isEmpty);
      expect(sahibinki.anonimKimlik!.takmaAd, g.anonimKimlik!.takmaAd); // gönderidekiyle aynı
      expect(herkeseAcikYorum(sahibinki), isNot(contains(deniz.eposta)));
      expect(yorumSahibiMi(sahibinki, deniz), isTrue);
      expect(yorumSahibiMi(sahibinki, mert), isFalse);
      expect(yorumCevaplari(mertinki, mert), contains(sahibinki));
    });

    test('sahibin anonim yorumunda kimlik ifşası ve hakaret denetlenir; başkasının yorumunda değil',
        () {
      Gonderi g = gonderiPaylas(anonimBilgi('Konu açtım'), yapan: deniz);
      expect(
          () => yorumYap(g, 'Beni 05551234567 den ara', yapan: deniz), throwsA(isA<YetkiHatasi>()));
      expect(() => yorumYap(g, 'Hepiniz aptalsınız', yapan: deniz), throwsA(isA<YetkiHatasi>()));
      yorumYap(g, 'Çok teşekkürler', yapan: deniz);
      // Gerçek adıyla yazan kişinin yorumu bu denetime takılmaz
      yorumYap(g, 'Beni ara 0555 000 00 00', yapan: mert);
    });

    test('sahibin anonim yorumları da günlük yorum sınırına sayılır', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Sınır denemesi'), yapan: deniz);
      int bugunku = gonderiYorumlari
          .where((y) => yorumSahibiMi(y, deniz) && y.zaman.day == DateTime.now().day)
          .length;
      for (int i = bugunku; i < gunlukYorumSiniri; i++) {
        yorumYap(g, 'Yorum $i', yapan: deniz);
      }
      expect(() => yorumYap(g, 'Fazla', yapan: deniz), hataIcerir('Bugünlük'));
    });

    test('yorumu silme: sahibi kendi anonim yorumunu; gönderi sahibi başkasının yorumunu kaldırır',
        () {
      Gonderi g = gonderiPaylas(anonimBilgi('Yorum silme'), yapan: deniz);
      GonderiYorumu mertinki = yorumYap(g, 'Mert yazdı', yapan: mert);
      GonderiYorumu sahibinki = yorumYap(g, 'Ben yazdım', yapan: deniz);
      expect(yorumuKaldirabilirMi(mertinki, deniz), isTrue); // kendi gönderisinin altında
      expect(yorumuKaldirabilirMi(sahibinki, mert), isFalse);
      yorumuSil(sahibinki, yapan: deniz);
      expect(sahibinki.durum, gonderiSilindi);
      yorumuSil(mertinki, yapan: deniz);
      expect(g.yorumSayisi, 0);
    });
  });

  group('Şikâyet ve moderasyon', () {
    test('kendi anonim gönderisini şikâyet edemezsin; başkası edebilir', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Şikâyet denemesi'), yapan: deniz);
      expect(
        () => sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: deniz),
        hataIcerir('Kendi gönderini'),
      );
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: mert);
      expect(sikayetler.single.hedefId, g.id);

      GonderiYorumu sahibinki = yorumYap(g, 'Kendi yorumum', yapan: deniz);
      expect(
        () => sikayetEt(hedefYorum, sahibinki.id, 'Spam veya reklam', yapan: deniz),
        hataIcerir('Kendi yorumunu'),
      );
      sikayetEt(hedefYorum, sahibinki.id, 'Spam veya reklam', yapan: mert);
    });

    test(
        '3 farklı kişi şikâyet edince anonim gönderi incelemeye alınır; sahibi görür, diğerleri görmez',
        () {
      Gonderi g = gonderiPaylas(anonimBilgi('Tartışmalı içerik'), yapan: deniz);
      ucKisiSikayetEtsin(g);
      expect(g.durum, gonderiGizli);
      expect(gonderiGorunurMu(g, deniz), isTrue);
      expect(gonderiGorunurMu(g, admin), isTrue);
      expect(gonderiGorunurMu(g, mert), isFalse);
      gizliGonderiyiGeriAc(g, yapan: admin);
      expect(g.durum, gonderiAktif);
    });

    test(
        'sahibi yalnızca şikâyet edilmiş gönderide görüntülenir; kayda geçer; yetkisiz deneme reddedilir',
        () {
      Gonderi g = gonderiPaylas(anonimBilgi('İncelenecek'), yapan: deniz);
      expect(() => anonimGonderiSahibiniGor(g, yapan: admin), hataIcerir('şikâyet edilmiş'));

      sikayetEt(hedefGonderi, g.id, 'Taciz veya hakaret', yapan: mert);
      expect(() => anonimGonderiSahibiniGor(g, yapan: mert), hataIcerir('yalnızca üniversite'));
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.yetkisiz, isTrue);

      Kullanici sahip = anonimGonderiSahibiniGor(g, yapan: admin);
      expect(sahip, deniz);
      expect(
        alanIslemGecmisi(alanGonderiModerasyonu).first.islem,
        islemAnonimSahipGoruldu,
      );
      Gonderi normal = gonderiPaylas(normalBilgi('Normal'), yapan: deniz);
      expect(() => anonimGonderiSahibiniGor(normal, yapan: admin), hataIcerir('anonim değil'));
    });

    test('yasak: kimliği görmeden verilir, anonim paylaşımı kapatır, normal paylaşımı etkilemez',
        () {
      saatiSabitle();
      Gonderi g = gonderiPaylas(anonimBilgi('Kötüye kullanım'), yapan: mert);
      sikayetEt(hedefGonderi, g.id, 'Taciz veya hakaret', yapan: deniz);
      anonimPaylasimYasagiVer(g, yapan: admin);
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.islem, islemAnonimYasagiVerildi);
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.ayrinti, isNot(contains('Mert')));

      saat = saat.add(const Duration(minutes: 20));
      expect(
          () => gonderiPaylas(anonimBilgi('Yine deniyorum'), yapan: mert), hataIcerir('kapatıldı'));
      gonderiPaylas(normalBilgi('Normal paylaşabilirim'), yapan: mert);

      saat = saat.add(const Duration(days: 8)); // yasak süresi doldu
      gonderiPaylas(anonimBilgi('Süre doldu'), yapan: mert);
    });

    test('yasak kaldırılabilir; yetkisiz kişi veremez', () {
      saatiSabitle();
      Gonderi g = gonderiPaylas(anonimBilgi('Yasak denemesi'), yapan: mert);
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: deniz);
      expect(() => anonimPaylasimYasagiVer(g, yapan: deniz), hataIcerir('yalnızca üniversite'));
      expect(() => anonimPaylasimYasaginiKaldir(g, yapan: admin), hataIcerir('yasağı yok'));
      anonimPaylasimYasagiVer(g, sure: const Duration(days: 3), yapan: admin);
      anonimPaylasimYasaginiKaldir(g, yapan: admin);
      saat = saat.add(const Duration(minutes: 20));
      gonderiPaylas(anonimBilgi('Yasak kalktı'), yapan: mert);
    });
  });

  group('Anonim engel', () {
    test('anonim yazarı engelle: yalnızca onun anonim içeriği gizlenir, tek yönlüdür', () {
      saatiSabitle();
      Gonderi g = gonderiPaylas(anonimBilgi('Engellenecek anonim'), yapan: deniz);
      saat = saat.add(const Duration(minutes: 20));
      Gonderi baska = gonderiPaylas(anonimBilgi('Aynı kişiden ikincisi'), yapan: deniz);
      Gonderi normal = gonderiBulMetinle('Flutter Atölyesi'); // Deniz'in normal gönderisi
      expect(gonderiGorunurMu(g, mert), isTrue);

      anonimYazariEngelle(g.id, yapan: mert);
      expect(gonderiGorunurMu(g, mert), isFalse);
      expect(gonderiGorunurMu(baska, mert), isFalse); // aynı kişinin diğer anonim içeriği
      expect(gonderiGorunurMu(normal, mert), isTrue); // gerçek hesabı etkilenmez
      expect(engellediklerim(mert), isEmpty); // normal engel listesi değişmez
      // Deniz'in görünümü değişmez (engellendiğini anlayamaz)
      expect(gonderiGorunurMu(g, deniz), isTrue);
      expect(takipEdiyorMu(deniz.eposta, mert.eposta), isTrue);
    });

    test('engel listesi kimlik göstermez; engeli kaldırınca içerik geri gelir', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Engel listesi'), yapan: deniz);
      anonimYazariEngelle(g.id, yapan: mert);
      List<AnonimEngelOzeti> liste = benimAnonimEngellerim(mert);
      expect(liste, hasLength(1));
      expect(liste.single.kimlik.takmaAd, g.anonimKimlik!.takmaAd);
      expect(benimAnonimEngellerim(deniz), isEmpty);

      anonimEngelimiKaldir(liste.single.no, yapan: deniz); // başkasının engelini kaldıramaz
      expect(benimAnonimEngellerim(mert), hasLength(1));
      anonimEngelimiKaldir(liste.single.no, yapan: mert);
      expect(benimAnonimEngellerim(mert), isEmpty);
      expect(gonderiGorunurMu(g, mert), isTrue);
    });

    test('anonim yorum yazarı da engellenebilir', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Yorum engeli'), yapan: deniz);
      GonderiYorumu mertinki = yorumYap(g, 'Yorumum', yapan: mert);
      GonderiYorumu sahibinki = yorumYap(g, 'Cevabım', cevaplanan: mertinki, yapan: deniz);
      expect(yorumCevaplari(mertinki, mert), contains(sahibinki));
      anonimYazariEngelle(sahibinki.id, yapan: mert);
      expect(yorumCevaplari(mertinki, mert), isEmpty);
      expect(() => yorumYap(g, 'Yeni', yapan: mert), hataIcerir('ulaşamıyorsun'));
    });

    test('kendini, yönetim hesabıyla ve anonim olmayan içeriği engelleyemezsin', () {
      Gonderi g = gonderiPaylas(anonimBilgi('Kendi içeriğim'), yapan: deniz);
      expect(() => anonimYazariEngelle(g.id, yapan: deniz), hataIcerir('Kendini'));
      expect(() => anonimYazariEngelle(g.id, yapan: admin), hataIcerir('yönetimi'));
      Gonderi normal = gonderiBulMetinle('Flutter Atölyesi');
      expect(() => anonimYazariEngelle(normal.id, yapan: mert), hataIcerir('bulunamadı'));
      expect(() => anonimYazariEngelle('g99999', yapan: mert), hataIcerir('bulunamadı'));
      // Başka üniversiteden biri görmediği içeriği engelleyemez
      expect(() => anonimYazariEngelle(g.id, yapan: ayse), hataIcerir('bulunamadı'));
    });
  });

  group('Kısıtlı kayıtların korunması', () {
    test('sahibi bulan fonksiyonu yalnızca kural dosyaları kullanır, ekran dosyaları kullanmaz',
        () {
      const izinli = {'anonim_sahipler.dart', 'gonderi_verileri.dart', 'anonim_islemleri.dart'};
      List<String> ihlaller = [];
      for (FileSystemEntity e in Directory('lib').listSync(recursive: true)) {
        if (e is! File || !e.path.endsWith('.dart')) continue;
        String ad = e.path.split(RegExp(r'[\\/]')).last;
        if (izinli.contains(ad)) continue;
        if (e.readAsStringSync().contains('anonimSahibiniBul')) ihlaller.add(e.path);
      }
      expect(ihlaller, isEmpty, reason: 'Bu dosyalar kısıtlı kayda doğrudan erişiyor');
    });

    test('ekran dosyaları gönderi sahipliğini e-posta karşılaştırmasıyla değil kurallarla sorar',
        () {
      List<String> ihlaller = [];
      for (FileSystemEntity e in Directory('lib/modul_j_gonderiler').listSync()) {
        if (e is! File || !e.path.endsWith('.dart')) continue;
        String ad = e.path.split(RegExp(r'[\\/]')).last;
        bool ekran = ad.endsWith('_ekrani.dart') ||
            ad == 'gonderi_karti.dart' ||
            ad == 'gonderi_akisi.dart' ||
            ad == 'gonderi_islemleri.dart' ||
            ad == 'anonim_bilesenleri.dart';
        if (!ekran) continue;
        String kod = e.readAsStringSync();
        if (RegExp(r'yazarEposta\s*==|==\s*\w+\.yazarEposta').hasMatch(kod)) ihlaller.add(ad);
      }
      expect(ihlaller, isEmpty,
          reason: 'Anonim gönderide yazarEposta boştur; sahiplik için '
              'gonderiSahibiMi / yorumSahibiMi kullanılmalı');
    });
  });
}
