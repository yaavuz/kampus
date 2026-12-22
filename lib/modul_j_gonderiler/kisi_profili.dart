// MODÜL J — Kişi profili, takipçi listeleri ve profil gizliliği
//
// Başka bir öğrencinin profili YALNIZCA bu dosyadaki fonksiyonlardan geçerek gösterilir.
// Ekranlara Kullanici nesnesi değil, başkasına gösterilebilecek alanları taşıyan
// KisiProfili verilir; böylece e-posta, telefon, öğrenci numarası ve üniversite e-postası
// ekrana hiç ulaşmaz. Kural kimin neyi göreceğine burada karar verilir, ekran karar vermez.
// Not: Henüz sunucu (Firebase) yok. Firebase bağlanınca bu fonksiyonlar callable Cloud
// Functions olacak; sayaçlar (takipçi/takip/gönderi) sunucuda tutulacak ve profil belgesi
// yalnızca herkese açık alanları içerecek (kullanıcı ayarları ayrı belgede).

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/kullanici.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';

const int enFazlaFakulteUzunlugu = 60;

// Bir profili açan kişinin göreceği alanlar
class KisiProfili {
  final String adSoyad;
  final String? fotograf;
  final Universite? universite; // yalnızca doğrulanmışsa
  final String fakulte; // sahibi akademik bilgisini gizlediyse boş
  final String bolum;
  final String sinif;
  final String biyografi;
  final List<String> ilgiAlanlari;
  final int gonderiSayisi;
  final int takipciSayisi;
  final int takipEdilenSayisi;
  final bool benimProfilim;
  final bool takipEdiyorum;
  final bool beniTakipEdiyor;
  final bool listelerAcik; // takipçi / takip edilen listeleri bu izleyiciye açık mı

  const KisiProfili({
    required this.adSoyad,
    required this.fotograf,
    required this.universite,
    required this.fakulte,
    required this.bolum,
    required this.sinif,
    required this.biyografi,
    required this.ilgiAlanlari,
    required this.gonderiSayisi,
    required this.takipciSayisi,
    required this.takipEdilenSayisi,
    required this.benimProfilim,
    required this.takipEdiyorum,
    required this.beniTakipEdiyor,
    required this.listelerAcik,
  });

  bool get dogrulanmis => universite != null;
  bool get akademikBilgiVar => fakulte.isNotEmpty || bolum.isNotEmpty || sinif.isNotEmpty;
}

Kullanici _girisGerekli(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

// Profil bulunamadı, engelli ya da gizli: hepsi aynı mesajı verir (hangisi olduğu sızmaz)
const String _profilAcilamadi = 'Bu profil görüntülenemiyor.';

Kullanici _gorunurKisi(String eposta, Kullanici izleyen) {
  Kullanici? sahip;
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) sahip = k;
  }
  if (sahip == null || !profiliGorebilirMi(izleyen, sahip)) {
    throw const YetkiHatasi(_profilAcilamadi);
  }
  return sahip;
}

// ---------------- PROFİL ----------------

// Profilin gönderileri: yalnızca anonim OLMAYAN ve izleyenin görebildiği gönderiler.
// (Anonim gönderilerin yazarEposta alanı boştur; kimsenin profilinde çıkmaz.)
List<Gonderi> kisininGonderileri(String eposta, {Kullanici? izleyen}) {
  Kullanici bakan = _girisGerekli(izleyen);
  _gorunurKisi(eposta, bakan);
  List<Gonderi> liste = [
    for (Gonderi g in gonderiler)
      if (!g.anonim && g.grupNo == null && g.yazarEposta == eposta && gonderiGorunurMu(g, bakan)) g,
  ];
  liste.sort((a, b) => b.olusturma.compareTo(a.olusturma));
  return liste;
}

bool _listelerAcikMi(Kullanici izleyen, Kullanici sahip) =>
    izleyen.eposta == sahip.eposta || izleyen.rol == rolAdmin || sahip.takipListesiniGoster;

