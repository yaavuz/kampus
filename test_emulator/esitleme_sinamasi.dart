// UÇTAN UCA EŞİTLEME SINAMASI (yalnızca yerel emülatör)
//
// Uygulamanın gerçek bağlantı koduyla farklı hesaplara girip işlem yapar, çıkıp başka hesapla
// sonucun veritabanından geldiğini denetler. Ekrana ve konsola "SINAMA ..." satırları yazar.
//   firebase emulators:start --only auth,firestore --project demo-kampus360
//   node test_emulator/tohum.mjs
//   flutter run -d web-server --web-port 8082 --release --dart-define=EMULATOR=true
//       -t test_emulator/esitleme_sinamasi.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_sosyal.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_yonetimi.dart';
import 'package:kampus360/modul_c_katilim/bildirim_servisi.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_esitlemesi.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/modul_d_duyurular/icerik_yonetimi.dart';
import 'package:kampus360/modul_i_universite/universite_talepleri.dart';
import 'package:kampus360/modul_i_universite/universite_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_k_kisiler/eslesme_verileri.dart';
import 'package:kampus360/ortak/firebase_baglantisi.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/veri/baglanti.dart';

import 'diger_sinamalar.dart';
import 'fotograf_sinamalari.dart';
import 'gonderi_sinamalari.dart';
import 'sinama_araclari.dart';

Etkinlik etkinlikAdi(String ad) => etkinlikler.firstWhere((e) => e.ad == ad);

Future<void> sinamalar() async {
  await sina('yönetim ilk girişte örnekleri yükler', () async {
    Kullanici admin = await giris('admin');
    bekle(admin.rol == rolAdmin, 'rol ${admin.rol}');
    bekle(universiteler.length >= 2, 'üniversite ${universiteler.length}');
    bekle(etkinlikler.isNotEmpty && katilimlar.isNotEmpty, 'etkinlik ${etkinlikler.length}');
    // Emülatörde kulüp yöneticileri hesaplarına bağlanır (canlıda zaten bağlı)
    Map<String, String> uidler = {
      for (Kullanici k in kullanicilar)
        if (k.kimlik != null) k.eposta: k.kimlik!,
    };
    QuerySnapshot<Map<String, dynamic>> belgeler =
        await FirebaseFirestore.instance.collection('kulupler').get();
    for (var b in belgeler.docs) {
      Map<String, dynamic> v = b.data();
      List<Map<String, dynamic>> ekip = [
        for (dynamic y in v['yonetimEkibi'] as List)
          {...(y as Map<String, dynamic>), 'kimlik': uidler[y['eposta']]},
      ];
      String? uyeKimligi(dynamic ad) =>
          kullanicilar.where((k) => k.kimlik != null && k.adSoyad == ad).firstOrNull?.kimlik;
      await b.reference.update({
        'baskanKimlik': uidler[v['baskanEposta']],
        'yonetimEkibi': ekip,
        'yetkiHaritasi': {
          for (var y in ekip)
            if (y['kimlik'] != null) y['kimlik']: y['yetkiler'],
        },
        'uyeler': {
          for (MapEntry<String, dynamic> e in (v['uyeler'] as Map<String, dynamic>).entries)
            uyeKimligi(e.value) ?? e.key: e.value,
        },
      });
    }
  });
  // Adreste ?b=etkinlik,gonderi varsa yalnızca o bölümler çalışır (ilk adım her zaman)
  Set<String>? secilen = Uri.base.queryParameters['b']?.split(',').toSet();
  Map<String, Future<void> Function()> bolumler = {
    'etkinlik': etkinlikSinamalari,
    'duyuru': duyuruSinamalari,
    'sure': sureSinamalari,
    'iliski': iliskiSinamalari,
    'gonderi': gonderiSinamalari,
    'mesaj': mesajSinamalari,
    'hikaye': hikayeSinamalari,
    'kayit': kayitSinamalari,
    'ilan': ilanSinamalari,
    'durum': durumSinamalari,
    'engel': engelSinamalari,
    'sikayet': sikayetSinamalari,
    'foto': fotografSinamalari,
  };
  for (MapEntry<String, Future<void> Function()> b in bolumler.entries) {
    if (secilen == null || secilen.contains(b.key)) await b.value();
  }
}

