// MODÜL N — DERS ARKADAŞI: çalışma ilanı modeli ve kurallar (Faz 12)
//
// Öğrenci bir ders için çalışma arkadaşı arar: üniversite, fakülte, bölüm, ders adı ve kodu,
// sınıf ve çalışma tercihi (yüz yüze / çevrim içi). Diğerleri katılma isteği gönderir, ilan
// sahibi kabul eder. İstenirse ilandan özel bir çalışma grubu kurulur (Modül L) ve kabul
// edilenler gruba davet edilir.
//
// Gizlilik: ilan sahibi profilinde akademik bilgisini gizlediyse fakülte, bölüm ve sınıf
// ilanda da yalnızca kendisine ve yönetime görünür. Katılımcıların adları yalnızca ilan
// sahibine ve katılımcılara görünür; diğerleri sayıyı görür.
//
// Veritabanı bağlantısı ders_esitlemesi.dart dosyasındadır.

import 'package:flutter/material.dart' show Icons;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/bildirim_servisi.dart';
import '../modul_c_katilim/katilim_verileri.dart' show olayDersIstegi;
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../modul_l_gruplar/grup_islemleri.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';

const String tercihYuzYuze = 'Yüz yüze';
const String tercihCevrimIci = 'Çevrim içi';
const String tercihFarketmez = 'Fark etmez';
const List<String> calismaTercihleri = [tercihYuzYuze, tercihCevrimIci, tercihFarketmez];

const List<String> dersSiniflari = [
  'Hazırlık',
  '1. sınıf',
  '2. sınıf',
  '3. sınıf',
  '4. sınıf',
  'Yüksek lisans',
];

const int enAzDersKontenjani = 2; // sahip dahil
const int enFazlaDersKontenjani = 20;
const int enFazlaAcikDersIlani = 5;
const int enFazlaDersAciklamasi = 500;
const String dersGrubuKategorisi = 'Ders notları';
// Ders kodu: 2-5 harf, isteğe bağlı boşluk, 3-4 rakam (ör. BIL204, MAT 101)
final RegExp dersKoduKalibi = RegExp(r'^[A-ZÇĞİÖŞÜ]{2,5} ?[0-9]{3,4}$');

DateTime Function() dersSaati = DateTime.now;

class DersIstegi {
  String eposta;
  final String mesaj;
  final DateTime zaman;

  DersIstegi({required this.eposta, this.mesaj = '', required this.zaman});
}

class DersIlani {
  final int no;
  String sahipEposta;
  final String universiteId;
  String fakulte;
  String bolum;
  String dersAdi;
  String dersKodu;
  String sinif;
  String calismaTercihi;
  String aciklama;
  int kontenjan; // sahip dahil toplam kişi
  final Set<String> katilimcilar; // sahip hariç
  final List<DersIstegi> istekler;
  int? grupNo; // ilandan kurulan çalışma grubu
  bool aktif;
  final DateTime olusturma;

  DersIlani({
    required this.no,
    required this.sahipEposta,
    required this.universiteId,
    required this.fakulte,
    required this.bolum,
    required this.dersAdi,
    required this.dersKodu,
    required this.sinif,
    required this.calismaTercihi,
    this.aciklama = '',
    this.kontenjan = 4,
    Set<String>? katilimcilar,
    List<DersIstegi>? istekler,
    this.grupNo,
    this.aktif = true,
    required this.olusturma,
  })  : katilimcilar = katilimcilar ?? {},
        istekler = istekler ?? [];

  String get id => 'ders-$no';
  int get kisiSayisi => katilimcilar.length + 1;
  bool get dolu => kisiSayisi >= kontenjan;
}

class DersIlaniBilgisi {
  final String fakulte;
  final String bolum;
  final String dersAdi;
  final String dersKodu;
  final String sinif;
  final String calismaTercihi;
  final String aciklama;
  final int kontenjan;

  const DersIlaniBilgisi({
    required this.fakulte,
    required this.bolum,
    required this.dersAdi,
    required this.dersKodu,
    required this.sinif,
    required this.calismaTercihi,
    this.aciklama = '',
    this.kontenjan = 4,
  });
}