KisiProfili kisiProfiliGetir(String eposta, {Kullanici? izleyen}) {
  Kullanici bakan = _girisGerekli(izleyen);
  Kullanici sahip = _gorunurKisi(eposta, bakan);
  bool kendisi = bakan.eposta == sahip.eposta;
  // Akademik bilgiyi sahibi ve yönetim her zaman görür; başkası yalnızca izin verildiyse
  bool akademikGorunur = kendisi || bakan.rol == rolAdmin || sahip.akademikBilgiGoster;
  return KisiProfili(
    adSoyad: sahip.adSoyad,
    fotograf: sahip.fotograf,
    universite: kullaniciUniversitesi(sahip),
    fakulte: akademikGorunur ? sahip.fakulte : '',
    bolum: akademikGorunur ? sahip.bolum : '',
    sinif: akademikGorunur ? sahip.sinif : '',
    biyografi: sahip.biyografi,
    ilgiAlanlari: List.of(sahip.ilgiAlanlari),
    gonderiSayisi: kisininGonderileri(eposta, izleyen: bakan).length,
    takipciSayisi: _gorunurTakipciler(sahip, bakan).length,
    takipEdilenSayisi: _gorunurTakipEdilenler(sahip, bakan).length,
    benimProfilim: kendisi,
    takipEdiyorum: takipEdiyorMu(bakan.eposta, sahip.eposta),
    beniTakipEdiyor: takipEdiyorMu(sahip.eposta, bakan.eposta),
    listelerAcik: _listelerAcikMi(bakan, sahip),
  );
}

// ---------------- TAKİPÇİ LİSTELERİ ----------------

// Listede yalnızca izleyenin profilini görebildiği kişiler çıkar:
// engelli, yönetim hesabı ya da izleyene kapalı profiller listede görünmez.
List<Kullanici> _gorunur(Iterable<String> epostalar, Kullanici izleyen) => [
      for (String e in epostalar)
        for (Kullanici k in kullanicilar)
          if (k.eposta == e && k.rol != rolAdmin && profiliGorebilirMi(izleyen, k)) k,
    ];

List<Kullanici> _gorunurTakipciler(Kullanici sahip, Kullanici izleyen) => _gorunur(
      [
        for (Takip t in takipler)
          if (t.takipEdilenEposta == sahip.eposta) t.takipEdenEposta,
      ],
      izleyen,
    );

List<Kullanici> _gorunurTakipEdilenler(Kullanici sahip, Kullanici izleyen) =>
    _gorunur(takipEdilenler(sahip.eposta), izleyen);

List<Kullanici> takipcileriGetir(String eposta, {Kullanici? izleyen}) {
  Kullanici bakan = _girisGerekli(izleyen);
  Kullanici sahip = _gorunurKisi(eposta, bakan);
  if (!_listelerAcikMi(bakan, sahip)) {
    throw const YetkiHatasi('Bu kişi takip listelerini gizlemiş.');
  }
  return _gorunurTakipciler(sahip, bakan);
}

List<Kullanici> takipEdilenleriGetir(String eposta, {Kullanici? izleyen}) {
  Kullanici bakan = _girisGerekli(izleyen);
  Kullanici sahip = _gorunurKisi(eposta, bakan);
  if (!_listelerAcikMi(bakan, sahip)) {
    throw const YetkiHatasi('Bu kişi takip listelerini gizlemiş.');
  }
  return _gorunurTakipEdilenler(sahip, bakan);
}

// Seni takip eden birini takipçilerinden çıkarır (engellemeden; o sadece artık takip etmez)
void takipciyiCikar(String takipciEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (!takipEdiyorMu(takipciEposta, kisi.eposta)) return;
  takipler.removeWhere(
    (t) => t.takipEdenEposta == takipciEposta && t.takipEdilenEposta == kisi.eposta,
  );
  akisiYenile();
}

// ---------------- GİZLİLİK AYARLARI ----------------

// Yalnızca verilen ayarlar değişir. Yönetim hesabının sosyal profili yoktur.
// "Yalnızca üniversitem" seçilebilmesi için üniversite doğrulanmış olmalı: aksi halde
// kimse (kişinin kendisi dışında) profili açamaz ve bu bir hata gibi görünür.
void profilGizliliginiGuncelle({
  bool? kesfedilebilir,
  String? profilGorunurlugu,
  bool? akademikBilgiGoster,
  bool? takipListesiniGoster,
  Kullanici? yapan,
}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabının sosyal profili yoktur.');
  }
  if (profilGorunurlugu != null) {
    if (profilGorunurlugu != profilHerkeseAcik && profilGorunurlugu != profilUniversiteyeAcik) {
      throw const YetkiHatasi('Geçersiz profil görünürlüğü.');
    }
    if (profilGorunurlugu == profilUniversiteyeAcik && !universiteDogrulandiMi(kisi)) {
      throw const YetkiHatasi(
        'Profilini üniversitene kapatmak için önce üniversiteni doğrulamalısın.',
      );
    }
    kisi.profilGorunurlugu = profilGorunurlugu;
  }
  if (kesfedilebilir != null) kisi.kesfedilebilir = kesfedilebilir;
  if (akademikBilgiGoster != null) kisi.akademikBilgiGoster = akademikBilgiGoster;
  if (takipListesiniGoster != null) kisi.takipListesiniGoster = takipListesiniGoster;
  akisiYenile();
}
