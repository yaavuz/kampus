// GÖNDERİ TESTLERİ (Modül J): paylaşma kuralları, görünürlük, akış sekmeleri ve
// sayfalama, beğeni, yorum, kaydetme, şikâyet, takip ve engelleme.
//   Deniz → Kampüs360, doğrulanmış (Mert'i ve Ayşe'yi takip eder)
//   Mert  → Kampüs360, doğrulanmış
//   Ayşe  → Yeşilvadi, doğrulanmış
//   Elif, Can → doğrulanmamış
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

GonderiBilgisi bilgi(String metin, {String gorunurluk = gorunurlukHerkes, List<String>? medya}) =>
    GonderiBilgisi(metin: metin, gorunurluk: gorunurluk, medya: medya ?? const []);

// Bir sekmenin bütün sayfalarını sırayla gezip gönderileri toplar
List<Gonderi> hepsiniGetir(String sekme, {int adet = 4, String arama = ''}) {
  List<Gonderi> sonuc = [];
  GonderiImleci? imlec;
  int sayfa = 0;
  do {
    GonderiSayfasi s = gonderiAkisi(sekme, imlec: imlec, adet: adet, arama: arama);
    sonuc.addAll(s.gonderiler);
    imlec = s.sonraki;
    expect(++sayfa, lessThan(50), reason: 'sayfalama sonsuz döngüye girdi');
  } while (imlec != null);
  return sonuc;
}

