import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'etkinlik_sosyal.dart' show yedekListeyiIlerlet;
import 'etkinlik_verileri.dart';

// KULÜP ETKİNLİĞİ YÖNETİMİ (Modül B + Aşama 3 yetki kuralları)
// Ekranlar buradaki fonksiyonları çağırır; her biri kişinin O kulüpteki yetkisini
// kontrol eder (kulup_yetkileri.dart) ve işlemi kulübün işlem geçmişine yazar.
//
//  • Kulüp etkinliği "talep" olarak oluşturulur; üniversite admini onaylayınca yayımlanır.
//  • Yayındaki etkinlikte yapılan değişiklik de admin onayına gider; onaylanana kadar
//    öğrenciler eski bilgileri görür. Böylece üniversite onayı atlanamaz.
//  • İptal, katılım kararı, yoklama ve etkinlik sonrası paylaşım kulüp yetkisiyle yapılır.
//  • Sosyal ağ: doğrulanmış öğrenciler de kendi etkinliğini açabilir (bkz. en alttaki "ÖĞRENCİ
//    ETKİNLİKLERİ" bölümü). Kulüp etkinliğinde yetki kulüp rolünden, öğrenci etkinliğinde
//    etkinliği açan kişiden gelir; ikisi birbirine karışmaz.

// Etkinliği düzenleyen kulüp; kulübe ait değilse (ör. Kariyer Merkezi) yönetilemez
Kulup _kulubu(Etkinlik etkinlik) {
  // Öğrenci etkinliğinin düzenleyeni kişidir; adı bir kulübe benzese bile kulüp yetkisi geçmez
  if (etkinlik.kisiEtkinligi) throw const YetkiHatasi('Bu etkinlik bir kulübe ait değil');
  Kulup? kulup = kulupBul(etkinlik.duzenleyen);
  if (kulup == null) throw const YetkiHatasi('Bu etkinlik bir kulübe ait değil');
  return kulup;
}

// Etkinliği yönetebilir mi? Kulüp etkinliğinde kulüp yetkisi, öğrenci etkinliğinde etkinliği açan kişi.
bool etkinligiYonetebilir(Etkinlik etkinlik, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (etkinlik.kisiEtkinligi) {
    return kullanici != null && kullanici.eposta == etkinlik.olusturanEposta;
  }
  return etkinligiYonetebilirMi(etkinlik.duzenleyen, kullanici);
}

// Listelerde görünsün mü?
//  • Admin her şeyi görür; öğrenci etkinliğini açan kişi kendi etkinliğini her durumda görür.
//  • Öğrenci etkinliği yalnızca aynı üniversitenin DOĞRULANMIŞ öğrencilerine görünür.
//  • Kulüp etkinliği, başka bir üniversiteye doğrulanmış kişiye görünmez (doğrulanmamış
//    kişiler eskisi gibi görür).
//  • Onay bekleyen / reddedilen etkinliği yalnızca yöneticileri ve admin görür.
// Üniversite bilgisi istemciden değil, kişinin doğrulanmış kaydından okunur.
bool etkinlikGorunurMu(Etkinlik etkinlik, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici?.rol == rolAdmin) return true;
  if (etkinlik.kisiEtkinligi && etkinlik.olusturanEposta == kullanici?.eposta) return true;
  Universite? universite = kullaniciUniversitesi(kullanici);
  if (etkinlik.kisiEtkinligi) {
    if (universite == null || universite.id != etkinlik.universiteId) return false;
  } else if (universite != null && universite.id != etkinlik.universiteId) {
    return false;
  }
  if (etkinlik.yayinda) return true;
  return etkinligiYonetebilir(etkinlik, kullanici);
}

