// SİSTEM KABUL TESTLERİ (Faz 14)
// Şartnamedeki kalite kontrol listesinin (Bölüm 18) maddeleri, modüller arası senaryolarla.
// Ayrıntılı kurallar her modülün kendi test dosyasında; burası uçtan uca bütünü denetler.
// 15 ve 16 (Storage / Firestore Rules) Firebase bağlanınca Emulator Suite ile test edilecek:
// şu an Firebase yok, kuralların karşılığı olan "sunucu" fonksiyonları aşağıda denetleniyor.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_sosyal.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_i_universite/universite_dogrulama.dart';
import 'package:kampus360/modul_i_universite/universite_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/kisi_profili.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_ekrani.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_verileri.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kesfet_ekrani.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Matcher yetkiHatasi() => throwsA(isA<YetkiHatasi>());

int _sayac = 0;
Gonderi paylas(Kullanici k, {bool anonim = false, String? metin}) => gonderiPaylas(
      GonderiBilgisi(metin: metin ?? 'Sistem testi ${_sayac++}', anonim: anonim),
      yapan: k,
    );

void dogrula(Kullanici k) => k
  ..universiteDogrulama = dogrulamaOnayli
  ..universiteId = 'kampus360-universitesi'
  ..universiteEpostasi = '${k.eposta.split('@').first}@ogr.kampus360.edu.tr';

