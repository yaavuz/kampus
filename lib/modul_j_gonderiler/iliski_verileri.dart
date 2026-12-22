// MODÜL J — Kişiler arası ilişkiler: takip ve engelleme
//
// Gönderi akışı bu ilişkilere bakar: "Takip Ettiklerim" sekmesi takip listesini,
// engelleme ise iki yönlü olarak gönderi, yorum ve mesaj görünürlüğünü etkiler.
// Not: Henüz sunucu (Firebase) yok. Firebase bağlanınca:
//   takipler/{takipEden_takipEdilen}, engellemeler/{engelleyen_engellenen}
//   (belge kimliği ikiliyi tekilleştirir) ve sayaçlar Cloud Functions ile güncellenir.

import 'package:flutter/material.dart' show Icons;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/bildirim_servisi.dart';
import '../modul_c_katilim/katilim_verileri.dart' show olayTakip;
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/kullanici.dart';

class Takip {
  final String takipEdenEposta;
  final String takipEdilenEposta;
  final DateTime zaman;

  const Takip({
    required this.takipEdenEposta,
    required this.takipEdilenEposta,
    required this.zaman,
  });
}

class Engelleme {
  final String engelleyenEposta;
  final String engellenenEposta;
  final DateTime zaman;

  const Engelleme({
    required this.engelleyenEposta,
    required this.engellenenEposta,
    required this.zaman,
  });
}

// Örnek takipler: Deniz, Mert ve Ayşe'yi takip ediyor
List<Takip> takipler = [
  Takip(
    takipEdenEposta: 'ogrenci@kampus360.edu.tr',
    takipEdilenEposta: 'yonetici@kampus360.edu.tr',
    zaman: DateTime(2026, 10, 2),
  ),
  Takip(
    takipEdenEposta: 'ogrenci@kampus360.edu.tr',
    takipEdilenEposta: 'ayse@kampus360.edu.tr',
    zaman: DateTime(2026, 10, 5),
  ),
  Takip(
    takipEdenEposta: 'elif@kampus360.edu.tr',
    takipEdilenEposta: 'ogrenci@kampus360.edu.tr',
    zaman: DateTime(2026, 10, 6),
  ),
];

List<Engelleme> engellemeler = [];

// Akışı etkileyen her değişiklikte (takip, engel, paylaşma, silme, inceleme) artar.
// Açık olan akış ekranı bu sayıya bakıp listesini yeniler.
int akisSurumu = 0;
void akisiYenile() => akisSurumu++;

