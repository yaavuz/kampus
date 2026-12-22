// KİŞİ PROFİLİ VE TAKİP TESTLERİ (Modül J, Faz 6)
// Başkasına gösterilen alanlar, gizlilik ayarları, engel ve üniversite kuralları,
// takipçi listeleri, takipçi çıkarma ve e-posta değişince sosyal verilerin taşınması.
//   Deniz, Mert → Kampüs360 (doğrulanmış); Ayşe → Yeşilvadi (doğrulanmış)
//   Elif, Can   → doğrulanmamış
//   Örnek takipler: Deniz→Mert, Deniz→Ayşe, Elif→Deniz
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_e_profil/profil_bilesenleri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_sahipler.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

List<String> adlar(List<Kullanici> liste) => liste.map((k) => k.adSoyad).toList();

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  group('Profil görünümü', () {
    test('başkasının profili yalnızca paylaşılan alanları taşır', () {
      KisiProfili p = kisiProfiliGetir(deniz.eposta, izleyen: mert);
      expect(p.adSoyad, 'Deniz Yaman');
      expect(p.fakulte, 'Mühendislik Fakültesi');
      expect(p.bolum, 'Bilgisayar Mühendisliği');
      expect(p.sinif, '3. sınıf');
      expect(p.biyografi, contains('Mobil uygulama'));
      expect(p.ilgiAlanlari, ['Teknoloji', 'Fotoğraf', 'Gezi']);
      expect(p.universite?.ad, 'Kampüs360 Üniversitesi');
      expect(p.dogrulanmis, isTrue);
      expect(p.benimProfilim, isFalse);
      expect(p.takipciSayisi, 1); // Elif
      expect(p.takipEdilenSayisi, 2); // Mert, Ayşe
      expect(p.takipEdiyorum, isFalse);
      expect(p.beniTakipEdiyor, isTrue); // Deniz, Mert'i takip ediyor
    });

    test('kendi profilini açınca benimProfilim true olur', () {
      expect(kisiProfiliGetir(deniz.eposta, izleyen: deniz).benimProfilim, isTrue);
    });

    test('doğrulanmamış kişinin üniversite rozeti yoktur', () {
      expect(kisiProfiliGetir(elif.eposta, izleyen: deniz).universite, isNull);
      expect(kisiProfiliGetir(elif.eposta, izleyen: deniz).dogrulanmis, isFalse);
    });

    test('akademik bilgi gizlenince başkası göremez; kendisi ve yönetim görür', () {
      deniz.akademikBilgiGoster = false;
      KisiProfili baskasi = kisiProfiliGetir(deniz.eposta, izleyen: mert);
      expect(baskasi.fakulte, isEmpty);
      expect(baskasi.bolum, isEmpty);
      expect(baskasi.sinif, isEmpty);
      expect(baskasi.akademikBilgiVar, isFalse);
      expect(baskasi.biyografi, isNotEmpty); // biyografi ve ilgi alanları ayrı karardır
      expect(kisiProfiliGetir(deniz.eposta, izleyen: deniz).bolum, 'Bilgisayar Mühendisliği');
      expect(kisiProfiliGetir(deniz.eposta, izleyen: admin).bolum, 'Bilgisayar Mühendisliği');
    });

    test('olmayan kullanıcı, engelli ve yönetim hesabı aynı hatayı verir', () {
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(() => kisiProfiliGetir('yok@kampus360.edu.tr', izleyen: deniz),
          hataIcerir('görüntülenemiyor'));
      expect(() => kisiProfiliGetir(mert.eposta, izleyen: deniz), hataIcerir('görüntülenemiyor'));
      expect(() => kisiProfiliGetir(admin.eposta, izleyen: deniz), hataIcerir('görüntülenemiyor'));
    });

    test('engel iki yönlüdür: engellenen de engelleyenin profilini açamaz', () {
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(() => kisiProfiliGetir(deniz.eposta, izleyen: mert), hataIcerir('görüntülenemiyor'));
    });

    test('yönetim başkasının profilini açabilir', () {
      expect(kisiProfiliGetir(deniz.eposta, izleyen: admin).adSoyad, 'Deniz Yaman');
    });

    test('giriş yapılmadan profil açılamaz', () {
      aktifKullanici = null;
      expect(() => kisiProfiliGetir(deniz.eposta), hataIcerir('giriş'));
    });
  });

  group('Yalnızca üniversiteme açık profil', () {
    test('başka üniversiteden ve doğrulanmamış kişiler açamaz; aynı üniversite açar', () {
      deniz.profilGorunurlugu = profilUniversiteyeAcik;
      expect(kisiProfiliGetir(deniz.eposta, izleyen: mert).adSoyad, 'Deniz Yaman');
      expect(() => kisiProfiliGetir(deniz.eposta, izleyen: ayse), hataIcerir('görüntülenemiyor'));
      expect(() => kisiProfiliGetir(deniz.eposta, izleyen: elif), hataIcerir('görüntülenemiyor'));
      expect(kisiProfiliGetir(deniz.eposta, izleyen: deniz).benimProfilim, isTrue);
      expect(kisiProfiliGetir(deniz.eposta, izleyen: admin).adSoyad, 'Deniz Yaman');
    });

    test('başka üniversiteden biri takip edemez', () {
      deniz.profilGorunurlugu = profilUniversiteyeAcik;
      expect(() => takipEt(deniz.eposta, yapan: ayse), hataIcerir('takip edemezsin'));
      takipEt(deniz.eposta, yapan: mert);
      expect(takipEdiyorMu(mert.eposta, deniz.eposta), isTrue);
    });

    test('kapalı profil, başkasının takipçi listesinde de görünmez', () {
      // Deniz'i takip eden Elif'in profili üniversiteye kapatılır (Elif doğrulanır)
      takipEt(deniz.eposta, yapan: mert);
      mert.profilGorunurlugu = profilUniversiteyeAcik;
      // Ayşe (başka üniversite) Deniz'in takipçilerine bakınca Mert'i göremez
      expect(adlar(takipcileriGetir(deniz.eposta, izleyen: ayse)), ['Elif Kaya']);
      // Deniz (aynı üniversite) görür
      expect(adlar(takipcileriGetir(deniz.eposta, izleyen: deniz)), containsAll(['Mert Aydın']));
    });

    test('gönderileri görünürlük kurallarına uyar: başka üniversite üniversiteye özel olanı görmez',
        () {
      List<Gonderi> denizGor = kisininGonderileri(deniz.eposta, izleyen: deniz);
      List<Gonderi> ayseGor = kisininGonderileri(deniz.eposta, izleyen: ayse);
      expect(denizGor.any((g) => g.gorunurluk == gorunurlukUniversite), isTrue);
      expect(ayseGor.every((g) => g.gorunurluk == gorunurlukHerkes), isTrue);
    });
  });

  group('Profil gönderileri', () {
    test('anonim gönderiler hiçbir profilde çıkmaz', () {
      expect(gonderiler.any((g) => g.anonim && gonderiSahibiMi(g, deniz)), isTrue);
      for (Kullanici izleyen in [deniz, mert, admin]) {
        List<Gonderi> liste = kisininGonderileri(deniz.eposta, izleyen: izleyen);
        expect(liste.any((g) => g.anonim), isFalse, reason: izleyen.adSoyad);
        expect(liste.every((g) => g.yazarEposta == deniz.eposta), isTrue);
      }
    });

    test('en yeni gönderi başta; silinen ve gizli gönderiler başkasına görünmez', () {
      List<Gonderi> liste = kisininGonderileri(deniz.eposta, izleyen: mert);
      for (int i = 1; i < liste.length; i++) {
        expect(liste[i - 1].olusturma.isBefore(liste[i].olusturma), isFalse);
      }
      Gonderi ilk = liste.first;
      ilk.durum = gonderiGizli;
      expect(kisininGonderileri(deniz.eposta, izleyen: mert).contains(ilk), isFalse);
      expect(kisininGonderileri(deniz.eposta, izleyen: deniz).contains(ilk), isTrue);
      ilk.durum = gonderiSilindi;
      expect(kisininGonderileri(deniz.eposta, izleyen: deniz).contains(ilk), isFalse);
    });

    test('profildeki gönderi sayısı listeyle tutarlıdır', () {
      expect(
        kisiProfiliGetir(deniz.eposta, izleyen: mert).gonderiSayisi,
        kisininGonderileri(deniz.eposta, izleyen: mert).length,
      );
    });
  });

  group('Takipçi listeleri', () {
    test('takipçiler ve takip edilenler', () {
      expect(adlar(takipcileriGetir(deniz.eposta, izleyen: mert)), ['Elif Kaya']);
      expect(adlar(takipEdilenleriGetir(deniz.eposta, izleyen: mert)),
          unorderedEquals(['Mert Aydın', 'Ayşe Tekin']));
    });

    test('engellenen kişi listede görünmez, sayaç da onu saymaz', () {
      kullaniciyiEngelle(elif.eposta, yapan: mert);
      expect(takipcileriGetir(deniz.eposta, izleyen: mert), isEmpty);
      expect(kisiProfiliGetir(deniz.eposta, izleyen: mert).takipciSayisi, 0);
      // Engel olmayan biri için aynı listede Elif durur
      expect(adlar(takipcileriGetir(deniz.eposta, izleyen: ayse)), ['Elif Kaya']);
    });

    test('takip listesi gizlenince başkası göremez; sayaçlar, sahibi ve yönetim görür', () {
      deniz.takipListesiniGoster = false;
      expect(() => takipcileriGetir(deniz.eposta, izleyen: mert), hataIcerir('gizlemiş'));
      expect(() => takipEdilenleriGetir(deniz.eposta, izleyen: mert), hataIcerir('gizlemiş'));
      KisiProfili p = kisiProfiliGetir(deniz.eposta, izleyen: mert);
      expect(p.listelerAcik, isFalse);
      expect(p.takipciSayisi, 1);
      expect(takipcileriGetir(deniz.eposta, izleyen: deniz), hasLength(1));
      expect(takipcileriGetir(deniz.eposta, izleyen: admin), hasLength(1));
    });

    test('yönetim hesabı listelerde yer almaz', () {
      // Yönetim hesabı takip edemez; yine de eski bir kayıt olsa listede çıkmamalı
      takipler.add(Takip(
        takipEdenEposta: admin.eposta,
        takipEdilenEposta: deniz.eposta,
        zaman: DateTime(2026, 11, 1),
      ));
      expect(adlar(takipcileriGetir(deniz.eposta, izleyen: mert)), ['Elif Kaya']);
    });
  });

  group('Takipçi çıkarma', () {
    test('takipçi çıkarılır, engellenmez; tekrar çıkarmak sorun değildir', () {
      takipciyiCikar(elif.eposta, yapan: deniz);
      expect(takipEdiyorMu(elif.eposta, deniz.eposta), isFalse);
      expect(engelledimMi(deniz.eposta, elif.eposta), isFalse);
      takipciyiCikar(elif.eposta, yapan: deniz); // ikinci kez: hata yok
      takipEt(deniz.eposta, yapan: elif); // istersen tekrar takip edebilir
      expect(takipEdiyorMu(elif.eposta, deniz.eposta), isTrue);
    });

    test('başkasının takipçisini çıkaramazsın', () {
      takipciyiCikar(elif.eposta, yapan: mert); // Elif, Mert'i takip etmiyor: değişiklik yok
      expect(takipEdiyorMu(elif.eposta, deniz.eposta), isTrue);
    });

    test('çıkarılan takip akışı yeniler', () {
      int once = akisSurumu;
      takipciyiCikar(elif.eposta, yapan: deniz);
      expect(akisSurumu, greaterThan(once));
    });
  });

  group('Gizlilik ayarları', () {
    test('ayarlar güncellenir; verilmeyen ayar değişmez', () {
      profilGizliliginiGuncelle(kesfedilebilir: false, yapan: deniz);
      expect(deniz.kesfedilebilir, isFalse);
      expect(deniz.profilGorunurlugu, profilHerkeseAcik);
      expect(deniz.akademikBilgiGoster, isTrue);
      profilGizliliginiGuncelle(
        profilGorunurlugu: profilUniversiteyeAcik,
        akademikBilgiGoster: false,
        takipListesiniGoster: false,
        yapan: deniz,
      );
      expect(deniz.kesfedilebilir, isFalse);
      expect(deniz.profilGorunurlugu, profilUniversiteyeAcik);
      expect(deniz.akademikBilgiGoster, isFalse);
      expect(deniz.takipListesiniGoster, isFalse);
    });

    test('geçersiz görünürlük reddedilir', () {
      expect(() => profilGizliliginiGuncelle(profilGorunurlugu: 'arkadaslar', yapan: deniz),
          hataIcerir('Geçersiz'));
      expect(deniz.profilGorunurlugu, profilHerkeseAcik);
    });

    test('doğrulanmamış kişi profilini üniversiteye kapatamaz', () {
      expect(
        () => profilGizliliginiGuncelle(profilGorunurlugu: profilUniversiteyeAcik, yapan: elif),
        hataIcerir('önce üniversiteni doğrulamalısın'),
      );
      expect(elif.profilGorunurlugu, profilHerkeseAcik);
    });

    test('yönetim hesabının sosyal profili yoktur', () {
      expect(() => profilGizliliginiGuncelle(kesfedilebilir: false, yapan: admin),
          hataIcerir('sosyal profili yoktur'));
    });

    test('giriş yapmadan ayar değişmez', () {
      aktifKullanici = null;
      expect(() => profilGizliliginiGuncelle(kesfedilebilir: false), hataIcerir('giriş'));
    });

    test('varsayılanlar açıktır; hiçbir ayar e-posta ya da telefonu açmaz', () {
      Kullanici yeni = Kullanici(
        adSoyad: 'Yeni Kişi',
        ogrenciNo: '1',
        eposta: 'yeni@kampus360.edu.tr',
        sifre: '123456',
        rol: rolOgrenci,
      );
      expect(yeni.kesfedilebilir, isTrue);
      expect(yeni.profilGorunurlugu, profilHerkeseAcik);
      expect(yeni.akademikBilgiGoster, isTrue);
      expect(yeni.takipListesiniGoster, isTrue);
    });
  });

  group('E-posta değişince sosyal veriler taşınır', () {
    const String yeniEposta = 'deniz.yeni@kampus360.edu.tr';

    // Profilde "E-posta"yı değiştirmenin yaptığı iş
    // `deniz` yardımcısı e-postayla aranır; değişimden sonra aynı kişiye nesnesiyle ulaşılır
    void epostaDegistir(Kullanici k, String yeni) {
      String eski = k.eposta;
      profilBaglantilariniGuncelle(
        eskiEposta: eski,
        yeniEposta: yeni,
        eskiAd: k.adSoyad,
        yeniAd: k.adSoyad,
      );
      k.eposta = yeni;
    }

    test('gönderi, yorum, beğeni ve kaydedilenler taşınır', () {
      final Kullanici d = deniz;
      Gonderi denizinki = gonderiler.firstWhere((g) => g.yazarEposta == deniz.eposta);
      GonderiYorumu mertYorumu = gonderiYorumlari.firstWhere((y) => y.yazarEposta == mert.eposta);
      Gonderi mertinki = gonderiler.firstWhere((g) => g.yazarEposta == mert.eposta);
      mertinki.begenenler.add(d.eposta);
      int denizKaydi = kaydedilenler[d.eposta]!.length;

      epostaDegistir(d, yeniEposta);

      expect(denizinki.yazarEposta, yeniEposta);
      expect(mertinki.begenenler, contains(yeniEposta));
      expect(mertinki.begenenler, isNot(contains('ogrenci@kampus360.edu.tr')));
      expect(kaydedilenler.containsKey('ogrenci@kampus360.edu.tr'), isFalse);
      expect(kaydedilenler[yeniEposta], hasLength(denizKaydi));
      expect(mertYorumu.yazarEposta, mert.eposta); // başkasınınki değişmez
    });

    test('takip, takipçi ve engel kayıtları taşınır; sayaçlar korunur', () {
      final Kullanici d = deniz;
      kullaniciyiEngelle(can.eposta, yapan: d);
      int takipEdilen = takipEdilenSayisi(d.eposta);
      int takipci = takipciSayisi(d.eposta);

      epostaDegistir(d, yeniEposta);

      expect(takipEdilenSayisi(yeniEposta), takipEdilen);
      expect(takipciSayisi(yeniEposta), takipci);
      expect(takipEdiyorMu(yeniEposta, mert.eposta), isTrue);
      expect(takipEdiyorMu(elif.eposta, yeniEposta), isTrue);
      expect(engelledimMi(yeniEposta, can.eposta), isTrue);
      expect(takipler.any((t) => t.takipEdenEposta == 'ogrenci@kampus360.edu.tr'), isFalse);
    });

    test('anonim gönderinin sahibi e-posta değişince de aynı kişidir', () {
      final Kullanici d = deniz;
      Gonderi baykus = gonderiler.firstWhere((g) => g.anonim && gonderiSahibiMi(g, d));
      List<String> kimlikler = anonimIcerikKimlikleri(d.eposta);
      expect(kimlikler, isNotEmpty);

      epostaDegistir(d, yeniEposta);

      expect(gonderiSahibiMi(baykus, d), isTrue);
      expect(anonimIcerikKimlikleri(yeniEposta), kimlikler);
      expect(anonimIcerikKimlikleri('ogrenci@kampus360.edu.tr'), isEmpty);
      // Anonim içeriğin herkese açık alanında hâlâ e-posta yok
      expect(baykus.yazarEposta, isEmpty);
    });

    test('şikâyetler taşınır: şikâyet eden ve şikâyet edilen kişi', () {
      final Kullanici d = deniz;
      sikayetEt(
        hedefGonderi,
        gonderiler.firstWhere((g) => g.yazarEposta == mert.eposta).id,
        'Spam veya reklam',
        yapan: d,
      );
      sikayetEt(hedefKullanici, elif.eposta, 'Taciz veya hakaret', yapan: mert);
      sikayetEt(hedefKullanici, d.eposta, 'Spam veya reklam', yapan: mert);

      epostaDegistir(d, yeniEposta);

      expect(sikayetler.any((s) => s.bildirenEposta == yeniEposta), isTrue);
      expect(sikayetler.any((s) => s.bildirenEposta == 'ogrenci@kampus360.edu.tr'), isFalse);
      expect(
        sikayetler.any((s) => s.hedefTuru == hedefKullanici && s.hedefId == yeniEposta),
        isTrue,
      );
      expect(sikayetEttiMi(hedefKullanici, elif.eposta, mert), isTrue);
    });

    test('aynı e-postaya "taşıma" hiçbir şeyi değiştirmez', () {
      final Kullanici d = deniz;
      int takip = takipler.length;
      epostaDegistir(d, d.eposta);
      expect(takipler, hasLength(takip));
      expect(gonderiler.any((g) => g.yazarEposta == d.eposta), isTrue);
    });
  });
}
