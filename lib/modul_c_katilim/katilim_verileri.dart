import 'dart:math';

import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';

// MODÜL C — Katılım ve Bildirimler: veri modelleri, örnek veriler ve kurallar

// Katılım durumları
const String durumKatiliyor = 'KATILIYOR';
const String durumYedek = 'YEDEK';
// Katılım onayı gereken etkinliklerde (Etkinlik.katilimOnayli) yönetici kararı beklenir
const String durumKatilimOnayBekliyor = 'ONAY BEKLİYOR';
const String durumKatilimRet = 'REDDEDİLDİ';

// Girişte gösterilen kişisel katılım kodu. QR kod okutma yerine görevli bu kodu
// yoklama ekranına yazar (QR'ın içinde de aynı kod olur). Karışan harfler yok.
const String _kodHarfleri = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
final Random _rastgele = Random.secure();
String katilimKoduUret() =>
    List.generate(6, (_) => _kodHarfleri[_rastgele.nextInt(_kodHarfleri.length)]).join();

// Bir öğrencinin bir etkinliğe katılım kaydı (model)
class Katilim {
  Etkinlik etkinlik; // hangi etkinliğe katılıyor
  String adSoyad;
  String ogrenciNo;
  String telefon;
  String eposta; // katılımı bildiren kullanıcının e-postası
  String durum; // KATILIYOR, YEDEK, ONAY BEKLİYOR veya REDDEDİLDİ
  int yedekSirasi; // yedekse kaçıncı sırada (katılıyorsa 0)
  String kod; // girişte gösterilen katılım kodu (başkasının kodu bilinmiyorsa boş)
  bool geldi; // yoklamada girişi yapıldı mı?

  Katilim({
    required this.etkinlik,
    required this.adSoyad,
    required this.ogrenciNo,
    required this.telefon,
    required this.eposta,
    required this.durum,
    this.yedekSirasi = 0,
    String? kod,
    this.geldi = false,
  }) : kod = kod ?? katilimKoduUret();
}

// Bildirimin hangi olaydan doğduğu (Faz 11). Tercih anahtarı buradan bulunur.
const String olayTakip = 'takip';
const String olayBegeni = 'begeni';
const String olayYorum = 'yorum';
const String olayYanit = 'yanit';
const String olayMesaj = 'mesaj';
const String olayEslesme = 'eslesme';
const String olayGrupDaveti = 'grupDaveti';
const String olayGrupKatilimi = 'grupKatilimi';
const String olayGrupDuyurusu = 'grupDuyurusu';
const String olayEtkinlikHatirlatma = 'etkinlikHatirlatma';
const String olayUniversiteDuyurusu = 'universiteDuyurusu';
const String olayKulupDuyurusu = 'kulupDuyurusu';
const String olayDersIstegi = 'dersIstegi';

// Olay → kullanıcının açıp kapatabildiği tercih (null: kapatılamaz)
String? olayTercihi(String? olay) => switch (olay) {
      olayTakip => bildirimTakip,
      olayBegeni => bildirimBegeni,
      olayYorum || olayYanit => bildirimYorum,
      olayMesaj => bildirimMesaj,
      olayEslesme => bildirimEslesme,
      olayGrupDaveti || olayGrupKatilimi || olayGrupDuyurusu || olayDersIstegi => bildirimGrup,
      olayEtkinlikHatirlatma => bildirimEtkinlik,
      olayUniversiteDuyurusu => bildirimUniversite,
      olayKulupDuyurusu => bildirimKulup,
      _ => null,
    };

bool bildirimTercihiAcikMi(Kullanici kisi, String? olay) {
  String? anahtar = olayTercihi(olay);
  return anahtar == null || kisi.bildirimTercihleri[anahtar] != false;
}

// Uygulama içi bildirim (model)
class Bildirim {
  String baslik;
  String aciklama;
  String _zaman; // ör. "2 sa", "dün" (örnek veride); veritabanında kesin an tutulur
  DateTime? an;
  String? gonderen; // gönderen kişinin kimliği (veritabanı bağlıyken)
  String? kulupKimligi; // herkese bildirimi hangi kulübün yetkisiyle gönderdi
  IconData ikon;
  String tur; // 'katilim', 'basvuru', 'sosyal' veya 'genel' (filtre çipleri için)
  bool okundu;
  // Yalnızca bu e-postalara gösterilir (ör. kulübün toplu bildirimi); null: herkese
  final Set<String>? alicilar;
  // Aynı kaynaktan gelen bildirimler tek satırda birleşir (ör. bir sohbetten gelen mesajlar)
  final String? kaynak;
  final String? olay; // olayTakip, olayBegeni… (tercih denetimi için)
  // Herkese giden (alıcısı belirtilmemiş) bildirimi okuyanlar: okundu bilgisi kişiye özeldir
  final Set<String> okuyanlar = {};

  String get zaman => an == null ? _zaman : gecenSure(an!);
  set zaman(String yeni) {
    _zaman = yeni;
    if (an != null) an = DateTime.now();
  }