Future<void> etkinlikSinamalari() async {
  late String kulupAdi;
  DateTime ucGun = bugunSaati().add(const Duration(days: 3));
  await sina('başkan etkinlik talep eder', () async {
    Kullanici mert = await giris('yonetici');
    Kulup kulup = kulupler.firstWhere((k) => k.baskanEposta == mert.eposta);
    kulupAdi = kulup.ad;
    etkinlikTalebiOlustur(
        kulup,
        EtkinlikBilgisi(
            ad: 'Sınama atölyesi',
            tur: 'Etkinlik',
            tarih: ucGun,
            yer: 'B-104',
            kontenjan: 1,
            aciklama: 'Uçtan uca sınama için açılan etkinlik.',
            katilimOnayli: false,
            kategori: 'Workshop'));
    await yazilsin();
  });
  await sina('onay bekleyen etkinliği öğrenci görmez', () async {
    Kullanici deniz = await giris('ogrenci');
    bekle(universiteDogrulandiMi(deniz), 'üniversite doğrulaması gelmedi');
    bekle(!etkinlikler.any((e) => e.ad == 'Sınama atölyesi'), 'görünüyor');
  });
  await sina('yönetim onaylar', () async {
    await giris('admin');
    Etkinlik e = etkinlikAdi('Sınama atölyesi');
    bekle(e.duzenleyen == kulupAdi, 'düzenleyen ${e.duzenleyen}');
    etkinlikTalebiniSonuclandir(e, true);
    await yazilsin();
  });
  await sina('öğrenci katılır, ikinci kişi yedeğe düşer', () async {
    await giris('ogrenci');
    Etkinlik e = etkinlikAdi('Sınama atölyesi');
    bekle(etkinligeKatil(e).durum == durumKatiliyor, 'katılamadı');
    await yazilsin();
    await giris('can');
    e = etkinlikAdi('Sınama atölyesi');
    bekle(e.katilimciSayisi == 1, 'sayı ${e.katilimciSayisi}');
    bekle(katilimBul(e, 'ogrenci@kampus360.edu.tr')!.telefon.isEmpty, 'telefon sızdı');
    bekle(etkinligeKatil(e).durum == durumYedek, 'yedek değil');
    await yazilsin();
  });
  await sina('vazgeçince yedekteki katılımcı olur', () async {
    await giris('ogrenci');
    Etkinlik e = etkinlikAdi('Sınama atölyesi');
    bekle(katilimBul(e, aktifKullanici!.eposta)!.kod.length == 6, 'kod gelmedi');
    katilimdanVazgec(e);
    await yazilsin();
    await giris('can');
    Katilim? k = katilimBul(etkinlikAdi('Sınama atölyesi'), aktifKullanici!.eposta);
    bekle(k?.durum == durumKatiliyor, 'durum ${k?.durum}');
    bekle(k!.kod.length == 6, 'kod yok');
  });
  await sina('başkan yoklama alır, telefonu görür', () async {
    await giris('yonetici');
    Etkinlik e = etkinlikAdi('Sınama atölyesi');
    Katilim k = katilimBul(e, 'can@kampus360.edu.tr')!;
    bekle(k.telefon.isNotEmpty, 'telefon yok');
    k.geldi = true;
    await yazilsin();
    await giris('can');
    bekle(katilimBul(etkinlikAdi('Sınama atölyesi'), aktifKullanici!.eposta)!.geldi, 'geldi yok');
  });
  await sina('kontenjan artınca yedekteki geçer ve bildirim alır', () async {
    await giris('ogrenci');
    bekle(etkinligeKatil(etkinlikAdi('Sınama atölyesi')).durum == durumYedek, 'yedek değil');
    await yazilsin();
    await giris('yonetici');
    Etkinlik e = etkinlikAdi('Sınama atölyesi');
    etkinligiDuzenle(
        e,
        EtkinlikBilgisi(
            ad: e.ad,
            tur: e.tur,
            tarih: e.tarih,
            yer: e.yer,
            kontenjan: 2,
            aciklama: e.aciklama,
            kategori: e.kategori));
    await yazilsin();
    await giris('admin');
    etkinlikTalebiniSonuclandir(etkinlikAdi('Sınama atölyesi'), true);
    await yazilsin();
    Kullanici deniz = await giris('ogrenci');
    Katilim? k = katilimBul(etkinlikAdi('Sınama atölyesi'), deniz.eposta);
    bekle(k?.durum == durumKatiliyor, 'durum ${k?.durum}');
    bekle(bildirimlerim.any((b) => b.baslik == 'Yedek listeden katılımcı oldun'), 'bildirim yok');
  });
  await sina('kural dışı değişiklik reddedilir ve geri alınır', () async {
    await giris('ogrenci');
    Etkinlik e = etkinlikAdi('Sınama atölyesi');
    e.ad = 'Ele geçirildi';
    await yazilsin();
    await gelene(() => e.ad == 'Sınama atölyesi', 'geri alma');
  }, hataBeklenir: true);
  await sina('doğrulanmamış hesap talep gönderir, yönetim onaylar', () async {
    await giris('gercek@okul.tr');
    bekle(!universiteDogrulandiMi(aktifKullanici!), 'baştan doğrulanmış');
    String alan = universiteler.firstWhere((u) => u.id == varsayilanUniversiteId).alanAdlari.first;
    dogrulamaTalebiGonder('gercek@$alan');
    await yazilsin();
    await giris('admin');
    dogrulamaTalebiniSonuclandir(bekleyenDogrulamaTalepleri().single, true);
    await yazilsin();
    await giris('gercek@okul.tr');
    bekle(universiteDogrulandiMi(aktifKullanici!), 'onay gelmedi');
  });
  await sina('başkasının gerçek e-postası görünmez', () async {
    await giris('ogrenci');
    Kullanici k = kullanicilar.firstWhere((k) => k.adSoyad == 'Gerçek Öğrenci');
    bekle(!k.eposta.contains('okul.tr'), 'e-posta: ${k.eposta}');
    bekle(k.telefon.isEmpty && k.ogrenciNo.isEmpty, 'telefon/no');
    bekle(universiteDogrulandiMi(k), 'doğrulama görünmüyor');
  });
}

