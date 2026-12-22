// Gönderi testlerinin ortak yardımcıları: veriyi test sonunda eski haline getirir.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_sahipler.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_verileri.dart';
import 'package:kampus360/ortak/fotograf_sec.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'kulup_test_ortak.dart';

Kullanici get ayse => kisi('ayse@kampus360.edu.tr');

Gonderi gonderiBulMetinle(String parca) => gonderiler.firstWhere((g) => g.metin.contains(parca));

// Her testten önce çağır; test bitince gönderi, yorum, takip, engel ve şikâyet verileri
// başlangıç haline döner.
void gonderiVerisiniKoru() {
  List<Gonderi> gonderiListesi = List.of(gonderiler);
  Map<Gonderi, List<Object?>> gonderiDurumlari = {
    for (Gonderi g in gonderiler)
      g: [
        g.yazarEposta,
        g.metin,
        List.of(g.medya),
        g.kategori,
        g.gorunurluk,
        g.guncelleme,
        g.durum,
        {...g.begenenler}
      ],
  };
  List<GonderiYorumu> yorumListesi = List.of(gonderiYorumlari);
  // Anonim kayıtlar gönderi ve yorum örnekleri okunduktan sonra yedeklenir (örnek kayıtlar hazır olsun)
  final anonimYedek = anonimKayitlariniYedekle();
  Map<GonderiYorumu, List<Object>> yorumDurumlari = {
    for (GonderiYorumu y in gonderiYorumlari) y: [y.metin, y.durum, y.yazarEposta],
  };
  Map<String, List<String>> kayitlar = {
    for (MapEntry<String, List<String>> e in kaydedilenler.entries) e.key: List.of(e.value),
  };
  List<Takip> takipListesi = List.of(takipler);
  List<Engelleme> engelListesi = List.of(engellemeler);
  List<Sikayet> sikayetListesi = List.of(sikayetler);
  List<IslemKaydi> gecmis = List.of(islemGecmisi);
  List<Tepki> tepkiListesi = List.of(tepkiler);
  List<Eslesme> eslesmeListesi = List.of(eslesmeler);
  Map<Eslesme, List<Object?>> eslesmeDurumlari = {
    for (Eslesme e in eslesmeler) e: [e.aktif, e.bitis],
  };
  List<Bildirim> bildirimListesi = List.of(bildirimler);
  Map<Bildirim, List<Object?>> bildirimDurumlari = {
    for (Bildirim b in bildirimler) b: [b.okundu, b.aciklama, b.zaman, Set<String>.of(b.okuyanlar)],
  };
  List<Sohbet> sohbetListesi = List.of(sohbetler);
  Map<Sohbet, List<Object?>> sohbetDurumlari = {
    for (Sohbet s in sohbetler)
      s: [
        List<Mesaj>.of(s.mesajlar),
        Set<String>.of(s.katilimcilar),
        Map<String, int>.of(s.okunan),
        Map<String, DateTime>.of(s.yaziyor),
        s.baslatan,
        {for (Mesaj m in s.mesajlar) m: m.gonderenEposta},
      ],
  };
  Map<Kullanici, List<Object?>> kisiler = {
    for (Kullanici k in kullanicilar)
      k: [
        k.universiteDogrulama,
        k.universiteId,
        k.universiteEpostasi,
        k.dogrulamaTarihi,
        k.eposta,
        k.adSoyad,
        k.fakulte,
        k.bolum,
        k.sinif,
        k.biyografi,
        List.of(k.ilgiAlanlari),
        k.kesfedilebilir,
        k.profilGorunurlugu,
        k.akademikBilgiGoster,
        k.takipListesiniGoster,
        k.askiNedeni,
      ],
  };
  List<Kullanici> kisiListesi = List.of(kullanicilar);
  // Gruplar (sabit gönderi örnekleri gönderiler okunduktan sonra hazır olur)
  List<Grup> grupListesi = List.of(gruplar);
  Map<Grup, List<Object?>> grupDurumlari = {
    for (Grup g in gruplar)
      g: [
        g.ad,
        g.aciklama,
        g.kategori,
        g.tur,
        g.durum,
        g.kapatmaNedeni,
        List<GrupUyesi>.of(g.uyeler),
        {
          for (GrupUyesi u in g.uyeler) u: [u.eposta, u.rol]
        },
        List<GrupIstegi>.of(g.istekler),
        {for (GrupIstegi i in g.istekler) i: i.eposta},
        List<GrupDavet>.of(g.davetler),
        {
          for (GrupDavet d in g.davetler) d: [d.eposta, d.davetEdenEposta]
        },
        Set<String>.of(g.yasaklilar),
        List<String>.of(g.sabitGonderiler),
      ],
  };

  tearDown(() {
    // Pazar ve ders arkadaşı ilanları örnek hâline döner
    pazarIlanlari = ornekPazarIlanlari();
    dersIlanlari = ornekDersIlanlari();
    gonderiler
      ..clear()
      ..addAll(gonderiListesi);
    gonderiDurumlari.forEach((g, d) {
      g
        ..yazarEposta = d[0] as String
        ..metin = d[1] as String
        ..medya = d[2] as List<String>
        ..kategori = d[3] as String
        ..gorunurluk = d[4] as String
        ..guncelleme = d[5] as DateTime?
        ..durum = d[6] as String;
      g.begenenler
        ..clear()
        ..addAll(d[7] as Set<String>);
    });
    gonderiYorumlari
      ..clear()
      ..addAll(yorumListesi);
    yorumDurumlari.forEach((y, d) {
      y
        ..metin = d[0] as String
        ..durum = d[1] as String
        ..yazarEposta = d[2] as String;
    });
    kaydedilenler
      ..clear()
      ..addAll(
          {for (MapEntry<String, List<String>> e in kayitlar.entries) e.key: List.of(e.value)});
    takipler
      ..clear()
      ..addAll(takipListesi);
    engellemeler
      ..clear()
      ..addAll(engelListesi);
    sikayetler
      ..clear()
      ..addAll(sikayetListesi);
    islemGecmisi
      ..clear()
      ..addAll(gecmis);
    kullanicilar
      ..clear()
      ..addAll(kisiListesi);
    kisiler.forEach((k, d) {
      k
        ..universiteDogrulama = d[0] as String
        ..universiteId = d[1] as String?
        ..universiteEpostasi = d[2] as String?
        ..dogrulamaTarihi = d[3] as DateTime?
        ..eposta = d[4] as String
        ..adSoyad = d[5] as String
        ..fakulte = d[6] as String
        ..bolum = d[7] as String
        ..sinif = d[8] as String
        ..biyografi = d[9] as String
        ..ilgiAlanlari = List.of(d[10] as List<String>)
        ..kesfedilebilir = d[11] as bool
        ..profilGorunurlugu = d[12] as String
        ..akademikBilgiGoster = d[13] as bool
        ..takipListesiniGoster = d[14] as bool
        ..askiNedeni = d[15] as String?;
    });
    gruplar
      ..clear()
      ..addAll(grupListesi);
    grupDurumlari.forEach((g, d) {
      g
        ..ad = d[0] as String
        ..aciklama = d[1] as String
        ..kategori = d[2] as String
        ..tur = d[3] as String
        ..durum = d[4] as String
        ..kapatmaNedeni = d[5] as String;
      g.uyeler
        ..clear()
        ..addAll(d[6] as List<GrupUyesi>);
      (d[7] as Map<GrupUyesi, List<Object?>>).forEach((u, v) {
        u
          ..eposta = v[0] as String
          ..rol = v[1] as String;
      });
      g.istekler
        ..clear()
        ..addAll(d[8] as List<GrupIstegi>);
      (d[9] as Map<GrupIstegi, String>).forEach((i, e) => i.eposta = e);
      g.davetler
        ..clear()
        ..addAll(d[10] as List<GrupDavet>);
      (d[11] as Map<GrupDavet, List<Object?>>).forEach((dv, v) {
        dv
          ..eposta = v[0] as String
          ..davetEdenEposta = v[1] as String;
      });
      g.yasaklilar
        ..clear()
        ..addAll(d[12] as Set<String>);
      g.sabitGonderiler
        ..clear()
        ..addAll(d[13] as List<String>);
    });
    grupSaati = DateTime.now;
    gonderiSaati = DateTime.now;
    eslesmeSaati = DateTime.now;
    mesajSaati = DateTime.now;
    tepkiler
      ..clear()
      ..addAll(tepkiListesi);
    eslesmeler
      ..clear()
      ..addAll(eslesmeListesi);
    eslesmeDurumlari.forEach((e, d) {
      e
        ..aktif = d[0] as bool
        ..bitis = d[1] as DateTime?;
    });
    bildirimler
      ..clear()
      ..addAll(bildirimListesi);
    bildirimDurumlari.forEach((b, d) {
      b
        ..okundu = d[0] as bool
        ..aciklama = d[1] as String
        ..zaman = d[2] as String;
      b.okuyanlar
        ..clear()
        ..addAll(d[3] as Set<String>);
    });
    sohbetler
      ..clear()
      ..addAll(sohbetListesi);
    sohbetDurumlari.forEach((s, d) {
      s.mesajlar
        ..clear()
        ..addAll(d[0] as List<Mesaj>);
      s.katilimcilar
        ..clear()
        ..addAll(d[1] as Set<String>);
      s.okunan
        ..clear()
        ..addAll(d[2] as Map<String, int>);
      s.yaziyor
        ..clear()
        ..addAll(d[3] as Map<String, DateTime>);
      s.baslatan = d[4] as String?;
      (d[5] as Map<Mesaj, String>).forEach((m, e) => m.gonderenEposta = e);
    });
    anonimKayitlariniGeriYukle(anonimYedek);
    anonimRastgele = Random.secure();
    aktifKullanici = null;
  });
}

// Testte kamera ve galeri yok: ikisi de uygulamadaki bir fotoğrafı verir
void fotografiTaklitEt() {
  var asil = fotografAl;
  setUp(() => fotografAl = ({required bool kamera}) async =>
      File('assets/images/kapaklar/kodlama.jpg').readAsBytesSync());
  tearDown(() => fotografAl = asil);
}
