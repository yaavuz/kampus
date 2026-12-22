// MODÜL M — ÖĞRENCİ PAZARI: ilan modeli ve kurallar (Faz 12)
//
// İkinci el kitap, ders notu, elektronik, öğrenci eşyası ve ücretsiz paylaşım ilanları.
// Kurallar ("sunucu" tarafı):
//  • İlanı yalnızca üniversitesini doğrulamış öğrenci verir; ilan o üniversiteye bağlanır
//    (üniversiteyi istemci seçemez) ve yalnızca aynı üniversitenin doğrulanmış öğrencileri görür.
//  • İlanı yalnızca sahibi düzenler; sahibi ya da yönetim kaldırır.
//  • Engelleşen kişiler birbirinin ilanını görmez.
//  • Yeterince şikâyet alan ilan, yönetim inceleyene kadar listeden çıkar.
//
// Firebase bağlanınca: pazarIlanlari/{id}. Okuma: aynı universiteId'ye sahip doğrulanmış
// kullanıcı (custom claim). Yazma: create'te saticiUid == auth.uid ve universiteId == claim;
// update yalnızca sahibine (durum alanı dahil), durum 'incelemede' ise yalnızca yönetime.
// Fotoğraflar Storage'da pazar/{uid}/{ilanId}/ altında, yalnızca image/* ve en fazla 5 MB.

import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';

const String pazarKitap = 'İkinci el kitap';
const String pazarNotlar = 'Ders notları';
const String pazarElektronik = 'Elektronik';
const String pazarEsya = 'Öğrenci eşyaları';
const String pazarUcretsiz = 'Ücretsiz paylaşım';
const List<String> pazarKategorileri = [
  pazarKitap,
  pazarNotlar,
  pazarElektronik,
  pazarEsya,
  pazarUcretsiz,
];

IconData pazarKategoriIkonu(String kategori) => switch (kategori) {
      pazarKitap => Icons.menu_book_outlined,
      pazarNotlar => Icons.description_outlined,
      pazarElektronik => Icons.devices_other_outlined,
      pazarEsya => Icons.chair_outlined,
      _ => Icons.volunteer_activism_outlined,
    };

const String ilanSatista = 'Satışta';
const String ilanRezerve = 'Rezerve';
const String ilanSatildi = 'Satıldı';
const String ilanKaldirildi = 'Kaldırıldı';
const String ilanIncelemede = 'İncelemede';
// Sahibinin seçebildiği durumlar
const List<String> ilanSahipDurumlari = [ilanSatista, ilanRezerve, ilanSatildi];

const int enFazlaAktifIlan = 20;
const int enAzIlanBasligi = 3;
const int enFazlaIlanBasligi = 80;
const int enAzIlanAciklamasi = 10;
const int enFazlaIlanAciklamasi = 1000;
const int enFazlaIlanFiyati = 100000; // TL
const int ilanGizlemeSikayetSayisi = 3;
const String alanPazarModerasyonu = 'Pazar moderasyonu';

DateTime Function() pazarSaati = DateTime.now;

class PazarIlani {
  final int no;
  String baslik;
  String aciklama;
  String kategori;
  int fiyat; // TL; ücretsiz paylaşımda 0
  String teslimYeri;
  String? fotograf;
  String durum;
  String saticiEposta;
  final String universiteId;
  final DateTime olusturma;
  DateTime guncelleme;
  String? incelemeOncesiDurum; // incelemeye alınırken eski durum saklanır

  PazarIlani({
    required this.no,
    required this.baslik,
    required this.aciklama,
    required this.kategori,
    required this.fiyat,
    required this.teslimYeri,
    this.fotograf,
    this.durum = ilanSatista,
    required this.saticiEposta,
    required this.universiteId,
    required this.olusturma,
    DateTime? guncelleme,
  }) : guncelleme = guncelleme ?? olusturma;

  String get id => 'ilan-$no';
  bool get ucretsiz => fiyat == 0;
  bool get acik => durum == ilanSatista || durum == ilanRezerve;
}

