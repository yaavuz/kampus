import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_verileri.dart' hide kampusKonumlari;
import 'package:kampus360/modul_g_indirimler/indirim_verileri.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_i_universite/universite_talepleri.dart';
import 'package:kampus360/modul_i_universite/universite_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/sikayet_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/modul_m_pazar/pazar_verileri.dart';
import 'package:kampus360/modul_n_ders_arkadasi/ders_verileri.dart';
import 'package:kampus360/modul_o_yonetim/moderasyon_verileri.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_verileri.dart';
import 'package:kampus360/modul_q_su_an/su_an_verileri.dart';
import 'package:kampus360/ortak/kimlik_servisi.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/veri/veri_durumu.dart';

import 'sinama_araclari.dart';

const String _deniz = 'ogrenci@kampus360.edu.tr';
const String _mert = 'yonetici@kampus360.edu.tr';
const String _elif = 'elif@kampus360.edu.tr';

Kullanici _kisi(String eposta) => kullanicilar.firstWhere((k) => k.eposta == eposta);

Future<void> mesajSinamalari() async {
  Sohbet ile(String eposta) =>
      sohbetler.firstWhere((s) => s.katilimcilar.contains(eposta) && s.katilimcilar.length == 2);

  await sina('mesaj karşı tarafa ulaşır, okundu bilgisi geri döner', () async {
    await giris('ogrenci');
    Sohbet s = ile(_mert);
    bekle(s.mesajlar.length == 2, 'örnek mesajlar ${s.mesajlar.length}');
    bekle(okunmamisMesajSayisi(s) == 1, 'okunmamış ${okunmamisMesajSayisi(s)}');
    Mesaj m = mesajGonder(s, 'Sınama mesajı');
    await Future.delayed(const Duration(milliseconds: 20)); // zamanları farklı olsun
    mesajGonder(s, 'İkinci');
    await yazilsin();
    await giris('yonetici');
    s = ile(_deniz);
    bekle(s.mesajlar.last.metin == 'İkinci', 'mesaj gelmedi');
    bekle(okunmamisMesajSayisi(s) == 2, 'okunmamış ${okunmamisMesajSayisi(s)}');
    List<Bildirim> b = bildirimlerim.where((b) => b.kaynak == 'mesaj:${s.no}').toList();
    bekle(b.length == 1 && b.single.aciklama.contains('2 mesaj'), 'bildirim ${b.length}');
    sohbetiOkunduSay(s);
    yaziyorBildir(s);
    await yazilsin();
    await giris('ogrenci');
    s = ile(_mert);
    m = s.mesajlar.firstWhere((x) => x.metin == 'Sınama mesajı');
    bekle(mesajOkunduMu(s, m), 'okundu dönmedi');
  });

  await sina('yeni sohbet açılır; yönetim ve üçüncü kişi göremez', () async {
    await giris('elif'); // hesabı daha önce hiç açılmadıysa profili de yoktur
    await giris('ogrenci');
    int once = sohbetler.length;
    Sohbet s = sohbetBaslat(_kisi(_elif));
    await yazilsin();
    await giris('ogrenci');
    bekle(sohbetler.length == once, 'boş sohbet kaydedildi');
    s = sohbetBaslat(_kisi(_elif));
    mesajGonder(s, 'Gizli söz');
    await yazilsin();
    await giris('elif');
    bekle(ile(_deniz).mesajlar.single.metin == 'Gizli söz', 'gelmedi');
    for (String kisi in ['yonetici', 'admin']) {
      await giris(kisi);
      bekle(!sohbetler.any((s) => s.mesajlar.any((m) => m.metin == 'Gizli söz')), '$kisi gördü');
    }
  });

  await sina('sohbet açıkken gelen mesaj canlı düşer', () async {
    await giris('elif');
    Sohbet s = ile(_deniz);
    List<String> kisiler = [_kisi(_deniz).kimlik!, aktifKullanici!.kimlik!]..sort();
    // Karşı tarafın cihazını taklit eder: belge doğrudan benim adıma değil sunucuya yazılır
    await FirebaseFirestore.instance.collection('mesajlar').add({
      'sohbetId': kisiler.join('_'),
      'kisiler': kisiler,
      'gonderen': aktifKullanici!.kimlik,
      'metin': 'Öteki cihazdan',
      'gorsel': null,
      'zaman': Timestamp.now(),
    });
    await gelene(() => s.mesajlar.any((m) => m.metin == 'Öteki cihazdan'), 'mesaj');
  });
}