// Form bilgilerinin kuralları (talep ve değişiklik için ortak)
void _bilgiyiKontrolEt(EtkinlikBilgisi bilgi, {int enAzKontenjan = 1}) {
  if (bilgi.ad.trim().length < 3) throw const YetkiHatasi('Etkinlik adı en az 3 karakter olmalı');
  if (bilgi.yer.trim().isEmpty) throw const YetkiHatasi('Yer boş olamaz');
  if (bilgi.aciklama.trim().length < 10) {
    throw const YetkiHatasi('Açıklama en az 10 karakter olmalı');
  }
  if (!bilgi.tarih.isAfter(bugun)) throw const YetkiHatasi('Tarih bugünden sonra olmalı');
  if (bilgi.kontenjan < enAzKontenjan) {
    throw YetkiHatasi(
      enAzKontenjan > 1
          ? 'Kontenjan şu anki katılımcı sayısından ($enAzKontenjan) az olamaz'
          : 'Kontenjan en az 1 olmalı',
    );
  }
}

void _bilgiyiUygula(Etkinlik etkinlik, EtkinlikBilgisi bilgi) {
  bool gezi = bilgi.tur == 'Gezi';
  etkinlik
    ..ad = bilgi.ad.trim()
    ..tur = bilgi.tur
    ..tarih = bilgi.tarih
    ..yer = bilgi.yer.trim()
    ..kontenjan = bilgi.kontenjan
    ..aciklama = bilgi.aciklama.trim()
    ..kategori = bilgi.kategori
    ..katilimOnayli = bilgi.katilimOnayli
    ..afisKaynagi = bilgi.afisKaynagi
    ..ikon = etkinlik.gorsel == null ? (gezi ? Icons.directions_bus : Icons.event) : etkinlik.ikon;
}

void _bildir(String baslik, String aciklama, IconData ikon,
    {String tur = 'genel', Set<String>? alicilar}) {
  bildirimler.insert(
    0,
    Bildirim(
        baslik: baslik,
        aciklama: aciklama,
        zaman: 'şimdi',
        ikon: ikon,
        tur: tur,
        alicilar: alicilar),
  );
}

// Kulüp etkinliğinde kulübün işlem geçmişine, öğrenci etkinliğinde "Etkinlikler" alanına yazar
void _denetle(Etkinlik etkinlik, Kulup? kulup, Kullanici? yapan, String islem, String ayrinti) {
  if (kulup != null) {
    islemKaydet(kulup, yapan, islem, ayrinti);
  } else {
    yonetimIslemiKaydet(alanEtkinlikler, yapan, islem, ayrinti);
  }
}

Set<String> _katilimcilar(Etkinlik etkinlik) => {
      for (Katilim k in katilimlar)
        if (k.etkinlik == etkinlik && k.durum != durumKatilimRet) k.eposta,
    };

// Kulüp etkinliğinde eskisi gibi herkese; öğrenci etkinliğinde yalnızca ilgili kişilere
// (etkinliği açan ya da katılım bildirenler) bildirim gider.
void _duyur(Etkinlik etkinlik, String baslik, String aciklama, IconData ikon,
    {String tur = 'genel', bool sahibine = false}) {
  if (!etkinlik.kisiEtkinligi) {
    _bildir(baslik, aciklama, ikon, tur: tur);
    return;
  }
  Set<String> alicilar = sahibine ? {etkinlik.olusturanEposta!} : _katilimcilar(etkinlik);
  if (alicilar.isEmpty) return;
  bildirimler.insert(
    0,
    Bildirim(
        baslik: baslik,
        aciklama: aciklama,
        zaman: 'şimdi',
        ikon: ikon,
        tur: tur,
        alicilar: alicilar),
  );
}

// Öğrenci etkinliğini yalnızca açan kişi ya da admin yönetebilir; yetkisiz deneme kaydedilir
void _sahibiVeyaAdmin(Etkinlik etkinlik, Kullanici? yapan, String islem) {
  if (yapan?.rol == rolAdmin || (yapan != null && yapan.eposta == etkinlik.olusturanEposta)) return;
  yonetimIslemiKaydet(alanEtkinlikler, yapan, islemYetkisizDeneme, '${etkinlik.ad} · $islem');
  throw const YetkiHatasi('Bu etkinliği yönetme yetkin yok');
}

