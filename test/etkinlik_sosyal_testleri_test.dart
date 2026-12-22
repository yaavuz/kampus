// ETKİNLİK SİSTEMİ KURAL TESTLERİ (Modül B, Faz 10)
// Kategori, saat dilimi, öğrenci etkinliği (izin + admin onayı), görünürlük, katılım,
// kontenjan/yedek liste, vazgeçme, katılımcılar, paylaşım, hatırlatma ve e-posta taşıma.
//   Seed: Flutter Atölyesi (Workshop · 32/40 · 28 Kas 14:00), Kariyer Söyleşisi (80/80, 3 yedek)
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_sosyal.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sosyal_tasima.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

Etkinlik get flutter => etkinlikler.firstWhere((e) => e.ad == 'Flutter Atölyesi');
Etkinlik get kariyer => etkinlikler.firstWhere((e) => e.ad == 'Kariyer Söyleşisi');

EtkinlikBilgisi bilgi({
  String ad = 'Kampüs Pikniği',
  String kategori = kategoriSosyal,
  int kontenjan = 20,
  DateTime? tarih,
  String tur = 'Etkinlik',
}) =>
    EtkinlikBilgisi(
      ad: ad,
      tur: tur,
      kategori: kategori,
      tarih: tarih ?? DateTime(2026, 12, 5, 15, 0),
      yer: 'Kampüs Göleti',
      kontenjan: kontenjan,
      aciklama: 'Hep birlikte piknik yapıyoruz, herkes gelsin.',
    );

void dogrula(Kullanici k) {
  k
    ..universiteDogrulama = dogrulamaOnayli
    ..universiteId = 'kampus360-universitesi'
    ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';
}

void temizlikKur() {
  veriyiKoru();
  etkinlikHatirlatmaKayitlari.clear();
  addTearDown(etkinlikHatirlatmaKayitlari.clear);
  Map<Kullanici, Map<String, bool>> tercihler = {
    for (Kullanici k in kullanicilar) k: Map.of(k.bildirimTercihleri),
  };
  addTearDown(() => tercihler.forEach((k, t) => k.bildirimTercihleri = t));
}