Future<void> hikayeSinamalari() async {
  await sina('hikâye: görülme, tepki ve yanıt yalnızca sahibine ulaşır', () async {
    await giris('ogrenci');
    bekle(hikayeler.length > 4, 'örnek hikâye ${hikayeler.length}');
    int no = hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Sınama hikâyesi')).no;
    await yazilsin();
    Hikaye bul() => hikayeler.firstWhere((h) => h.no == no);
    Kullanici mert = await giris('yonetici');
    hikayeyiGorulduYap(bul(), mert);
    hikayeyeTepkiVer(bul(), '🔥');
    hikayeyeYanitVer(bul(), 'Harika');
    await yazilsin();
    await giris('elif');
    bekle(bul().gorenler.isEmpty && bul().yanitlar.isEmpty, 'üçüncü kişi gördü');
    await giris('ogrenci');
    bekle(bul().gorenler.contains(_mert), 'gören yok');
    bekle(bul().tepkiler[_mert] == '🔥', 'tepki yok');
    bekle(bul().yanitlar.single.metin == 'Harika', 'yanıt yok');
    hikayeyiSil(bul());
    await yazilsin();
    await giris('yonetici');
    bekle(!hikayeler.any((h) => h.no == no), 'silinen duruyor');
  });

  await sina('şu an: paylaşım ve katılma', () async {
    await giris('ogrenci');
    int no =
        aktivitePaylas(AktiviteBilgisi(kategori: 'Kahve içiyorum', konum: kampusKonumlari.first))
            .no;
    await yazilsin();
    Aktivite bul() => aktiviteler.firstWhere((a) => a.no == no);
    await giris('yonetici');
    bekle(aktiviteKatiliminiDegistir(bul()), 'katılmadı');
    await yazilsin();
    await giris('ogrenci');
    bekle(bul().katilanlar.contains(_mert), 'katılan yok');
    aktiviteyiSil(bul());
    await yazilsin();
    await giris('yonetici');
    bekle(!aktiviteler.any((a) => a.no == no), 'silinen duruyor');
  });
}