// ---------------- TALEP VE ÜNİVERSİTE ONAYI ----------------

// Yeni etkinlik talebi: "Onay bekliyor" olarak eklenir, öğrenciler henüz görmez
Etkinlik etkinlikTalebiOlustur(Kulup kulup, EtkinlikBilgisi bilgi, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiEtkinlikYonet, islemEtkinlikOlusturuldu, yapan: yapan);
  _bilgiyiKontrolEt(bilgi);
  bool gezi = bilgi.tur == 'Gezi';
  Etkinlik etkinlik = Etkinlik(
    ad: bilgi.ad.trim(),
    tur: bilgi.tur,
    tarih: bilgi.tarih,
    yer: bilgi.yer.trim(),
    kontenjan: bilgi.kontenjan,
    katilimciSayisi: 0,
    aciklama: bilgi.aciklama.trim(),
    duzenleyen: kulup.ad,
    ikon: gezi ? Icons.directions_bus : Icons.event,
    renk: gezi ? const Color(0xFFDCEDC8) : const Color(0xFFCFE0FF),
    ikonRengi: const Color(0xFF231F20),
    onayDurumu: etkinlikOnayBekliyor,
    kategori: bilgi.kategori,
    katilimOnayli: bilgi.katilimOnayli,
    afisKaynagi: bilgi.afisKaynagi,
  );
  etkinlikler.add(etkinlik);
  islemKaydet(kulup, yapan, islemEtkinlikOlusturuldu, etkinlik.ad);
  return etkinlik;
}

// Düzenleme. Henüz yayımlanmamış (bekleyen / reddedilen) talep doğrudan güncellenir
// ve yeniden onaya gider. Yayındaki etkinlikte değişiklik onay bekler.
// Döner: değişiklik onaya gittiyse true
bool etkinligiDuzenle(Etkinlik etkinlik, EtkinlikBilgisi bilgi, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (etkinlik.kisiEtkinligi) return ogrenciEtkinliginiDuzenle(etkinlik, bilgi, yapan: yapan);
  Kulup kulup = _kulubu(etkinlik);
  yetkiGerektir(kulup, yetkiEtkinlikYonet, islemEtkinlikDuzenlendi, yapan: yapan);
  if (etkinlik.iptalEdildi) throw const YetkiHatasi('İptal edilen etkinlik düzenlenemez');
  if (!yaklasanMi(etkinlik, bugun)) throw const YetkiHatasi('Geçmiş etkinlik düzenlenemez');

  if (!etkinlik.yayinda) {
    _bilgiyiKontrolEt(bilgi);
    _bilgiyiUygula(etkinlik, bilgi);
    etkinlik
      ..onayDurumu = etkinlikOnayBekliyor
      ..redNedeni = '';
    islemKaydet(kulup, yapan, islemEtkinlikDuzenlendi, '${etkinlik.ad} · yeniden onaya gönderildi');
    return true;
  }
  _bilgiyiKontrolEt(bilgi, enAzKontenjan: etkinlik.katilimciSayisi);
  etkinlik.bekleyenDegisiklik = bilgi;
  islemKaydet(
      kulup, yapan, islemEtkinlikDuzenlendi, '${etkinlik.ad} · değişiklik onaya gönderildi');
  return true;
}

// Admin'in onay listesi: yeni talepler ve değişiklik talepleri
List<Etkinlik> onayBekleyenEtkinlikler() => [
      for (Etkinlik etkinlik in etkinlikler)
        if (!etkinlik.iptalEdildi &&
            (etkinlik.onayDurumu == etkinlikOnayBekliyor || etkinlik.bekleyenDegisiklik != null))
          etkinlik,
    ];

