// MESAJLAŞMA KURAL TESTLERİ (Modül H, Faz 8)
// Birebir sohbet, katılımcı güvenliği, engel ve gizlilik, metin/fotoğraf, okundu bilgisi,
// yazıyor göstergesi, bildirim birleştirme, hız ve sohbet sınırları, sayfalı okuma,
// sohbet şikâyeti ve e-posta taşıma.
//   Seed: Mert↔Deniz (Deniz'in 1 okunmamışı var), Mert↔Elif
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_e_profil/profil_bilesenleri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

List<Bildirim> mesajBildirimleri(Kullanici k) => bildirimler
    .where((b) => b.kaynak != null && (b.alicilar?.contains(k.eposta) ?? false))
    .toList();

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  Sohbet denizMert() => sohbetBaslat(mert, yapan: deniz);

  group('Sohbet açma', () {
    test('mevcut sohbet yeniden kullanılır; yeni sohbet tek kez açılır', () {
      Sohbet seed = denizMert();
      expect(seed.mesajlar, isNotEmpty); // seed sohbeti
      expect(sohbetBaslat(deniz, yapan: mert), same(seed));

      int once = sohbetler.length;
      Sohbet yeni = sohbetBaslat(ayse, yapan: deniz);
      expect(sohbetler.length, once + 1);
      expect(sohbetBaslat(ayse, yapan: deniz), same(yeni));
      expect(sohbetBaslat(deniz, yapan: ayse), same(yeni));
      expect(yeni.katilimcilar, {deniz.eposta, ayse.eposta});
      expect(yeni.baslatan, deniz.eposta);
    });

    test('kendine, olmayan kişiye ya da girişsiz sohbet açılamaz', () {
      expect(() => sohbetBaslat(deniz, yapan: deniz), hataIcerir('Kendine'));
      Kullanici hayalet = Kullanici(
        adSoyad: 'Hayalet',
        ogrenciNo: 'h',
        eposta: 'hayalet@kampus360.edu.tr',
        sifre: '123456',
        rol: rolOgrenci,
      );
      expect(() => sohbetBaslat(hayalet, yapan: deniz), hataIcerir('bulunamadı'));
      aktifKullanici = null;
      expect(() => sohbetBaslat(mert), hataIcerir('giriş'));
    });

    test('boş sohbet listede görünmez (en az bir mesaj gerekir)', () {
      sohbetBaslat(ayse, yapan: deniz);
      expect(sohbetlerim(deniz).every((s) => s.mesajlar.isNotEmpty), isTrue);
      expect(sohbetlerim(ayse), isEmpty);
    });

    test('günde en fazla $gunlukYeniSohbetSiniri yeni sohbet; mevcut sohbet sınıra takılmaz', () {
      DateTime saat = DateTime(2030, 1, 1, 9);
      mesajSaati = () => saat;
      List<Kullanici> yeni = [
        for (int i = 0; i < gunlukYeniSohbetSiniri + 1; i++)
          Kullanici(
            adSoyad: 'Kişi $i',
            ogrenciNo: 'k$i',
            eposta: 'kisi$i@kampus360.edu.tr',
            sifre: '123456',
            rol: rolOgrenci,
            universiteDogrulama: dogrulamaOnayli,
            universiteId: 'kampus360-universitesi',
          ),
      ];
      kullanicilar.addAll(yeni);
      addTearDown(() => kullanicilar.removeWhere(yeni.contains));
      for (int i = 0; i < gunlukYeniSohbetSiniri; i++) {
        sohbetBaslat(yeni[i], yapan: deniz);
      }
      expect(
        () => sohbetBaslat(yeni[gunlukYeniSohbetSiniri], yapan: deniz),
        hataIcerir('çok fazla yeni sohbet'),
      );
      sohbetBaslat(yeni[0], yapan: deniz); // var olan sohbet: sorun yok
      saat = saat.add(const Duration(hours: 25));
      sohbetBaslat(yeni[gunlukYeniSohbetSiniri], yapan: deniz);
    });
  });

  group('Mesaj gönderme ve okuma', () {
    test('katılımcı yazar; mesaj sohbetin sonuna eklenir, kendi mesajı okunmuş sayılır', () {
      Sohbet s = denizMert();
      int adet = s.mesajlar.length;
      Mesaj m = mesajGonder(s, '  Teşekkürler!  ', yapan: deniz);
      expect(m.metin, 'Teşekkürler!');
      expect(m.gonderenEposta, deniz.eposta);
      expect(s.mesajlar.length, adet + 1);
      expect(okunmamisMesajSayisi(s, deniz), 0);
      expect(okunmamisMesajSayisi(s, mert), 1);
    });

    test('katılımcı olmayan yazamaz ve okuyamaz', () {
      Sohbet s = denizMert();
      expect(() => mesajGonder(s, 'Selam', yapan: ayse), hataIcerir('mesaj gönderemezsin'));
      expect(() => mesajGonder(s, 'Selam', yapan: elif), hataIcerir('mesaj gönderemezsin'));
      expect(() => mesajSayfasi(s, izleyen: ayse), hataIcerir('görüntüleyemezsin'));
      aktifKullanici = null;
      expect(() => mesajGonder(s, 'Selam'), hataIcerir('mesaj gönderemezsin'));
      expect(() => mesajSayfasi(s), hataIcerir('görüntüleyemezsin'));
      expect(sohbetlerim(ayse), isEmpty);
    });

    test('okunmamış sayısı katılımcıya göre hesaplanır; açınca okundu olur', () {
      Sohbet s = denizMert();
      expect(okunmamisMesajSayisi(s, deniz), 1);
      sohbetiOkunduSay(s, deniz);
      expect(okunmamisMesajSayisi(s, deniz), 0);
      sohbetiOkunduSay(s, ayse); // katılımcı değil: etkisiz
      expect(s.okunan.containsKey(ayse.eposta), isFalse);
    });

    test('boş, yalnızca boşluk ve çok uzun mesaj reddedilir', () {
      Sohbet s = denizMert();
      expect(() => mesajGonder(s, '', yapan: deniz), hataIcerir('Boş mesaj'));
      expect(() => mesajGonder(s, '   \n ', yapan: deniz), hataIcerir('Boş mesaj'));
      expect(
        () => mesajGonder(s, 'a' * (mesajEnFazlaUzunluk + 1), yapan: deniz),
        hataIcerir('en fazla'),
      );
      mesajGonder(s, 'a' * mesajEnFazlaUzunluk, yapan: deniz);
    });

    test('fotoğraf mesajı: metinsiz olabilir; dışarıdan adres kabul edilmez', () {
      Sohbet s = denizMert();
      Mesaj m = mesajGonder(s, '', yapan: deniz, gorsel: 'Galeri');
      expect(m.gorsel, 'Galeri');
      expect(m.metin, isEmpty);
      expect(mesajOnizlemesi(m), 'Fotoğraf');
      Mesaj yazili = mesajGonder(s, 'Bak', yapan: deniz, gorsel: 'Kamera');
      expect(mesajOnizlemesi(yazili), 'Bak');
      String foto = 'foto:${'a' * 20}';
      expect(mesajGonder(s, '', yapan: deniz, gorsel: foto).gorsel, foto);
      for (String kotu in [
        'https://ornek.com/x.jpg',
        'assets/gizli.jpg',
        '../../etc/passwd',
        'foto:../kullanicilar/x',
        '',
      ]) {
        expect(
          () => mesajGonder(s, 'x', yapan: deniz, gorsel: kotu),
          hataIcerir('Geçersiz fotoğraf kaynağı'),
          reason: kotu,
        );
      }
    });

    test('sayfalı okuma: son 30 mesaj gelir, daha eskiler sayfa sayfa açılır', () {
      Sohbet s = denizMert();
      int ilk = s.mesajlar.length;
      DateTime saat = DateTime(2030, 1, 1);
      for (int i = 0; i < 70; i++) {
        saat = saat.add(const Duration(minutes: 2));
        mesajSaati = () => saat;
        mesajGonder(s, 'm$i', yapan: i.isEven ? deniz : mert);
      }
      int toplam = ilk + 70;
      MesajSayfasi sayfa = mesajSayfasi(s, izleyen: deniz);
      expect(sayfa.mesajlar, hasLength(mesajSayfaBoyutu));
      expect(sayfa.dahaVar, isTrue);
      expect(sayfa.mesajlar.last.metin, 'm69'); // en yeni sonda
      expect(mesajSayfasi(s, izleyen: deniz, adet: 2 * mesajSayfaBoyutu).mesajlar, hasLength(60));
      MesajSayfasi hepsi = mesajSayfasi(s, izleyen: deniz, adet: 1000);
      expect(hepsi.mesajlar, hasLength(toplam));
      expect(hepsi.dahaVar, isFalse);
      // Sayfa kopyadır: dışarıdan değiştirilemez
      expect(() => sayfa.mesajlar.add(s.mesajlar.first), throwsUnsupportedError);
    });
  });

  group('Okundu bilgisi', () {
    test('mesaj karşı taraf sohbeti açana kadar "okundu" değildir', () {
      Sohbet s = denizMert();
      Mesaj m = mesajGonder(s, 'Merhaba', yapan: deniz);
      expect(mesajOkunduMu(s, m, izleyen: deniz), isFalse);
      sohbetiOkunduSay(s, mert);
      expect(mesajOkunduMu(s, m, izleyen: deniz), isTrue);
      Mesaj sonra = mesajGonder(s, 'Bir şey daha', yapan: deniz);
      expect(mesajOkunduMu(s, sonra, izleyen: deniz), isFalse);
      expect(mesajOkunduMu(s, m, izleyen: deniz), isTrue); // öncekiler okundu kalır
    });

    test('okundu bilgisi yalnızca mesajın sahibine görünür', () {
      Sohbet s = denizMert();
      Mesaj m = mesajGonder(s, 'Merhaba', yapan: deniz);
      sohbetiOkunduSay(s, mert);
      expect(mesajOkunduMu(s, m, izleyen: mert), isFalse); // karşı taraf kendi tarafında görmez
      expect(mesajOkunduMu(s, m, izleyen: ayse), isFalse);
    });
  });

  group('Yazıyor göstergesi', () {
    test('karşı taraf yazarken görünür; süre dolunca ve mesaj gidince kalkar', () {
      Sohbet s = denizMert();
      DateTime saat = DateTime(2030, 1, 1, 12);
      mesajSaati = () => saat;
      expect(karsiTarafYaziyorMu(s, izleyen: mert), isFalse);
      yaziyorBildir(s, yapan: deniz);
      expect(karsiTarafYaziyorMu(s, izleyen: mert), isTrue);
      expect(karsiTarafYaziyorMu(s, izleyen: deniz), isFalse); // kendi yazdığını görmez
      saat = saat.add(yaziyorSuresi + const Duration(seconds: 1));
      expect(karsiTarafYaziyorMu(s, izleyen: mert), isFalse);

      yaziyorBildir(s, yapan: deniz);
      mesajGonder(s, 'Gönderdim', yapan: deniz);
      expect(karsiTarafYaziyorMu(s, izleyen: mert), isFalse);
      yaziyorBildir(s, yapan: deniz);
      yaziyorBitti(s, yapan: deniz);
      expect(karsiTarafYaziyorMu(s, izleyen: mert), isFalse);
    });

    test('katılımcı olmayan "yazıyor" yaratamaz; engel varsa görünmez', () {
      Sohbet s = denizMert();
      yaziyorBildir(s, yapan: ayse);
      expect(s.yaziyor, isEmpty);
      expect(karsiTarafYaziyorMu(s, izleyen: ayse), isFalse);
      yaziyorBildir(s, yapan: deniz);
      kullaniciyiEngelle(deniz.eposta, yapan: mert);
      expect(karsiTarafYaziyorMu(s, izleyen: mert), isFalse);
    });
  });

  group('Bildirim', () {
    test('mesaj içeriksiz bildirim üretir; aynı sohbetten gelenler tek satırda birleşir', () {
      Sohbet s = denizMert();
      mesajGonder(s, 'Gizli içerik: şifre 1234', yapan: deniz);
      List<Bildirim> liste = mesajBildirimleri(mert);
      expect(liste, hasLength(1));
      expect(liste.single.aciklama, 'Deniz Yaman sana mesaj gönderdi');
      expect(liste.single.aciklama.contains('1234'), isFalse);
      expect(liste.single.alicilar, {mert.eposta});

      mesajGonder(s, 'ikinci', yapan: deniz);
      mesajGonder(s, 'üçüncü', yapan: deniz);
      liste = mesajBildirimleri(mert);
      expect(liste, hasLength(1)); // yenisi eklenmedi
      expect(liste.single.aciklama, 'Deniz Yaman sana 3 mesaj gönderdi');
      expect(mesajBildirimleri(deniz), isEmpty); // gönderen kendine bildirim almaz
    });

    test('sohbet okununca bildirim okunur; sonraki mesaj yeni bildirim açar', () {
      Sohbet s = denizMert();
      mesajGonder(s, 'bir', yapan: deniz);
      sohbetiOkunduSay(s, mert);
      expect(mesajBildirimleri(mert).single.okundu, isTrue);
      mesajGonder(s, 'iki', yapan: deniz);
      List<Bildirim> liste = mesajBildirimleri(mert);
      expect(liste, hasLength(2));
      expect(liste.where((b) => !b.okundu), hasLength(1));
    });

    test('farklı sohbetler ayrı bildirim alır', () {
      mesajGonder(denizMert(), 'a', yapan: deniz);
      mesajGonder(sohbetBaslat(elif, yapan: deniz), 'b', yapan: deniz);
      expect(mesajBildirimleri(mert), hasLength(1));
      expect(mesajBildirimleri(elif), hasLength(1));
    });
  });

  group('Engel ve gizlilik', () {
    test('engel varsa sohbet açılamaz, mesaj atılamaz (iki yönde)', () {
      Sohbet s = denizMert();
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(() => sohbetBaslat(mert, yapan: deniz), hataIcerir('mesaj gönderemezsin'));
      expect(() => sohbetBaslat(deniz, yapan: mert), hataIcerir('mesaj gönderemezsin'));
      expect(() => mesajGonder(s, 'x', yapan: deniz), hataIcerir('mesaj gönderemezsin'));
      expect(() => mesajGonder(s, 'x', yapan: mert), hataIcerir('mesaj gönderemezsin'));
    });

    test('engellenen sohbet listeden ve rozetten kalkar; engel kalkınca geri gelir', () {
      expect(sohbetlerim(deniz), hasLength(1));
      expect(okunmamisSohbetSayisi(deniz), 1);
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(sohbetlerim(deniz), isEmpty);
      expect(sohbetlerim(mert).any((s) => s.katilimcilar.contains(deniz.eposta)), isFalse);
      expect(okunmamisSohbetSayisi(deniz), 0);
      engeliKaldir(mert.eposta, yapan: deniz);
      expect(sohbetlerim(deniz), hasLength(1));
    });

    test('mesaj atılabilecekler listesi engelli ve kendi hesabını içermez', () {
      expect(mesajAtilabilecekler(deniz).map((k) => k.eposta), isNot(contains(deniz.eposta)));
      expect(mesajAtilabilecekler(deniz), contains(mert));
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(mesajAtilabilecekler(deniz), isNot(contains(mert)));
      expect(mesajAtilabilecekler(mert), isNot(contains(deniz)));
    });

    test('"yalnızca üniversitem" diyene başka üniversiteden mesaj atılamaz', () {
      deniz.profilGorunurlugu = profilUniversiteyeAcik;
      expect(() => sohbetBaslat(deniz, yapan: ayse), hataIcerir('mesaj gönderemezsin'));
      expect(mesajAtilabilecekler(ayse), isNot(contains(deniz)));
      sohbetBaslat(deniz, yapan: mert); // aynı üniversite: sorun yok
    });

    test('üniversite yönetimi gizlilik tercihine takılmaz (zaten engellenemez)', () {
      deniz.profilGorunurlugu = profilUniversiteyeAcik;
      expect(sohbetBaslat(deniz, yapan: admin).katilimcilar, {deniz.eposta, admin.eposta});
      expect(sohbetBaslat(admin, yapan: deniz).katilimcilar, {deniz.eposta, admin.eposta});
      expect(() => kullaniciyiEngelle(admin.eposta, yapan: deniz), hataIcerir('engellenemez'));
    });

    test('silinmiş hesapla sohbete mesaj atılamaz', () {
      Sohbet s = Sohbet(katilimcilar: {deniz.eposta, 'silinmis@kampus360.edu.tr'});
      sohbetler.add(s);
      expect(() => mesajGonder(s, 'x', yapan: deniz), hataIcerir('mesaj gönderemezsin'));
    });
  });

  group('Gönderim sıklığı', () {
    test('dakikada $mesajDakikaSiniri mesajdan sonra durdurulur; bir dakika sonra açılır', () {
      Sohbet s = denizMert();
      DateTime saat = DateTime(2030, 1, 1, 12);
      mesajSaati = () => saat;
      for (int i = 0; i < mesajDakikaSiniri; i++) {
        mesajGonder(s, 'm$i', yapan: deniz);
      }
      expect(() => mesajGonder(s, 'fazla', yapan: deniz), hataIcerir('Çok hızlı'));
      // Sınır kişiye özeldir: karşı taraf yazabilir
      mesajGonder(s, 'cevap', yapan: mert);
      // Sınır tüm sohbetler için geçerlidir (farklı sohbetle aşılamaz)
      Sohbet baska = sohbetBaslat(elif, yapan: deniz);
      expect(() => mesajGonder(baska, 'x', yapan: deniz), hataIcerir('Çok hızlı'));
      saat = saat.add(const Duration(seconds: 61));
      mesajGonder(s, 'tekrar', yapan: deniz);
    });
  });

  group('Sohbet şikâyeti', () {
    test('katılımcı şikâyet eder; kanıt olarak şikâyet edilenin mesajları kaydedilir', () {
      Sohbet s = denizMert();
      mesajGonder(s, 'benim mesajım', yapan: deniz);
      Sikayet k = sikayetEt(hedefSohbet, '${s.no}', 'Taciz veya hakaret', yapan: deniz);
      expect(k.hedefTuru, hedefSohbet);
      expect(k.kanit, isNotEmpty);
      expect(k.kanit.every((x) => x.contains('benim')), isFalse); // kendi mesajım eklenmez
      expect(k.kanit.last, contains('Evet, Flutter kurulu'));
      expect(k.kanit.length, lessThanOrEqualTo(10));
    });

    test('kanıt en fazla son 10 mesajla sınırlıdır', () {
      Sohbet s = denizMert();
      DateTime saat = DateTime(2030, 1, 1);
      for (int i = 0; i < 14; i++) {
        saat = saat.add(const Duration(minutes: 2));
        mesajSaati = () => saat;
        mesajGonder(s, 'mert$i', yapan: mert);
      }
      Sikayet k = sikayetEt(hedefSohbet, '${s.no}', 'Spam veya reklam', yapan: deniz);
      expect(k.kanit, hasLength(10));
      expect(k.kanit.last, 'mert13');
      expect(k.kanit.first, 'mert4');
    });

    test('katılımcı olmayan şikâyet edemez; aynı sohbet iki kez şikâyet edilemez', () {
      Sohbet s = denizMert();
      expect(
        () => sikayetEt(hedefSohbet, '${s.no}', 'Spam veya reklam', yapan: ayse),
        hataIcerir('ulaşamıyorsun'),
      );
      expect(
        () => sikayetEt(hedefSohbet, '999999', 'Spam veya reklam', yapan: deniz),
        hataIcerir('ulaşamıyorsun'),
      );
      expect(
        () => sikayetEt(hedefSohbet, 'abc', 'Spam veya reklam', yapan: deniz),
        hataIcerir('ulaşamıyorsun'),
      );
      sikayetEt(hedefSohbet, '${s.no}', 'Spam veya reklam', yapan: deniz);
      expect(
        () => sikayetEt(hedefSohbet, '${s.no}', 'Spam veya reklam', yapan: deniz),
        hataIcerir('zaten şikâyet ettin'),
      );
    });

    test('karşı taraf hiç yazmadıysa şikâyet edilecek bir şey yoktur', () {
      Sohbet s = sohbetBaslat(ayse, yapan: deniz);
      mesajGonder(s, 'selam', yapan: deniz);
      expect(
        () => sikayetEt(hedefSohbet, '${s.no}', 'Spam veya reklam', yapan: deniz),
        hataIcerir('Şikâyet edilecek bir mesaj yok'),
      );
    });

    test('geçersiz neden reddedilir; yönetim hesabı şikâyet edemez', () {
      Sohbet s = denizMert();
      expect(
        () => sikayetEt(hedefSohbet, '${s.no}', 'uydurma neden', yapan: deniz),
        hataIcerir('şikâyet nedeni'),
      );
      expect(
        () => sikayetEt(hedefSohbet, '${s.no}', 'Spam veya reklam', yapan: admin),
        hataIcerir('doğrudan kaldırabilir'),
      );
    });
  });

  group('E-posta değişince taşınır', () {
    test('sohbet, mesaj sahibi, okunma kaydı ve yazıyor bilgisi yeni adrese geçer', () {
      final Kullanici d = deniz;
      Sohbet s = denizMert();
      mesajGonder(s, 'taşıma testi', yapan: d);
      yaziyorBildir(s, yapan: d);
      String eski = d.eposta;
      const String yeni = 'zzz.deniz@kampus360.edu.tr';
      profilBaglantilariniGuncelle(
        eskiEposta: eski,
        yeniEposta: yeni,
        eskiAd: d.adSoyad,
        yeniAd: d.adSoyad,
      );
      d.eposta = yeni;

      expect(s.katilimcilar, {yeni, mert.eposta});
      expect(s.mesajlar.any((m) => m.gonderenEposta == eski), isFalse);
      expect(s.mesajlar.where((m) => m.gonderenEposta == yeni), hasLength(2));
      expect(s.okunan.containsKey(eski), isFalse);
      expect(s.okunan[yeni], s.mesajlar.length);
      expect(s.yaziyor.containsKey(yeni), isTrue);
      expect(sohbetlerim(d), contains(s));
      expect(sohbetBaslat(mert, yapan: d), same(s)); // ikinci sohbet açılmaz
      expect(okunmamisMesajSayisi(s, d), 0);
    });
  });
}