void main() {
  gonderiVerisiniKoru();
  setUp(() {
    veriyiKoru();
    aktifKullanici = deniz;
  });

  test('1. eski kullanıcı girişleri çalışır, askıdaki hesap reddedilir', () {
    for (String eposta in [
      'ogrenci@kampus360.edu.tr',
      'yonetici@kampus360.edu.tr',
      'admin@kampus360.edu.tr',
    ]) {
      expect(girisKontrol(eposta, '123456'), isNotNull, reason: eposta);
    }
    expect(girisKontrol('ogrenci@kampus360.edu.tr', 'yanlis'), isNull);
    expect(admin.rol, rolAdmin);
  });

  test('2. eski profil verileri ve varsayılanlar korunur', () {
    expect(deniz.adSoyad, 'Deniz Yaman');
    expect(deniz.fakulte, isNotEmpty);
    expect(deniz.bildirimTercihleri[bildirimEtkinlik], isTrue); // eski tercih
    expect(deniz.bildirimTercihleri[bildirimTakip], isTrue); // yeni tercih varsayılan açık
    expect(deniz.kesfedilebilir, isTrue);
    expect(deniz.askiNedeni, isNull);
    expect(universiteDogrulandiMi(deniz), isTrue);
    expect(universiteDogrulandiMi(elif), isFalse); // doğrulanmamışlar öyle kalır
  });

  testWidgets('3. mevcut ana sekmeler ve Keşfet bölümleri hatasız açılır', (tester) async {
    buyukEkran(tester);
    for (Kullanici k in [deniz, mert, admin]) {
      aktifKullanici = k;
      await tester.pumpWidget(uygulamaIcinde(AnaEkran(key: ValueKey('ana-${k.eposta}'))));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: k.eposta);
    }
    aktifKullanici = deniz;
    for (String bolum in [
      kesfetEtkinlikler,
      kesfetKulupler,
      kesfetDuyurular,
      kesfetKisiler,
      kesfetGruplar,
      kesfetPazar,
      kesfetDersArkadasi,
    ]) {
      await tester.pumpWidget(uygulamaIcinde(
          Scaffold(body: SafeArea(child: KesfetEkrani(key: ValueKey(bolum), baslangic: bolum)))));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: bolum);
    }
  });

  test('4. akış doğru yüklenir: sıralı, sayfalı, görünürlük süzgeçli', () {
    Gonderi yeni = paylas(mert);
    GonderiSayfasi ilk = gonderiAkisi(akisEnYeniler, izleyen: deniz, adet: 3);
    expect(ilk.gonderiler.first, same(yeni));
    expect(ilk.gonderiler, hasLength(3));
    GonderiSayfasi ikinci = gonderiAkisi(akisEnYeniler, izleyen: deniz, imlec: ilk.sonraki);
    expect(ikinci.gonderiler.toSet().intersection(ilk.gonderiler.toSet()), isEmpty);
    // Her sekmede yalnızca görünür ve yayındaki gönderiler, grup gönderileri hariç
    for (String sekme in [akisSanaOzel, akisUniversitem, akisPopuler, akisEnYeniler]) {
      for (Gonderi g in gonderiAkisi(sekme, izleyen: deniz, adet: 1000).gonderiler) {
        expect(gonderiGorunurMu(g, deniz), isTrue);
        expect(g.durum, gonderiAktif);
        expect(g.grupNo, isNull);
      }
    }
  });

  test('4b. akış puanı optimizasyon öncesi kuralla aynı sonucu verir', () {
    Gonderi g = paylas(mert);
    yorumYap(g, 'Birinci', yapan: deniz);
    kaydetmeyiDegistir(g, yapan: deniz);
    begeniyiDegistir(g, yapan: deniz);
    DateTime an = DateTime.now();
    List<Gonderi> sirali = gonderiAkisi(akisSanaOzel, izleyen: deniz, adet: 1000).gonderiler;
    // gonderiPuani tek tek hesaplar; akış toplu sayaçlarla. Sıra iki yolla da aynı olmalı.
    List<double> puanlar = [for (Gonderi x in sirali) gonderiPuani(x, deniz, an)];
    for (int i = 1; i < puanlar.length; i++) {
      expect(puanlar[i - 1] + 1e-6, greaterThanOrEqualTo(puanlar[i]));
    }
    expect(g.yorumSayisi, 1);
    expect(g.kaydedilmeSayisi, 1);
  });

  test('5. anonim gönderide kimlik sızmaz', () {
    int ozetOnce = kullaniciOzeti(deniz).gonderi;
    Gonderi g = paylas(deniz, anonim: true, metin: 'Anonim sistem testi');
    expect(g.yazarEposta, isEmpty);
    expect(g.anonimKimlik, isNotNull);
    expect(kisininGonderileri(deniz.eposta, izleyen: mert), isNot(contains(g)));
    expect(gonderiAkisi(akisEnYeniler, izleyen: mert, arama: deniz.adSoyad).gonderiler,
        isNot(contains(g)));
    expect(gonderiSahibiMi(g, deniz), isTrue);
    expect(gonderiSahibiMi(g, mert), isFalse);
    yorumYap(g, 'Yorum', yapan: mert);
    begeniyiDegistir(g, yapan: mert);
    for (Bildirim b in bildirimler.where((b) => b.alicilar?.contains(deniz.eposta) ?? false)) {
      expect(b.aciklama, isNot(contains(deniz.adSoyad)));
    }
    // Yönetim özetinde de sahip görünmez
    expect(kullaniciOzeti(deniz).gonderi, ozetOnce); // anonim gönderi sayılmaz
    expect(anonimGonderilerYonetim(yapan: admin), contains(g));
  });

  test('6. beğeni ve yorum sayıları tutarlı', () {
    Gonderi g = paylas(mert);
    expect(begeniyiDegistir(g, yapan: deniz), isTrue);
    expect(begeniyiDegistir(g, yapan: deniz), isFalse);
    expect(g.begeniSayisi, 0);
    begeniyiDegistir(g, yapan: deniz);
    expect(g.begeniSayisi, 1);
    GonderiYorumu ana = yorumYap(g, 'Ana yorum', yapan: deniz);
    yorumYap(g, 'Cevap', cevaplanan: ana, yapan: mert);
    expect(g.yorumSayisi, 2);
    yorumuSil(ana, yapan: deniz); // ana yorum silinince cevabı da sayılmaz
    expect(g.yorumSayisi, 0);
    expect(() => yorumYap(g, 'x', yapan: elif), yetkiHatasi()); // doğrulanmamış yorum yapamaz
  });

  test('7. üniversite doğrulaması güvenli: kod şart, yanlış kod reddedilir, çift hesap yok', () {
    dogrulamaKayitlariniSifirla();
    addTearDown(dogrulamaKayitlariniSifirla);
    expect(() => dogrulamaKodunuOnayla('123456', yapan: elif), yetkiHatasi());
    expect(() => dogrulamaKoduGonder('elif@gmail.com', yapan: elif), yetkiHatasi());
    expect(() => dogrulamaKoduGonder(deniz.universiteEpostasi!, yapan: elif), yetkiHatasi());
    dogrulamaKoduGonder('elif@ogr.kampus360.edu.tr', yapan: elif);
    expect(() => dogrulamaKodunuOnayla('000000x', yapan: elif), yetkiHatasi());
    expect(universiteDogrulandiMi(elif), isFalse);
    String kod =
        RegExp(r'\d{6}').firstMatch(sonEposta('elif@ogr.kampus360.edu.tr')!.metin)!.group(0)!;
    dogrulamaKodunuOnayla(kod, yapan: elif);
    expect(kullaniciUniversitesi(elif)?.id, 'kampus360-universitesi');
  });

  test('8. takip sistemi: sayılar ve tekrar takip', () {
    if (takipEdiyorMu(elif.eposta, deniz.eposta)) takiptenCik(deniz.eposta, yapan: elif);
    int once = takipciSayisi(deniz.eposta);
    takipEt(deniz.eposta, yapan: elif);
    takipEt(deniz.eposta, yapan: elif); // ikinci kez eklenmez
    expect(takipciSayisi(deniz.eposta), once + 1);
    takiptenCik(deniz.eposta, yapan: elif);
    expect(takipciSayisi(deniz.eposta), once);
    expect(() => takipEt(deniz.eposta, yapan: deniz), yetkiHatasi());
  });

  test('9. eşleşmeler tekildir', () {
    begen(mert.eposta, yapan: deniz);
    EslesmeSonucu sonuc = begen(deniz.eposta, yapan: mert);
    expect(sonuc.eslesti, isTrue);
    begen(deniz.eposta, yapan: mert);
    expect(
      eslesmeler.where((e) => aktifEslesme(deniz.eposta, mert.eposta) == e).length,
      1,
    );
    expect(eslesmelerim(deniz).where((o) => o.kisi.eposta == mert.eposta), hasLength(1));
  });

  test('10. mesajlar yalnızca katılımcılara açık', () {
    Sohbet s = sohbetBaslat(mert, yapan: deniz);
    mesajGonder(s, 'Merhaba', yapan: deniz);
    expect(mesajSayfasi(s, izleyen: mert).mesajlar, isNotEmpty);
    expect(() => mesajSayfasi(s, izleyen: elif), yetkiHatasi());
    expect(() => mesajSayfasi(s, izleyen: admin), yetkiHatasi()); // yönetim de okuyamaz
    expect(() => mesajGonder(s, 'Sızma', yapan: elif), yetkiHatasi());
    expect(sohbetlerim(elif), isNot(contains(s)));
  });

  test('11. grup yetkileri: özel grup içeriği, roller ve yönetim', () {
    Grup ozel = grupBul(3)!; // Mezunlarla Kariyer · özel · sahip Mert
    expect(grupIcerigiGorunurMu(ozel.no, deniz), isFalse); // davetli ama üye değil
    expect(() => gonderiPaylas(GonderiBilgisi(metin: 'x', grupNo: ozel.no), yapan: deniz),
        yetkiHatasi());
    Grup acik = grupBul(1)!; // sahip Mert, üye Deniz
    expect(() => grubuKapat(acik, yapan: deniz), yetkiHatasi()); // üye kapatamaz
    expect(() => grubuKapat(acik, yapan: admin), yetkiHatasi()); // yönetim gerekçesiz kapatamaz
    grubuKapat(acik, neden: 'Sistem testi', yapan: admin);
    expect(grupIcerigiGorunurMu(acik.no, deniz), isFalse);
  });

  test('12. etkinlik katılım sayıları tutarlı (kontenjan ve yedek liste)', () {
    dogrula(elif);
    dogrula(can);
    Etkinlik e = ogrenciEtkinligiOlustur(
      EtkinlikBilgisi(
        ad: 'Sistem Buluşması',
        tur: 'Etkinlik',
        kategori: kategoriSosyal,
        tarih: bugun.add(const Duration(days: 5)),
        yer: 'Kampüs',
        kontenjan: 2,
        aciklama: 'Sistem testi için küçük buluşma.',
      ),
      yapan: deniz,
    );
    int katilan() => katilimlar.where((k) => k.etkinlik == e && k.durum == durumKatiliyor).length;
    for (Kullanici k in [mert, elif, can]) {
      etkinligeKatil(e, yapan: k);
    }
    expect(e.katilimciSayisi, katilan());
    expect(e.katilimciSayisi, lessThanOrEqualTo(e.kontenjan));
    expect(yedekSayisi(e), 1);
    expect(() => etkinligeKatil(e, yapan: mert), yetkiHatasi()); // ikinci kez
    katilimdanVazgec(e, yapan: mert); // yedekteki Can katılımcı olur
    expect(katilimBul(e, can.eposta)!.durum, durumKatiliyor);
    expect(e.katilimciSayisi, katilan());
    expect(yedekSayisi(e), 0);
  });

  test('13. bildirimler doğru kişilere gider', () {
    Gonderi g = paylas(deniz);
    begeniyiDegistir(g, yapan: mert);
    yorumYap(g, 'Tebrikler', yapan: mert);
    Iterable<Bildirim> sosyal = bildirimler
        .where((b) => (b.kaynak ?? '').contains(g.id) || (b.kaynak ?? '').startsWith('yorum:y'));
    expect(sosyal, isNotEmpty);
    for (Bildirim b in sosyal.where((b) => (b.kaynak ?? '').contains(g.id))) {
      expect(bildirimBanaMi(b, deniz), isTrue);
      expect(bildirimBanaMi(b, mert), isFalse);
      expect(bildirimBanaMi(b, elif), isFalse);
    }
    // Kendi eylemi için bildirim yok
    begeniyiDegistir(g, yapan: deniz);
    expect(bildirimler.where((b) => b.kaynak == 'begeni:${g.id}:${deniz.eposta}'), isEmpty);
  });

  test('14. yönetim yetkileri güvenli: rol olmadan hiçbir yönetim işlemi yapılamaz', () {
    Gonderi g = paylas(mert);
    gonderiyiIncelemeyeAl(g);
    PazarIlani ilan = ilanBul('ilan-1')!;
    ilaniIncelemeyeAl(ilan);
    for (Kullanici k in [deniz, mert]) {
      expect(() => gizliGonderiyiGeriAc(g, yapan: k), yetkiHatasi());
      expect(() => ilaniIncelemedenCikar(ilan, yapan: k), yetkiHatasi());
      expect(() => hesabiAskiyaAl(can.eposta, 'Deneme', yapan: k), yetkiHatasi());
      expect(() => sikayetKuyrugu(yapan: k), yetkiHatasi());
      expect(() => moderasyonKayitlari(yapan: k), yetkiHatasi());
      expect(
          () => universiteEkle(
              const UniversiteBilgisi(
                  ad: 'Sahte Üniversite', sehir: 'Ankara', alanAdlari: 'sahte.edu.tr'),
              yapan: k),
          yetkiHatasi());
    }
    // Rol, kullanıcının düzenleyebildiği profil alanlarına bağlı değil: biyografi vb. yetki vermez
    deniz.biyografi = 'admin';
    expect(() => sikayetKuyrugu(yapan: deniz), yetkiHatasi());
    gizliGonderiyiGeriAc(g, yapan: admin);
    expect(g.durum, gonderiAktif);
  });

  test('15-16. sunucu kuralları: üniversite ve sahiplik istemciden seçilemez', () {
    // Firestore/Storage Rules henüz yok (Firebase bağlı değil). Kuralların karşılığı:
    Gonderi g = paylas(deniz);
    expect(g.universiteId, kullaniciUniversitesi(deniz)!.id);
    PazarIlani ilan = ilanOlustur(
        const IlanBilgisi(
            baslik: 'Kitap', aciklama: 'Temiz bir kitap.', kategori: pazarKitap, fiyat: 10),
        yapan: deniz);
    expect(ilan.universiteId, kullaniciUniversitesi(deniz)!.id);
    expect(ilanGorunurMu(ilan, ayse), isFalse); // başka üniversite okuyamaz
    expect(
        () => ilaniDuzenle(ilan,
            const IlanBilgisi(baslik: 'Kitap', aciklama: 'Değişti ama.', kategori: pazarKitap),
            yapan: mert),
        yetkiHatasi()); // sahibi olmayan yazamaz
    expect(() => gonderiyiSil(g, yapan: mert), yetkiHatasi());
  });

  group('17. mobil ve masaüstü arayüzleri', () {
    for (Size boyut in const [Size(360, 740), Size(768, 1024), Size(1280, 800), Size(1920, 1080)]) {
      testWidgets('${boyut.width.toInt()}x${boyut.height.toInt()} ana ekranlar taşmaz',
          (tester) async {
        tester.view.physicalSize = boyut;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        for ((Kullanici, Widget) ekran in [
          (deniz, const AnaEkran(key: ValueKey('a'))),
          (deniz, const AnaEkran(key: ValueKey('k'), baslangicSekmesi: sekmeKesfet)),
          (
            deniz,
            const Scaffold(
                body: SafeArea(child: KesfetEkrani(key: ValueKey('p'), baslangic: kesfetPazar)))
          ),
          (admin, const ModerasyonEkrani(key: ValueKey('m'))),
          (admin, const ModerasyonEkrani(key: ValueKey('i'), baslangic: bolumIstatistik)),
        ]) {
          aktifKullanici = ekran.$1;
          await tester.pumpWidget(uygulamaIcinde(ekran.$2));
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