// Yalnızca üniversite admini sonuçlandırır. Ret nedeni kulübe bildirilir.
void etkinlikTalebiniSonuclandir(
  Etkinlik etkinlik,
  bool onay, {
  String neden = '',
  Kullanici? yapan,
}) {
  yapan ??= aktifKullanici;
  Kulup? kulup = etkinlik.kisiEtkinligi ? null : _kulubu(etkinlik);
  if (yapan?.rol != rolAdmin) {
    _denetle(etkinlik, kulup, yapan, islemYetkisizDeneme,
        '$islemEtkinlikOnay (üniversite yetkisi gerekir)');
    throw const YetkiHatasi('Etkinlikleri yalnızca üniversite yönetimi onaylayabilir');
  }
  if (!onay && neden.trim().length < 5) {
    throw const YetkiHatasi('Ret nedeni en az 5 karakter olmalı');
  }

  // 1) Değişiklik talebi
  EtkinlikBilgisi? degisiklik = etkinlik.bekleyenDegisiklik;
  if (etkinlik.yayinda && degisiklik != null) {
    etkinlik.bekleyenDegisiklik = null;
    if (onay) {
      _bilgiyiUygula(etkinlik, degisiklik);
      yedekListeyiIlerlet(etkinlik); // kontenjan arttıysa sıradakiler katılımcı olur
      _duyur(
        etkinlik,
        'Etkinlik güncellendi',
        '${etkinlik.ad} · ${tarihYazisi(etkinlik.tarih)} ${saatYazisi(etkinlik.tarih)} · '
            '${etkinlik.yer}',
        Icons.edit_calendar_outlined,
        tur: 'katilim',
      );
    } else {
      _duyur(etkinlik, 'Değişiklik reddedildi', '${etkinlik.ad}: ${neden.trim()}', Icons.cancel,
          sahibine: true);
    }
    _denetle(etkinlik, kulup, yapan, islemEtkinlikOnay,
        '${etkinlik.ad} · değişiklik ${onay ? 'onaylandı' : 'reddedildi'}');
    return;
  }

  // 2) Yeni etkinlik talebi
  if (etkinlik.onayDurumu != etkinlikOnayBekliyor) {
    throw const YetkiHatasi('Bu etkinlik için bekleyen bir talep yok');
  }
  if (onay) {
    etkinlik.onayDurumu = etkinlikYayinda;
    if (kulup == null) {
      _duyur(etkinlik, 'Etkinliğin yayımlandı', etkinlik.ad, Icons.event_available, sahibine: true);
    } else {
      _bildir(
        etkinlik.tur == 'Gezi' ? 'Yeni gezi yayımlandı' : 'Yeni etkinlik yayımlandı',
        '${kulup.ad}: ${etkinlik.ad}',
        Icons.notifications,
      );
    }
  } else {
    etkinlik
      ..onayDurumu = etkinlikReddedildi
      ..redNedeni = neden.trim();
    _duyur(etkinlik, 'Etkinlik talebi reddedildi', '${etkinlik.ad}: ${neden.trim()}', Icons.cancel,
        sahibine: true);
  }
  _denetle(etkinlik, kulup, yapan, islemEtkinlikOnay, '${etkinlik.ad} · ${etkinlik.onayDurumu}');
}

// ---------------- İPTAL ----------------

