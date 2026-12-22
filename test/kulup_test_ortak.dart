// Kulüp yetki testlerinin ortak kişileri ve yardımcıları
//   Mert Aydın  → Yazılım ve Mobil Kulübü başkanı (tam yetki), Gezi kulübünde sıradan üye
//   Elif Kaya   → Yazılım kulübünde başkan yardımcısı (sınırlı yetki)
//   Deniz Yaman → öğrenci (yönetim yetkisi yok)
//   Can Demir   → öğrenci, Yazılım kulübüne başvurusu bekliyor
//   Admin       → üniversite yönetimi (kulüp içi yönetim yetkisi yok)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/tema.dart';

Kullanici kisi(String eposta) => kullanicilar.firstWhere((k) => k.eposta == eposta);
Kullanici get mert => kisi('yonetici@kampus360.edu.tr');
Kullanici get elif => kisi('elif@kampus360.edu.tr');
Kullanici get deniz => kisi('ogrenci@kampus360.edu.tr');
Kullanici get admin => kisi('admin@kampus360.edu.tr');
Kullanici get can => kisi('can@kampus360.edu.tr');

Kulup get yazilim => kulupBul('Yazılım ve Mobil Kulübü')!;
Kulup get fotograf => kulupBul('Fotoğrafçılık Kulübü')!;
Kulup get gezi => kulupBul('Gezi ve Kültür Kulübü')!;

Widget uygulamaIcinde(Widget ekran) => MaterialApp(theme: uygulamaTemasi(), home: ekran);