class IlanBilgisi {
  final String baslik;
  final String aciklama;
  final String kategori;
  final int fiyat;
  final String teslimYeri;
  final String? fotograf;

  const IlanBilgisi({
    required this.baslik,
    required this.aciklama,
    required this.kategori,
    this.fiyat = 0,
    this.teslimYeri = '',
    this.fotograf,
  });
}

String fiyatYazisi(PazarIlani ilan) => ilan.ucretsiz ? 'Ücretsiz' : '${ilan.fiyat} ₺';

List<PazarIlani> ornekPazarIlanlari() {
  DateTime simdi = DateTime.now();
  PazarIlani ilan(int no, String baslik, String aciklama, String kategori, int fiyat, String satici,
          String universite, int gunOnce,
          {String durum = ilanSatista, String yer = 'Merkez Kütüphane'}) =>
      PazarIlani(
        no: no,
        baslik: baslik,
        aciklama: aciklama,
        kategori: kategori,
        fiyat: fiyat,
        teslimYeri: yer,
        durum: durum,
        saticiEposta: satici,
        universiteId: universite,
        olusturma: simdi.subtract(Duration(days: gunOnce)),
      );
  return [
    ilan(
        1,
        'Calculus kitabı (Thomas, 14. baskı)',
        'Temiz kullanıldı, birkaç sayfada kurşun kalem notu var.',
        pazarKitap,
        250,
        'yonetici@kampus360.edu.tr',
        'kampus360-universitesi',
        1),
    ilan(
        2,
        'Veri Yapıları ders notları',
        'Dönem boyunca tuttuğum el yazısı notların taranmış hâli.',
        pazarNotlar,
        0,
        'ogrenci@kampus360.edu.tr',
        'kampus360-universitesi',
        2,
        yer: 'Mühendislik Fakültesi'),
    ilan(3, 'Bilimsel hesap makinesi', 'Casio fx-991, sınavlarda izinli model. Kutusuyla.',
        pazarElektronik, 400, 'yonetici@kampus360.edu.tr', 'kampus360-universitesi', 4,
        durum: ilanRezerve),
    ilan(4, 'Masa lambası', 'Yurt odasına uygun, LED, üç kademe ışık.', pazarUcretsiz, 0,
        'yonetici@kampus360.edu.tr', 'kampus360-universitesi', 6,
        yer: 'Yemekhane'),
    ilan(5, 'Erasmus rehber kitabı', 'Yeşilvadi kampüsünde elden teslim.', pazarKitap, 120,
        'ayse@kampus360.edu.tr', 'yesilvadi-universitesi', 3),
  ];
}

List<PazarIlani> pazarIlanlari = ornekPazarIlanlari();
int _sonIlanNo = 5;

PazarIlani? ilanBul(String id) {
  for (PazarIlani i in pazarIlanlari) {
    if (i.id == id) return i;
  }
  return null;
}