void main() {
  gonderiVerisiniKoru();

  group('Kategori ve saat dilimi', () {
    test('Hazır etkinliklerin hepsi geçerli bir kategoride', () {
      for (Etkinlik e in etkinlikler) {
        expect(etkinlikKategorileri, contains(e.kategori), reason: e.ad);
      }
      expect(etkinlikKategorileri.length, 8);
      expect(flutter.kategori, kategoriWorkshop);
      expect(kariyer.kategori, kategoriKariyer);
    });

    test('Europe/Istanbul UTC+3: yerel saat ↔ UTC anı (Timestamp)', () {
      expect(yerelSaattenUtc(DateTime(2026, 11, 28, 14, 0), istanbulSaatDilimi),
          DateTime.utc(2026, 11, 28, 11, 0));
      // Gece yarısını geçen dönüşüm bir önceki güne düşer
      expect(yerelSaattenUtc(DateTime(2026, 12, 1, 1, 30), istanbulSaatDilimi),
          DateTime.utc(2026, 11, 30, 22, 30));
      DateTime yerel = DateTime(2027, 3, 29, 23, 45);
      expect(
          utcdenYerelSaate(yerelSaattenUtc(yerel, istanbulSaatDilimi), istanbulSaatDilimi), yerel);
      expect(etkinlikAniUtc(flutter), DateTime.utc(2026, 11, 28, 11, 0));
      expect(flutter.saatDilimi, istanbulSaatDilimi);
      expect(() => saatDilimiFarki('Mars/Olympus'), throwsArgumentError);
    });

    test('Etkinlik numaraları benzersiz', () {
      expect(etkinlikler.map((e) => e.no).toSet().length, etkinlikler.length);
    });
  });

  group('Öğrenci etkinliği: izin ve onay', () {
    test('Doğrulanmamış öğrenci ve admin etkinlik açamaz', () {
      temizlikKur();
      expect(() => ogrenciEtkinligiOlustur(bilgi(), yapan: can), hataIcerir('doğrulamalısın'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(), yapan: admin), hataIcerir('doğrulamalısın'));
      expect(etkinlikOlusturabilirMi(can), isFalse);
      expect(etkinlikOlusturabilirMi(admin), isFalse);
      expect(etkinlikOlusturabilirMi(deniz), isTrue);
      expect(etkinlikOlusturabilirMi(mert), isTrue);
    });

    test('Küçük sosyal buluşma onaysız yayımlanır; üniversiteyi kişiden alır', () {
      temizlikKur();
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: deniz);
      expect(e.yayinda, isTrue);
      expect(e.kisiEtkinligi, isTrue);
      expect(e.olusturanEposta, deniz.eposta);
      expect(e.universiteId, 'kampus360-universitesi');
      expect(e.duzenleyen, deniz.adSoyad);
      expect(e.kategori, kategoriSosyal);
      expect(alanIslemGecmisi(alanEtkinlikler).first.islem, islemKisiEtkinligiOlusturuldu);
    });

    test('Kalabalık ya da workshop/seminer etkinliği admin onayına gider', () {
      temizlikKur();
      Etkinlik kalabalik = ogrenciEtkinligiOlustur(bilgi(kontenjan: 31), yapan: deniz);
      expect(kalabalik.onayDurumu, etkinlikOnayBekliyor);
      Etkinlik atolye = ogrenciEtkinligiOlustur(
          bilgi(ad: 'Git Atölyesi', kategori: kategoriWorkshop),
          yapan: deniz);
      expect(atolye.onayDurumu, etkinlikOnayBekliyor);
      expect(onayBekleyenEtkinlikler(), containsAll([kalabalik, atolye]));

      // Onaylanana kadar yalnızca sahibi ve admin görür
      expect(etkinlikGorunurMu(kalabalik, mert), isFalse);
      expect(etkinlikGorunurMu(kalabalik, deniz), isTrue);
      expect(etkinlikGorunurMu(kalabalik, admin), isTrue);

      expect(() => etkinlikTalebiniSonuclandir(kalabalik, true, yapan: mert),
          hataIcerir('yalnızca üniversite yönetimi'));
      expect(alanIslemGecmisi(alanEtkinlikler).first.yetkisiz, isTrue);

      etkinlikTalebiniSonuclandir(kalabalik, true, yapan: admin);
      expect(kalabalik.yayinda, isTrue);
      expect(etkinlikGorunurMu(kalabalik, mert), isTrue);
      Bildirim b = bildirimler.first;
      expect(b.alicilar, {deniz.eposta}); // yayın bildirimi yalnızca sahibine gider

      expect(() => etkinlikTalebiniSonuclandir(atolye, false, neden: 'x', yapan: admin),
          hataIcerir('Ret nedeni'));
      etkinlikTalebiniSonuclandir(atolye, false, neden: 'Salon uygun değil', yapan: admin);
      expect(atolye.onayDurumu, etkinlikReddedildi);
      expect(bildirimler.first.alicilar, {deniz.eposta});
    });

    test('Kural ihlalleri reddedilir', () {
      temizlikKur();
      int sayi = etkinlikler.length;
      expect(() => ogrenciEtkinligiOlustur(bilgi(kategori: kategoriKonser), yapan: deniz),
          hataIcerir('yalnızca kulüpler'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(kategori: kategoriKulup), yapan: deniz),
          hataIcerir('yalnızca kulüpler'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(tur: 'Gezi'), yapan: deniz),
          hataIcerir('yalnızca etkinlik'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(tarih: DateTime(2026, 11, 1)), yapan: deniz),
          hataIcerir('bugünden sonra'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(tarih: DateTime(2028, 1, 1)), yapan: deniz),
          hataIcerir('1 yıl'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(ad: 'ab'), yapan: deniz), hataIcerir('en az 3'));
      expect(
          () => ogrenciEtkinligiOlustur(bilgi(ad: 'a' * 81), yapan: deniz), hataIcerir('en fazla'));
      expect(
          () => ogrenciEtkinligiOlustur(bilgi(kontenjan: 0), yapan: deniz), hataIcerir('en az 1'));
      expect(() => ogrenciEtkinligiOlustur(bilgi(kontenjan: 501), yapan: deniz),
          hataIcerir('en fazla'));
      expect(etkinlikler.length, sayi);
    });

    test('Aynı anda en fazla 3 etkinlik; çift dokunuş ikinci kayıt açmaz', () {
      temizlikKur();
      Etkinlik ilk = ogrenciEtkinligiOlustur(bilgi(ad: 'Etkinlik 1'), yapan: deniz);
      expect(() => ogrenciEtkinligiOlustur(bilgi(ad: 'Etkinlik 1'), yapan: deniz),
          hataIcerir('zaten oluşturdun'));
      ogrenciEtkinligiOlustur(bilgi(ad: 'Etkinlik 2'), yapan: deniz);
      ogrenciEtkinligiOlustur(bilgi(ad: 'Etkinlik 3'), yapan: deniz);
      expect(() => ogrenciEtkinligiOlustur(bilgi(ad: 'Etkinlik 4'), yapan: deniz),
          hataIcerir('en fazla 3'));
      etkinligiIptalEt(ilk, 'Planlar değişti', yapan: deniz);
      ogrenciEtkinligiOlustur(bilgi(ad: 'Etkinlik 4'), yapan: deniz);
    });
  });

  group('Görünürlük ve yetki', () {
    test('Öğrenci etkinliği yalnızca aynı üniversitenin doğrulanmış öğrencisine görünür', () {
      temizlikKur();
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: deniz);
      expect(etkinlikGorunurMu(e, mert), isTrue);
      expect(etkinlikGorunurMu(e, ayse), isFalse); // başka üniversite
      expect(etkinlikGorunurMu(e, can), isFalse); // doğrulanmamış
      expect(() => etkinligeKatil(e, yapan: ayse), hataIcerir('ulaşamıyorsun'));
      expect(() => etkinligeKatil(e, yapan: can), hataIcerir('ulaşamıyorsun'));
    });

    test('Kulüp etkinliği başka üniversiteye doğrulanmış kişiye görünmez', () {
      expect(etkinlikGorunurMu(flutter, ayse), isFalse);
      expect(etkinlikGorunurMu(flutter, deniz), isTrue);
      expect(etkinlikGorunurMu(flutter, can), isTrue); // doğrulanmamış: eskisi gibi
    });

    test('Kulüp başkanı öğrenci etkinliğini yönetemez; ad benzerliği yetki vermez', () {
      temizlikKur();
      deniz.adSoyad = yazilim.ad; // kulübün adını taklit eden kullanıcı
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: deniz);
      expect(e.duzenleyen, yazilim.ad);
      expect(etkinligiYonetebilir(e, mert), isFalse);
      expect(etkinligiYonetebilir(e, deniz), isTrue);
      expect(() => etkinligiIptalEt(e, 'Deneme iptali', yapan: mert), hataIcerir('yetkin yok'));
      expect(alanIslemGecmisi(alanEtkinlikler).first.yetkisiz, isTrue);
      expect(() => etkinligiDuzenle(e, bilgi(), yapan: mert), hataIcerir('yetkin yok'));
      expect(() => yoklamaAl(e, 'ABCDEF', yapan: mert), throwsA(isA<YetkiHatasi>()));
      // Kulübün listelerine karışmaz
      expect(etkinlikler.where((x) => !x.kisiEtkinligi && x.duzenleyen == yazilim.ad),
          isNot(contains(e)));
      expect(e.iptalEdildi, isFalse);
    });

    test('Sahibi düzenler: küçük değişiklik anında, büyük değişiklik onayla', () {
      temizlikKur();
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: deniz);
      dogrula(can);
      etkinligeKatil(e, yapan: mert);
      etkinligeKatil(e, yapan: can);
      expect(() => etkinligiDuzenle(e, bilgi(kontenjan: 1), yapan: deniz), hataIcerir('az olamaz'));
      bool onaya = etkinligiDuzenle(e, bilgi(ad: 'Büyük Piknik', kontenjan: 25), yapan: deniz);
      expect(onaya, isFalse);
      expect(e.ad, 'Büyük Piknik');
      expect(e.kontenjan, 25);
      expect(bildirimler.first.alicilar, {mert.eposta, can.eposta}); // yalnızca katılanlara
      onaya = etkinligiDuzenle(e, bilgi(ad: 'Büyük Piknik', kontenjan: 60), yapan: deniz);
      expect(onaya, isTrue);
      expect(e.kontenjan, 25); // onaylanana kadar eski bilgi
      expect(e.bekleyenDegisiklik, isNotNull);
      etkinlikTalebiniSonuclandir(e, true, yapan: admin);
      expect(e.kontenjan, 60);
      expect(e.bekleyenDegisiklik, isNull);
    });

    test('İptal: sahibi ya da admin; katılanlara bildirim, katılım kapanır', () {
      temizlikKur();
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: deniz);
      etkinligeKatil(e, yapan: mert);
      expect(() => etkinligiIptalEt(e, 'abc', yapan: deniz), hataIcerir('en az 5'));
      etkinligiIptalEt(e, 'Hava muhalefeti', yapan: admin);
      expect(e.iptalEdildi, isTrue);
      expect(bildirimler.first.alicilar, {mert.eposta});
      expect(() => etkinligeKatil(e, yapan: elif), throwsA(isA<YetkiHatasi>()));
    });
  });

  group('Katılım ve kontenjan', () {
    test('Katıl: sayaç artar, tekrar ve kapalı etkinlik reddedilir', () {
      temizlikKur();
      int onceki = flutter.katilimciSayisi;
      Katilim k = etkinligeKatil(flutter, yapan: can);
      expect(k.durum, durumKatiliyor);
      expect(flutter.katilimciSayisi, onceki + 1);
      expect(k.adSoyad, can.adSoyad);
      expect(bildirimler.first.alicilar, {can.eposta});
      expect(() => etkinligeKatil(flutter, yapan: can), hataIcerir('zaten'));
      expect(flutter.katilimciSayisi, onceki + 1);
      expect(() => etkinligeKatil(flutter, yapan: ayse), hataIcerir('ulaşamıyorsun'));
      flutter.iptalEdildi = true;
      expect(() => etkinligeKatil(flutter, yapan: elif), hataIcerir('şu an katılım'));
    });

    test('Kontenjan 2: ardışık katılımlarda sayaç aşılmaz, fazlası yedek olur', () {
      temizlikKur();
      dogrula(can);
      dogrula(elif);
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(kontenjan: 2), yapan: deniz);
      Katilim a = etkinligeKatil(e, yapan: mert);
      Katilim b = etkinligeKatil(e, yapan: can);
      Katilim c = etkinligeKatil(e, yapan: elif);
      expect([a.durum, b.durum, c.durum], [durumKatiliyor, durumKatiliyor, durumYedek]);
      expect(c.yedekSirasi, 1);
      expect(e.katilimciSayisi, 2);
      expect(e.katilimciSayisi <= e.kontenjan, isTrue);
    });

    test('Vazgeçme: yer açılır, yedek listenin başındaki otomatik katılımcı olur', () {
      temizlikKur();
      dogrula(can);
      dogrula(elif);
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(kontenjan: 2), yapan: deniz);
      etkinligeKatil(e, yapan: mert);
      etkinligeKatil(e, yapan: can);
      Katilim yedek = etkinligeKatil(e, yapan: elif);
      katilimdanVazgec(e, yapan: mert);
      expect(katilimBul(e, mert.eposta), isNull);
      expect(yedek.durum, durumKatiliyor);
      expect(yedek.yedekSirasi, 0);
      expect(e.katilimciSayisi, 2);
      expect(bildirimler.first.alicilar, {elif.eposta});
      expect(() => katilimdanVazgec(e, yapan: mert), hataIcerir('kaydın yok'));
    });

    test('Yedekten vazgeçince sıralar yenilenir, sayaç değişmez', () {
      temizlikKur();
      int sayac = kariyer.katilimciSayisi;
      katilimdanVazgec(kariyer, yapan: ayse2());
      expect(kariyer.katilimciSayisi, sayac);
      expect(katilimBul(kariyer, 'emre@kampus360.edu.tr')!.yedekSirasi, 1);
      expect(katilimBul(kariyer, deniz.eposta)!.yedekSirasi, 2);
    });

    test('Girişi yapılan katılımcı ve reddedilen başvuru vazgeçemez', () {
      temizlikKur();
      Katilim k = etkinligeKatil(flutter, yapan: can);
      k.geldi = true;
      expect(() => katilimdanVazgec(flutter, yapan: can), hataIcerir('Girişin yapıldı'));
      k
        ..geldi = false
        ..durum = durumKatilimRet;
      expect(() => katilimdanVazgec(flutter, yapan: can), hataIcerir('Reddedilen'));
    });
  });

  group('Katılımcılar ve paylaşım', () {
    test('Katılımcı listesi yalnızca adları gösterir; gizli kişiler sayıya girer', () {
      temizlikKur();
      EtkinlikKatilimcilari k = etkinlikKatilimcilari(flutter, izleyen: deniz);
      expect(k.adlar, contains('Deniz Yaman (sen)'));
      expect(k.adlar, contains('Zeynep Arslan'));
      expect(k.digerSayisi, 0);
      elif.kesfedilebilir = false;
      k = etkinlikKatilimcilari(flutter, izleyen: deniz);
      expect(k.adlar, isNot(contains('Elif Kaya')));
      expect(k.digerSayisi, 1);
      expect(() => etkinlikKatilimcilari(flutter, izleyen: ayse), hataIcerir('ulaşamıyorsun'));
      for (String ad in k.adlar) {
        expect(ad, isNot(contains('0555')));
      }
    });

    test('Çok katılımcıda ilk 8 ad görünür, kalanı sayılır', () {
      temizlikKur();
      for (int i = 0; i < 12; i++) {
        katilimlar.add(Katilim(
          etkinlik: flutter,
          adSoyad: 'Kişi $i',
          ogrenciNo: '1',
          telefon: '',
          eposta: 'kisi$i@x.edu.tr',
          durum: durumKatiliyor,
        ));
      }
      EtkinlikKatilimcilari k = etkinlikKatilimcilari(flutter, izleyen: deniz);
      expect(k.adlar.length, enFazlaGorunenKatilimci);
      expect(k.digerSayisi, 4 + 12 - enFazlaGorunenKatilimci);
    });

    test('Akışta paylaşım: üniversiteye açık gönderi; iptal edilen paylaşılamaz', () {
      temizlikKur();
      Gonderi g = etkinligiAkistaPaylas(flutter, yapan: deniz);
      expect(g.kategori, 'Etkinlik');
      expect(g.gorunurluk, gorunurlukUniversite);
      expect(g.metin, contains('Flutter Atölyesi'));
      expect(g.metin, contains('28'));
      expect(() => etkinligiAkistaPaylas(flutter, yapan: ayse), hataIcerir('paylaşılamaz'));
      flutter.iptalEdildi = true;
      expect(() => etkinligiAkistaPaylas(flutter, yapan: deniz), hataIcerir('paylaşılamaz'));
    });
  });

  group('Hatırlatma (zamanlayıcı turu)', () {
    List<Bildirim> hatirlatmalar() => bildirimler
        .where((b) => b.baslik == 'Etkinlik yarın' || b.baslik == 'Etkinlik 1 saat sonra')
        .toList();

    test('24 saat kala bir kez gider; tur tekrar çalışsa çift bildirim olmaz', () {
      temizlikKur();
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 13, 0)), 0); // 25 saat
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 15, 0)), 4); // 23 saat
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 15, 0)), 0);
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 20, 0)), 0);
      expect(hatirlatmalar().where((b) => b.alicilar!.contains(deniz.eposta)).length, 1);
      expect(hatirlatmalar().first.baslik, 'Etkinlik yarın');
    });

    test('1 saat kala ikinci hatırlatma gider', () {
      temizlikKur();
      etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 15, 0));
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 28, 13, 30)), 4);
      expect(hatirlatmalar().first.baslik, 'Etkinlik 1 saat sonra');
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 28, 13, 45)), 0);
    });

    test('Kaçırılan 24 saatlik tur sonradan gönderilmez', () {
      temizlikKur();
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 28, 13, 30)), 4);
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 28, 13, 40)), 0);
      expect(hatirlatmalar().every((b) => b.baslik == 'Etkinlik 1 saat sonra'), isTrue);
    });

    test('Tercihi kapalı, iptal, geçmiş ve yedek listedeki kişiye gitmez', () {
      temizlikKur();
      deniz.bildirimTercihleri[bildirimEtkinlik] = false;
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 15, 0)), 3);
      expect(hatirlatmalar().any((b) => b.alicilar!.contains(deniz.eposta)), isFalse);
      etkinlikHatirlatmaKayitlari.clear();
      flutter.iptalEdildi = true;
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 27, 15, 0)), 0);
      flutter.iptalEdildi = false;
      expect(etkinlikHatirlatmalariniGonder(simdi: DateTime(2026, 11, 29, 9, 0)), 0); // geçmiş
    });
  });

  group('E-posta taşıma', () {
    test('Sahiplik ve katılım kayıtları yeni adrese taşınır', () {
      temizlikKur();
      Kullanici d = deniz;
      Etkinlik e = ogrenciEtkinligiOlustur(bilgi(), yapan: d);
      etkinligeKatil(e, yapan: mert);
      String eski = d.eposta;
      d.eposta = 'deniz.yeni@kampus360.edu.tr';
      sosyalVerileriTasi(eski, d.eposta);
      expect(e.olusturanEposta, d.eposta);
      expect(etkinligiYonetebilir(e, d), isTrue);
      expect(katilimBul(flutter, d.eposta), isNotNull);
    });
  });
}

// Kariyer Söyleşisi yedek listesindeki "Ayşe Kurt" (ayse@kampus360.edu.tr)
Kullanici ayse2() => ayse;