// Her test aynı başlangıç verisiyle çalışsın: değişen veriler test sonunda geri alınır
void veriyiKoru() {
  List<IslemKaydi> gecmis = List.of(islemGecmisi);
  Map<Kulup, List<KulupYonetici>> ekipler = {
    for (Kulup k in kulupler)
      k: [
        for (KulupYonetici y in k.yonetimEkibi)
          KulupYonetici(eposta: y.eposta, gorev: y.gorev, yetkiler: {...y.yetkiler}),
      ],
  };
  Map<Kulup, Map<String, UyeBilgisi>> uyeBilgileri = {
    for (Kulup k in kulupler)
      k: {
        for (MapEntry<String, UyeBilgisi> e in k.uyeBilgileri.entries)
          e.key: UyeBilgisi(
            gorev: e.value.gorev,
            askiBitis: e.value.askiBitis,
            askiNedeni: e.value.askiNedeni,
          ),
      },
  };
  // Kulübün adı ve profil alanları (profil düzenleme testleri için)
  Map<Kulup, List<Object?>> profiller = {
    for (Kulup k in kulupler)
      k: [
        k.ad,
        k.kategori,
        k.aciklama,
        k.toplanti,
        k.yer,
        k.eposta,
        k.instagram,
        k.uyelikAcik,
        k.otomatikOnay,
        k.logoKaynagi,
        k.kapakKaynagi,
        k.baskanEposta,
      ],
  };
  List<Kulup> kulupListesi = List.of(kulupler);
  List<Basvuru> basvuruListesi = List.of(basvurular);
  Map<Basvuru, List<String>> basvuruBilgileri = {
    for (Basvuru b in basvurular) b: [b.durum, b.yoneticiNotu, b.kulupAdi],
  };
  Map<Kulup, List<String>> uyeler = {for (Kulup k in kulupler) k: List.of(k.uyeler)};
  Map<Kulup, int> sayilar = {for (Kulup k in kulupler) k: k.uyeSayisi};
  Map<Kullanici, String> roller = {for (Kullanici k in kullanicilar) k: k.rol};
  Map<Etkinlik, String> duzenleyenler = {for (Etkinlik e in etkinlikler) e: e.duzenleyen};
  int etkinlikSayisi = etkinlikler.length;
  // Etkinliklerin yönetimle değişebilen alanları ve katılım kayıtları
  Map<Etkinlik, List<Object?>> etkinlikDurumlari = {
    for (Etkinlik e in etkinlikler)
      e: [
        e.ad,
        e.tur,
        e.tarih,
        e.yer,
        e.kontenjan,
        e.katilimciSayisi,
        e.aciklama,
        e.onayDurumu,
        e.redNedeni,
        e.bekleyenDegisiklik,
        e.iptalEdildi,
        e.iptalNedeni,
        e.katilimOnayli,
        e.afisKaynagi,
        e.sonrasiPaylasim,
        e.sonrasiFotograf,
        e.ikon,
      ],
  };
  List<Katilim> katilimListesi = List.of(katilimlar);
  Map<Katilim, List<Object>> katilimDurumlari = {
    for (Katilim k in katilimlar) k: [k.durum, k.yedekSirasi, k.geldi],
  };
  List<KulupDaveti> davetler = List.of(kulupDavetleri);
  List<BaskanlikTalebi> talepler = List.of(baskanlikTalepleri);
  List<Bildirim> bildirimListesi = List.of(bildirimler);
  // Duyurular, yorumlar ve anketler
  List<Duyuru> duyuruListesi = List.of(duyurular);
  Map<Duyuru, List<Object?>> duyuruDurumlari = {
    for (Duyuru d in duyurular)
      d: [
        d.baslik,
        d.ozet,
        d.metin,
        d.birim,
        d.gorsel,
        d.duzenlendi,
        d.yorumlaraAcik,
        List.of(d.yorumlar),
        {for (Yorum y in d.yorumlar) y: y.kaldirildi},
        d.anket == null ? null : Map.of(d.anket!.oylar),
        d.anket?.kapali,
      ],
  };
  addTearDown(() {
    islemGecmisi = gecmis;
    kulupler
      ..clear()
      ..addAll(kulupListesi);
    ekipler.forEach((k, e) => k.yonetimEkibi = e);
    uyeBilgileri.forEach((k, b) => k.uyeBilgileri = b);
    profiller.forEach((k, p) {
      k
        ..ad = p[0] as String
        ..kategori = p[1] as String
        ..aciklama = p[2] as String
        ..toplanti = p[3] as String
        ..yer = p[4] as String
        ..eposta = p[5] as String
        ..instagram = p[6] as String
        ..uyelikAcik = p[7] as bool
        ..otomatikOnay = p[8] as bool
        ..logoKaynagi = p[9] as String?
        ..kapakKaynagi = p[10] as String?
        ..baskanEposta = p[11] as String?;
    });
    basvurular
      ..clear()
      ..addAll(basvuruListesi);
    basvuruBilgileri.forEach((b, d) {
      b
        ..durum = d[0]
        ..yoneticiNotu = d[1]
        ..kulupAdi = d[2];
    });
    uyeler.forEach((k, u) => k.uyeler = u);
    sayilar.forEach((k, s) => k.uyeSayisi = s);
    roller.forEach((k, r) => k.rol = r);
    duzenleyenler.forEach((e, d) => e.duzenleyen = d);
    etkinlikler.removeRange(etkinlikSayisi, etkinlikler.length);
    etkinlikDurumlari.forEach((e, d) {
      e
        ..ad = d[0] as String
        ..tur = d[1] as String
        ..tarih = d[2] as DateTime
        ..yer = d[3] as String
        ..kontenjan = d[4] as int
        ..katilimciSayisi = d[5] as int
        ..aciklama = d[6] as String
        ..onayDurumu = d[7] as String
        ..redNedeni = d[8] as String
        ..bekleyenDegisiklik = d[9] as EtkinlikBilgisi?
        ..iptalEdildi = d[10] as bool
        ..iptalNedeni = d[11] as String
        ..katilimOnayli = d[12] as bool
        ..afisKaynagi = d[13] as String?
        ..sonrasiPaylasim = d[14] as String?
        ..sonrasiFotograf = d[15] as String?
        ..ikon = d[16] as IconData;
    });
    katilimlar
      ..clear()
      ..addAll(katilimListesi);
    katilimDurumlari.forEach((k, d) {
      k
        ..durum = d[0] as String
        ..yedekSirasi = d[1] as int
        ..geldi = d[2] as bool;
    });
    kulupDavetleri = davetler;
    baskanlikTalepleri = talepler;
    duyurular
      ..clear()
      ..addAll(duyuruListesi);
    duyuruDurumlari.forEach((d, v) {
      d
        ..baslik = v[0] as String
        ..ozet = v[1] as String
        ..metin = v[2] as String
        ..birim = v[3] as String
        ..gorsel = v[4] as String?
        ..duzenlendi = v[5] as bool
        ..yorumlaraAcik = v[6] as bool;
      d.yorumlar
        ..clear()
        ..addAll(v[7] as List<Yorum>);
      (v[8] as Map<Yorum, bool>).forEach((y, kaldirildi) => y.kaldirildi = kaldirildi);
      if (d.anket != null) {
        d.anket!.oylar
          ..clear()
          ..addAll(v[9] as Map<String, int>);
        d.anket!.kapali = v[10] as bool;
      }
    });
    bildirimler
      ..clear()
      ..addAll(bildirimListesi);
    aktifKullanici = null;
  });
}

Basvuru bekleyenBasvuru(Kulup kulup) =>
    basvurular.firstWhere((b) => b.kulupAdi == kulup.ad && b.durum == durumBeklemede);

void buyukEkran(WidgetTester tester) {
  tester.view.physicalSize = const Size(412, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

// Ekran kendini kapatabilsin (Navigator.pop) diye boş bir sayfanın üstünde açılır
Future<void> ustundeAc(WidgetTester tester, Widget ekran) async {
  await tester.pumpWidget(
    uygulamaIcinde(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (context) => ekran)),
            child: const Text('Aç'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Aç'));
  await tester.pumpAndSettle();
}