Future<void> kayitSinamalari() async {
  await sina('şu an grup sohbeti: katılan okur ve yazar, üçüncü kişi görmez', () async {
    await giris('ogrenci');
    int no =
        aktivitePaylas(AktiviteBilgisi(kategori: 'Kahve içiyorum', konum: kampusKonumlari.first))
            .no;
    await yazilsin();
    Aktivite bul() => aktiviteler.firstWhere((a) => a.no == no);
    await giris('yonetici');
    aktiviteKatiliminiDegistir(bul());
    await yazilsin();
    suAnMesajiGonder(bul(), 'Geliyorum');
    await yazilsin();
    await giris('elif');
    bekle(bul().mesajlar.isEmpty, 'üçüncü kişi gördü');
    await giris('ogrenci');
    bekle(suAnMesajlari(bul()).single.metin == 'Geliyorum', 'mesaj gelmedi');
    suAnMesajiGonder(bul(), 'Bekliyorum');
    await yazilsin();
    await giris('yonetici');
    bekle(suAnMesajlari(bul()).length == 2, 'yanıt gelmedi');
    // Vazgeçince mesajlar cihazdan da kalkar, yeniden katılınca geri gelir
    aktiviteKatiliminiDegistir(bul());
    await gelene(() => bul().mesajlar.isEmpty, 'mesajların kalkması');
    aktiviteKatiliminiDegistir(bul());
    await gelene(() => bul().mesajlar.length == 2, 'mesajların dönmesi');
    await giris('ogrenci');
    aktiviteyiSil(bul());
    await yazilsin();
  });

  await sina('kayıt: doğrulanmamış hesap girer ama talep gönderemez', () async {
    await cikisYap();
    String eposta = 'yeni${DateTime.now().millisecondsSinceEpoch}@gmail.com';
    Kullanici yeni = Kullanici(
        adSoyad: 'Yeni Kayıt',
        ogrenciNo: '100000001',
        eposta: eposta,
        sifre: '',
        rol: rolOgrenci,
        universiteAdi: 'Örnek Üniversitesi');
    bekle((await kayitOl(yeni, '1234567')).hata == 'Şifre çok zayıf', 'kısa şifre kabul edildi');
    KimlikSonucu s = await kayitOl(yeni, 'deneme123');
    bekle(s.basariliMi && s.epostaDogrulamasiGonderildi, 'kayıt: ${s.hata} ${s.aciklama}');
    Kullanici k = await giris(eposta);
    bekle(!k.epostaDogrulandi, 'doğrulanmış sayıldı');
    bekle(k.universiteAdi == 'Örnek Üniversitesi', 'üniversite adı: ${k.universiteAdi}');
    try {
      dogrulamaTalebiGonder('a@kampus360.edu.tr');
      throw 'talep kabul edildi';
    } on YetkiHatasi catch (h) {
      bekle(h.mesaj.contains('doğrula'), h.mesaj);
    }
  });

  await sina('şifre sıfırlama kayıtlı olmayan adreste de aynı yanıtı verir', () async {
    KimlikSonucu var_ = await sifreSifirlamaGonder(_deniz);
    KimlikSonucu yok = await sifreSifirlamaGonder('hicyok@ornek.test');
    bekle(var_.basariliMi && yok.basariliMi, '${var_.hata} / ${yok.hata}');
  });
}

Future<void> ilanSinamalari() async {
  await sina('kayıp eşya ve kaydedilen kampanya', () async {
    await giris('ogrenci');
    kayipEsyalar.insert(
      0,
      KayipEsya(
        tur: turKayip,
        kategori: 'Çanta',
        baslik: 'Sınama çantası',
        aciklama: 'Siyah',
        konum: 'Yemekhane',
        tarih: DateTime.now(),
        paylasanEposta: _deniz,
      ),
    );
    kampanyalar.first.kaydetDegistir();
    await yazilsin();
    await giris('yonetici');
    bekle(!kampanyalar.first.kaydedildi && kampanyalar.first.kaydedenler.isEmpty, 'kayıt sızdı');
    KayipEsya e = kayipEsyalar.firstWhere((e) => e.baslik == 'Sınama çantası');
    bekle(paylasanAdi(e) == 'Deniz Yaman', paylasanAdi(e));
    await giris('ogrenci');
    bekle(kampanyalar.first.kaydedildi, 'kampanya kaydı yok');
    kampanyalar.first.kaydetDegistir();
    kayipEsyalar.removeWhere((e) => e.baslik == 'Sınama çantası');
    await yazilsin();
    await giris('ogrenci');
    bekle(!kampanyalar.first.kaydedildi, 'kampanya kaydı silinmedi');
    bekle(!kayipEsyalar.any((e) => e.baslik == 'Sınama çantası'), 'duyuru silinmedi');
  });

  await sina('pazar ilanı: yayın, düzenleme, üniversite sınırı', () async {
    await giris('ogrenci');
    String id = ilanOlustur(const IlanBilgisi(
            baslik: 'Sınama kitabı', aciklama: 'Temiz kullanıldı', kategori: pazarKitap, fiyat: 90))
        .id;
    await yazilsin();
    await giris('yonetici');
    bekle(ilanBul(id)?.fiyat == 90, 'ilan yok');
    // Bu kişi "etkinlik" bölümünde aynı üniversiteye onaylanır; yalnız çalışınca doğrulanmamıştır
    Kullanici gercek = await giris('gercek@okul.tr');
    bool ayniUniversite = kullaniciUniversitesi(gercek)?.id == 'kampus360-universitesi';
    bekle((ilanBul(id) != null) == ayniUniversite, 'üniversite sınırı');
    await giris('ogrenci');
    ilanDurumunuDegistir(ilanBul(id)!, ilanRezerve);
    await yazilsin();
    await giris('yonetici');
    bekle(ilanBul(id)!.durum == ilanRezerve, 'durum gelmedi');
  });

  await sina('ders arkadaşı: istek, kabul, çalışma grubu', () async {
    await giris('ogrenci');
    String id = dersIlaniOlustur(const DersIlaniBilgisi(
      fakulte: 'Mühendislik',
      bolum: 'Bilgisayar',
      dersAdi: 'Sınama dersi',
      dersKodu: 'BIL999',
      sinif: '2. sınıf',
      calismaTercihi: tercihYuzYuze,
    )).id;
    await yazilsin();
    await giris('yonetici');
    katilmaIstegiGonder(dersIlaniBul(id)!, mesaj: 'Katılabilir miyim?');
    await yazilsin();
    await giris('ogrenci');
    DersIlani d = dersIlaniBul(id)!;
    bekle(d.istekler.single.mesaj == 'Katılabilir miyim?', 'istek yok');
    bekle(bildirimlerim.any((b) => b.kaynak == 'dersistek:${d.no}:$_mert'), 'bildirim yok');
    katilmaIsteginiSonuclandir(d, _mert, true);
    Grup g = calismaGrubuOlustur(d);
    await yazilsin();
    bekle(!bildirimlerim.any((b) => b.kaynak == 'dersistek:${d.no}:$_mert'), 'bildirim kaldı');
    await giris('yonetici');
    d = dersIlaniBul(id)!;
    bekle(d.katilimcilar.contains(_mert) && d.istekler.isEmpty, 'kabul gelmedi');
    bekle(d.grupNo == g.no && grupDavetlerim().any((x) => x.no == g.no), 'grup daveti yok');
    dersIlanindanAyril(d);
    await yazilsin();
    await giris('ogrenci');
    bekle(dersIlaniBul(id)!.katilimcilar.isEmpty, 'ayrılma gelmedi');
    dersIlaniniKapat(dersIlaniBul(id)!);
    grubuKapat(grupBul(g.no)!);
    await yazilsin();
  });
}