Kullanici _giris(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

bool ilanSahibiMi(PazarIlani ilan, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi != null && kisi.eposta == ilan.saticiEposta;
}

// Merkezi görünürlük kuralı: listeler, detay, şikâyet ve iletişim hep buradan geçer
bool ilanGorunurMu(PazarIlani ilan, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  if (kisi == null) return false;
  if (kisi.rol == rolAdmin) return true;
  if (ilanSahibiMi(ilan, kisi)) return ilan.durum != ilanKaldirildi;
  if (!ilan.acik && ilan.durum != ilanSatildi) return false; // kaldırıldı / incelemede
  if (kullaniciUniversitesi(kisi)?.id != ilan.universiteId) return false;
  if (engelVarMi(kisi.eposta, ilan.saticiEposta)) return false;
  return kullanicilar.any((k) => k.eposta == ilan.saticiEposta);
}

// Pazar listesi: görünür ilanlar, açık olanlar önce, en yeni en üstte
List<PazarIlani> pazarListesi({
  Kullanici? izleyen,
  String? kategori,
  String arama = '',
  bool yalnizcaBenim = false,
}) {
  izleyen ??= aktifKullanici;
  if (izleyen == null) return [];
  String aranan = arama.trim().toLowerCase();
  List<PazarIlani> liste = pazarIlanlari.where((i) {
    if (!ilanGorunurMu(i, izleyen)) return false;
    if (yalnizcaBenim && !ilanSahibiMi(i, izleyen)) return false;
    if (kategori != null && i.kategori != kategori) return false;
    if (aranan.isNotEmpty &&
        !i.baslik.toLowerCase().contains(aranan) &&
        !i.aciklama.toLowerCase().contains(aranan)) {
      return false;
    }
    return true;
  }).toList();
  liste.sort((a, b) {
    if (a.acik != b.acik) return a.acik ? -1 : 1;
    return b.olusturma.compareTo(a.olusturma);
  });
  return liste;
}

bool ilanVerebilirMi([Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi != null && kisi.rol != rolAdmin && universiteDogrulandiMi(kisi);
}

void _bilgiyiDenetle(IlanBilgisi bilgi) {
  String baslik = bilgi.baslik.trim();
  String aciklama = bilgi.aciklama.trim();
  if (!pazarKategorileri.contains(bilgi.kategori)) throw const YetkiHatasi('Bir kategori seç.');
  if (baslik.length < enAzIlanBasligi || baslik.length > enFazlaIlanBasligi) {
    throw const YetkiHatasi(
        'Başlık $enAzIlanBasligi-$enFazlaIlanBasligi karakter arasında olmalı.');
  }
  if (aciklama.length < enAzIlanAciklamasi || aciklama.length > enFazlaIlanAciklamasi) {
    throw const YetkiHatasi(
        'Açıklama $enAzIlanAciklamasi-$enFazlaIlanAciklamasi karakter arasında olmalı.');
  }
  if (bilgi.fiyat < 0 || bilgi.fiyat > enFazlaIlanFiyati) {
    throw const YetkiHatasi('Fiyat 0 ile $enFazlaIlanFiyati ₺ arasında olmalı.');
  }
  if (bilgi.kategori == pazarUcretsiz && bilgi.fiyat != 0) {
    throw const YetkiHatasi('Ücretsiz paylaşım ilanında fiyat olamaz.');
  }
  if (bilgi.teslimYeri.trim().length > 100) {
    throw const YetkiHatasi('Teslim yeri en fazla 100 karakter olabilir.');
  }
}

PazarIlani ilanOlustur(IlanBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (kisi.rol == rolAdmin) throw const YetkiHatasi('Yönetim hesabıyla ilan verilemez.');
  Universite? universite = kullaniciUniversitesi(kisi);
  if (universite == null) {
    throw const YetkiHatasi('İlan vermek için önce üniversiteni doğrulamalısın.');
  }
  _bilgiyiDenetle(bilgi);
  int aktif = pazarIlanlari.where((i) => ilanSahibiMi(i, kisi) && i.acik).length;
  if (aktif >= enFazlaAktifIlan) {
    throw const YetkiHatasi('Aynı anda en fazla $enFazlaAktifIlan açık ilanın olabilir.');
  }
  PazarIlani ilan = PazarIlani(
    no: kayitNo(++_sonIlanNo),
    baslik: bilgi.baslik.trim(),
    aciklama: bilgi.aciklama.trim(),
    kategori: bilgi.kategori,
    fiyat: bilgi.fiyat,
    teslimYeri: bilgi.teslimYeri.trim(),
    fotograf: bilgi.fotograf,
    saticiEposta: kisi.eposta,
    universiteId: universite.id,
    olusturma: pazarSaati(),
  );
  pazarIlanlari.insert(0, ilan);
  return ilan;
}

void ilaniDuzenle(PazarIlani ilan, IlanBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!ilanSahibiMi(ilan, kisi)) throw const YetkiHatasi('Bu ilanı yalnızca sahibi düzenler.');
  if (ilan.durum == ilanKaldirildi || ilan.durum == ilanIncelemede) {
    throw const YetkiHatasi('Bu ilan şu an düzenlenemez.');
  }
  _bilgiyiDenetle(bilgi);
  ilan
    ..baslik = bilgi.baslik.trim()
    ..aciklama = bilgi.aciklama.trim()
    ..kategori = bilgi.kategori
    ..fiyat = bilgi.fiyat
    ..teslimYeri = bilgi.teslimYeri.trim()
    ..fotograf = bilgi.fotograf
    ..guncelleme = pazarSaati();
}

void ilanDurumunuDegistir(PazarIlani ilan, String durum, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!ilanSahibiMi(ilan, kisi)) throw const YetkiHatasi('Bu ilanı yalnızca sahibi değiştirir.');
  if (!ilanSahipDurumlari.contains(durum)) throw const YetkiHatasi('Geçersiz ilan durumu.');
  if (ilan.durum == ilanKaldirildi || ilan.durum == ilanIncelemede) {
    throw const YetkiHatasi('Bu ilanın durumu şu an değiştirilemez.');
  }
  ilan
    ..durum = durum
    ..guncelleme = pazarSaati();
}