  Bildirim({
    required this.baslik,
    required this.aciklama,
    required String zaman,
    required this.ikon,
    required this.tur,
    this.okundu = false,
    this.alicilar,
    this.kaynak,
    this.olay,
  }) : _zaman = zaman;
}

// Bildirim bu kullanıcıya mı? (alıcısı belirtilmemişse herkese)
bool bildirimBanaMi(Bildirim bildirim, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  // Kapatılan türün bildirimi gösterilmez (herkese giden duyurular dahil)
  if (kullanici != null && !bildirimTercihiAcikMi(kullanici, bildirim.olay)) return false;
  if (bildirim.alicilar == null) return true;
  return kullanici != null && bildirim.alicilar!.contains(kullanici.eposta);
}

// Okundu bilgisi kişiye özeldir: kişiye özel bildirimde kaydın kendisi, herkese giden
// bildirimde okuyanlar kümesi tutulur (Firestore: kullanicilar/{uid}/bildirimler/{id}.okundu)
bool bildirimOkunduMu(Bildirim bildirim, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (bildirim.okundu) return true;
  return kullanici != null && bildirim.okuyanlar.contains(kullanici.eposta);
}

void bildirimiOkunduYap(Bildirim bildirim, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (bildirim.alicilar != null || kullanici == null) {
    bildirim.okundu = true;
  } else {
    bildirim.okuyanlar.add(kullanici.eposta);
  }
}

// Okunmadı olarak işaretle (yalnızca kişiye özel bildirimde ya da kişinin okuduğu duyuruda)
void bildirimiOkunmadiYap(Bildirim bildirim, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (bildirim.alicilar != null) {
    bildirim.okundu = false;
  } else if (kullanici != null) {
    bildirim.okuyanlar.remove(kullanici.eposta);
  }
}

// Giriş yapan kullanıcının gördüğü bildirimler
List<Bildirim> get bildirimlerim => bildirimler.where(bildirimBanaMi).toList();

// Örnek (mock) katılım kayıtları. etkinlikler[0] = Flutter Atölyesi,
// etkinlikler[1] = Safranbolu Kültür Gezisi, etkinlikler[2] = Kariyer Söyleşisi
List<Katilim> katilimlar = [
  Katilim(
      etkinlik: etkinlikler[0],
      adSoyad: 'Deniz Yaman',
      ogrenciNo: '100000001',
      telefon: '05550000001',
      eposta: 'ogrenci@kampus360.edu.tr',
      durum: durumKatiliyor),
  Katilim(
      etkinlik: etkinlikler[0],
      adSoyad: 'Zeynep Arslan',
      ogrenciNo: '100000011',
      telefon: '05550000011',
      eposta: 'zeynep@kampus360.edu.tr',
      durum: durumKatiliyor),
  Katilim(
      etkinlik: etkinlikler[0],
      adSoyad: 'Burak Şahin',
      ogrenciNo: '100000012',
      telefon: '05550000012',
      eposta: 'burak@kampus360.edu.tr',
      durum: durumKatiliyor),
  Katilim(
      etkinlik: etkinlikler[0],
      adSoyad: 'Elif Kaya',
      ogrenciNo: '100000004',
      telefon: '05550000004',
      eposta: 'elif@kampus360.edu.tr',
      durum: durumKatiliyor),
  Katilim(
      etkinlik: etkinlikler[1],
      adSoyad: 'Mert Aydın',
      ogrenciNo: '100000002',
      telefon: '05550000002',
      eposta: 'yonetici@kampus360.edu.tr',
      durum: durumKatiliyor),
  Katilim(
      etkinlik: etkinlikler[1],
      adSoyad: 'Selin Aksoy',
      ogrenciNo: '100000013',
      telefon: '05550000013',
      eposta: 'selin@kampus360.edu.tr',
      durum: durumKatiliyor),
  // Kariyer Söyleşisi dolu (80/80) olduğu için yeni gelenler yedek listeye girdi
  Katilim(
      etkinlik: etkinlikler[2],
      adSoyad: 'Ayşe Kurt',
      ogrenciNo: '100000014',
      telefon: '05550000014',
      eposta: 'ayse@kampus360.edu.tr',
      durum: durumYedek,
      yedekSirasi: 1),
  Katilim(
      etkinlik: etkinlikler[2],
      adSoyad: 'Emre Öztürk',
      ogrenciNo: '100000015',
      telefon: '05550000015',
      eposta: 'emre@kampus360.edu.tr',
      durum: durumYedek,
      yedekSirasi: 2),
  Katilim(
      etkinlik: etkinlikler[2],
      adSoyad: 'Deniz Yaman',
      ogrenciNo: '100000001',
      telefon: '05550000001',
      eposta: 'ogrenci@kampus360.edu.tr',
      durum: durumYedek,
      yedekSirasi: 3),
];

