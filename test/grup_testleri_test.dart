// GRUP KURAL TESTLERİ (Modül L, Faz 9)
// Grup oluşturma/düzenleme, açık-onaylı-özel katılma, davet ve başvuru, roller ve üye yönetimi,
// yasaklama, sahiplik devri, kapatma, grup gönderileri (akışta çıkmama, görünürlük, duyuru,
// sabitleme, moderasyon) ve e-posta taşıma.
//   Seed: 1 Flutter Çalışma Grubu (açık · sahip Mert · üye Deniz)
//         2 Yapay Zekâ Okuma Grubu (onaylı · sahip Deniz)
//         3 Mezunlarla Kariyer (özel · sahip Mert · Deniz davetli)
//         4 Erasmus Buluşması (açık · Yeşilvadi · sahip Ayşe)
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sosyal_tasima.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher hataIcerir(String parca) => throwsA(
      isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains(parca)),
    );

Grup get flutterGrubu => grupBul(1)!; // açık
Grup get yzGrubu => grupBul(2)!; // onaylı
Grup get kariyerGrubu => grupBul(3)!; // özel
Grup get erasmusGrubu => grupBul(4)!; // başka üniversite

// Kampüs360'ta doğrulanmış yapar (testten sonra kullanıcı verisi geri yüklenir)
void dogrulaKampus(Kullanici k) {
  k
    ..universiteDogrulama = dogrulamaOnayli
    ..universiteId = 'kampus360-universitesi'
    ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';
}

GrupBilgisi bilgi({
  String ad = 'Test Topluluğu',
  String aciklama = 'Deneme grubu',
  String kategori = 'Yazılım',
  String tur = grupAcik,
}) =>
    GrupBilgisi(ad: ad, aciklama: aciklama, kategori: kategori, tur: tur);

int _sayac = 0;
Gonderi paylas(Grup g, Kullanici k, {bool duyuru = false, String? metin}) => gonderiPaylas(
      GonderiBilgisi(
          metin: metin ?? 'Grup gönderisi ${_sayac++}', grupNo: g.no, grupDuyurusu: duyuru),
      yapan: k,
    );

Iterable<Bildirim> bildirimlerDe(Kullanici k, String kaynakOnEki) => bildirimler.where(
      (b) => (b.kaynak ?? '').startsWith(kaynakOnEki) && (b.alicilar?.contains(k.eposta) ?? false),
    );

int sahipSayisi(Grup g) => g.uyeler.where((u) => u.rol == grupRolSahip).length;