// Gerçek kopma: Firestore'un ağı kapatılıp açılır
Future<void> durumSinamalari() async {
  VeriDurumu durum = VeriDurumu.ornek;

  await sina('girişte her bölüm okunur, internet var görünür', () async {
    await giris('ogrenci');
    bekle(durum.okunamayanlar.isEmpty, 'okunamayan ${durum.okunamayanlar}');
    bekle(durum.durum(['gonderiler', 'gruplar', 'kulupler']) == BolumDurumu.hazir, 'hazır değil');
    await Future.delayed(const Duration(seconds: 4));
    bekle(!durum.cevrimdisi, 'internet varken yok dedi');
  });

  await sina('internet kopunca söyler, kayıtlar kalır; dönünce bekleyen gönderilir', () async {
    int adet = gonderiler.length;
    await FirebaseFirestore.instance.disableNetwork();
    await gelene(() => durum.cevrimdisi, 'internet yok bilgisi');
    bekle(gonderiler.length == adet, 'kayıtlar gitti');
    bekle(durum.durum(['gonderiler']) == BolumDurumu.hazir, 'dolu bölüm boş sayıldı');
    gonderiPaylas(const GonderiBilgisi(metin: 'Çevrimdışı', gorunurluk: gorunurlukHerkes));
    await Future.delayed(const Duration(seconds: 1));
    await FirebaseFirestore.instance.enableNetwork();
    await gelene(() => !durum.cevrimdisi, 'yeniden bağlanma');
    await yazilsin();
    await giris('yonetici');
    bekle(gonderiler.any((g) => g.metin == 'Çevrimdışı'), 'bekleyen gönderi ulaşmadı');
  });
}

