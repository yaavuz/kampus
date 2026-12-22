// MODÜL J — Anonim içeriklere özel işlemler
//
// Sahibin kendi anonim gönderileri, anonim yazarı engelleme ve yönetim araçları.
// Gerçek kimlik bağlantısı anonim_sahipler.dart'ta kısıtlı tutulur; ekranlar bu dosyadaki
// fonksiyonları çağırır ve hiçbir zaman gerçek sahibin e-postasını görmez.
//
// Yönetim ilkeleri:
//   - Anonim gönderinin sahibi yalnızca ŞİKÂYET EDİLMİŞ gönderiler için görüntülenebilir
//   - her görüntüleme ve yasak, işlem geçmişine yazılır (kimin, hangi gönderi için)
//   - yönetici olmayan kişinin denemesi de kayda geçer ve reddedilir

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';
import 'anonim_sahipler.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';
import 'sikayet_verileri.dart';

Kullanici _kisi(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

// ---------------- SAHİBİN KENDİ ANONİM GÖNDERİLERİ ----------------

// "Anonim gönderilerim": profilinde görünmezler, buradan yönetirsin (düzenle / sil)
List<Gonderi> benimAnonimGonderilerim([Kullanici? kisi]) {
  Kullanici? sahip = kisi ?? aktifKullanici;
  if (sahip == null) return [];
  return [
    for (Gonderi g in gonderiler)
      if (g.anonim && g.durum != gonderiSilindi && gonderiSahibiMi(g, sahip)) g,
  ];
}

// ---------------- ANONİM YAZARI ENGELLEME ----------------

// Engelin neyi gizlediği (onay penceresinde yazılır). Veritabanı bağlıyken yazarı cihaz
// bilmediği için engel yalnızca o gönderiyi ve yazarının oradaki yorumlarını kapsar.
String get anonimEngelKapsami => genelNumara
    ? 'Bu anonim gönderi ve yazarının buradaki yorumları sana gösterilmez.'
    : 'Bu kişinin anonim gönderi ve yorumları sana gösterilmez.';

// Bir anonim gönderi ya da yorumun yazarını engeller ('g5' / 'y3'). Kimliği öğrenmezsin;
// o yazarın anonim içerikleri artık sana gösterilmez. Yazar bunu bilemez.
void anonimYazariEngelle(String icerikId, {Kullanici? yapan}) {
  Kullanici kisi = _kisi(yapan);
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabı kullanıcı engelleyemez.');
  }
  AnonimKimlik? kimlik;
  Gonderi? gonderi;
  if (icerikId.startsWith('y')) {
    GonderiYorumu? yorum = yorumBul(icerikId);
    gonderi = yorum == null ? null : gonderiBul(yorum.gonderiId);
    if (yorum == null || !yorum.anonim || gonderi == null || !gonderiGorunurMu(gonderi, kisi)) {
      throw const YetkiHatasi('Bu içerik bulunamadı.');
    }
    if (yorumSahibiMi(yorum, kisi)) throw const YetkiHatasi('Kendini engelleyemezsin.');
    kimlik = yorum.anonimKimlik;
  } else {
    gonderi = gonderiBul(icerikId);
    if (gonderi == null || !gonderi.anonim || !gonderiGorunurMu(gonderi, kisi)) {
      throw const YetkiHatasi('Bu içerik bulunamadı.');
    }
    if (gonderiSahibiMi(gonderi, kisi)) throw const YetkiHatasi('Kendini engelleyemezsin.');
    kimlik = gonderi.anonimKimlik;
  }
  // Veritabanı bağlıyken yazarı bu cihaz bilmez: engel gönderiye ve yorumlarına bağlanır
  String? sahip =
      genelNumara ? anonimEngelAnahtari(icerikId, gonderi.id) : anonimSahibiniBul(icerikId);
  if (sahip == null || kimlik == null) throw const YetkiHatasi('Bu içerik bulunamadı.');
  anonimEngelEkle(kisi.eposta, sahip, kimlik, gonderiSaati());
  akisiYenile();
}

// Engellediğin anonim kişiler (kimlik yerine, engellediğin andaki takma ad)
List<AnonimEngelOzeti> benimAnonimEngellerim([Kullanici? kisi]) {
  Kullanici? sahip = kisi ?? aktifKullanici;
  return sahip == null ? [] : anonimEngellerim(sahip.eposta);
}

void anonimEngelimiKaldir(int no, {Kullanici? yapan}) {
  Kullanici kisi = _kisi(yapan);
  anonimEngeliKaldir(kisi.eposta, no);
  akisiYenile();
}

// ---------------- YÖNETİM ----------------

Kullanici _yonetici(Gonderi gonderi, Kullanici? yapan) {
  Kullanici kisi = _kisi(yapan);
  if (kisi.rol != rolAdmin) {
    yonetimIslemiKaydet(alanGonderiModerasyonu, kisi, islemYetkisizDeneme, gonderi.id);
    throw const YetkiHatasi('Bu işlemi yalnızca üniversite yönetimi yapabilir.');
  }
  if (!gonderi.anonim) throw const YetkiHatasi('Bu gönderi anonim değil.');
  // Anonimlik yalnızca şikâyet edilmiş içerikte kaldırılabilir
  bool sikayetli = sikayetler.any((s) => s.hedefTuru == hedefGonderi && s.hedefId == gonderi.id);
  if (!sikayetli) {
    throw const YetkiHatasi(
      'Anonim gönderinin sahibi yalnızca şikâyet edilmiş gönderilerde görüntülenebilir.',
    );
  }
  return kisi;
}

// Şikâyet edilen anonim gönderinin gerçek sahibini gösterir. Kayda geçer.
Kullanici anonimGonderiSahibiniGor(Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici yonetici = _yonetici(gonderi, yapan);
  String? eposta = anonimSahibiniBul(gonderi.id);
  Kullanici? sahip = eposta == null ? null : gonderiYazari(eposta);
  if (sahip == null) throw const YetkiHatasi('Gönderi sahibinin hesabı bulunamadı.');
  yonetimIslemiKaydet(alanGonderiModerasyonu, yonetici, islemAnonimSahipGoruldu, gonderi.id);
  return sahip;
}

// Anonim gönderinin sahibine anonim paylaşım yasağı verir; kimliği görmek gerekmez.
void anonimPaylasimYasagiVer(
  Gonderi gonderi, {
  Duration sure = varsayilanAnonimYasak,
  Kullanici? yapan,
}) {
  Kullanici yonetici = _yonetici(gonderi, yapan);
  String? sahip = anonimSahibiniBul(gonderi.id);
  if (sahip == null) throw const YetkiHatasi('Gönderi sahibinin hesabı bulunamadı.');
  anonimYasagiKaydet(sahip, gonderiSaati().add(sure));
  yonetimIslemiKaydet(
    alanGonderiModerasyonu,
    yonetici,
    islemAnonimYasagiVerildi,
    '${gonderi.id} · ${sure.inDays} gün',
  );
}

void anonimPaylasimYasaginiKaldir(Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici yonetici = _yonetici(gonderi, yapan);
  String? sahip = anonimSahibiniBul(gonderi.id);
  if (sahip == null || !anonimYasagiKaldir(sahip)) {
    throw const YetkiHatasi('Bu kişinin etkin bir anonim paylaşım yasağı yok.');
  }
  yonetimIslemiKaydet(alanGonderiModerasyonu, yonetici, islemAnonimYasagiKalkti, gonderi.id);
}