Future<void> duyuruSinamalari() async {
  Duyuru duyuru() => duyurular.firstWhere((d) => d.baslik == 'Sınama duyurusu');
  await sina('başkan anketli duyuru yayımlar, öğrenci bildirim alır ve oy verir', () async {
    Kullanici mert = await giris('yonetici');
    bekle(duyurular.length > 3, 'örnek duyurular ${duyurular.length}');
    kulupDuyurusuYayimla(
        kulupler.firstWhere((k) => k.baskanEposta == mert.eposta),
        const DuyuruBilgisi(
            baslik: 'Sınama duyurusu',
            ozet: 'Kısa özet metni',
            metin: 'Uçtan uca sınama için yayımlanan duyuru metni.',
            anketSorusu: 'Hangi gün?',
            anketSecenekleri: ['Pazartesi', 'Salı']));
    await yazilsin();
    await giris('ogrenci');
    bekle(
        duyurular.first.baslik == 'Sınama duyurusu', 'ilk sırada değil: ${duyurular.first.baslik}');
    bekle(bildirimlerim.any((b) => b.aciklama.contains('Sınama duyurusu')), 'bildirim yok');
    anketeOyVer(duyuru(), 1);
    yorumYap(duyuru(), 'Sınama yorumu');
    tumBildirimleriOkunduYap();
    await yazilsin();
    await giris('ogrenci');
    bekle(duyuru().anket!.oylar[aktifKullanici!.eposta] == 1, 'oy yok');
    bekle(
        okunmamisBildirimSayisi() == 0,
        'okunmamış: ${[
          for (Bildirim b in bildirimlerim)
            if (!bildirimOkunduMu(b)) '${b.baslik} ${b.alicilar} ${b.okuyanlar}'
        ]}');
  });
  await sina('başkan yorumu kaldırır', () async {
    await giris('yonetici');
    yorumuKaldir(duyuru(), duyuru().yorumlar.single);
    await yazilsin();
    await giris('can');
    bekle(duyuru().yorumlar.single.kaldirildi, 'kaldırılmamış');
  });
}

