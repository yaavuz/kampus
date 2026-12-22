// MODÜL I — Üniversiteler
// Uygulamadaki üniversiteler ve öğrencilerin üniversite doğrulaması.
// Doğrulama, giriş e-postasından bağımsız ikinci bir katmandır: öğrenci
// üniversite e-postasına gelen kodla öğrenci olduğunu kanıtlar.
//
// Not: Henüz sunucu (Firebase) yok; veriler uygulama içindeki listelerde.
// Firebase bağlanınca bu liste "universiteler" koleksiyonu olur ve yalnızca
// admin yazabilir (Security Rules + custom claims).

import '../ortak/kullanici.dart';

class Universite {
  final String id; // kalıcı kısa ad (slug); ad değişse de aynı kalır
  String ad;
  String sehir;
  List<String> alanAdlari; // doğrulamada kabul edilen e-posta alan adları
  bool aktif; // pasif üniversiteyle yeni doğrulama yapılamaz

  Universite({
    required this.id,
    required this.ad,
    required this.sehir,
    required this.alanAdlari,
    this.aktif = true,
  });
}

// Örnek üniversiteler (gerçek kurumlar değildir)
List<Universite> universiteler = [
  Universite(
    id: 'kampus360-universitesi',
    ad: 'Kampüs360 Üniversitesi',
    sehir: 'Karabük',
    alanAdlari: ['kampus360.edu.tr', 'ogr.kampus360.edu.tr'],
  ),
  Universite(
    id: 'yesilvadi-universitesi',
    ad: 'Yeşilvadi Üniversitesi',
    sehir: 'Bartın',
    alanAdlari: ['ogr.yesilvadi.edu.tr'],
  ),
];

Universite? universiteBul(String? id) {
  if (id == null) return null;
  for (Universite universite in universiteler) {
    if (universite.id == id) return universite;
  }
  return null;
}

// "ad@ogr.kampus360.edu.tr" → "ogr.kampus360.edu.tr" (küçük harfle)
String alanAdi(String eposta) {
  String temiz = eposta.trim().toLowerCase();
  int at = temiz.lastIndexOf('@');
  return at < 0 ? '' : temiz.substring(at + 1);
}

// Alan adı birebir eşleşen AKTİF üniversite. Alt alan adları otomatik kabul edilmez:
// "ogr.kampus360.edu.tr" kabul edilecekse listede ayrıca yazmalıdır.
Universite? epostaUniversitesi(String eposta) {
  String alan = alanAdi(eposta);
  if (alan.isEmpty) return null;
  for (Universite universite in universiteler) {
    if (universite.aktif && universite.alanAdlari.contains(alan)) return universite;
  }
  return null;
}

// Kullanıcının ONAYLI üniversitesi (doğrulanmamışsa null)
Universite? kullaniciUniversitesi([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  if (kisi == null || kisi.universiteDogrulama != dogrulamaOnayli) return null;
  return universiteBul(kisi.universiteId);
}

bool universiteDogrulandiMi([Kullanici? kullanici]) => kullaniciUniversitesi(kullanici) != null;

List<Kullanici> dogrulanmisOgrenciler(Universite universite) => [
      for (Kullanici kisi in kullanicilar)
        if (kisi.universiteDogrulama == dogrulamaOnayli && kisi.universiteId == universite.id) kisi,
    ];

// E-postayı başkalarına gösterirken gizler: "deniz.yaman@ogr.x.edu.tr" → "de•••@ogr.x.edu.tr"
String gizliEposta(String eposta) {
  int at = eposta.indexOf('@');
  if (at <= 0) return eposta;
  String ad = eposta.substring(0, at);
  String gorunen = ad.length <= 2 ? ad.substring(0, 1) : ad.substring(0, 2);
  return '$gorunen•••${eposta.substring(at)}';
}