void main() {
  setUp(() => aktifKullanici = deniz);
  gonderiVerisiniKoru();

  group('Örnek veri', () {
    test('her grupta tam bir sahip vardır ve özel grup keşfedilemez', () {
      for (Grup g in gruplar) {
        expect(sahipSayisi(g), 1, reason: g.ad);
      }
      expect(flutterGrubu.sahipEposta, mert.eposta);
      expect(yzGrubu.sahipEposta, deniz.eposta);
      expect(grupKategorileri, hasLength(12));
      expect(kesfedilecekGruplar(), isNot(contains(kariyerGrubu)));
    });
  });

  group('Oluşturma', () {
    test('oluşturan sahip olur; üniversiteyi istemci değil sunucu belirler', () {
      Grup g = grupOlustur(bilgi(ad: 'Fotoğraf Yürüyüşleri', kategori: 'Sinema'), yapan: mert);
      expect(g.sahipEposta, mert.eposta);
      expect(g.universiteId, 'kampus360-universitesi');
      expect(g.uyeSayisi, 1);
      expect(g.aktif, isTrue);
      expect(gruplar.first, same(g));
      Grup e = grupOlustur(bilgi(ad: 'Erasmus Evleri', kategori: 'Erasmus'), yapan: ayse);
      expect(e.universiteId, 'yesilvadi-universitesi');
    });

    test('ad, açıklama, kategori ve tür doğrulanır', () {
      expect(() => grupOlustur(bilgi(ad: 'ab')), hataIcerir('en az $enAzGrupAdi'));
      expect(() => grupOlustur(bilgi(ad: ' ' * 10)), hataIcerir('en az'));
      expect(
        () => grupOlustur(bilgi(ad: 'a' * (enFazlaGrupAdi + 1))),
        hataIcerir('en fazla $enFazlaGrupAdi'),
      );
      expect(
        () => grupOlustur(bilgi(aciklama: 'a' * (enFazlaGrupAciklamasi + 1))),
        hataIcerir('Açıklama en fazla'),
      );
      expect(() => grupOlustur(bilgi(kategori: 'Uydurma')), hataIcerir('kategori'));
      expect(() => grupOlustur(bilgi(tur: 'gizli')), hataIcerir('grup türü'));
    });

    test('doğrulanmamış öğrenci, yönetim hesabı ve girişsiz kişi grup kuramaz', () {
      expect(() => grupOlustur(bilgi(), yapan: elif), hataIcerir('üniversiteni doğrulamalısın'));
      expect(() => grupOlustur(bilgi(), yapan: admin), hataIcerir('yönetimi hesabı'));
      aktifKullanici = null;
      expect(() => grupOlustur(bilgi()), hataIcerir('giriş'));
    });

    test('aynı üniversitede aynı ad (büyük/küçük harf ve Türkçe fark etmez) alınamaz', () {
      expect(
        () => grupOlustur(bilgi(ad: 'FLUTTER ÇALIŞMA GRUBU'), yapan: deniz),
        hataIcerir('zaten var'),
      );
      expect(
        () => grupOlustur(bilgi(ad: 'yapay zekâ okuma grubu'), yapan: mert),
        hataIcerir('zaten var'),
      );
      // Başka üniversitede aynı ad serbest
      grupOlustur(bilgi(ad: 'Flutter Çalışma Grubu'), yapan: ayse);
      // Kapatılan grubun adı yeniden kullanılabilir
      grubuKapat(yzGrubu, yapan: deniz);
      grupOlustur(bilgi(ad: 'Yapay Zekâ Okuma Grubu'), yapan: mert);
    });

    test('en fazla $enFazlaSahipOlunanGrup grubun sahibi olunabilir', () {
      for (int i = 0; i < enFazlaSahipOlunanGrup - 1; i++) {
        grupOlustur(bilgi(ad: 'Yeni Grup $i'), yapan: deniz); // Deniz zaten 1 grubun sahibi
      }
      expect(
        () => grupOlustur(bilgi(ad: 'Fazla Grup'), yapan: deniz),
        hataIcerir('fazla $enFazlaSahipOlunanGrup grubun sahibi'),
      );
    });

    test('en fazla $enFazlaUyeOlunanGrup gruba üye olunabilir', () {
      dogrulaKampus(elif);
      for (int i = 0; i < enFazlaUyeOlunanGrup; i++) {
        gruplar.add(
          Grup(
            no: yeniGrupNo(),
            ad: 'Dolgu $i',
            kategori: 'Spor',
            tur: grupAcik,
            universiteId: 'kampus360-universitesi',
            olusturma: DateTime(2030),
            uyeler: [
              GrupUyesi(eposta: mert.eposta, rol: grupRolSahip, katilma: DateTime(2030)),
              GrupUyesi(eposta: elif.eposta, katilma: DateTime(2030)),
            ],
          ),
        );
      }
      expect(() => grubaKatil(flutterGrubu, yapan: elif),
          hataIcerir('fazla $enFazlaUyeOlunanGrup gruba'));
      expect(() => grupOlustur(bilgi(ad: 'Yeni Bir Grup'), yapan: elif), hataIcerir('gruba üye'));
    });
  });

  group('Düzenleme', () {
    test('yalnızca sahip düzenler; moderatör ve üye düzenleyemez', () {
      expect(
        () => grubuDuzenle(flutterGrubu, bilgi(ad: 'Yeni Ad'), yapan: deniz),
        hataIcerir('yalnızca grup sahibi'),
      );
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      expect(
        () => grubuDuzenle(flutterGrubu, bilgi(ad: 'Yeni Ad'), yapan: deniz),
        hataIcerir('yalnızca grup sahibi'),
      );
      grubuDuzenle(
        flutterGrubu,
        bilgi(ad: 'Flutter ve Dart', aciklama: 'Yeni açıklama', kategori: 'Teknoloji'),
        yapan: mert,
      );
      expect(flutterGrubu.ad, 'Flutter ve Dart');
      expect(flutterGrubu.kategori, 'Teknoloji');
      expect(flutterGrubu.aciklama, 'Yeni açıklama');
      // Yetkisiz denemeler kayda geçer
      expect(
        alanIslemGecmisi(alanGrupModerasyonu).where((k) => k.yetkisiz).length,
        2,
      );
    });

    test('kendi adıyla kaydedebilir; başka grubun adını alamaz', () {
      grubuDuzenle(yzGrubu, bilgi(ad: yzGrubu.ad, tur: grupOnayli), yapan: deniz);
      expect(
        () => grubuDuzenle(yzGrubu, bilgi(ad: 'Flutter Çalışma Grubu', tur: grupOnayli),
            yapan: deniz),
        hataIcerir('zaten var'),
      );
    });

    test('bekleyen başvuru varken tür değişmez; açığa dönünce davetler temizlenir', () {
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif); // başvuru
      expect(
        () => grubuDuzenle(yzGrubu, bilgi(ad: yzGrubu.ad, tur: grupAcik), yapan: deniz),
        hataIcerir('bekleyen başvuruları'),
      );
      grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: false, yapan: deniz);
      grubuDuzenle(yzGrubu, bilgi(ad: yzGrubu.ad, tur: grupAcik), yapan: deniz);
      expect(yzGrubu.tur, grupAcik);

      expect(kariyerGrubu.davetler, isNotEmpty);
      grubuDuzenle(kariyerGrubu, bilgi(ad: kariyerGrubu.ad, tur: grupAcik), yapan: mert);
      expect(kariyerGrubu.davetler, isEmpty);
    });
  });

  group('Açık grup: katılma ve ayrılma', () {
    test('doğrulanmış öğrenci doğrudan katılır; ikinci kez katılamaz', () {
      dogrulaKampus(elif);
      expect(grubaKatil(flutterGrubu, yapan: elif), KatilmaSonucu.katildi);
      expect(grupUyesiMi(flutterGrubu, elif), isTrue);
      expect(grupUyeligi(flutterGrubu, elif.eposta)!.rol, grupRolUye);
      expect(() => grubaKatil(flutterGrubu, yapan: elif), hataIcerir('zaten üyesisin'));
    });

    test('doğrulanmamış, başka üniversiteden, yönetim ve girişsiz kişi katılamaz', () {
      expect(() => grubaKatil(flutterGrubu, yapan: elif), hataIcerir('doğrulamalısın'));
      expect(() => grubaKatil(flutterGrubu, yapan: ayse), hataIcerir('ulaşamıyorsun'));
      expect(() => grubaKatil(flutterGrubu, yapan: admin), hataIcerir('yönetimi hesabı'));
      aktifKullanici = null;
      expect(() => grubaKatil(flutterGrubu), hataIcerir('giriş'));
    });

    test('üye ayrılır; sahip ayrılamaz; üye olmayan ayrılamaz', () {
      gruptanAyril(flutterGrubu, yapan: deniz);
      expect(grupUyesiMi(flutterGrubu, deniz), isFalse);
      expect(() => gruptanAyril(flutterGrubu, yapan: deniz), hataIcerir('üyesi değilsin'));
      expect(() => gruptanAyril(flutterGrubu, yapan: mert), hataIcerir('sahibisin'));
      expect(flutterGrubu.sahipEposta, mert.eposta);
      // Açık gruba yeniden katılabilir
      expect(grubaKatil(flutterGrubu, yapan: deniz), KatilmaSonucu.katildi);
    });

    test('üye sınırı dolunca katılım reddedilir', () {
      dogrulaKampus(elif);
      while (flutterGrubu.uyeSayisi < enFazlaGrupUyesi) {
        flutterGrubu.uyeler
            .add(GrupUyesi(eposta: 'x${flutterGrubu.uyeSayisi}@a.b', katilma: DateTime(2030)));
      }
      expect(() => grubaKatil(flutterGrubu, yapan: elif), hataIcerir('üye sınırına'));
    });
  });

  group('Onaylı grup: başvuru', () {
    test('başvuru bekler; yöneticiler bildirim alır; tekrar başvurulamaz', () {
      dogrulaKampus(elif);
      expect(grubaKatil(yzGrubu, yapan: elif), KatilmaSonucu.basvuruldu);
      expect(grupUyesiMi(yzGrubu, elif), isFalse);
      expect(bekleyenGrupIstegi(yzGrubu, elif), isNotNull);
      expect(() => grubaKatil(yzGrubu, yapan: elif), hataIcerir('zaten inceleniyor'));
      expect(bildirimlerDe(deniz, 'grupistek:2'), hasLength(1));
      expect(bildirimlerDe(mert, 'grupistek:2'), isEmpty); // Mert bu grubun yöneticisi değil
    });

    test('kabul: üye olur ve bildirim alır; red: üye olmaz, yeniden başvurabilir', () {
      dogrulaKampus(elif);
      dogrulaKampus(can);
      grubaKatil(yzGrubu, yapan: elif);
      grubaKatil(yzGrubu, yapan: can);
      grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: true, yapan: deniz);
      grupBasvurusunuSonuclandir(yzGrubu, can.eposta, onayla: false, yapan: deniz);
      expect(grupUyesiMi(yzGrubu, elif), isTrue);
      expect(grupUyesiMi(yzGrubu, can), isFalse);
      expect(yzGrubu.istekler, isEmpty);
      expect(bildirimlerDe(elif, 'grupsonuc:2').single.aciklama, contains('kabul edildi'));
      expect(bildirimlerDe(can, 'grupsonuc:2').single.aciklama, contains('kabul edilmedi'));
      expect(bildirimlerDe(deniz, 'grupistek:2'), isEmpty); // karar sonrası bildirim kalkar
      expect(grubaKatil(yzGrubu, yapan: can), KatilmaSonucu.basvuruldu);
      expect(
        () => grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: true, yapan: deniz),
        hataIcerir('artık yok'),
      );
    });

    test('yalnızca sahip ve moderatör sonuçlandırır', () {
      dogrulaKampus(elif);
      dogrulaKampus(can);
      grubaKatil(yzGrubu, yapan: can);
      expect(
        () => grupBasvurusunuSonuclandir(yzGrubu, can.eposta, onayla: true, yapan: mert),
        hataIcerir('yalnızca grup sahibi'),
      );
      expect(
        () => grupBasvurusunuSonuclandir(yzGrubu, can.eposta, onayla: true, yapan: elif),
        hataIcerir('yalnızca grup sahibi'),
      );
      grubaKatil(yzGrubu, yapan: elif);
      grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: true, yapan: deniz);
      grupRoluDegistir(yzGrubu, elif.eposta, grupRolModerator, yapan: deniz);
      grupBasvurusunuSonuclandir(yzGrubu, can.eposta, onayla: true, yapan: elif); // moderatör
      expect(grupUyesiMi(yzGrubu, can), isTrue);
    });

    test('başvuru geri çekilir; başvuran artık doğrulamasını yitirdiyse onaylanamaz', () {
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      grupBasvurusunuGeriCek(yzGrubu, yapan: elif);
      expect(yzGrubu.istekler, isEmpty);
      expect(bildirimlerDe(deniz, 'grupistek:2'), isEmpty);
      expect(
          () => grupBasvurusunuGeriCek(yzGrubu, yapan: elif), hataIcerir('Bekleyen başvurun yok'));

      grubaKatil(yzGrubu, yapan: elif);
      elif.universiteDogrulama = dogrulamaYok;
      expect(
        () => grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: true, yapan: deniz),
        hataIcerir('artık bu gruba katılamaz'),
      );
      expect(yzGrubu.istekler, isEmpty);
    });
  });

  group('Özel grup: yalnızca davetle', () {
    test('davetsiz kişi grubu göremez ve girişte aynı genel hatayı alır', () {
      dogrulaKampus(elif);
      expect(grupGorunurMu(kariyerGrubu, elif), isFalse);
      expect(() => grubaKatil(kariyerGrubu, yapan: elif), hataIcerir('Bu gruba ulaşamıyorsun'));
      // Olmayan grupla aynı yanıt: grubun varlığı sızmaz
      expect(
        () => grubaKatil(
          Grup(
            no: 999,
            ad: 'Yok',
            kategori: 'Spor',
            tur: grupAcik,
            universiteId: 'baska',
            olusturma: DateTime(2030),
          ),
          yapan: elif,
        ),
        hataIcerir('Bu gruba ulaşamıyorsun'),
      );
      expect(kesfedilecekGruplar(izleyen: elif), isNot(contains(kariyerGrubu)));
      expect(kesfedilecekGruplar(izleyen: deniz), isNot(contains(kariyerGrubu)));
      expect(() => grupGonderileri(kariyerGrubu, izleyen: elif), hataIcerir('ulaşamıyorsun'));
    });

    test('davetli kişi grubu görür ve kabul edince üye olur; davet tükenir', () {
      expect(grupGorunurMu(kariyerGrubu, deniz), isTrue);
      expect(grupDavetlerim(deniz), [kariyerGrubu]);
      expect(grubaKatil(kariyerGrubu, yapan: deniz), KatilmaSonucu.katildi);
      expect(grupUyesiMi(kariyerGrubu, deniz), isTrue);
      expect(kariyerGrubu.davetler, isEmpty);
      expect(grupDavetlerim(deniz), isEmpty);
    });

    test('davet reddedilince grup yine görünmez olur', () {
      grupDavetiniReddet(kariyerGrubu, yapan: deniz);
      expect(grupGorunurMu(kariyerGrubu, deniz), isFalse);
      expect(() => grupDavetiniReddet(kariyerGrubu, yapan: deniz), hataIcerir('davetin yok'));
    });
  });

  group('Davet etme', () {
    test('yönetici aynı üniversiteden birini davet eder; bildirim gider', () {
      dogrulaKampus(elif);
      grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert);
      expect(bekleyenGrupDaveti(flutterGrubu, elif), isNotNull);
      expect(bildirimlerDe(elif, 'grupdavet:1').single.aciklama, contains('Flutter Çalışma Grubu'));
      expect(() => grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert),
          hataIcerir('zaten davet'));
      expect(grubaKatil(flutterGrubu, yapan: elif), KatilmaSonucu.katildi);
      expect(flutterGrubu.davetler, isEmpty);
      expect(() => grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert),
          hataIcerir('zaten grubun üyesi'));
    });

    test('davet edilemeyenler aynı hatayı alır: başka üniversite, yönetim, engelli, yasaklı', () {
      dogrulaKampus(elif);
      for (Kullanici hedef in [ayse, admin, can]) {
        expect(
          () => grupKisiyiDavetEt(flutterGrubu, hedef.eposta, yapan: mert),
          hataIcerir('Bu kişiyi davet edemezsin'),
          reason: hedef.adSoyad,
        );
      }
      kullaniciyiEngelle(elif.eposta, yapan: mert);
      expect(
        () => grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert),
        hataIcerir('Bu kişiyi davet edemezsin'),
      );
      expect(
        () => grupKisiyiDavetEt(flutterGrubu, 'yok@kampus360.edu.tr', yapan: mert),
        hataIcerir('Bu kişiyi davet edemezsin'),
      );
    });

    test('üye ve davet edilmemiş yönetici olmayanlar davet edemez', () {
      dogrulaKampus(elif);
      expect(
        () => grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: deniz),
        hataIcerir('yalnızca grup sahibi'),
      );
      expect(() => davetEdilebilirKisiler(flutterGrubu, yapan: deniz),
          hataIcerir('yalnızca grup sahibi'));
    });

    test('davet listesi üyeleri, yasaklıları, davetlileri ve engelleri dışarıda bırakır', () {
      dogrulaKampus(elif);
      dogrulaKampus(can);
      List<String> liste() =>
          [for (Kullanici k in davetEdilebilirKisiler(flutterGrubu, yapan: mert)) k.eposta];
      expect(liste(), containsAll([elif.eposta, can.eposta]));
      expect(liste(), isNot(contains(deniz.eposta))); // üye
      expect(liste(), isNot(contains(mert.eposta)));
      expect(liste(), isNot(contains(ayse.eposta))); // başka üniversite
      expect(liste(), isNot(contains(admin.eposta)));
      grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert);
      expect(liste(), isNot(contains(elif.eposta)));
      grubaKatil(flutterGrubu, yapan: can);
      grupUyesiniCikar(flutterGrubu, can.eposta, yasakla: true, yapan: mert);
      expect(liste(), isNot(contains(can.eposta)));
      expect(davetEdilebilirKisiler(flutterGrubu, arama: 'Elif', yapan: mert), isEmpty);
    });

    test('davet geri alınır; bildirimi de kalkar; bekleyen davet sayısı sınırlıdır', () {
      dogrulaKampus(elif);
      grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert);
      grupDavetiniGeriAl(flutterGrubu, elif.eposta, yapan: mert);
      expect(flutterGrubu.davetler, isEmpty);
      expect(bildirimlerDe(elif, 'grupdavet:1'), isEmpty);

      for (int i = 0; i < enFazlaBekleyenDavet; i++) {
        flutterGrubu.davetler.add(
          GrupDavet(
              eposta: 'k$i@kampus360.edu.tr', davetEdenEposta: mert.eposta, zaman: DateTime(2030)),
        );
      }
      expect(() => grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert),
          hataIcerir('bekleyen davet'));
    });
  });

  group('Roller ve üye yönetimi', () {
    setUp(() {
      dogrulaKampus(elif);
      dogrulaKampus(can);
      grubaKatil(flutterGrubu, yapan: elif);
      grubaKatil(flutterGrubu, yapan: can);
    });

    test('sahip moderatör atar ve alır; sınır ve geçersiz rol denetlenir', () {
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      expect(grupYoneticisiMi(flutterGrubu, deniz), isTrue);
      expect(grupSahibiMi(flutterGrubu, deniz), isFalse);
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolUye, yapan: mert);
      expect(grupYoneticisiMi(flutterGrubu, deniz), isFalse);
      expect(() => grupRoluDegistir(flutterGrubu, deniz.eposta, 'sahip', yapan: mert),
          hataIcerir('Geçerli bir rol'));
      expect(() => grupRoluDegistir(flutterGrubu, mert.eposta, grupRolUye, yapan: mert),
          hataIcerir('Sahibin rolü'));
      expect(
        () => grupRoluDegistir(flutterGrubu, 'yok@kampus360.edu.tr', grupRolModerator, yapan: mert),
        hataIcerir('artık grubun üyesi değil'),
      );
      // Sınır
      for (int i = 0; i < enFazlaModerator; i++) {
        flutterGrubu.uyeler.add(
          GrupUyesi(eposta: 'm$i@a.b', rol: grupRolModerator, katilma: DateTime(2030)),
        );
      }
      expect(
        () => grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert),
        hataIcerir('En fazla $enFazlaModerator moderatör'),
      );
    });

    test('moderatör ve üye rol değiştiremez; denemeler kayda geçer', () {
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      expect(() => grupRoluDegistir(flutterGrubu, elif.eposta, grupRolModerator, yapan: deniz),
          hataIcerir('yalnızca grup sahibi'));
      expect(() => grupRoluDegistir(flutterGrubu, elif.eposta, grupRolModerator, yapan: can),
          hataIcerir('yalnızca grup sahibi'));
      expect(alanIslemGecmisi(alanGrupModerasyonu).where((k) => k.yetkisiz), hasLength(2));
    });

    test('sahip herkesi çıkarır; moderatör yalnızca sıradan üyeyi çıkarır', () {
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      grupRoluDegistir(flutterGrubu, can.eposta, grupRolModerator, yapan: mert);
      // moderatör → moderatör ve sahip: olmaz
      expect(() => grupUyesiniCikar(flutterGrubu, can.eposta, yapan: deniz),
          hataIcerir('bu işlemi yapamazsın'));
      expect(() => grupUyesiniCikar(flutterGrubu, mert.eposta, yapan: deniz),
          hataIcerir('bu işlemi yapamazsın'));
      expect(() => grupUyesiniCikar(flutterGrubu, deniz.eposta, yapan: deniz),
          hataIcerir('bu işlemi yapamazsın'));
      // moderatör → üye: olur
      grupUyesiniCikar(flutterGrubu, elif.eposta, yapan: deniz);
      expect(grupUyesiMi(flutterGrubu, elif), isFalse);
      // sahip → moderatör: olur
      grupUyesiniCikar(flutterGrubu, can.eposta, yapan: mert);
      expect(grupUyesiMi(flutterGrubu, can), isFalse);
      expect(() => grupUyesiniCikar(flutterGrubu, can.eposta, yapan: mert),
          hataIcerir('artık grubun üyesi değil'));
      expect(sahipSayisi(flutterGrubu), 1);
      // Üyeler çıkarma yapamaz
      expect(() => grupUyesiniCikar(flutterGrubu, deniz.eposta, yapan: elif),
          hataIcerir('yalnızca grup sahibi'));
    });

    test('yasaklanan yeniden katılamaz, grubu göremez; yasak kaldırılınca katılır', () {
      grupUyesiniCikar(flutterGrubu, elif.eposta, yasakla: true, yapan: mert);
      expect(flutterGrubu.yasaklilar, contains(elif.eposta));
      expect(grupGorunurMu(flutterGrubu, elif), isFalse);
      expect(grupIcerigiGorunurMu(flutterGrubu.no, elif), isFalse);
      expect(() => grubaKatil(flutterGrubu, yapan: elif), hataIcerir('ulaşamıyorsun'));
      expect(grupYasaklilari(flutterGrubu, yapan: mert).map((k) => k.eposta), [elif.eposta]);
      expect(() => grupYasaklilari(flutterGrubu, yapan: deniz), hataIcerir('yalnızca grup sahibi'));
      expect(() => grupYasaginiKaldir(flutterGrubu, can.eposta, yapan: mert),
          hataIcerir('yasaklı değil'));
      grupYasaginiKaldir(flutterGrubu, elif.eposta, yapan: mert);
      expect(grubaKatil(flutterGrubu, yapan: elif), KatilmaSonucu.katildi);
    });

    test('çıkarma, yasaklama ve rol değişimi denetim kaydına yazılır', () {
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      grupUyesiniCikar(flutterGrubu, elif.eposta, yapan: mert);
      grupUyesiniCikar(flutterGrubu, can.eposta, yasakla: true, yapan: deniz);
      List<String> islemler = [for (IslemKaydi k in alanIslemGecmisi(alanGrupModerasyonu)) k.islem];
      expect(
        islemler,
        containsAll([islemGrupRoluDegisti, islemGrupUyesiCikarildi, islemGrupUyesiYasaklandi]),
      );
      expect(
          alanIslemGecmisi(alanGrupModerasyonu).first.ayrinti, contains('Flutter Çalışma Grubu'));
    });

    test('sahiplik devri: yeni sahip olur, eski sahip moderatör kalır; tek sahip korunur', () {
      grupSahipliginiDevret(flutterGrubu, deniz.eposta, yapan: mert);
      expect(flutterGrubu.sahipEposta, deniz.eposta);
      expect(grupUyeligi(flutterGrubu, mert.eposta)!.rol, grupRolModerator);
      expect(sahipSayisi(flutterGrubu), 1);
      // Eski sahip artık devredemez, düzenleyemez, kapatamaz
      expect(() => grupSahipliginiDevret(flutterGrubu, elif.eposta, yapan: mert),
          hataIcerir('yalnızca grup sahibi'));
      expect(() => grubuKapat(flutterGrubu, yapan: mert), hataIcerir('yalnızca grup sahibi'));
      // Yeni sahip ayrılamaz
      expect(() => gruptanAyril(flutterGrubu, yapan: deniz), hataIcerir('sahibisin'));
      // Eski sahip artık ayrılabilir
      gruptanAyril(flutterGrubu, yapan: mert);
      expect(sahipSayisi(flutterGrubu), 1);
    });

    test('sahiplik üye olmayana, kendine ya da sınırı dolmuş kişiye devredilemez', () {
      expect(() => grupSahipliginiDevret(flutterGrubu, ayse.eposta, yapan: mert),
          hataIcerir('artık grubun üyesi değil'));
      expect(() => grupSahipliginiDevret(flutterGrubu, mert.eposta, yapan: mert),
          hataIcerir('Zaten grubun sahibisin'));
      for (int i = 0; i < enFazlaSahipOlunanGrup; i++) {
        grupOlustur(bilgi(ad: 'Elif Grubu $i'), yapan: elif);
      }
      expect(() => grupSahipliginiDevret(flutterGrubu, elif.eposta, yapan: mert),
          hataIcerir('devralamaz'));
      expect(flutterGrubu.sahipEposta, mert.eposta);
    });

    test('üye listesi yalnızca üyelere açık, sıralı ve engel olan kişileri gizler', () {
      grupRoluDegistir(flutterGrubu, can.eposta, grupRolModerator, yapan: mert);
      List<GrupUyesi> liste = grupUyeleri(flutterGrubu, izleyen: deniz);
      expect(liste.map((u) => u.rol).take(2), [grupRolSahip, grupRolModerator]);
      expect(liste, hasLength(4));
      kullaniciyiEngelle(elif.eposta, yapan: deniz);
      expect(grupUyeleri(flutterGrubu, izleyen: deniz).map((u) => u.eposta),
          isNot(contains(elif.eposta)));
      expect(() => grupUyeleri(flutterGrubu, izleyen: ayse), hataIcerir('yalnızca grubun üyeleri'));
      expect(() => grupUyeleri(yzGrubu, izleyen: mert), hataIcerir('yalnızca grubun üyeleri'));
      expect(grupUyeleri(flutterGrubu, izleyen: admin), isNotEmpty);
    });
  });

  group('Kapatma', () {
    test('sahip kapatır: grup ve içeriği yönetim dışında kimseye görünmez', () {
      Gonderi g = paylas(yzGrubu, deniz);
      grubuKapat(yzGrubu, yapan: deniz);
      expect(yzGrubu.aktif, isFalse);
      expect(grupGorunurMu(yzGrubu, deniz), isFalse);
      expect(grupGorunurMu(yzGrubu, admin), isTrue);
      expect(gonderiGorunurMu(g, deniz), isFalse);
      expect(gonderiGorunurMu(g, admin), isTrue);
      expect(gruplarim(deniz), isNot(contains(yzGrubu)));
      expect(kesfedilecekGruplar(izleyen: elif), isNot(contains(yzGrubu)));
      expect(() => paylas(yzGrubu, deniz), hataIcerir('artık yok'));
      expect(() => grubaKatil(yzGrubu, yapan: deniz), hataIcerir('ulaşamıyorsun'));
    });

    test('yönetim gerekçeyle kapatır ve bu kayda geçer; moderatör kapatamaz', () {
      expect(() => grubuKapat(flutterGrubu, yapan: admin), hataIcerir('gerekçe'));
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      expect(() => grubuKapat(flutterGrubu, yapan: deniz), hataIcerir('yalnızca grup sahibi'));
      grubuKapat(flutterGrubu, neden: 'Kurallara aykırı içerik', yapan: admin);
      expect(flutterGrubu.aktif, isFalse);
      expect(flutterGrubu.kapatmaNedeni, 'Kurallara aykırı içerik');
      expect(
        alanIslemGecmisi(alanGrupModerasyonu).first.islem,
        islemGrupKapatildi,
      );
      expect(
          alanIslemGecmisi(alanGrupModerasyonu).first.ayrinti, contains('Kurallara aykırı içerik'));
    });

    test('kapanan grupta bekleyen başvuru ve davetler temizlenir', () {
      grubuKapat(kariyerGrubu, yapan: mert);
      expect(kariyerGrubu.davetler, isEmpty);
      expect(grupDavetlerim(deniz), isEmpty);
    });
  });

  group('Listeler', () {
    test('keşfet: yalnızca kendi üniversitem, üye olmadığım açık ve onaylı gruplar', () {
      expect(kesfedilecekGruplar(izleyen: deniz), isEmpty); // hepsine üye ya da erişimsiz
      dogrulaKampus(elif);
      List<Grup> elifinki = kesfedilecekGruplar(izleyen: elif);
      expect(elifinki, containsAll([flutterGrubu, yzGrubu]));
      expect(elifinki, isNot(contains(kariyerGrubu)));
      expect(elifinki, isNot(contains(erasmusGrubu))); // başka üniversite
      expect(kesfedilecekGruplar(izleyen: ayse), isEmpty); // kendi grubunun sahibi
      expect(kesfedilecekGruplar(izleyen: admin), isNotEmpty); // yönetim görebilir
    });

    test('keşfet: arama ve kategori süzgeci', () {
      dogrulaKampus(elif);
      expect(kesfedilecekGruplar(izleyen: elif, arama: 'flutter'), [flutterGrubu]);
      expect(kesfedilecekGruplar(izleyen: elif, arama: 'makale'), [yzGrubu]);
      expect(kesfedilecekGruplar(izleyen: elif, kategori: 'Yapay zekâ'), [yzGrubu]);
      expect(kesfedilecekGruplar(izleyen: elif, arama: 'yok böyle bir şey'), isEmpty);
    });

    test('gruplarım: sahip olduklarım başta; kapalılar çıkmaz; bekleyen başvurularım ayrı', () {
      expect(gruplarim(deniz), [yzGrubu, flutterGrubu]);
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      expect(bekleyenGrupBasvurularim(elif), [yzGrubu]);
      expect(gruplarim(elif), isEmpty);
    });
  });

  group('Grup gönderileri', () {
    test('akışta, aramada ve profilde çıkmaz; yalnızca grup sayfasında görünür', () {
      Gonderi g = paylas(flutterGrubu, deniz, metin: 'Sadece grup için özel bir yazı #gruponly');
      expect(g.grupNo, flutterGrubu.no);
      expect(g.anonim, isFalse);
      expect(grupGonderileri(flutterGrubu, izleyen: deniz), contains(g));
      for (String sekme in [
        akisSanaOzel,
        akisUniversitem,
        akisTakip,
        akisYakinKampusler,
        akisPopuler,
        akisEnYeniler
      ]) {
        for (Kullanici k in [deniz, mert]) {
          GonderiSayfasi s = gonderiAkisi(sekme, izleyen: k, adet: 100);
          expect(s.gonderiler.where((x) => x.grupNo != null), isEmpty,
              reason: '$sekme ${k.adSoyad}');
        }
      }
      expect(gonderiAkisi(akisEnYeniler, arama: '#gruponly', izleyen: deniz).gonderiler, isEmpty);
      expect(
          kisininGonderileri(deniz.eposta, izleyen: mert).where((x) => x.grupNo != null), isEmpty);
      expect(kisiProfiliGetir(deniz.eposta, izleyen: mert).gonderiSayisi,
          kisininGonderileri(deniz.eposta, izleyen: mert).length);
    });

    test('üye olmayan paylaşamaz; üye de olsa başka üniversitenin grubunda paylaşamaz', () {
      dogrulaKampus(elif);
      expect(() => paylas(flutterGrubu, elif), hataIcerir('üye olmalısın'));
      expect(() => paylas(yzGrubu, mert), hataIcerir('üye olmalısın'));
      expect(() => paylas(erasmusGrubu, deniz), hataIcerir('üye olmalısın'));
      // Üyelik kaydı olsa bile üniversite uyuşmazsa reddedilir
      erasmusGrubu.uyeler.add(GrupUyesi(eposta: deniz.eposta, katilma: DateTime(2030)));
      expect(() => paylas(erasmusGrubu, deniz), hataIcerir('başka bir üniversiteye'));
    });

    test('anonim grup gönderisi, grupsuz duyuru ve olmayan grup reddedilir', () {
      expect(
        () => gonderiPaylas(
          GonderiBilgisi(metin: 'x', grupNo: 1, anonim: true),
          yapan: deniz,
        ),
        hataIcerir('anonim paylaşılamaz'),
      );
      expect(
        () => gonderiPaylas(const GonderiBilgisi(metin: 'x', grupDuyurusu: true), yapan: deniz),
        hataIcerir('yalnızca bir grupta'),
      );
      expect(
        () => gonderiPaylas(const GonderiBilgisi(metin: 'x', grupNo: 999), yapan: deniz),
        hataIcerir('artık yok'),
      );
      expect(() => paylas(flutterGrubu, admin), hataIcerir('yönetimi hesabıyla'));
    });

    test('açık grubu aynı üniversiteden biri okur ama etkileşime giremez', () {
      dogrulaKampus(elif);
      Gonderi g = paylas(flutterGrubu, deniz);
      expect(gonderiGorunurMu(g, elif), isTrue);
      expect(grupGonderileri(flutterGrubu, izleyen: elif), contains(g));
      expect(() => begeniyiDegistir(g, yapan: elif), hataIcerir('gruba katılmalısın'));
      expect(() => yorumYap(g, 'Merhaba', yapan: elif), hataIcerir('gruba katılmalısın'));
      expect(() => kaydetmeyiDegistir(g, yapan: elif), hataIcerir('gruba katılmalısın'));
      // Başka üniversite hiç göremez
      expect(gonderiGorunurMu(g, ayse), isFalse);
      // Katılınca etkileşim açılır
      grubaKatil(flutterGrubu, yapan: elif);
      expect(begeniyiDegistir(g, yapan: elif), isTrue);
      yorumYap(g, 'Merhaba', yapan: elif);
      expect(kaydetmeyiDegistir(g, yapan: elif), isTrue);
    });

    test('onaylı ve özel grubun içeriği üye olmayana görünmez, okunamaz, şikâyet edilemez', () {
      Gonderi g = paylas(yzGrubu, deniz);
      expect(gonderiGorunurMu(g, mert), isFalse);
      expect(() => grupGonderileri(yzGrubu, izleyen: mert), hataIcerir('ulaşamıyorsun'));
      expect(() => begeniyiDegistir(g, yapan: mert), hataIcerir('ulaşamıyorsun'));
      expect(
        () => sikayetEt(hedefGonderi, g.id, 'Spam', yapan: mert),
        throwsA(isA<YetkiHatasi>()),
      );
      // Yönetim görür
      expect(gonderiGorunurMu(g, admin), isTrue);
      // Kaydedilenlerde de çıkmaz: kaydettikten sonra gruptan ayrılan göremez
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: true, yapan: deniz);
      kaydetmeyiDegistir(g, yapan: elif);
      expect(kaydedilenGonderiler(elif), contains(g));
      gruptanAyril(yzGrubu, yapan: elif);
      expect(kaydedilenGonderiler(elif), isNot(contains(g)));
    });

    test('üyelikten ayrılan ya da atılan, kendi gönderisini bile göremez ve düzenleyemez', () {
      Gonderi g = paylas(yzGrubu, deniz);
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      grupBasvurusunuSonuclandir(yzGrubu, elif.eposta, onayla: true, yapan: deniz);
      Gonderi elifin = paylas(yzGrubu, elif);
      grupUyesiniCikar(yzGrubu, elif.eposta, yapan: deniz);
      expect(gonderiGorunurMu(elifin, elif), isFalse);
      expect(gonderiGorunurMu(g, elif), isFalse);
      expect(
        () => gonderiyiDuzenle(elifin, GonderiBilgisi(metin: 'Yeni metin', grupNo: yzGrubu.no),
            yapan: elif),
        hataIcerir('üye olmalısın'),
      );
    });

    test('yasaklı kişi açık grubun gönderilerini de göremez', () {
      dogrulaKampus(elif);
      Gonderi g = paylas(flutterGrubu, deniz);
      expect(gonderiGorunurMu(g, elif), isTrue);
      flutterGrubu.yasaklilar.add(elif.eposta);
      expect(gonderiGorunurMu(g, elif), isFalse);
      expect(() => grupGonderileri(flutterGrubu, izleyen: elif), hataIcerir('ulaşamıyorsun'));
    });

    test('grup gönderisi düzenlenebilir; görünürlük ve duyuru bilgisi sabit kalır', () {
      Gonderi g = paylas(flutterGrubu, deniz);
      gonderiyiDuzenle(
        g,
        GonderiBilgisi(metin: 'Düzenlendi', gorunurluk: gorunurlukHerkes, grupNo: flutterGrubu.no),
        yapan: deniz,
      );
      expect(g.metin, 'Düzenlendi');
      expect(g.gorunurluk, gorunurlukUniversite);
      expect(g.grupNo, flutterGrubu.no);
      expect(g.grupDuyurusu, isFalse);
    });
  });

  group('Duyurular ve sabit gönderiler', () {
    test('duyuruyu yalnızca sahip ve moderatör yayımlar; üyelere bildirim gider', () {
      expect(() => paylas(flutterGrubu, deniz, duyuru: true),
          hataIcerir('yalnızca sahip ve moderatör'));
      Gonderi d = paylas(flutterGrubu, mert, duyuru: true, metin: 'Yarın 18:00 toplantı');
      expect(d.grupDuyurusu, isTrue);
      expect(bildirimlerDe(deniz, 'grupduyuru:${d.id}'), hasLength(1));
      expect(bildirimlerDe(mert, 'grupduyuru:${d.id}'), isEmpty); // yazara gitmez
      expect(
          bildirimlerDe(deniz, 'grupduyuru:${d.id}').single.aciklama, isNot(contains('toplantı')));
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      expect(paylas(flutterGrubu, deniz, duyuru: true).grupDuyurusu, isTrue);
    });

    test('moderatör sabitler; üye sabitleyemez; en fazla $enFazlaSabitGonderi sabit olur', () {
      List<Gonderi> yazilar = [for (int i = 0; i < 5; i++) paylas(flutterGrubu, deniz)];
      expect(() => gonderiSabitlemeyiDegistir(flutterGrubu, yazilar[0], yapan: deniz),
          hataIcerir('yalnızca grup sahibi'));
      int baslangic = flutterGrubu.sabitGonderiler.length; // örnek veride 1 sabit duyuru var
      expect(baslangic, 1);
      expect(gonderiSabitlemeyiDegistir(flutterGrubu, yazilar[0], yapan: mert), isTrue);
      expect(gonderiSabitlemeyiDegistir(flutterGrubu, yazilar[1], yapan: mert), isTrue);
      expect(
        () => gonderiSabitlemeyiDegistir(flutterGrubu, yazilar[2], yapan: mert),
        hataIcerir('En fazla $enFazlaSabitGonderi'),
      );
      expect(grupSabitGonderileri(flutterGrubu, izleyen: deniz).first,
          yazilar[1]); // en yeni sabit başta
      expect(gonderiSabitlemeyiDegistir(flutterGrubu, yazilar[0], yapan: mert), isFalse);
      expect(gonderiSabitMi(flutterGrubu, yazilar[0]), isFalse);
    });

    test('başka grubun ve silinmiş gönderi sabitlenemez; silinen sabit listeden düşer', () {
      Gonderi baska = paylas(yzGrubu, deniz);
      expect(() => gonderiSabitlemeyiDegistir(flutterGrubu, baska, yapan: mert),
          hataIcerir('sabitlenemez'));
      expect(
        () => gonderiSabitlemeyiDegistir(flutterGrubu, gonderiBulMetinle('Flutter Atölyesi için'),
            yapan: mert),
        hataIcerir('sabitlenemez'),
      );
      Gonderi g = paylas(flutterGrubu, deniz);
      gonderiSabitlemeyiDegistir(flutterGrubu, g, yapan: mert);
      gonderiyiSil(g, yapan: deniz);
      expect(grupSabitGonderileri(flutterGrubu, izleyen: deniz), isNot(contains(g)));
      expect(() => gonderiSabitlemeyiDegistir(flutterGrubu, g, yapan: mert),
          hataIcerir('sabitlenemez'));
    });
  });

  group('Grup moderasyonu', () {
    late Gonderi denizinki;
    late Gonderi mertinki;

    setUp(() {
      dogrulaKampus(elif);
      grubaKatil(flutterGrubu, yapan: elif);
      grupRoluDegistir(flutterGrubu, deniz.eposta, grupRolModerator, yapan: mert);
      denizinki = paylas(flutterGrubu, deniz);
      mertinki = paylas(flutterGrubu, mert);
    });

    test('sahip herkesin, moderatör yalnızca üyelerin gönderisini kaldırır; kayda geçer', () {
      Gonderi elifinki = paylas(flutterGrubu, elif);
      gonderiyiSil(elifinki, yapan: deniz); // moderatör → üye
      expect(elifinki.durum, gonderiSilindi);
      expect(alanIslemGecmisi(alanGrupModerasyonu).first.islem, islemGrupGonderisiKaldirildi);
      expect(() => gonderiyiSil(mertinki, yapan: deniz), hataIcerir('Yalnızca kendi gönderini'));
      expect(mertinki.durum, gonderiAktif);
      Gonderi baskasi = paylas(flutterGrubu, elif);
      expect(() => gonderiyiSil(baskasi, yapan: can), hataIcerir('Yalnızca kendi gönderini'));
      gonderiyiSil(denizinki, yapan: mert); // sahip → moderatör
      expect(denizinki.durum, gonderiSilindi);
    });

    test('grup yöneticisi başka gruptaki içeriğe karışamaz', () {
      Gonderi yz = paylas(yzGrubu, deniz);
      expect(() => gonderiyiSil(yz, yapan: mert), hataIcerir('Yalnızca kendi gönderini'));
      expect(yz.durum, gonderiAktif);
    });

    test('yorumu yazarı, sahip ve yetkili moderatör kaldırır; üye başkasınınkini kaldıramaz', () {
      GonderiYorumu elifinYorumu = yorumYap(mertinki, 'Elif yorumu', yapan: elif);
      GonderiYorumu mertinYorumu = yorumYap(mertinki, 'Mert yorumu', yapan: mert);
      expect(yorumuKaldirabilirMi(elifinYorumu, deniz), isTrue); // moderatör → üye yorumu
      expect(yorumuKaldirabilirMi(mertinYorumu, deniz), isFalse);
      expect(yorumuKaldirabilirMi(mertinYorumu, elif), isFalse);
      expect(yorumuKaldirabilirMi(elifinYorumu, mert), isTrue); // sahip
      yorumuSil(elifinYorumu, yapan: deniz);
      expect(elifinYorumu.durum, gonderiSilindi);
      expect(() => yorumuSil(mertinYorumu, yapan: elif), hataIcerir('yetkin yok'));
    });

    test('şikâyet edilen grup gönderisi incelemeye alınır; yönetim geri açar', () {
      dogrulaKampus(can);
      grubaKatil(flutterGrubu, yapan: can);
      gonderiyiIncelemeyeAl(denizinki);
      expect(gonderiGorunurMu(denizinki, can), isFalse);
      expect(gonderiGorunurMu(denizinki, deniz), isTrue); // yazar görür
      expect(gonderiGorunurMu(denizinki, admin), isTrue);
      gizliGonderiyiGeriAc(denizinki, yapan: admin);
      expect(gonderiGorunurMu(denizinki, can), isTrue);
    });

    test('engellenen kişinin grup gönderisi engelleyene görünmez', () {
      kullaniciyiEngelle(elif.eposta, yapan: can2());
      Gonderi g = paylas(flutterGrubu, elif);
      expect(gonderiGorunurMu(g, can2()), isFalse);
    });
  });

  group('E-posta değişimi', () {
    test('üyelik, rol, başvuru, davet ve yasak yeni adrese taşınır', () {
      dogrulaKampus(elif);
      grubaKatil(yzGrubu, yapan: elif);
      grupKisiyiDavetEt(flutterGrubu, elif.eposta, yapan: mert);
      flutterGrubu.yasaklilar.add(elif.eposta);
      Gonderi g = paylas(flutterGrubu, deniz);

      String eski = deniz.eposta;
      Kullanici d = deniz;
      d.eposta = 'deniz.yeni@kampus360.edu.tr';
      sosyalVerileriTasi(eski, d.eposta);
      expect(grupUyeligi(flutterGrubu, d.eposta), isNotNull);
      expect(grupUyeligi(flutterGrubu, eski), isNull);
      expect(yzGrubu.sahipEposta, d.eposta);
      expect(grupSahibiMi(yzGrubu, d), isTrue);
      expect(g.yazarEposta, d.eposta);
      expect(gonderiGorunurMu(g, d), isTrue);
      expect(sahipSayisi(yzGrubu), 1);

      Kullanici e = elif;
      String eskiElif = e.eposta;
      e.eposta = 'elif.yeni@kampus360.edu.tr';
      sosyalVerileriTasi(eskiElif, e.eposta);
      expect(yzGrubu.istekler.single.eposta, e.eposta);
      expect(flutterGrubu.davetler.single.eposta, e.eposta);
      expect(flutterGrubu.yasaklilar, contains(e.eposta));
    });
  });
}

// Bu testlerde ek bir kişi gerekli: Can Demir doğrulanmış sayılır
Kullanici can2() {
  dogrulaKampus(can);
  return can;
}