// Örnek (mock) bildirim listesi. Yeni bildirimler listenin başına eklenir.
List<Bildirim> bildirimler = [
  Bildirim(
    baslik: 'Başvurun kabul edildi',
    aciklama: 'Fotoğrafçılık Kulübü seni üye olarak ekledi.',
    zaman: '2 sa',
    ikon: Icons.check_circle,
    tur: 'basvuru',
  ),
  Bildirim(
    baslik: 'Katılımın onaylandı',
    aciklama: 'Flutter Atölyesi · ${tarihYazisi(etkinlikler.first.tarih)}',
    zaman: '5 sa',
    ikon: Icons.event_available,
    tur: 'katilim',
  ),
  Bildirim(
    baslik: 'Yeni gezi yayımlandı',
    aciklama: 'Gezi ve Kültür Kulübü: Safranbolu Gezisi',
    zaman: 'dün',
    ikon: Icons.notifications,
    tur: 'genel',
    okundu: true,
  ),
  Bildirim(
    baslik: 'Yedek listeye alındın',
    aciklama: 'Kariyer Söyleşisi · sıran: 3',
    zaman: '2 gün',
    ikon: Icons.groups,
    tur: 'katilim',
    okundu: true,
  ),
];

// ---------------- KURALLAR ----------------

// Bugün mü geldi? Örnek bildirimlerin anı yok, yalnızca "2 sa" ya da "dün" gibi yazısı var.
bool bildirimBugunMu(Bildirim bildirim) {
  DateTime? an = bildirim.an;
  if (an == null) return RegExp(r'^(şimdi|bugün|\d+ (dk|sa))').hasMatch(bildirim.zaman);
  DateTime gun = bugun;
  return an.year == gun.year && an.month == gun.month && an.day == gun.day;
}

// Okunmamış bildirim sayısı (alt menüdeki kırmızı rozet için)
int okunmamisBildirimSayisi() {
  int sayi = 0;
  for (Bildirim bildirim in bildirimlerim) {
    if (!bildirimOkunduMu(bildirim)) sayi++;
  }
  return sayi;
}

// Kullanıcının bu etkinlikteki katılım kaydı (yoksa null)
Katilim? katilimBul(Etkinlik etkinlik, String eposta) {
  for (Katilim katilim in katilimlar) {
    if (katilim.etkinlik == etkinlik && katilim.eposta == eposta) return katilim;
  }
  return null;
}

// Bu kullanıcı bu etkinliğe daha önce katılım bildirmiş mi?
bool katilimVarMi(Etkinlik etkinlik, String eposta) {
  for (Katilim katilim in katilimlar) {
    if (katilim.etkinlik == etkinlik && katilim.eposta == eposta) return true;
  }
  return false;
}

// Bir etkinliğin yedek listesinde kaç kişi var?
int yedekSayisi(Etkinlik etkinlik) {
  int sayi = 0;
  for (Katilim katilim in katilimlar) {
    if (katilim.etkinlik == etkinlik && katilim.durum == durumYedek) sayi++;
  }
  return sayi;
}

// KONTENJAN KURALI: yer varsa öğrenci katılımcı olur ve katılımcı sayısı 1 artar.
// Kontenjan doluysa katılımcı sayısı değişmez, öğrenci yedek listenin sonuna eklenir.
// Böylece katılımcı sayısı hiçbir zaman kontenjanı aşamaz.
Katilim katilimOlustur(
  Etkinlik etkinlik,
  String adSoyad,
  String ogrenciNo,
  String telefon,
  String eposta,
) {
  // Katılımı yönetici onaylayacaksa kontenjan şimdi kullanılmaz; karar verilince
  // yer varsa katılımcı, yoksa yedek olur (bkz. etkinlik_yonetimi.dart)
  if (etkinlik.katilimOnayli) {
    return Katilim(
      etkinlik: etkinlik,
      adSoyad: adSoyad,
      ogrenciNo: ogrenciNo,
      telefon: telefon,
      eposta: eposta,
      durum: durumKatilimOnayBekliyor,
    );
  }
  if (kontenjanDoluMu(etkinlik)) {
    return Katilim(
      etkinlik: etkinlik,
      adSoyad: adSoyad,
      ogrenciNo: ogrenciNo,
      telefon: telefon,
      eposta: eposta,
      durum: durumYedek,
      yedekSirasi: yedekSayisi(etkinlik) + 1,
    );
  }
  etkinlik.katilimciSayisi++;
  return Katilim(
    etkinlik: etkinlik,
    adSoyad: adSoyad,
    ogrenciNo: ogrenciNo,
    telefon: telefon,
    eposta: eposta,
    durum: durumKatiliyor,
  );
}

// Telefon 05 ile başlamalı ve 11 haneli olmalı (boşluklar sayılmaz)
String? telefonKontrol(String? deger) {
  String temiz = (deger ?? '').replaceAll(' ', '');
  if (temiz.length != 11 || !temiz.startsWith('05') || int.tryParse(temiz) == null) {
    return 'Telefon 05 ile başlayan 11 haneli olmalı';
  }
  return null;
}