void etkinligiIptalEt(Etkinlik etkinlik, String neden, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup? kulup;
  if (etkinlik.kisiEtkinligi) {
    _sahibiVeyaAdmin(etkinlik, yapan, islemKisiEtkinligiIptal);
  } else {
    kulup = _kulubu(etkinlik);
    yetkiGerektir(kulup, yetkiEtkinlikIptal, islemEtkinlikIptal, yapan: yapan);
  }
  if (etkinlik.iptalEdildi) throw const YetkiHatasi('Etkinlik zaten iptal edilmiş');
  if (!yaklasanMi(etkinlik, bugun)) throw const YetkiHatasi('Geçmiş etkinlik iptal edilemez');
  if (neden.trim().length < 5) throw const YetkiHatasi('İptal nedeni en az 5 karakter olmalı');
  etkinlik
    ..iptalEdildi = true
    ..iptalNedeni = neden.trim()
    ..bekleyenDegisiklik = null;
  // Katılım bildirenlere duyurulur
  if (katilimlar.any((k) => k.etkinlik == etkinlik)) {
    _duyur(etkinlik, 'Etkinlik iptal edildi', '${etkinlik.ad}: ${neden.trim()}', Icons.event_busy,
        tur: 'katilim');
  }
  _denetle(etkinlik, kulup, yapan, islemEtkinlikIptal, etkinlik.ad);
}

// ---------------- KATILIM BAŞVURULARI VE YOKLAMA ----------------

// Onay gereken etkinlikte katılım kararı. Kabulde yer varsa katılımcı, yoksa yedek.
void katilimKarariVer(Katilim katilim, bool kabul, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Etkinlik etkinlik = katilim.etkinlik;
  Kulup kulup = _kulubu(etkinlik);
  yetkiGerektir(kulup, yetkiEtkinlikBasvuruOnayla, islemKatilimKarari, yapan: yapan);
  if (katilim.durum != durumKatilimOnayBekliyor) {
    throw const YetkiHatasi('Bu katılım başvurusu zaten sonuçlandırılmış');
  }
  if (etkinlik.iptalEdildi) throw const YetkiHatasi('Etkinlik iptal edilmiş');

  String sonuc;
  if (!kabul) {
    katilim.durum = durumKatilimRet;
    sonuc = 'Katılım başvurun reddedildi';
  } else if (kontenjanDoluMu(etkinlik)) {
    // Sıra, bu kişi yedeğe geçmeden önceki yedek sayısına göre verilir
    katilim.yedekSirasi = yedekSayisi(etkinlik) + 1;
    katilim.durum = durumYedek;
    sonuc = 'Kontenjan dolu, yedek listeye alındın';
  } else {
    katilim.durum = durumKatiliyor;
    etkinlik.katilimciSayisi++;
    sonuc = 'Katılımın onaylandı';
  }
  _bildir(sonuc, etkinlik.ad, kabul ? Icons.event_available : Icons.cancel,
      tur: 'katilim', alicilar: {katilim.eposta});
  islemKaydet(kulup, yapan, islemKatilimKarari, '${katilim.adSoyad} · ${katilim.durum}');
}

// Girişte katılım kodunu doğrular ve "geldi" olarak işaretler.
// Döner: girişi yapılan katılım kaydı
Katilim yoklamaAl(Etkinlik etkinlik, String kod, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup kulup = _kulubu(etkinlik);
  // Yoklamayı etkinliği yöneten ya da katılımları onaylayan yönetici alabilir
  if (!etkinligiYonetebilirMi(etkinlik.duzenleyen, yapan)) {
    islemKaydet(kulup, yapan, islemYetkisizDeneme, '$islemYoklama (etkinlik yetkisi yok)');
    throw const YetkiHatasi('Bu etkinliğin yoklamasını alma yetkin yok');
  }
  if (!etkinlik.yayinda || etkinlik.iptalEdildi) {
    throw const YetkiHatasi('Yayında olmayan etkinlikte yoklama alınamaz');
  }
  String aranan = kod.trim().toUpperCase();
  Katilim? katilim;
  for (Katilim kayit in katilimlar) {
    if (kayit.etkinlik == etkinlik && kayit.kod == aranan) katilim = kayit;
  }
  if (katilim == null) throw const YetkiHatasi('Bu kod bu etkinlikte kayıtlı değil');
  if (katilim.durum != durumKatiliyor) {
    throw YetkiHatasi('${katilim.adSoyad} katılımcı listesinde değil (${katilim.durum})');
  }
  if (katilim.geldi) throw YetkiHatasi('${katilim.adSoyad} girişini zaten yaptı');
  katilim.geldi = true;
  islemKaydet(kulup, yapan, islemYoklama, '${etkinlik.ad} · ${katilim.adSoyad}');
  return katilim;
}