// Engelli içerik bellekte bile durmamalı: ekran süzgeci değil, sunucunun verdiği liste denetlenir
Future<void> engelSinamalari() async {
  bool gonderisi(String eposta) => gonderiler.any((g) => g.yazarEposta == eposta);
  bool hikayesi(String eposta) => hikayeler.any((h) => h.yazarEposta == eposta);

  await sina('engellenenin içeriği iki tarafa da sunucudan gelmez, ötekiler gelir', () async {
    await giris('yonetici');
    gonderiPaylas(const GonderiBilgisi(metin: 'Mert engel', gorunurluk: gorunurlukHerkes));
    hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Mert hikâye'));
    aktivitePaylas(AktiviteBilgisi(kategori: 'Kahve içiyorum', konum: kampusKonumlari.first));
    await yazilsin();
    Kullanici deniz = await giris('ogrenci');
    gonderiPaylas(const GonderiBilgisi(metin: 'Deniz engel', gorunurluk: gorunurlukHerkes));
    await yazilsin();
    bekle(gonderisi(_mert) && hikayesi(_mert), 'engelden önce gelmedi');
    kullaniciyiEngelle(_mert);
    await gelene(
        () =>
            !gonderisi(_mert) &&
            !hikayesi(_mert) &&
            !aktiviteler.any((a) => a.yazarEposta == _mert) &&
            !gonderiYorumlari.any((y) => y.yazarEposta == _mert),
        'canlı kalkma');
    bekle(gonderiler.any((g) => g.yazarEposta == deniz.eposta), 'kendi gönderim gitti');
    bekle(gonderiler.any((g) => g.yazarEposta != deniz.eposta), 'ötekiler de gitti');
    bekle(hikayeler.isNotEmpty && aktiviteler.isNotEmpty, 'hikâye ya da şu an boşaldı');
    await giris('ogrenci');
    bekle(!gonderisi(_mert) && !hikayesi(_mert), 'yeniden girince geldi');
    bekle(gonderiler.length > 2 && hikayeler.isNotEmpty, 'yeniden girince akış boş');
    await giris('yonetici');
    bekle(!gonderisi(_deniz) && !hikayesi(_deniz), 'engellenen, engelleyeni aldı');
    bekle(gonderisi(_mert) && hikayesi(_mert), 'engellenen kendi içeriğini göremiyor');
  });

  await sina('engel kalkınca içerik canlı geri gelir', () async {
    await giris('ogrenci');
    engeliKaldir(_mert);
    await gelene(() => gonderisi(_mert) && hikayesi(_mert), 'geri dönme');
  });

  await sina('ondan fazla engel: sorgular bölünür, akış çalışır', () async {
    await giris('ogrenci');
    // Kimlikler harf sırasına göre bölünür: Mert'in önüne ve arkasına on ikişer kişi
    CollectionReference<Map<String, dynamic>> kayitlar =
        FirebaseFirestore.instance.collection('engellemeler');
    String ben = aktifKullanici!.kimlik!;
    List<String> kisiler = [
      for (int i = 10; i < 22; i++) ...['0kisi$i', 'zkisi$i']
    ];
    for (String k in kisiler) {
      await kayitlar
          .doc('${ben}_$k')
          .set({'engelleyen': ben, 'engellenen': k, 'zaman': Timestamp.now()});
    }
    await yazilsin();
    await yazilsin();
    bekle(gonderisi(_mert) && hikayesi(_mert), 'engelli olmayan kayboldu');
    kullaniciyiEngelle(_mert);
    await gelene(() => !gonderisi(_mert) && !hikayesi(_mert), 'kalkma');
    await giris('ogrenci');
    bekle(!gonderisi(_mert) && gonderisi(_deniz), 'yeniden girişte');
    bekle(gonderiler.map((g) => g.id).toSet().length == gonderiler.length, 'yinelenen gönderi');
    engeliKaldir(_mert);
    await gelene(() => gonderisi(_mert) && hikayesi(_mert), 'geri dönme');
    for (String k in kisiler) {
      await kayitlar.doc('${ben}_$k').delete();
    }
    await yazilsin();
  });
}