void main() {
  setUp(() {
    aktifKullanici = deniz;
  });
  gonderiVerisiniKoru();

  group('Paylaşma', () {
    test('doğrulanmış öğrenci paylaşır; gönderi akışın başına eklenir', () {
      Gonderi g = gonderiPaylas(bilgi('Merhaba kampüs! #selam #Kampüs'), yapan: deniz);
      expect(gonderiler.first, same(g));
      expect(g.yazarEposta, deniz.eposta);
      expect(g.universiteId, 'kampus360-universitesi');
      expect(g.hashtagler, ['selam', 'kampüs']);
      expect(g.begeniSayisi, 0);
      expect(g.yorumSayisi, 0);
    });

    test('doğrulanmamış öğrenci ve admin paylaşamaz, giriş şart', () {
      expect(() => gonderiPaylas(bilgi('Merhaba'), yapan: elif), hataIcerir('doğrulamalısın'));
      expect(() => gonderiPaylas(bilgi('Merhaba'), yapan: admin), hataIcerir('Resmî duyuru'));
      aktifKullanici = null;
      expect(() => gonderiPaylas(bilgi('Merhaba')), hataIcerir('giriş yapmalısın'));
    });

    test('içerik kuralları', () {
      expect(() => gonderiPaylas(bilgi('   '), yapan: deniz), hataIcerir('boş olamaz'));
      expect(
        () => gonderiPaylas(bilgi('a' * (enFazlaGonderiUzunlugu + 1)), yapan: deniz),
        hataIcerir('en fazla'),
      );
      expect(
        () => gonderiPaylas(bilgi('foto', medya: List.filled(enFazlaMedya + 1, 'Galeri')),
            yapan: deniz),
        hataIcerir('fotoğraf'),
      );
      expect(
        () => gonderiPaylas(
          const GonderiBilgisi(metin: 'x', kategori: 'Uydurma'),
          yapan: deniz,
        ),
        hataIcerir('kategori'),
      );
      expect(
        () => gonderiPaylas(
          const GonderiBilgisi(metin: 'x', gorunurluk: 'gizli'),
          yapan: deniz,
        ),
        hataIcerir('görünürlük'),
      );
      String cokEtiket = [for (int i = 0; i < enFazlaHashtag + 1; i++) '#etiket$i'].join(' ');
      expect(() => gonderiPaylas(bilgi(cokEtiket), yapan: deniz), hataIcerir('etiket'));
      // Yalnızca fotoğraflı gönderi geçerli
      gonderiPaylas(bilgi('', medya: ['Galeri']), yapan: deniz);
    });

    test('günlük sınır ve art arda aynı gönderi engellenir', () {
      gonderiPaylas(bilgi('Aynı metin'), yapan: deniz);
      expect(() => gonderiPaylas(bilgi('aynı METİN'), yapan: deniz),
          hataIcerir('tekrar paylaşamazsın'));

      int bugunku = gonderiler
          .where((g) => gonderiSahibiMi(g, deniz) && g.olusturma.day == DateTime.now().day)
          .length;
      for (int i = bugunku; i < gunlukGonderiSiniri; i++) {
        gonderiPaylas(bilgi('Gönderi numarası $i'), yapan: deniz);
      }
      expect(() => gonderiPaylas(bilgi('Bir tane daha'), yapan: deniz), hataIcerir('Bugünlük'));
    });

    test('yazar düzenler; başkası düzenleyemez; düzenlendi işareti konur', () {
      Gonderi g = gonderiPaylas(bilgi('İlk hali'), yapan: deniz);
      expect(g.duzenlendi, isFalse);
      gonderiyiDuzenle(g, bilgi('Yeni hali #not', gorunurluk: gorunurlukUniversite), yapan: deniz);
      expect(g.metin, 'Yeni hali #not');
      expect(g.gorunurluk, gorunurlukUniversite);
      expect(g.duzenlendi, isTrue);
      expect(() => gonderiyiDuzenle(g, bilgi('Hack'), yapan: mert), hataIcerir('kendi gönderini'));
      expect(() => gonderiyiDuzenle(g, bilgi(''), yapan: deniz), hataIcerir('boş olamaz'));
    });

    test('silme: yazar ve admin silebilir, başkası silemez; admin silmesi kayda geçer', () {
      Gonderi g = gonderiPaylas(bilgi('Silinecek'), yapan: deniz);
      expect(() => gonderiyiSil(g, yapan: mert), hataIcerir('kendi gönderini'));
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.yetkisiz, isTrue);
      expect(g.durum, gonderiAktif);

      gonderiyiSil(g, yapan: deniz);
      expect(g.durum, gonderiSilindi);
      expect(gonderiGorunurMu(g, deniz), isFalse);

      Gonderi h = gonderiPaylas(bilgi('Yönetim kaldıracak'), yapan: mert);
      gonderiyiSil(h, yapan: admin);
      expect(h.durum, gonderiSilindi);
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.islem, islemGonderiKaldirildi);
    });
  });

  group('Görünürlük', () {
    test('üniversite gönderisini yalnızca aynı üniversitenin doğrulanmış öğrencisi görür', () {
      Gonderi g = gonderiPaylas(bilgi('Sadece bizim kampüs', gorunurluk: gorunurlukUniversite),
          yapan: deniz);
      expect(gonderiGorunurMu(g, deniz), isTrue);
      expect(gonderiGorunurMu(g, mert), isTrue); // aynı üniversite
      expect(gonderiGorunurMu(g, ayse), isFalse); // başka üniversite
      expect(gonderiGorunurMu(g, can), isFalse); // doğrulanmamış
      expect(gonderiGorunurMu(g, admin), isTrue); // yönetim
    });

    test('herkese açık gönderiyi doğrulanmamış kullanıcı da görür', () {
      Gonderi g = gonderiPaylas(bilgi('Herkese merhaba'), yapan: deniz);
      expect(gonderiGorunurMu(g, can), isTrue);
      expect(gonderiGorunurMu(g, ayse), isTrue);
    });

    test('engel iki yönlü gizler; kaldırılınca geri gelir', () {
      Gonderi g = gonderiPaylas(bilgi('Engel denemesi'), yapan: mert);
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(gonderiGorunurMu(g, deniz), isFalse);
      Gonderi h = gonderiPaylas(bilgi('Denizin gönderisi'), yapan: deniz);
      expect(gonderiGorunurMu(h, mert), isFalse); // engellenen de göremez
      expect(gonderiGorunurMu(g, mert), isTrue); // kendi gönderisi
      engeliKaldir(mert.eposta, yapan: deniz);
      expect(gonderiGorunurMu(g, deniz), isTrue);
    });

    test('incelemedeki gönderi yalnızca yazara ve yönetime görünür', () {
      Gonderi g = gonderiPaylas(bilgi('İncelenecek'), yapan: deniz);
      gonderiyiIncelemeyeAl(g);
      expect(g.durum, gonderiGizli);
      expect(gonderiGorunurMu(g, deniz), isTrue);
      expect(gonderiGorunurMu(g, admin), isTrue);
      expect(gonderiGorunurMu(g, mert), isFalse);
      expect(gonderiAkisi(akisEnYeniler, izleyen: mert).gonderiler, isNot(contains(g)));
      expect(() => gizliGonderiyiGeriAc(g, yapan: mert), hataIcerir('üniversite yönetimi'));
      gizliGonderiyiGeriAc(g, yapan: admin);
      expect(gonderiGorunurMu(g, mert), isTrue);
    });
  });

  group('Akış sekmeleri', () {
    test('En Yeniler: görebildiğin her şey, yeniden eskiye', () {
      List<Gonderi> liste = hepsiniGetir(akisEnYeniler, adet: 100);
      for (int i = 1; i < liste.length; i++) {
        expect(liste[i - 1].olusturma.isAfter(liste[i].olusturma), isTrue);
      }
      // Deniz: kendi üniversitesinin herkese açık + üniversiteye özel + Yeşilvadi'nin herkese açıkları
      expect(liste.every((g) => gonderiGorunurMu(g, deniz)), isTrue);
      expect(liste.any((g) => g.universiteId == 'yesilvadi-universitesi'), isTrue);
      expect(liste.where((g) => g.gorunurluk == gorunurlukUniversite), isNotEmpty);
    });

    test('Üniversitem yalnızca kendi üniversiteni, Yakın Kampüsler yalnızca diğerlerini gösterir',
        () {
      List<Gonderi> kendi = hepsiniGetir(akisUniversitem, adet: 100);
      expect(kendi, isNotEmpty);
      expect(kendi.every((g) => g.universiteId == 'kampus360-universitesi'), isTrue);

      List<Gonderi> yakin = hepsiniGetir(akisYakinKampusler, adet: 100);
      expect(yakin, isNotEmpty);
      expect(yakin.every((g) => g.universiteId != 'kampus360-universitesi'), isTrue);
      expect(yakin.every((g) => g.gorunurluk == gorunurlukHerkes), isTrue);

      // Doğrulanmamış kullanıcının üniversitesi yok: Üniversitem boş, diğerleri herkese açıklar
      aktifKullanici = can;
      expect(hepsiniGetir(akisUniversitem, adet: 100), isEmpty);
      expect(hepsiniGetir(akisYakinKampusler, adet: 100), isNotEmpty);
    });

    test('Takip Ettiklerim yalnızca takip edilenlerin gönderilerini getirir', () {
      List<Gonderi> liste = hepsiniGetir(akisTakip, adet: 100);
      expect(liste, isNotEmpty);
      expect(liste.map((g) => g.yazarEposta).toSet(), {mert.eposta, ayse.eposta});

      takiptenCik(ayse.eposta, yapan: deniz);
      expect(hepsiniGetir(akisTakip, adet: 100).map((g) => g.yazarEposta).toSet(), {mert.eposta});
      takiptenCik(mert.eposta, yapan: deniz);
      expect(hepsiniGetir(akisTakip, adet: 100), isEmpty);
    });

    test('Popüler: son 7 gün, beğeni ve yoruma göre', () {
      List<Gonderi> liste = hepsiniGetir(akisPopuler, adet: 100);
      DateTime haftaOnce = DateTime.now().subtract(const Duration(days: 7));
      expect(liste.every((g) => g.olusturma.isAfter(haftaOnce)), isTrue);
      int skor(Gonderi g) => g.begeniSayisi + 2 * g.yorumSayisi;
      for (int i = 1; i < liste.length; i++) {
        expect(skor(liste[i - 1]), greaterThanOrEqualTo(skor(liste[i])));
      }
    });

    test('Sana Özel: takip, üniversite ve ilgi alanı puanı yükseltir; zamanla azalır', () {
      Gonderi mertinGonderisi = gonderiBulMetinle('Kariyer Söyleşisi için');
      // Deniz: Mert'i takip eder, aynı üniversite, ilgi alanı "Kariyer" değil ama takip +30, üniversite +20
      expect(gonderiPuani(mertinGonderisi, deniz), greaterThan(gonderiPuani(mertinGonderisi, can)));
      double bugun = gonderiPuani(mertinGonderisi, deniz);
      double ileride = gonderiPuani(
        mertinGonderisi,
        deniz,
        DateTime.now().add(const Duration(days: 3)),
      );
      expect(ileride, lessThan(bugun));

      List<Gonderi> liste = hepsiniGetir(akisSanaOzel, adet: 100);
      for (int i = 1; i < liste.length; i++) {
        expect(
          gonderiPuani(liste[i - 1], deniz),
          greaterThanOrEqualTo(gonderiPuani(liste[i], deniz) - 0.01),
        );
      }
    });

    test('sayfalama: sayfalar birbirini tekrar etmez, hepsi birleşince tam liste olur', () {
      for (String sekme in akisSekmeleri) {
        List<Gonderi> tam = hepsiniGetir(sekme, adet: 100);
        List<Gonderi> parca = hepsiniGetir(sekme, adet: 3);
        expect(parca.map((g) => g.id).toList(), tam.map((g) => g.id).toList(), reason: sekme);
        expect(parca.map((g) => g.id).toSet().length, parca.length, reason: sekme);
      }
      GonderiSayfasi ilk = gonderiAkisi(akisEnYeniler);
      expect(ilk.gonderiler.length, gonderiSayfaBoyutu);
      expect(ilk.sonraki, isNotNull);
      GonderiSayfasi ikinci = gonderiAkisi(akisEnYeniler, imlec: ilk.sonraki);
      expect(ikinci.gonderiler.map((g) => g.id), isNot(contains(ilk.gonderiler.first.id)));
    });

    test('sayfalar arasında zaman geçse de sıralama kaymaz', () {
      DateTime baslangic = DateTime.now();
      gonderiSaati = () => baslangic;
      GonderiSayfasi ilk = gonderiAkisi(akisSanaOzel, adet: 4);
      gonderiSaati = () => baslangic.add(const Duration(hours: 5));
      GonderiSayfasi ikinci = gonderiAkisi(akisSanaOzel, adet: 4, imlec: ilk.sonraki);
      Set<String> idler = {...ilk.gonderiler, ...ikinci.gonderiler}.map((g) => g.id).toSet();
      expect(idler.length, 8);
    });

    test('yeni gönderi ilk sayfanın başına gelir; silinen akıştan çıkar', () {
      Gonderi g = gonderiPaylas(bilgi('Yepyeni'), yapan: deniz);
      expect(gonderiAkisi(akisEnYeniler).gonderiler.first, same(g));
      gonderiyiSil(g, yapan: deniz);
      expect(gonderiAkisi(akisEnYeniler).gonderiler, isNot(contains(g)));
    });

    test('arama: metin, yazar adı ve #etiket', () {
      expect(hepsiniGetir(akisEnYeniler, adet: 100, arama: 'flutter').length, 1);
      expect(hepsiniGetir(akisEnYeniler, adet: 100, arama: '#Flutter').length, 1);
      expect(hepsiniGetir(akisEnYeniler, adet: 100, arama: 'Mert').length, greaterThan(3));
      expect(hepsiniGetir(akisEnYeniler, adet: 100, arama: 'bulunamaz'), isEmpty);
    });

    test('giriş yoksa akış boş', () {
      aktifKullanici = null;
      expect(gonderiAkisi(akisEnYeniler).gonderiler, isEmpty);
    });
  });

  group('Beğeni ve kaydetme', () {
    test('beğeni tekildir; ikinci dokunuş geri alır; sayaç tutarlı kalır', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      int onceki = g.begeniSayisi;
      expect(begendiMi(g, can), isFalse);
      expect(begeniyiDegistir(g, yapan: can), isTrue);
      expect(g.begeniSayisi, onceki + 1);
      expect(begendiMi(g, can), isTrue);
      expect(begeniyiDegistir(g, yapan: can), isFalse);
      expect(g.begeniSayisi, onceki);
    });

    test('admin beğenemez; göremediğin gönderiyi beğenemezsin; silinene beğeni olmaz', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      expect(() => begeniyiDegistir(g, yapan: admin), hataIcerir('etkileşime giremez'));
      Gonderi ozel = gonderiPaylas(bilgi('Özel', gorunurluk: gorunurlukUniversite), yapan: deniz);
      expect(() => begeniyiDegistir(ozel, yapan: ayse), hataIcerir('ulaşamıyorsun'));
      gonderiyiSil(g, yapan: mert);
      expect(() => begeniyiDegistir(g, yapan: deniz), hataIcerir('ulaşamıyorsun'));
    });

    test('kaydetme listeye ekler, kaldırır; silinen ya da gizlenen gönderi listede görünmez', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      expect(kaydetmeyiDegistir(g, yapan: deniz), isTrue);
      expect(kaydettiMi(g, deniz), isTrue);
      expect(kaydedilenGonderiler(deniz).first, same(g));
      expect(g.kaydedilmeSayisi, 1);
      expect(kaydetmeyiDegistir(g, yapan: deniz), isFalse);
      expect(kaydedilenGonderiler(deniz), isNot(contains(g)));

      Gonderi h = gonderiBulMetinle('Staj ilanlarını');
      kaydetmeyiDegistir(h, yapan: deniz);
      gonderiyiSil(h, yapan: mert);
      expect(kaydedilenGonderiler(deniz), isNot(contains(h)));
    });
  });

  group('Yorumlar', () {
    test('doğrulanmış öğrenci yorum yapar; sayaç artar', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      int onceki = g.yorumSayisi;
      GonderiYorumu y = yorumYap(g, '  Katılıyorum!  ', yapan: deniz);
      expect(y.metin, 'Katılıyorum!');
      expect(g.yorumSayisi, onceki + 1);
      expect(gonderiAnaYorumlari(g, deniz).last, same(y));
    });

    test('doğrulanmamış öğrenci ve admin yorum yapamaz; kurallar', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      expect(() => yorumYap(g, 'Selam', yapan: can), hataIcerir('doğrulamalısın'));
      expect(() => yorumYap(g, 'Selam', yapan: admin), hataIcerir('etkileşime giremez'));
      expect(() => yorumYap(g, '  ', yapan: deniz), hataIcerir('boş olamaz'));
      expect(
        () => yorumYap(g, 'a' * (enFazlaYorumUzunlugu + 1), yapan: deniz),
        hataIcerir('en fazla'),
      );
    });

    test('cevap ana yoruma bağlanır; cevaba cevap da aynı ana yoruma gider', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      GonderiYorumu ana = yorumYap(g, 'Ana yorum', yapan: deniz);
      GonderiYorumu cevap = yorumYap(g, 'Cevap', cevaplanan: ana, yapan: mert);
      GonderiYorumu cevabaCevap = yorumYap(g, 'Cevaba cevap', cevaplanan: cevap, yapan: deniz);
      expect(cevap.ustYorumId, ana.id);
      expect(cevabaCevap.ustYorumId, ana.id);
      expect(yorumCevaplari(ana, deniz), [cevap, cevabaCevap]);
      expect(gonderiAnaYorumlari(g, deniz), contains(ana));
      expect(gonderiAnaYorumlari(g, deniz), isNot(contains(cevap)));

      GonderiYorumu baskaGonderiden = gonderiYorumlari.first; // g[0] gönderisinin yorumu
      expect(
        () => yorumYap(g, 'Yanlış yer', cevaplanan: baskaGonderiden, yapan: deniz),
        hataIcerir('artık yok'),
      );
    });

    test('silme yetkisi: yazar, gönderi sahibi ve admin; üst yorum silinince cevaplar da gider',
        () {
      Gonderi g = gonderiBulMetinle('Hackathon'); // Mert'in gönderisi
      GonderiYorumu ana = yorumYap(g, 'Denizin yorumu', yapan: deniz);
      GonderiYorumu cevap = yorumYap(g, 'Cevap', cevaplanan: ana, yapan: ayse);
      int sayi = g.yorumSayisi;

      expect(() => yorumuSil(ana, yapan: ayse), hataIcerir('yetkin yok'));
      expect(yorumuKaldirabilirMi(ana, mert), isTrue); // gönderi sahibi
      expect(yorumuKaldirabilirMi(ana, admin), isTrue);
      yorumuSil(ana, yapan: mert);
      expect(g.yorumSayisi, sayi - 2); // cevap da görünmez
      expect(yorumCevaplari(ana, deniz), isEmpty);
      expect(cevap.durum, gonderiAktif); // verisi durur, yalnızca gizlenir

      GonderiYorumu baska = yorumYap(g, 'Moderasyon', yapan: ayse);
      yorumuSil(baska, yapan: admin);
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.islem, islemGonderiYorumuKaldirildi);
    });

    test('günlük yorum sınırı', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      int bugunku = gonderiYorumlari
          .where((y) => yorumSahibiMi(y, deniz) && y.zaman.day == DateTime.now().day)
          .length;
      for (int i = bugunku; i < gunlukYorumSiniri; i++) {
        yorumYap(g, 'Yorum $i', yapan: deniz);
      }
      expect(() => yorumYap(g, 'Fazla', yapan: deniz), hataIcerir('Bugünlük'));
    });

    test('engellenen kişinin yorumları gizlenir, ona cevap verilemez', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      GonderiYorumu mertinYorumu = yorumYap(g, 'Mertten', yapan: mert);
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(gonderiAnaYorumlari(g, deniz), isNot(contains(mertinYorumu)));
      expect(gonderiAnaYorumlari(g, ayse), contains(mertinYorumu));
      engeliKaldir(mert.eposta, yapan: deniz);
      expect(gonderiAnaYorumlari(g, deniz), contains(mertinYorumu));
    });
  });

  group('Şikâyet', () {
    test('şikâyet kaydedilir; aynı kişi aynı içeriği bir kez şikâyet edebilir', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      Sikayet s = sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: deniz);
      expect(s.durum, sikayetBekliyor);
      expect(sikayetEttiMi(hedefGonderi, g.id, deniz), isTrue);
      expect(
        () => sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: deniz),
        hataIcerir('zaten şikâyet ettin'),
      );
    });

    test('kurallar: kendi içeriğin, geçersiz neden, görünmeyen içerik, admin', () {
      Gonderi g = gonderiBulMetinle('Hackathon'); // Mert
      expect(() => sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: mert),
          hataIcerir('Kendi gönderini'));
      expect(
          () => sikayetEt(hedefGonderi, g.id, 'Uydurma', yapan: deniz), hataIcerir('nedeni seç'));
      expect(() => sikayetEt(hedefGonderi, g.id, 'Diğer', yapan: admin),
          hataIcerir('doğrudan kaldırabilir'));
      expect(() => sikayetEt(hedefGonderi, 'g999', 'Diğer', yapan: deniz),
          hataIcerir('ulaşamıyorsun'));
      expect(
        () => sikayetEt(hedefGonderi, g.id, 'Diğer', aciklama: 'x' * 400, yapan: deniz),
        hataIcerir('en fazla'),
      );
      Gonderi ozel = gonderiPaylas(bilgi('Özel', gorunurluk: gorunurlukUniversite), yapan: deniz);
      expect(() => sikayetEt(hedefGonderi, ozel.id, 'Diğer', yapan: ayse),
          hataIcerir('ulaşamıyorsun'));
      expect(() => sikayetEt(hedefKullanici, deniz.eposta, 'Diğer', yapan: deniz),
          hataIcerir('Kendini'));
      expect(() => sikayetEt('mesaj', 'x', 'Diğer', yapan: deniz), hataIcerir('Geçersiz'));
    });

    test('yorum ve kullanıcı şikâyet edilebilir', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      GonderiYorumu y = yorumYap(g, 'Kaba bir yorum', yapan: ayse);
      sikayetEt(hedefYorum, y.id, 'Taciz veya hakaret', yapan: deniz);
      sikayetEt(hedefKullanici, ayse.eposta, 'Taciz veya hakaret', yapan: deniz);
      expect(sikayetler.length, 2);
      expect(() => sikayetEt(hedefYorum, y.id, 'Diğer', yapan: ayse), hataIcerir('Kendi yorumunu'));
    });

    test('3 farklı kişi şikâyet edince gönderi incelemeye alınır ve akıştan çıkar', () {
      Gonderi g = gonderiBulMetinle('Hackathon');
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: deniz);
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: ayse);
      expect(g.durum, gonderiAktif);
      sikayetEt(hedefGonderi, g.id, 'Spam veya reklam', yapan: can);
      expect(g.durum, gonderiGizli);
      expect(alanIslemGecmisi(alanGonderiModerasyonu).first.islem, islemGonderiGizlendi);
      expect(gonderiAkisi(akisEnYeniler, izleyen: deniz).gonderiler, isNot(contains(g)));
      expect(gonderiGorunurMu(g, mert), isTrue); // yazarı hâlâ görür
    });
  });

  group('Takip ve engelleme', () {
    test('takip kuralları', () {
      expect(takipEdiyorMu(deniz.eposta, mert.eposta), isTrue);
      expect(() => takipEt(deniz.eposta, yapan: deniz), hataIcerir('Kendini'));
      expect(() => takipEt(admin.eposta, yapan: deniz), hataIcerir('yönetimi'));
      expect(() => takipEt(deniz.eposta, yapan: admin), hataIcerir('yönetimi'));
      expect(() => takipEt('yok@x.com', yapan: deniz), hataIcerir('bulunamadı'));

      int onceki = takipciSayisi(mert.eposta);
      takipEt(mert.eposta, yapan: deniz); // zaten takip ediyor: yeni kayıt oluşmaz
      expect(takipciSayisi(mert.eposta), onceki);
      takipEt(mert.eposta, yapan: elif);
      expect(takipciSayisi(mert.eposta), onceki + 1);
      expect(takipEdilenSayisi(elif.eposta), 2); // Deniz (örnek veri) + Mert
      takiptenCik(mert.eposta, yapan: elif);
      expect(takipciSayisi(mert.eposta), onceki);
    });

    test('engelleme takipleri iki yönde siler ve yeni takibi engeller', () {
      takipEt(deniz.eposta, yapan: mert);
      expect(takipEdiyorMu(mert.eposta, deniz.eposta), isTrue);
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(takipEdiyorMu(deniz.eposta, mert.eposta), isFalse);
      expect(takipEdiyorMu(mert.eposta, deniz.eposta), isFalse);
      expect(() => takipEt(deniz.eposta, yapan: mert), hataIcerir('takip edemezsin'));
      expect(() => takipEt(mert.eposta, yapan: deniz), hataIcerir('takip edemezsin'));
      expect(engellediklerim(deniz), [mert]);
      expect(engellediklerim(mert), isEmpty);

      kullaniciyiEngelle(mert.eposta, yapan: deniz); // tekrar engel kaydı oluşmaz
      expect(engellemeler.length, 1);
      engeliKaldir(mert.eposta, yapan: deniz);
      expect(engellediklerim(deniz), isEmpty);
      takipEt(mert.eposta, yapan: deniz);
    });

    test('kendini ya da yönetimi engelleyemezsin', () {
      expect(() => kullaniciyiEngelle(deniz.eposta, yapan: deniz), hataIcerir('Kendini'));
      expect(() => kullaniciyiEngelle(admin.eposta, yapan: deniz), hataIcerir('yönetimi'));
    });
  });
}