// Uygulamanın dışından (eski sürüm gibi) duyuru yazar
Future<void> _hamDuyuru(String baslik, Map<String, Object?> ek) async {
  Map<String, Object?> belge =
      Map.of(duyuruBelgesi(duyurular.firstWhere((d) => d.baslik == 'Sınama duyurusu')))
        ..addAll({'baslik': baslik, 'an': Timestamp.now(), 'oylar': <String, int>{}})
        ..remove('bitis')
        ..addAll(ek);
  await FirebaseFirestore.instance.collection(koleksiyonDuyurular).add(belge);
  await gelene(() => duyurular.any((d) => d.baslik == baslik), baslik);
}

Future<void> sureSinamalari() async {
  bool var_(String baslik) => duyurular.any((d) => d.baslik == baslik);
  await sina('süresi dolan duyuruyu sunucu öğrenciye göndermez', () async {
    await giris('admin');
    await _hamDuyuru('Süresi dolmuş',
        {'bitis': Timestamp.fromDate(DateTime.now().subtract(const Duration(days: 1)))});
    await giris('ogrenci');
    bekle(duyurular.length > 3, 'duyurular gelmedi ${duyurular.length}');
    bekle(!var_('Süresi dolmuş'), 'öğrenciye geldi');
    await giris('yonetici');
    bekle(var_('Süresi dolmuş'), 'kulübün başkanı göremiyor');
  });
  await sina('eski sürümün duyurusuna bitiş alanı eklenir ve öğrenciye ulaşır', () async {
    await giris('yonetici');
    await _hamDuyuru('Eski sürümden', const {});
    await yazilsin();
    await giris('ogrenci');
    bekle(var_('Eski sürümden'), 'öğrenciye ulaşmadı');
  });
}

Future<void> iliskiSinamalari() async {
  String mert = 'yonetici@kampus360.edu.tr', can = 'can@kampus360.edu.tr';
  String deniz = 'ogrenci@kampus360.edu.tr';
  await sina('takip karşı tarafa bildirim olarak ulaşır', () async {
    await giris('can');
    takipEt(deniz);
    await yazilsin();
    await giris('ogrenci');
    bekle(takipEdiyorMu(can, deniz), 'takip yok');
    bekle(takipEdiyorMu(deniz, mert), 'örnek takip yok');
    bekle(bildirimlerim.any((b) => b.olay == olayTakip), 'bildirim yok');
  });
  await sina('karşılıklı beğeni eşleşme olur, beğeni önceden sızmaz', () async {
    bekle(!tepkiler.any((t) => t.kimEposta == mert), 'beğeni sızdı');
    bekle(!begen(mert).eslesti, 'yerelde eşleşti');
    await gelene(() => eslesmelerim().isNotEmpty, 'eşleşme');
    await yazilsin();
    await giris('yonetici');
    bekle(eslesmelerim().single.kisi.eposta == deniz, 'karşı tarafta yok');
    bekle(bildirimlerim.any((b) => b.olay == olayEslesme), 'bildirim yok');
  });
  await sina('tek taraflı beğeni sessizce kalır', () async {
    await giris('ogrenci');
    begen(kullanicilar.firstWhere((k) => k.adSoyad == 'Gerçek Öğrenci').eposta);
    await yazilsin();
    await yazilsin();
    bekle(eslesmelerim().length == 1, 'eşleşti');
  });
  await sina('engel takibi siler ve iki tarafta görünür', () async {
    await giris('ogrenci');
    kullaniciyiEngelle(can);
    await yazilsin();
    await giris('can');
    bekle(engelVarMi(can, deniz), 'engel yok');
    bekle(!takipEdiyorMu(can, deniz), 'takip duruyor');
    await giris('ogrenci');
    engeliKaldir(can);
    await yazilsin();
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!const bool.fromEnvironment('EMULATOR')) throw 'Yalnızca emülatörde çalışır';
  DebugPrintCallback asil = debugPrint;
  debugPrint = (String? m, {int? wrapWidth}) {
    if (m != null && (m.contains('yazılamadı') || m.contains('okunamadı'))) hatalar.add(m);
    asil(m, wrapWidth: wrapWidth);
  };
  runApp(MaterialApp(
    home: Scaffold(
      body: ValueListenableBuilder(
        valueListenable: rapor,
        builder: (_, satirlar, __) => ListView(children: [for (String s in satirlar) Text(s)]),
      ),
    ),
  ));
  await firebaseBaslat();
  veritabaniniBagla();
  await sinamalar();
  yaz('BITTI gecen=$gecen kalan=$kalan');
}