Kullanici _girisGerekli(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

Kullanici? _kisiBul(String eposta) {
  for (Kullanici kisi in kullanicilar) {
    if (kisi.eposta == eposta) return kisi;
  }
  return null;
}

// ---------------- PROFİL GÖRÜNÜRLÜĞÜ ----------------

// `izleyen`, `sahip`in profilini açabilir mi? Hesap yoksa, engel varsa ya da profil
// "yalnızca üniversitem" ise ve izleyen aynı doğrulanmış üniversitede değilse HAYIR.
// Ekran bu üç durumu ayırt etmez: kimin kimi engellediği ve profilin gizli olduğu sızmasın.
bool profiliGorebilirMi(Kullanici izleyen, Kullanici sahip) {
  if (izleyen.eposta == sahip.eposta) return true;
  if (izleyen.rol == rolAdmin) return true; // moderasyon: yine de yalnızca ortak alanları görür
  if (sahip.rol == rolAdmin) return false;
  if (engelVarMi(izleyen.eposta, sahip.eposta)) return false;
  if (sahip.profilGorunurlugu == profilUniversiteyeAcik) {
    String? benimki = kullaniciUniversitesi(izleyen)?.id;
    return benimki != null && benimki == kullaniciUniversitesi(sahip)?.id;
  }
  return true;
}

// ---------------- TAKİP ----------------

bool takipEdiyorMu(String takipEdenEposta, String takipEdilenEposta) => takipler.any(
      (t) => t.takipEdenEposta == takipEdenEposta && t.takipEdilenEposta == takipEdilenEposta,
    );

// Bu kişinin takip ettiklerinin e-postaları
Set<String> takipEdilenler(String eposta) => {
      for (Takip t in takipler)
        if (t.takipEdenEposta == eposta) t.takipEdilenEposta,
    };

int takipciSayisi(String eposta) => takipler.where((t) => t.takipEdilenEposta == eposta).length;

int takipEdilenSayisi(String eposta) => takipler.where((t) => t.takipEdenEposta == eposta).length;

void takipEt(String hedefEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (kisi.eposta == hedefEposta) throw const YetkiHatasi('Kendini takip edemezsin.');
  Kullanici? hedef = _kisiBul(hedefEposta);
  if (hedef == null) throw const YetkiHatasi('Bu kullanıcı bulunamadı.');
  if (hedef.rol == rolAdmin) throw const YetkiHatasi('Üniversite yönetimi hesabı takip edilemez.');
  if (kisi.rol == rolAdmin) throw const YetkiHatasi('Üniversite yönetimi hesabı takip edemez.');
  // Engel iki yönlü: engelleyen de engellenen de birbirini takip edemez
  if (engelVarMi(kisi.eposta, hedefEposta)) {
    throw const YetkiHatasi('Bu kullanıcıyı takip edemezsin.');
  }
  // Yalnızca üniversiteye açık profili, başka üniversiteden biri takip edemez
  if (!profiliGorebilirMi(kisi, hedef)) throw const YetkiHatasi('Bu kullanıcıyı takip edemezsin.');
  if (takipEdiyorMu(kisi.eposta, hedefEposta)) return; // tekrar takip kaydı oluşmaz
  takipler.add(
    Takip(takipEdenEposta: kisi.eposta, takipEdilenEposta: hedefEposta, zaman: DateTime.now()),
  );
  // Takipten çıkıp yeniden takip etmek ikinci bildirim üretmez (aynı kaynak anahtarı)
  bildirimGonder(
    alici: hedefEposta,
    olay: olayTakip,
    baslik: 'Yeni takipçi',
    aciklama: '${kisi.adSoyad} seni takip etmeye başladı',
    ikon: Icons.person_add_alt_1_outlined,
    kaynak: 'takip:${kisi.eposta}:$hedefEposta',
    yapan: kisi.eposta,
  );
  akisiYenile();
}

void takiptenCik(String hedefEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  takipler.removeWhere(
    (t) => t.takipEdenEposta == kisi.eposta && t.takipEdilenEposta == hedefEposta,
  );
  akisiYenile();
}

// Profilde e-posta değişince takip ve engel kayıtları yeni adrese taşınır
void iliskiEpostasiniTasi(String eski, String yeni) {
  String degistir(String e) => e == eski ? yeni : e;
  List<Takip> yeniTakipler = [
    for (Takip t in takipler)
      Takip(
        takipEdenEposta: degistir(t.takipEdenEposta),
        takipEdilenEposta: degistir(t.takipEdilenEposta),
        zaman: t.zaman,
      ),
  ];
  takipler
    ..clear()
    ..addAll(yeniTakipler);
  List<Engelleme> yeniEngeller = [
    for (Engelleme e in engellemeler)
      Engelleme(
        engelleyenEposta: degistir(e.engelleyenEposta),
        engellenenEposta: degistir(e.engellenenEposta),
        zaman: e.zaman,
      ),
  ];
  engellemeler
    ..clear()
    ..addAll(yeniEngeller);
}

// ---------------- ENGELLEME ----------------

// İki kişiden biri diğerini engellediyse true (yön fark etmez)
bool engelVarMi(String birinciEposta, String ikinciEposta) => engellemeler.any(
      (e) =>
          (e.engelleyenEposta == birinciEposta && e.engellenenEposta == ikinciEposta) ||
          (e.engelleyenEposta == ikinciEposta && e.engellenenEposta == birinciEposta),
    );

bool engelledimMi(String engelleyenEposta, String hedefEposta) => engellemeler.any(
      (e) => e.engelleyenEposta == engelleyenEposta && e.engellenenEposta == hedefEposta,
    );

List<Kullanici> engellediklerim([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  if (kisi == null) return [];
  return [
    for (Engelleme e in engellemeler)
      if (e.engelleyenEposta == kisi.eposta && _kisiBul(e.engellenenEposta) != null)
        _kisiBul(e.engellenenEposta)!,
  ];
}

// Engellenince iki yöndeki takipler de silinir
void kullaniciyiEngelle(String hedefEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (kisi.eposta == hedefEposta) throw const YetkiHatasi('Kendini engelleyemezsin.');
  Kullanici? hedef = _kisiBul(hedefEposta);
  if (hedef == null) throw const YetkiHatasi('Bu kullanıcı bulunamadı.');
  if (hedef.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabı engellenemez. Şikâyet edebilirsin.');
  }
  if (engelledimMi(kisi.eposta, hedefEposta)) return;
  engellemeler.add(
    Engelleme(
      engelleyenEposta: kisi.eposta,
      engellenenEposta: hedefEposta,
      zaman: DateTime.now(),
    ),
  );
  takipler.removeWhere(
    (t) =>
        (t.takipEdenEposta == kisi.eposta && t.takipEdilenEposta == hedefEposta) ||
        (t.takipEdenEposta == hedefEposta && t.takipEdilenEposta == kisi.eposta),
  );
  akisiYenile();
}

void engeliKaldir(String hedefEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  engellemeler.removeWhere(
    (e) => e.engelleyenEposta == kisi.eposta && e.engellenenEposta == hedefEposta,
  );
  akisiYenile();
}