List<DersIlani> ornekDersIlanlari() {
  DateTime simdi = DateTime.now();
  return [
    DersIlani(
      no: 1,
      sahipEposta: 'yonetici@kampus360.edu.tr',
      universiteId: 'kampus360-universitesi',
      fakulte: 'Mühendislik Fakültesi',
      bolum: 'Bilgisayar Mühendisliği',
      dersAdi: 'Veri Yapıları',
      dersKodu: 'BIL204',
      sinif: '2. sınıf',
      calismaTercihi: tercihYuzYuze,
      aciklama: 'Vize öncesi haftada iki gün kütüphanede soru çözelim.',
      kontenjan: 4,
      olusturma: simdi.subtract(const Duration(days: 1)),
    ),
    DersIlani(
      no: 2,
      sahipEposta: 'ogrenci@kampus360.edu.tr',
      universiteId: 'kampus360-universitesi',
      fakulte: 'Mühendislik Fakültesi',
      bolum: 'Bilgisayar Mühendisliği',
      dersAdi: 'Lineer Cebir',
      dersKodu: 'MAT 201',
      sinif: '3. sınıf',
      calismaTercihi: tercihCevrimIci,
      aciklama: 'Akşamları çevrim içi birlikte çalışacak arkadaş arıyorum.',
      kontenjan: 3,
      olusturma: simdi.subtract(const Duration(days: 2)),
    ),
    DersIlani(
      no: 3,
      sahipEposta: 'ayse@kampus360.edu.tr',
      universiteId: 'yesilvadi-universitesi',
      fakulte: 'İktisadi ve İdari Bilimler',
      bolum: 'İşletme',
      dersAdi: 'Mikro İktisat',
      dersKodu: 'IKT101',
      sinif: '1. sınıf',
      calismaTercihi: tercihFarketmez,
      olusturma: simdi.subtract(const Duration(days: 3)),
    ),
  ];
}

List<DersIlani> dersIlanlari = ornekDersIlanlari();
int _sonDersNo = 3;

DersIlani? dersIlaniBul(String id) {
  for (DersIlani i in dersIlanlari) {
    if (i.id == id) return i;
  }
  return null;
}

Kullanici _giris(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

Kullanici? _kisi(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k;
  }
  return null;
}

bool dersIlaniSahibiMi(DersIlani ilan, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi != null && kisi.eposta == ilan.sahipEposta;
}

bool dersIlanindaMi(DersIlani ilan, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi != null && (dersIlaniSahibiMi(ilan, kisi) || ilan.katilimcilar.contains(kisi.eposta));
}

DersIstegi? bekleyenDersIstegi(DersIlani ilan, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  if (kisi == null) return null;
  for (DersIstegi i in ilan.istekler) {
    if (i.eposta == kisi.eposta) return i;
  }
  return null;
}

// Merkezi görünürlük: aynı doğrulanmış üniversite, engel yok, ilan açık
// (sahibi ve katılımcılar kapanmış ilanını da görür)
bool dersIlaniGorunurMu(DersIlani ilan, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  if (kisi == null) return false;
  if (kisi.rol == rolAdmin) return true;
  if (dersIlanindaMi(ilan, kisi)) return true;
  if (!ilan.aktif) return false;
  if (kullaniciUniversitesi(kisi)?.id != ilan.universiteId) return false;
  if (engelVarMi(kisi.eposta, ilan.sahipEposta)) return false;
  return _kisi(ilan.sahipEposta) != null;
}

// Akademik bilgi gizlenmişse fakülte, bölüm ve sınıf başkalarına gösterilmez
bool dersAkademikBilgisiGorunurMu(DersIlani ilan, [Kullanici? izleyen]) {
  izleyen ??= aktifKullanici;
  if (izleyen == null) return false;
  if (izleyen.rol == rolAdmin || dersIlaniSahibiMi(ilan, izleyen)) return true;
  return _kisi(ilan.sahipEposta)?.akademikBilgiGoster ?? false;
}

// Katılımcı adları yalnızca ilandakilere açık; diğerleri sayıyı görür
List<String>? dersKatilimciAdlari(DersIlani ilan, [Kullanici? izleyen]) {
  izleyen ??= aktifKullanici;
  if (izleyen == null) return null;
  if (!dersIlanindaMi(ilan, izleyen) && izleyen.rol != rolAdmin) return null;
  return [
    for (String e in [ilan.sahipEposta, ...ilan.katilimcilar])
      if (_kisi(e) case Kullanici k) e == izleyen.eposta ? '${k.adSoyad} (sen)' : k.adSoyad,
  ];
}

Kullanici? dersIlaniSahibi(DersIlani ilan) => _kisi(ilan.sahipEposta);