// Sahibi ya da yönetim kaldırır. Yönetimin işlemi kayda geçer.
void ilaniKaldir(PazarIlani ilan, {Kullanici? yapan, String neden = ''}) {
  Kullanici kisi = _giris(yapan);
  bool admin = kisi.rol == rolAdmin;
  if (!admin && !ilanSahibiMi(ilan, kisi)) {
    throw const YetkiHatasi('Bu ilanı yalnızca sahibi kaldırabilir.');
  }
  if (ilan.durum == ilanKaldirildi) throw const YetkiHatasi('İlan zaten kaldırılmış.');
  ilan
    ..durum = ilanKaldirildi
    ..guncelleme = pazarSaati();
  if (admin) {
    yonetimIslemiKaydet(alanPazarModerasyonu, kisi, 'İlan kaldırıldı',
        '${ilan.baslik}${neden.isEmpty ? '' : ' · $neden'}');
  }
}

// Şikâyet eşiği aşılınca: yönetim inceleyene kadar listeden çıkar
void ilaniIncelemeyeAl(PazarIlani ilan) {
  if (ilan.durum == ilanIncelemede || ilan.durum == ilanKaldirildi) return;
  ilan
    ..incelemeOncesiDurum = ilan.durum
    ..durum = ilanIncelemede;
}

// Yönetim incelemeyi bitirir: ilan eski durumuna döner
void ilaniIncelemedenCikar(PazarIlani ilan, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (kisi.rol != rolAdmin) throw const YetkiHatasi('Bu işlemi yalnızca yönetim yapar.');
  if (ilan.durum != ilanIncelemede) throw const YetkiHatasi('İlan incelemede değil.');
  ilan.durum = ilan.incelemeOncesiDurum ?? ilanSatista;
  ilan.incelemeOncesiDurum = null;
  yonetimIslemiKaydet(alanPazarModerasyonu, kisi, 'İlan yeniden yayında', ilan.baslik);
}

// Satıcıya ulaşma ve profil: kural ekranlara yalnızca evet/hayır verir
bool saticiProfiliAcilirMi(PazarIlani ilan, [Kullanici? izleyen]) {
  izleyen ??= aktifKullanici;
  Kullanici? satici = _kisi(ilan.saticiEposta);
  return izleyen != null && satici != null && profiliGorebilirMi(izleyen, satici);
}

Kullanici? ilanSaticisi(PazarIlani ilan) => _kisi(ilan.saticiEposta);

Kullanici? _kisi(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k;
  }
  return null;
}

int acikIlanSayisi([Kullanici? izleyen]) =>
    pazarListesi(izleyen: izleyen).where((i) => i.acik).length;

void pazarEpostasiniTasi(String eski, String yeni) {
  for (PazarIlani i in pazarIlanlari) {
    if (i.saticiEposta == eski) i.saticiEposta = yeni;
  }
}