// ---------------- ETKİNLİK SONRASI PAYLAŞIM ----------------

void etkinlikSonrasiPaylas(
  Etkinlik etkinlik,
  String metin, {
  String? fotograf,
  Kullanici? yapan,
}) {
  yapan ??= aktifKullanici;
  Kulup kulup = _kulubu(etkinlik);
  yetkiGerektir(kulup, yetkiEtkinlikYonet, islemEtkinlikPaylasim, yapan: yapan);
  if (!etkinlik.yayinda || etkinlik.iptalEdildi) {
    throw const YetkiHatasi('Yalnızca gerçekleşen etkinlik için paylaşım yapılır');
  }
  if (yaklasanMi(etkinlik, bugun)) {
    throw const YetkiHatasi('Paylaşım etkinlik bittikten sonra yapılabilir');
  }
  if (metin.trim().length < 10) throw const YetkiHatasi('Paylaşım en az 10 karakter olmalı');
  etkinlik
    ..sonrasiPaylasim = metin.trim()
    ..sonrasiFotograf = fotograf;
  _bildir('${kulup.ad} paylaştı', '${etkinlik.ad} etkinliğinden notlar', Icons.photo_library,
      tur: 'katilim');
  islemKaydet(kulup, yapan, islemEtkinlikPaylasim, etkinlik.ad);
}

// ---------------- ÖĞRENCİ ETKİNLİKLERİ ----------------
// Doğrulanmış her öğrenci kendi üniversitesinde etkinlik açabilir. "Gerektiğinde admin onayı":
//  • Sosyal buluşma ve spor etkinlikleri (en fazla 30 kişilik) onaysız yayımlanır;
//  • Workshop, seminer ya da daha kalabalık etkinlikler admin onayına gider;
//  • Konser, konferans, kariyer ve kulüp etkinliği resmî kategoridir: yalnızca kulüp açar.
// Üniversite, kişinin doğrulanmış kaydından okunur; istemci başka üniversite söyleyemez.
// Firebase'de oluşturma bir Cloud Function'dır: yayın durumunu istemci yazamaz, Security Rules
// etkinlikler/{id} belgesinde olusturanUid == request.auth.uid ve durum alanının değişmezliğini
// zorlar. Tarih Firestore Timestamp (UTC) olarak yazılır, bkz. etkinlikAniUtc.

const String alanEtkinlikler = 'Etkinlikler';
const String islemKisiEtkinligiOlusturuldu = 'Öğrenci etkinliği oluşturuldu';
const String islemKisiEtkinligiDuzenlendi = 'Öğrenci etkinliği düzenlendi';
const String islemKisiEtkinligiIptal = 'Öğrenci etkinliği iptal edildi';

const List<String> ogrenciKategorileri = [
  kategoriSosyal,
  kategoriSpor,
  kategoriWorkshop,
  kategoriSeminer
];
const List<String> onaysizKategoriler = [kategoriSosyal, kategoriSpor];
const int enFazlaOnaysizKontenjan = 30;
const int enFazlaOgrenciEtkinligi = 3;
const int enFazlaEtkinlikKontenjani = 500;
const int enFazlaEtkinlikAdi = 80;
const int enFazlaEtkinlikYeri = 100;
const int enFazlaEtkinlikAciklamasi = 1000;
const int enUzakEtkinlikGunu = 365;