bool dersSahibiProfiliAcilirMi(DersIlani ilan, [Kullanici? izleyen]) {
  izleyen ??= aktifKullanici;
  Kullanici? sahip = _kisi(ilan.sahipEposta);
  return izleyen != null && sahip != null && profiliGorebilirMi(izleyen, sahip);
}

List<DersIlani> dersIlaniListesi({
  Kullanici? izleyen,
  String arama = '',
  String? sinif,
  String? tercih,
  bool yalnizcaBolumum = false,
  bool yalnizcaBenim = false,
}) {
  izleyen ??= aktifKullanici;
  if (izleyen == null) return [];
  String aranan = arama.trim().toLowerCase();
  List<DersIlani> liste = dersIlanlari.where((i) {
    if (!dersIlaniGorunurMu(i, izleyen)) return false;
    if (yalnizcaBenim && !dersIlanindaMi(i, izleyen)) return false;
    if (sinif != null && i.sinif != sinif) return false;
    if (tercih != null && i.calismaTercihi != tercih && i.calismaTercihi != tercihFarketmez) {
      return false;
    }
    if (yalnizcaBolumum &&
        (!dersAkademikBilgisiGorunurMu(i, izleyen) ||
            i.bolum.toLowerCase() != izleyen!.bolum.toLowerCase())) {
      return false;
    }
    if (aranan.isNotEmpty &&
        !i.dersAdi.toLowerCase().contains(aranan) &&
        !i.dersKodu.toLowerCase().replaceAll(' ', '').contains(aranan.replaceAll(' ', ''))) {
      return false;
    }
    return true;
  }).toList();
  liste.sort((a, b) {
    if (a.aktif != b.aktif) return a.aktif ? -1 : 1;
    return b.olusturma.compareTo(a.olusturma);
  });
  return liste;
}

bool dersIlaniVerebilirMi([Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi != null && kisi.rol != rolAdmin && universiteDogrulandiMi(kisi);
}

String dersKodunuDuzenle(String kod) => kod.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');

void _bilgiyiDenetle(DersIlaniBilgisi b, {DersIlani? mevcut}) {
  String ad = b.dersAdi.trim();
  if (ad.length < 2 || ad.length > 80) throw const YetkiHatasi('Ders adı 2-80 karakter olmalı.');
  if (!dersKoduKalibi.hasMatch(dersKodunuDuzenle(b.dersKodu))) {
    throw const YetkiHatasi('Ders kodu BIL204 ya da MAT 101 biçiminde olmalı.');
  }
  if (b.fakulte.trim().isEmpty || b.bolum.trim().isEmpty) {
    throw const YetkiHatasi('Fakülte ve bölüm boş olamaz.');
  }
  if (b.fakulte.trim().length > 80 || b.bolum.trim().length > 80) {
    throw const YetkiHatasi('Fakülte ve bölüm en fazla 80 karakter olabilir.');
  }
  if (!dersSiniflari.contains(b.sinif)) throw const YetkiHatasi('Bir sınıf seç.');
  if (!calismaTercihleri.contains(b.calismaTercihi)) {
    throw const YetkiHatasi('Bir çalışma tercihi seç.');
  }
  if (b.aciklama.trim().length > enFazlaDersAciklamasi) {
    throw const YetkiHatasi('Açıklama en fazla $enFazlaDersAciklamasi karakter olabilir.');
  }
  if (b.kontenjan < enAzDersKontenjani || b.kontenjan > enFazlaDersKontenjani) {
    throw const YetkiHatasi(
        'Kişi sayısı $enAzDersKontenjani-$enFazlaDersKontenjani arasında olmalı.');
  }
  if (mevcut != null && b.kontenjan < mevcut.kisiSayisi) {
    throw const YetkiHatasi('Kişi sayısı şu anki katılımcı sayısından az olamaz.');
  }
}

DersIlani dersIlaniOlustur(DersIlaniBilgisi b, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (kisi.rol == rolAdmin) throw const YetkiHatasi('Yönetim hesabıyla ilan verilemez.');
  Universite? universite = kullaniciUniversitesi(kisi);
  if (universite == null) {
    throw const YetkiHatasi('Ders arkadaşı aramak için önce üniversiteni doğrulamalısın.');
  }
  _bilgiyiDenetle(b);
  int acik = dersIlanlari.where((i) => i.aktif && dersIlaniSahibiMi(i, kisi)).length;
  if (acik >= enFazlaAcikDersIlani) {
    throw const YetkiHatasi('Aynı anda en fazla $enFazlaAcikDersIlani açık ilanın olabilir.');
  }
  DersIlani ilan = DersIlani(
    no: kayitNo(++_sonDersNo),
    sahipEposta: kisi.eposta,
    universiteId: universite.id, // istemci seçemez
    fakulte: b.fakulte.trim(),
    bolum: b.bolum.trim(),
    dersAdi: b.dersAdi.trim(),
    dersKodu: dersKodunuDuzenle(b.dersKodu),
    sinif: b.sinif,
    calismaTercihi: b.calismaTercihi,
    aciklama: b.aciklama.trim(),
    kontenjan: b.kontenjan,
    olusturma: dersSaati(),
  );
  dersIlanlari.insert(0, ilan);
  return ilan;
}

void dersIlaniniDuzenle(DersIlani ilan, DersIlaniBilgisi b, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!dersIlaniSahibiMi(ilan, kisi)) throw const YetkiHatasi('İlanı yalnızca sahibi düzenler.');
  if (!ilan.aktif) throw const YetkiHatasi('Kapanan ilan düzenlenemez.');
  _bilgiyiDenetle(b, mevcut: ilan);
  ilan
    ..fakulte = b.fakulte.trim()
    ..bolum = b.bolum.trim()
    ..dersAdi = b.dersAdi.trim()
    ..dersKodu = dersKodunuDuzenle(b.dersKodu)
    ..sinif = b.sinif
    ..calismaTercihi = b.calismaTercihi
    ..aciklama = b.aciklama.trim()
    ..kontenjan = b.kontenjan;
}