Future<void> sikayetSinamalari() async {
  await sina('hikâye şikâyeti yönetime ulaşır, yönetim hikâyeyi kaldırır', () async {
    await giris('ogrenci');
    String id = hikayePaylas(const HikayeBilgisi(tur: hikayeYazi, metin: 'Şikâyetlik hikâye')).id;
    await yazilsin();
    await giris('yonetici');
    sikayetEt(hedefHikaye, id, 'Uygunsuz içerik');
    await yazilsin();
    Kullanici admin = await giris('admin');
    SikayetGrubu g = sikayetKuyrugu(hedefTuru: hedefHikaye).single;
    bekle(g.kanit.single == 'Şikâyetlik hikâye', 'kanıt ${g.kanit}');
    sikayetiSonuclandir(g, kararKaldir, neden: 'sınama', yapan: admin);
    await yazilsin();
    await giris('ogrenci');
    bekle(hikayeBul(id) == null, 'hikâye duruyor');
  });

  await sina('şikâyet yönetime ulaşır, öğrenciler birbirininkini görmez', () async {
    await giris('ogrenci');
    gonderiPaylas(const GonderiBilgisi(metin: 'Şikâyetlik gönderi'));
    await yazilsin();
    String id = gonderiler.firstWhere((g) => g.metin == 'Şikâyetlik gönderi').id;
    await giris('yonetici');
    sikayetEt(hedefGonderi, id, 'Diğer', aciklama: 'sınama');
    Sohbet s = sohbetler.firstWhere((s) => s.katilimcilar.contains(_deniz));
    sikayetEt(hedefSohbet, '${s.no}', 'Diğer');
    await yazilsin();
    await giris('ogrenci');
    bekle(sikayetler.isEmpty, 'şikâyet edilen gördü');
    bekle(gonderiBul(id)!.durum == gonderiAktif, 'tek şikâyetle gizlendi');
    Kullanici admin = await giris('admin');
    SikayetGrubu g = sikayetKuyrugu(hedefTuru: hedefSohbet).single;
    bekle(sikayetEdilenKisi(g)?.eposta == _deniz, 'edilen ${sikayetEdilenKisi(g)?.eposta}');
    bekle(g.kanit.isNotEmpty, 'kanıt yok');
    sikayetiSonuclandir(g, kararYoksay, yapan: admin);
    sikayetiSonuclandir(sikayetKuyrugu(hedefTuru: hedefGonderi).single, kararKaldir, yapan: admin);
    await yazilsin();
    await giris('admin');
    bekle(sikayetKuyrugu().isEmpty, 'kuyruk boşalmadı');
    bekle(moderasyonKayitlari(alan: alanSikayetler).length == 3, 'kayıt yok');
    await giris('yonetici');
    bekle(gonderiBul(id) == null, 'kaldırılan görünüyor');
    bekle(islemGecmisi.every((k) => k.kulupAdi != alanSikayetler), 'yönetim kaydı sızdı');
  });

  await sina('üç kişinin şikâyeti gönderiyi incelemeye alır, yönetim geri açar', () async {
    await giris('ogrenci');
    gonderiPaylas(const GonderiBilgisi(metin: 'Çok şikâyetli', gorunurluk: gorunurlukHerkes));
    await yazilsin();
    String id = gonderiler.firstWhere((g) => g.metin == 'Çok şikâyetli').id;
    for (String kisi in ['yonetici', 'elif', 'gercek@okul.tr']) {
      await giris(kisi);
      bekle(gonderiBul(id) != null, '$kisi göremiyor');
      sikayetEt(hedefGonderi, id, 'Spam veya reklam');
      await yazilsin();
    }
    await giris('yonetici');
    // Bağlantı yeni döndüyse ilk yanıt cihazdaki kopyadan gelebilir; sunucununki beklenir
    await gelene(() => gonderiBul(id) == null, 'gizlenme');
    Kullanici admin = await giris('admin');
    bekle(gonderiBul(id)!.durum == gonderiGizli, 'durum ${gonderiBul(id)!.durum}');
    sikayetiSonuclandir(sikayetKuyrugu(hedefTuru: hedefGonderi).single, kararYoksay, yapan: admin);
    await yazilsin();
    await giris('yonetici');
    bekle(gonderiBul(id)?.durum == gonderiAktif, 'geri açılmadı');
  });
}