// + butonu: etkinlik yönetme yetkisi olan kulüp yöneticisi ya da doğrulanmış öğrenci
bool etkinlikOlusturabilirMi([Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null || kullanici.rol == rolAdmin) return false;
  return yonetilenKulupler(yetki: yetkiEtkinlikYonet, kullanici: kullanici).isNotEmpty ||
      universiteDogrulandiMi(kullanici);
}

// Bu bilgilerle açılan öğrenci etkinliği admin onayı ister mi?
bool ogrenciEtkinligiOnayGerekirMi(EtkinlikBilgisi bilgi) =>
    !onaysizKategoriler.contains(bilgi.kategori) || bilgi.kontenjan > enFazlaOnaysizKontenjan;

void _ogrenciBilgisiniKontrolEt(EtkinlikBilgisi bilgi, {int enAzKontenjan = 1}) {
  String ad = bilgi.ad.trim();
  if (ad.length < 3) throw const YetkiHatasi('Etkinlik adı en az 3 karakter olmalı');
  if (ad.length > enFazlaEtkinlikAdi) {
    throw const YetkiHatasi('Etkinlik adı en fazla $enFazlaEtkinlikAdi karakter olabilir');
  }
  String yer = bilgi.yer.trim();
  if (yer.isEmpty) throw const YetkiHatasi('Yer boş olamaz');
  if (yer.length > enFazlaEtkinlikYeri) {
    throw const YetkiHatasi('Yer en fazla $enFazlaEtkinlikYeri karakter olabilir');
  }
  String aciklama = bilgi.aciklama.trim();
  if (aciklama.length < 10) throw const YetkiHatasi('Açıklama en az 10 karakter olmalı');
  if (aciklama.length > enFazlaEtkinlikAciklamasi) {
    throw const YetkiHatasi('Açıklama en fazla $enFazlaEtkinlikAciklamasi karakter olabilir');
  }
  if (!bilgi.tarih.isAfter(bugun)) throw const YetkiHatasi('Tarih bugünden sonra olmalı');
  if (bilgi.tarih.isAfter(bugun.add(const Duration(days: enUzakEtkinlikGunu)))) {
    throw const YetkiHatasi('Etkinlik en fazla 1 yıl sonrasına planlanabilir');
  }
  if (bilgi.tur != 'Etkinlik') throw const YetkiHatasi('Öğrenciler yalnızca etkinlik açabilir');
  if (!ogrenciKategorileri.contains(bilgi.kategori)) {
    throw const YetkiHatasi('Bu kategoride etkinliği yalnızca kulüpler açabilir');
  }
  if (bilgi.kontenjan < enAzKontenjan) {
    throw YetkiHatasi(
      enAzKontenjan > 1
          ? 'Kontenjan şu anki katılımcı sayısından ($enAzKontenjan) az olamaz'
          : 'Kontenjan en az 1 olmalı',
    );
  }
  if (bilgi.kontenjan > enFazlaEtkinlikKontenjani) {
    throw const YetkiHatasi('Kontenjan en fazla $enFazlaEtkinlikKontenjani olabilir');
  }
}