// Sahibi ya da yönetim kapatır; bekleyen istekler düşer
void dersIlaniniKapat(DersIlani ilan, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  bool admin = kisi.rol == rolAdmin;
  if (!admin && !dersIlaniSahibiMi(ilan, kisi)) {
    throw const YetkiHatasi('İlanı yalnızca sahibi kapatabilir.');
  }
  if (!ilan.aktif) throw const YetkiHatasi('İlan zaten kapalı.');
  ilan.aktif = false;
  for (DersIstegi i in ilan.istekler) {
    okunmamisBildirimiGeriAl('dersistek:${ilan.no}:${i.eposta}', ilan.sahipEposta);
  }
  ilan.istekler.clear();
  if (admin) yonetimIslemiKaydet('Ders arkadaşı', kisi, 'İlan kapatıldı', ilan.dersKodu);
}

void katilmaIstegiGonder(DersIlani ilan, {String mesaj = '', Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (kisi.rol == rolAdmin) throw const YetkiHatasi('Yönetim hesabı katılamaz.');
  if (!dersIlaniGorunurMu(ilan, kisi) || kullaniciUniversitesi(kisi) == null) {
    throw const YetkiHatasi('Bu ilana ulaşamıyorsun.');
  }
  if (dersIlaniSahibiMi(ilan, kisi)) throw const YetkiHatasi('Kendi ilanına istek gönderemezsin.');
  if (ilan.katilimcilar.contains(kisi.eposta)) throw const YetkiHatasi('Zaten katılımcısın.');
  if (!ilan.aktif) throw const YetkiHatasi('Bu ilan kapandı.');
  if (bekleyenDersIstegi(ilan, kisi) != null) {
    throw const YetkiHatasi('İsteğin zaten ilan sahibine iletildi.');
  }
  if (ilan.dolu) throw const YetkiHatasi('Bu çalışma grubu dolu.');
  if (mesaj.trim().length > 200) throw const YetkiHatasi('Mesaj en fazla 200 karakter olabilir.');
  ilan.istekler.add(DersIstegi(eposta: kisi.eposta, mesaj: mesaj.trim(), zaman: dersSaati()));
  bildirimGonder(
    alici: ilan.sahipEposta,
    olay: olayDersIstegi,
    baslik: '${ilan.dersKodu}: katılma isteği',
    aciklama: '${kisi.adSoyad} ders arkadaşı ilanına katılmak istiyor.',
    ikon: Icons.school_outlined,
    kaynak: 'dersistek:${ilan.no}:${kisi.eposta}',
    yapan: kisi.eposta,
    tur: 'basvuru',
  );
}

void katilmaIsteginiGeriCek(DersIlani ilan, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (bekleyenDersIstegi(ilan, kisi) == null) throw const YetkiHatasi('Bekleyen isteğin yok.');
  ilan.istekler.removeWhere((i) => i.eposta == kisi.eposta);
  okunmamisBildirimiGeriAl('dersistek:${ilan.no}:${kisi.eposta}', ilan.sahipEposta);
}

// İlan sahibi isteği kabul eder ya da reddeder. Kabulde ilanın grubu varsa davet gider.
void katilmaIsteginiSonuclandir(DersIlani ilan, String eposta, bool kabul, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!dersIlaniSahibiMi(ilan, kisi)) {
    throw const YetkiHatasi('İstekleri yalnızca ilan sahibi yanıtlar.');
  }
  DersIstegi? istek;
  for (DersIstegi i in ilan.istekler) {
    if (i.eposta == eposta) istek = i;
  }
  if (istek == null) throw const YetkiHatasi('Bu istek artık yok.');
  Kullanici? isteyen = _kisi(eposta);
  if (kabul) {
    if (ilan.dolu) throw const YetkiHatasi('Çalışma grubu dolu.');
    if (isteyen == null || engelVarMi(kisi.eposta, eposta)) {
      ilan.istekler.remove(istek);
      throw const YetkiHatasi('Bu kişi artık katılamaz.');
    }
    ilan.katilimcilar.add(eposta);
  }
  ilan.istekler.remove(istek);
  okunmamisBildirimiGeriAl('dersistek:${ilan.no}:$eposta', ilan.sahipEposta);
  bildirimGonder(
    alici: eposta,
    olay: olayDersIstegi,
    baslik: '${ilan.dersKodu} · ${ilan.dersAdi}',
    aciklama:
        kabul ? 'Ders arkadaşı isteğin kabul edildi.' : 'Ders arkadaşı isteğin kabul edilmedi.',
    ikon: kabul ? Icons.check_circle_outline : Icons.highlight_off,
    kaynak: 'derssonuc:${ilan.no}:$eposta',
    yapan: kisi.eposta,
    tur: 'basvuru',
  );
  if (kabul) _grubaDavetEt(ilan, eposta, kisi);
}

