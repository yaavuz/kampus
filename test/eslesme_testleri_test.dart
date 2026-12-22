// KİŞİLERİ KEŞFET VE EŞLEŞME TESTLERİ (Modül K, Faz 7)
// Karşılıklı beğeni, tek aktif eşleşme, idempotentlik, engel, keşfedilebilirlik, günlük sınır,
// keşif filtreleri ve puanlama, gizlilik, e-posta taşıma.
//   Deniz, Mert → Kampüs360 (doğrulanmış); Ayşe → Yeşilvadi (doğrulanmış)
//   Elif, Can   → doğrulanmamış
//   Örnek: Mert, Deniz'i beğenmiş (Deniz Mert'i beğenirse eşleşirler)
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_e_profil/profil_bilesenleri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

List<String> adlar(List<Aday> liste) => liste.map((a) => a.adSoyad).toList();

int eslesmeBildirimi(Kullanici k) => bildirimler
    .where((b) => b.baslik == 'Yeni eşleşme' && (b.alicilar?.contains(k.eposta) ?? false))
    .length;

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  group('Beğen ve eşleş', () {
    test('karşılıklı beğeni eşleşme oluşturur; iki tarafta da görünür', () {
      EslesmeSonucu sonuc = begen(mert.eposta, yapan: deniz); // Mert zaten beğenmişti
      expect(sonuc.eslesti, isTrue);
      expect(sonuc.eslesme, isNotNull);
      expect(eslesmelerim(deniz).map((e) => e.kisi.adSoyad), ['Mert Aydın']);
      expect(eslesmelerim(mert).map((e) => e.kisi.adSoyad), ['Deniz Yaman']);
    });

    test('tek taraflı beğeni eşleşme değildir; kimse karşısındakinin beğenisini göremez', () {
      EslesmeSonucu sonuc = begen(ayse.eposta, yapan: deniz);
      expect(sonuc.eslesti, isFalse);
      expect(eslesmelerim(deniz), isEmpty);
      expect(eslesmelerim(ayse), isEmpty);
      expect(eslesmeBildirimi(ayse), 0); // beğenildiğini haber almaz
    });

    test('eşleşme iki tarafa birer bildirim gönderir', () {
      begen(mert.eposta, yapan: deniz);
      expect(eslesmeBildirimi(deniz), 1);
      expect(eslesmeBildirimi(mert), 1);
      Bildirim denizinki = bildirimler
          .firstWhere((b) => b.baslik == 'Yeni eşleşme' && b.alicilar!.contains(deniz.eposta));
      expect(denizinki.aciklama, contains('Mert Aydın'));
      expect(denizinki.alicilar, {deniz.eposta}); // başkası göremez
    });

    test('tekrar beğenmek ikinci eşleşme ya da ikinci bildirim üretmez (her iki yönde)', () {
      EslesmeSonucu ilk = begen(mert.eposta, yapan: deniz);
      EslesmeSonucu ikinci = begen(mert.eposta, yapan: deniz);
      EslesmeSonucu karsi = begen(deniz.eposta, yapan: mert);
      expect(eslesmeler.where((e) => e.aktif), hasLength(1));
      expect(ikinci.eslesme!.no, ilk.eslesme!.no);
      expect(karsi.eslesme!.no, ilk.eslesme!.no);
      expect(eslesmeBildirimi(deniz), 1);
      expect(eslesmeBildirimi(mert), 1);
      expect(tepkiler.where((t) => t.kimEposta == deniz.eposta), hasLength(1));
    });

    test('aynı beğeniyi tekrarlamak günlük sayıyı artırmaz', () {
      begen(ayse.eposta, yapan: deniz);
      begen(ayse.eposta, yapan: deniz);
      expect(
        tepkiler.where((t) => t.kimEposta == deniz.eposta && t.kimeEposta == ayse.eposta),
        hasLength(1),
      );
    });

    test('kendini beğenemezsin', () {
      expect(() => begen(deniz.eposta, yapan: deniz), hataIcerir('Kendini beğenemezsin'));
      expect(() => gec(deniz.eposta, yapan: deniz), hataIcerir('Kendini beğenemezsin'));
    });

    test('olmayan ya da yönetim hesabı beğenilemez (aynı genel mesaj)', () {
      expect(() => begen('yok@kampus360.edu.tr', yapan: deniz), hataIcerir('keşfedilemiyor'));
      expect(() => begen(admin.eposta, yapan: deniz), hataIcerir('keşfedilemiyor'));
    });

    test('doğrulanmamış kişi keşfedemez ve keşfedilemez', () {
      expect(() => begen(mert.eposta, yapan: elif), hataIcerir('önce üniversiteni doğrulamalısın'));
      expect(() => begen(elif.eposta, yapan: deniz), hataIcerir('keşfedilemiyor'));
      expect(() => adaylar(izleyen: elif), hataIcerir('önce üniversiteni doğrulamalısın'));
    });

    test('yönetim hesabı eşleşmeye katılamaz', () {
      expect(() => begen(deniz.eposta, yapan: admin), hataIcerir('yönetimi'));
      expect(() => gec(deniz.eposta, yapan: admin), hataIcerir('yönetimi'));
      expect(() => adaylar(izleyen: admin), hataIcerir('yönetimi'));
    });

    test('giriş yapmadan işlem yapılamaz', () {
      aktifKullanici = null;
      expect(() => begen(mert.eposta), hataIcerir('giriş'));
      expect(() => gec(mert.eposta), hataIcerir('giriş'));
      expect(eslesmelerim(), isEmpty);
    });
  });

  group('Engel ve gizlilik', () {
    test('engel varsa beğenilemez, eşleşilemez (iki yönde)', () {
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(() => begen(mert.eposta, yapan: deniz), hataIcerir('keşfedilemiyor'));
      expect(() => begen(deniz.eposta, yapan: mert), hataIcerir('keşfedilemiyor'));
      expect(eslesmeler, isEmpty);
    });

    test('var olan eşleşme engel sürerken görünmez, engel kalkınca geri gelir', () {
      begen(mert.eposta, yapan: deniz);
      expect(eslesmelerim(deniz), hasLength(1));
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(eslesmelerim(deniz), isEmpty);
      expect(eslesmelerim(mert), isEmpty);
      expect(aktifEslesme(deniz.eposta, mert.eposta), isNull);
      engeliKaldir(mert.eposta, yapan: deniz);
      expect(eslesmelerim(deniz), hasLength(1));
    });

    test('engel sonrası eşleşme tekrar çağrılsa da oluşmaz', () {
      kullaniciyiEngelle(deniz.eposta, yapan: mert);
      expect(() => begen(mert.eposta, yapan: deniz), hataIcerir('keşfedilemiyor'));
      expect(eslesmelerim(deniz), isEmpty);
    });

    test('keşfedilebilirliği kapatan listelerde çıkmaz ve beğenilemez', () {
      expect(adlar(adaylar(izleyen: deniz)), contains('Mert Aydın'));
      mert.kesfedilebilir = false;
      expect(adlar(adaylar(izleyen: deniz)), isNot(contains('Mert Aydın')));
      expect(() => begen(mert.eposta, yapan: deniz), hataIcerir('keşfedilemiyor'));
    });

    test('yalnızca üniversiteye açık profil, başka üniversiteden keşfedilemez', () {
      deniz.profilGorunurlugu = profilUniversiteyeAcik;
      KesfetFiltresi tumu = const KesfetFiltresi(sadeceUniversitem: false);
      expect(adlar(adaylar(filtre: tumu, izleyen: ayse)), isNot(contains('Deniz Yaman')));
      expect(() => begen(deniz.eposta, yapan: ayse), hataIcerir('keşfedilemiyor'));
      // Aynı üniversiteden biri hâlâ beğenebilir (hata vermez)
      expect(begen(deniz.eposta, yapan: mert).eslesti, isFalse);
    });

    test('aday kartı yalnızca paylaşılabilir alanları taşır', () {
      Aday a = adaylar(izleyen: deniz).firstWhere((x) => x.adSoyad == 'Mert Aydın');
      String hepsi = [
        a.adSoyad,
        a.fakulte,
        a.bolum,
        a.sinif,
        a.biyografi,
        ...a.ilgiAlanlari,
        ...a.ortakTopluluklar,
        a.universite?.ad ?? '',
      ].join(' ');
      expect(hepsi.contains('@'), isFalse);
      expect(hepsi.contains(mert.telefon.isEmpty ? '~~' : mert.telefon), isFalse);
      expect(hepsi.contains(mert.ogrenciNo), isFalse);
    });
  });

  group('Geç ve sonlandır', () {
    test('geçilen kişi bir daha önerilmez; sıfırlayınca geri gelir', () {
      expect(adlar(adaylar(izleyen: deniz)), contains('Mert Aydın'));
      gec(mert.eposta, yapan: deniz);
      expect(adlar(adaylar(izleyen: deniz)), isNot(contains('Mert Aydın')));
      gecilenleriSifirla(yapan: deniz);
      expect(adlar(adaylar(izleyen: deniz)), contains('Mert Aydın'));
    });

    test('önce beğenip sonra geçersen beğeni geri çekilir: karşı beğeni eşleşme yapmaz', () {
      begen(ayse.eposta, yapan: deniz);
      gec(ayse.eposta, yapan: deniz);
      EslesmeSonucu sonuc = begen(deniz.eposta, yapan: ayse);
      expect(sonuc.eslesti, isFalse);
      expect(eslesmeler, isEmpty);
    });

    test('eşleşilen kişi geçilemez', () {
      begen(mert.eposta, yapan: deniz);
      expect(() => gec(mert.eposta, yapan: deniz), hataIcerir('zaten eşleştin'));
    });

    test('eşleşme yalnızca tarafları tarafından sonlandırılır; sonrasında yeniden beğenmek gerekir',
        () {
      EslesmeSonucu sonuc = begen(mert.eposta, yapan: deniz);
      int no = sonuc.eslesme!.no;
      expect(() => eslesmeyiSonlandir(no, yapan: ayse), hataIcerir('bulunamadı'));
      expect(() => eslesmeyiSonlandir(999, yapan: deniz), hataIcerir('bulunamadı'));

      eslesmeyiSonlandir(no, yapan: mert);
      expect(eslesmelerim(deniz), isEmpty);
      expect(eslesmeler.where((e) => e.aktif), isEmpty);
      expect(eslesmeler.single.bitis, isNotNull);
      // İki tarafın beğenisi de silindi: tek taraflı beğeni artık eşleşme yapmaz
      EslesmeSonucu tekrar = begen(mert.eposta, yapan: deniz);
      expect(tekrar.eslesti, isFalse);
      EslesmeSonucu yeni = begen(deniz.eposta, yapan: mert);
      expect(yeni.eslesti, isTrue);
      expect(yeni.eslesme!.no, isNot(no)); // yeni kayıt
      expect(eslesmeler.where((e) => e.aktif), hasLength(1)); // yine tek aktif
    });

    test('sonlandırılan eşleşme iki kez sonlandırılamaz', () {
      int no = begen(mert.eposta, yapan: deniz).eslesme!.no;
      eslesmeyiSonlandir(no, yapan: deniz);
      expect(() => eslesmeyiSonlandir(no, yapan: deniz), hataIcerir('bulunamadı'));
    });
  });

  group('Günlük beğeni sınırı', () {
    List<Kullanici> kalabalikEkle(int adet) {
      List<Kullanici> yeni = [
        for (int i = 0; i < adet; i++)
          Kullanici(
            adSoyad: 'Aday $i',
            ogrenciNo: 'a$i',
            eposta: 'aday$i@kampus360.edu.tr',
            sifre: '123456',
            rol: rolOgrenci,
            universiteDogrulama: dogrulamaOnayli,
            universiteId: 'kampus360-universitesi',
          ),
      ];
      kullanicilar.addAll(yeni);
      return yeni;
    }

    test('sınırdan sonra beğenilemez; 24 saat sonra yeniden açılır; geçmek serbesttir', () {
      DateTime saat = DateTime(2030, 1, 1, 10);
      eslesmeSaati = () => saat;
      List<Kullanici> yeni = kalabalikEkle(gunlukBegeniSiniri + 2);
      for (int i = 0; i < gunlukBegeniSiniri; i++) {
        begen(yeni[i].eposta, yapan: deniz);
      }
      expect(() => begen(yeni[gunlukBegeniSiniri].eposta, yapan: deniz), hataIcerir('sınırına'));
      // Zaten beğendiğin kişiyi tekrar beğenmek sınıra takılmaz
      begen(yeni[0].eposta, yapan: deniz);
      // Geçmek sınırsızdır
      gec(yeni[gunlukBegeniSiniri].eposta, yapan: deniz);
      saat = saat.add(const Duration(hours: 25));
      begen(yeni[gunlukBegeniSiniri + 1].eposta, yapan: deniz);
    });
  });

  group('Keşfet listesi ve filtreler', () {
    test('varsayılan yalnızca kendi üniversitem; "Tümü" başka üniversiteyi de getirir', () {
      expect(adlar(adaylar(izleyen: deniz)), ['Mert Aydın']);
      expect(
        adlar(adaylar(filtre: const KesfetFiltresi(sadeceUniversitem: false), izleyen: deniz)),
        unorderedEquals(['Mert Aydın', 'Ayşe Tekin']),
      );
    });

    test('kendin, yönetim hesabı, doğrulanmamışlar ve engellediklerin listede yok', () {
      List<String> hepsi = adlar(
        adaylar(filtre: const KesfetFiltresi(sadeceUniversitem: false), izleyen: deniz),
      );
      expect(hepsi, isNot(contains('Deniz Yaman')));
      expect(hepsi, isNot(contains('Öğrenci İşleri')));
      expect(hepsi, isNot(contains('Elif Kaya')));
      expect(hepsi, isNot(contains('Can Demir')));
      kullaniciyiEngelle(ayse.eposta, yapan: deniz);
      expect(
        adlar(adaylar(filtre: const KesfetFiltresi(sadeceUniversitem: false), izleyen: deniz)),
        ['Mert Aydın'],
      );
    });

    test('karar verdiğim kişiler tekrar önerilmez; beğendiğim de çıkar', () {
      begen(ayse.eposta, yapan: deniz);
      expect(
        adlar(adaylar(filtre: const KesfetFiltresi(sadeceUniversitem: false), izleyen: deniz)),
        ['Mert Aydın'],
      );
    });

    test('beni beğenen kişi listede normal bir aday gibi görünür (beğeni sızmaz)', () {
      // Mert, Deniz'i beğenmişti; Deniz'in listesinde Mert'in "seni beğendi" izi yoktur
      Aday a = adaylar(izleyen: deniz).single;
      expect(a.adSoyad, 'Mert Aydın');
      expect(a.uyum, 2); // yalnızca aynı üniversite puanı
    });

    test('sınıf, ilgi alanı, bölüm/fakülte ve ortak topluluk filtreleri', () {
      mert
        ..sinif = '3. sınıf'
        ..bolum = 'Bilgisayar Mühendisliği'
        ..fakulte = 'Mühendislik Fakültesi'
        ..ilgiAlanlari = ['Teknoloji', 'Spor'];
      expect(adlar(adaylar(filtre: const KesfetFiltresi(sinif: '3. sınıf'), izleyen: deniz)),
          ['Mert Aydın']);
      expect(adaylar(filtre: const KesfetFiltresi(sinif: '1. sınıf'), izleyen: deniz), isEmpty);
      expect(adlar(adaylar(filtre: const KesfetFiltresi(ilgiAlani: 'Spor'), izleyen: deniz)),
          ['Mert Aydın']);
      expect(adaylar(filtre: const KesfetFiltresi(ilgiAlani: 'Müzik'), izleyen: deniz), isEmpty);
      // Bölüm ya da fakülte adında geçen metin, büyük/küçük harfe duyarsız
      expect(adlar(adaylar(filtre: const KesfetFiltresi(bolumMetni: 'bilgisayar'), izleyen: deniz)),
          ['Mert Aydın']);
      expect(
          adlar(adaylar(filtre: const KesfetFiltresi(bolumMetni: 'MÜHENDİSLİK'), izleyen: deniz)),
          ['Mert Aydın']);
      expect(adaylar(filtre: const KesfetFiltresi(bolumMetni: 'tıp'), izleyen: deniz), isEmpty);
    });

    test('akademik bilgisini gizleyenin bölümü filtrede ve puanda yok sayılır', () {
      mert
        ..bolum = 'Bilgisayar Mühendisliği'
        ..sinif = '3. sınıf'
        ..akademikBilgiGoster = false;
      expect(
          adaylar(filtre: const KesfetFiltresi(bolumMetni: 'bilgisayar'), izleyen: deniz), isEmpty);
      expect(adaylar(filtre: const KesfetFiltresi(sinif: '3. sınıf'), izleyen: deniz), isEmpty);
      Aday a = adaylar(izleyen: deniz).single;
      expect(a.bolum, isEmpty);
      expect(a.sinif, isEmpty);
      expect(a.uyum, 2); // aynı bölüm/sınıf puanı yok
    });

    test(
        'uyum puanı: ortak ilgi +3, ortak topluluk +4, aynı bölüm +5, fakülte +2, sınıf +1, üni +2',
        () {
      mert
        ..ilgiAlanlari = ['Teknoloji', 'Gezi', 'Spor']
        ..bolum = 'Bilgisayar Mühendisliği'
        ..fakulte = 'Mühendislik Fakültesi'
        ..sinif = '3. sınıf';
      // Ortak topluluk: iki kişiyi de aynı kulübe üye yap
      Kulup kulup = kulupler.first;
      kulup.uyeler
        ..add(deniz.adSoyad)
        ..add(mert.adSoyad);
      addTearDown(() {
        kulup.uyeler
          ..remove(deniz.adSoyad)
          ..remove(mert.adSoyad);
      });
      Aday a = adaylar(izleyen: deniz).single;
      expect(a.ortakIlgiAlanlari, unorderedEquals(['Teknoloji', 'Gezi']));
      expect(a.ortakTopluluklar, contains(kulup.ad));
      int ortakKulupSayisi = a.ortakTopluluklar.length;
      expect(a.uyum, 2 * 3 + ortakKulupSayisi * 4 + 5 + 2 + 1 + 2);
    });

    test('ortak topluluk filtresi yalnızca ortak kulübü olanları getirir', () {
      KesfetFiltresi f = const KesfetFiltresi(sadeceOrtakTopluluk: true);
      int once = adaylar(filtre: f, izleyen: deniz).length;
      Kulup kulup = kulupler.first;
      kulup.uyeler
        ..add(deniz.adSoyad)
        ..add(mert.adSoyad);
      addTearDown(() {
        kulup.uyeler
          ..remove(deniz.adSoyad)
          ..remove(mert.adSoyad);
      });
      expect(adlar(adaylar(filtre: f, izleyen: deniz)), contains('Mert Aydın'));
      expect(adaylar(filtre: f, izleyen: deniz).length, greaterThanOrEqualTo(once));
    });

    test('puana göre sıralanır; eşitlikte ada göre', () {
      KesfetFiltresi tumu = const KesfetFiltresi(sadeceUniversitem: false);
      ayse.ilgiAlanlari = ['Teknoloji', 'Fotoğraf'];
      List<Aday> liste = adaylar(filtre: tumu, izleyen: deniz);
      expect(liste.first.adSoyad, 'Ayşe Tekin'); // 2 ortak ilgi = 6 puan > Mert'in 2 puanı
      for (int i = 1; i < liste.length; i++) {
        expect(liste[i - 1].uyum >= liste[i].uyum, isTrue);
      }
    });

    test('etkinSayi varsayılandan farklı ölçütleri sayar', () {
      expect(const KesfetFiltresi().etkinSayi, 0);
      expect(
        const KesfetFiltresi(
          sadeceUniversitem: false,
          sinif: '2. sınıf',
          ilgiAlani: 'Spor',
          bolumMetni: 'bilg',
          sadeceOrtakTopluluk: true,
        ).etkinSayi,
        5,
      );
      expect(const KesfetFiltresi(bolumMetni: '   ').etkinSayi, 0);
    });
  });

  group('E-posta değişince taşınır', () {
    test('tepkiler ve eşleşmeler yeni adrese geçer; çift sıralı kalır', () {
      final Kullanici d = deniz;
      int no = begen(mert.eposta, yapan: d).eslesme!.no;
      String eski = d.eposta;
      const String yeni = 'zzz.deniz@kampus360.edu.tr';
      profilBaglantilariniGuncelle(
        eskiEposta: eski,
        yeniEposta: yeni,
        eskiAd: d.adSoyad,
        yeniAd: d.adSoyad,
      );
      d.eposta = yeni;

      Eslesme e = eslesmeler.singleWhere((x) => x.no == no);
      expect(e.kimin(yeni), isTrue);
      expect(e.kimin(eski), isFalse);
      expect(e.birinciEposta.compareTo(e.ikinciEposta) <= 0, isTrue);
      expect(aktifEslesme(yeni, mert.eposta), isNotNull);
      expect(eslesmelerim(d).single.kisi.adSoyad, 'Mert Aydın');
      expect(tepkiler.any((t) => t.kimEposta == eski || t.kimeEposta == eski), isFalse);
      // Yeniden beğenmek ikinci eşleşme yaratmaz
      expect(begen(mert.eposta, yapan: d).eslesme!.no, no);
      expect(eslesmeler.where((x) => x.aktif), hasLength(1));
    });
  });
}