Etkinlik ogrenciEtkinligiOlustur(EtkinlikBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  Universite? universite = kullaniciUniversitesi(kisi);
  if (universite == null) {
    throw const YetkiHatasi('Etkinlik açmak için önce üniversiteni doğrulamalısın.');
  }
  _ogrenciBilgisiniKontrolEt(bilgi);
  int aktif = etkinlikler
      .where((e) =>
          e.olusturanEposta == kisi.eposta &&
          !e.iptalEdildi &&
          e.onayDurumu != etkinlikReddedildi &&
          yaklasanMi(e, bugun))
      .length;
  if (aktif >= enFazlaOgrenciEtkinligi) {
    throw const YetkiHatasi(
        'Aynı anda en fazla $enFazlaOgrenciEtkinligi etkinliğin olabilir. Birini iptal et ya da bitmesini bekle.');
  }
  // Çift dokunuşla aynı etkinliğin iki kez açılmasını önler
  bool ayni = etkinlikler.any((e) =>
      e.olusturanEposta == kisi.eposta &&
      e.ad == bilgi.ad.trim() &&
      e.tarih == bilgi.tarih &&
      !e.iptalEdildi);
  if (ayni) throw const YetkiHatasi('Aynı etkinliği zaten oluşturdun');

  Etkinlik etkinlik = Etkinlik(
    ad: bilgi.ad.trim(),
    tur: 'Etkinlik',
    tarih: bilgi.tarih,
    yer: bilgi.yer.trim(),
    kontenjan: bilgi.kontenjan,
    katilimciSayisi: 0,
    aciklama: bilgi.aciklama.trim(),
    duzenleyen: kisi.adSoyad,
    ikon: Icons.event,
    renk: const Color(0xFFCFE0FF),
    ikonRengi: const Color(0xFF231F20),
    kategori: bilgi.kategori,
    universiteId: universite.id,
    olusturanEposta: kisi.eposta,
    onayDurumu: ogrenciEtkinligiOnayGerekirMi(bilgi) ? etkinlikOnayBekliyor : etkinlikYayinda,
    afisKaynagi: bilgi.afisKaynagi,
  );
  etkinlikler.add(etkinlik);
  yonetimIslemiKaydet(alanEtkinlikler, kisi, islemKisiEtkinligiOlusturuldu,
      '${etkinlik.ad} · ${etkinlik.onayDurumu}');
  return etkinlik;
}

// Döner: değişiklik admin onayına gittiyse true; doğrudan uygulandıysa false
bool ogrenciEtkinliginiDuzenle(Etkinlik etkinlik, EtkinlikBilgisi bilgi, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yapan == null || yapan.eposta != etkinlik.olusturanEposta) {
    yonetimIslemiKaydet(alanEtkinlikler, yapan, islemYetkisizDeneme,
        '${etkinlik.ad} · $islemKisiEtkinligiDuzenlendi');
    throw const YetkiHatasi('Bu etkinliği düzenleme yetkin yok');
  }
  if (etkinlik.iptalEdildi) throw const YetkiHatasi('İptal edilen etkinlik düzenlenemez');
  if (!yaklasanMi(etkinlik, bugun)) throw const YetkiHatasi('Geçmiş etkinlik düzenlenemez');
  _ogrenciBilgisiniKontrolEt(bilgi, enAzKontenjan: etkinlik.katilimciSayisi);
  bool onayGerekir = ogrenciEtkinligiOnayGerekirMi(bilgi);
  bool onayaGitti = false;
  if (!etkinlik.yayinda) {
    _bilgiyiUygula(etkinlik, bilgi);
    etkinlik
      ..katilimOnayli = false
      ..onayDurumu = onayGerekir ? etkinlikOnayBekliyor : etkinlikYayinda
      ..redNedeni = '';
    onayaGitti = onayGerekir;
  } else if (onayGerekir) {
    etkinlik.bekleyenDegisiklik = bilgi;
    onayaGitti = true;
  } else {
    _bilgiyiUygula(etkinlik, bilgi);
    etkinlik
      ..katilimOnayli = false
      ..bekleyenDegisiklik = null;
    yedekListeyiIlerlet(etkinlik); // kontenjan arttıysa sıradakiler katılımcı olur
    _duyur(
      etkinlik,
      'Etkinlik güncellendi',
      '${etkinlik.ad} · ${tarihYazisi(etkinlik.tarih)} ${saatYazisi(etkinlik.tarih)} · ${etkinlik.yer}',
      Icons.edit_calendar_outlined,
      tur: 'katilim',
    );
  }
  yonetimIslemiKaydet(alanEtkinlikler, yapan, islemKisiEtkinligiDuzenlendi,
      '${etkinlik.ad}${onayaGitti ? ' · onaya gönderildi' : ''}');
  return onayaGitti;
}