void dersIlanindanAyril(DersIlani ilan, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!ilan.katilimcilar.remove(kisi.eposta)) throw const YetkiHatasi('Bu ilanda değilsin.');
}

void _grubaDavetEt(DersIlani ilan, String eposta, Kullanici sahip) {
  Grup? grup = ilan.grupNo == null ? null : grupBul(ilan.grupNo!);
  if (grup == null || !grup.aktif || grupUyeligi(grup, eposta) != null) return;
  try {
    grupKisiyiDavetEt(grup, eposta, yapan: sahip);
  } on YetkiHatasi {
    // Davet edilemeyen kişi (profil gizli, zaten davetli…) ilanda kalır; grup daveti atlanır
  }
}

// İlandan özel çalışma grubu kurar; katılımcılar gruba davet edilir
Grup calismaGrubuOlustur(DersIlani ilan, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!dersIlaniSahibiMi(ilan, kisi)) {
    throw const YetkiHatasi('Çalışma grubunu yalnızca ilan sahibi kurar.');
  }
  if (!ilan.aktif) throw const YetkiHatasi('Kapanan ilandan grup kurulamaz.');
  Grup? mevcut = ilan.grupNo == null ? null : grupBul(ilan.grupNo!);
  if (mevcut != null && mevcut.aktif) throw const YetkiHatasi('Bu ilanın zaten bir grubu var.');
  Grup grup = grupOlustur(
    GrupBilgisi(
      ad: '${ilan.dersKodu} çalışma grubu',
      aciklama: '${ilan.dersAdi} dersi için çalışma grubu (${ilan.calismaTercihi}).',
      kategori: dersGrubuKategorisi,
      tur: grupOzel,
    ),
    yapan: kisi,
  );
  ilan.grupNo = grup.no;
  for (String e in ilan.katilimcilar) {
    _grubaDavetEt(ilan, e, kisi);
  }
  return grup;
}

void dersEpostasiniTasi(String eski, String yeni) {
  for (DersIlani i in dersIlanlari) {
    if (i.sahipEposta == eski) i.sahipEposta = yeni;
    if (i.katilimcilar.remove(eski)) i.katilimcilar.add(yeni);
    for (DersIstegi s in i.istekler) {
      if (s.eposta == eski) s.eposta = yeni;
    }
  }
}
