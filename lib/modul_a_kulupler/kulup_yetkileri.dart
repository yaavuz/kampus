import 'package:flutter/material.dart';

import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_d_duyurular/duyuru_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/kullanici.dart';
import 'kulup_verileri.dart';

// KULÜP YETKİ SİSTEMİ (Modül A)
// Kulüp yönetimiyle ilgili bütün işlemler bu dosyadaki fonksiyonlardan geçer.
// Kural: Ekranlar butonları yetkiye göre gizler AMA asıl kontrol burada yapılır.
// Yetkisi olmayan biri bir işlemi (ör. başka kulübün başvurusunu kabul etmeyi)
// denerse işlem yapılmaz, YetkiHatasi fırlatılır ve deneme işlem geçmişine yazılır.
//
// Veriler uygulama içindeki listelerde tutulur. Firebase bağlıysa her işlem bittikten
// sonra değişen kayıt kulupKaydedici ile veritabanına yazılır (bkz. kulup_deposu.dart);
// aynı kuralların özü sunucuda firestore.rules ile de denetlenir.

// ---------------- VERİTABANI BAĞLANTISI ----------------
// main.dart, Firebase bağlıysa buraya kulüp deposunu koyar. Testlerde ve çevrimdışı
// boştur: işlemler yalnızca uygulama içindeki listeleri değiştirir.
abstract class KulupKaydedici {
  void kulup(Kulup kulup);
  void kulupSilindi(Kulup kulup);
  void basvuru(Kulup kulup, Basvuru basvuru);
  void davet(Kulup kulup, KulupDaveti davet);
  // Daveti kabul edip kulübe katılma: ikisi tek seferde yazılır (davet tek kullanımlık)
  void davetKabul(Kulup kulup, KulupDaveti davet);
  void talep(Kulup kulup, BaskanlikTalebi talep);
  void islem(Kulup kulup, IslemKaydi kayit);
}

KulupKaydedici? kulupKaydedici;

// ---------------- YETKİLER ----------------
// Her yetki bağımsızdır; bir yöneticiye istenen yetkiler tek tek verilir.
const String yetkiUyeYonet = 'manage_members';
const String yetkiUyeBasvuruOnayla = 'approve_members';
const String yetkiUyeCikar = 'remove_members';
const String yetkiUyeAskiya = 'suspend_members';
const String yetkiEtkinlikYonet = 'manage_events';
const String yetkiEtkinlikBasvuruOnayla = 'approve_event_applications';
const String yetkiEtkinlikIptal = 'cancel_events';
const String yetkiDuyuruYayimla = 'publish_announcements';
const String yetkiGonderiYonet = 'manage_posts';
const String yetkiYorumDenetle = 'moderate_comments';
const String yetkiBildirimGonder = 'send_notifications';
const String yetkiKulupProfiliYonet = 'manage_club_profile';
const String yetkiEkipYonet = 'manage_management_team';
const String yetkiYetkiAta = 'assign_permissions';
const String yetkiIstatistikGor = 'view_statistics';

// Ekranda gösterilen adlar (sıra da bu listeye göre)
const Map<String, String> yetkiAdlari = {
  yetkiUyeYonet: 'Üyeleri yönetme',
  yetkiUyeBasvuruOnayla: 'Üyelik başvurularını onaylama',
  yetkiUyeCikar: 'Üye çıkarma',
  yetkiUyeAskiya: 'Üye askıya alma',
  yetkiEtkinlikYonet: 'Etkinlik yönetme',
  yetkiEtkinlikBasvuruOnayla: 'Etkinlik başvurularını onaylama',
  yetkiEtkinlikIptal: 'Etkinlik iptal etme',
  yetkiDuyuruYayimla: 'Duyuru yayımlama',
  yetkiGonderiYonet: 'Gönderi yönetme',
  yetkiYorumDenetle: 'Yorum denetleme',
  yetkiBildirimGonder: 'Toplu bildirim gönderme',
  yetkiKulupProfiliYonet: 'Kulüp profilini düzenleme',
  yetkiEkipYonet: 'Yönetim ekibini düzenleme',
  yetkiYetkiAta: 'Yetki verme',
  yetkiIstatistikGor: 'İstatistikleri görme',
};

List<String> get tumYetkiler => yetkiAdlari.keys.toList();

// Başkana özel, başkasına verilemeyen yetkiler: ekibi ve yetkileri yalnızca
// başkan düzenler (yardımcı kendine ya da başkasına yetki dağıtamaz).
const Set<String> devredilemezYetkiler = {yetkiEkipYonet, yetkiYetkiAta};

// Başkan dışındaki bir yönetici: görevi ve sahip olduğu yetkiler
class KulupYonetici {
  String eposta; // profilde e-posta değişirse güncellenir
  String gorev; // ör. "Başkan yardımcısı", "Etkinlik sorumlusu"
  Set<String> yetkiler;
  String? kimlik; // kullanıcı kimliği: sunucudaki yetki buna bağlıdır (Firebase yoksa boş)

  KulupYonetici({
    required this.eposta,
    required this.gorev,
    required Set<String> yetkiler,
    this.kimlik,
  }) : yetkiler = Set.of(yetkiler);
}

// Yetkisiz ya da kurala aykırı işlemde fırlatılır; ekran mesajı kullanıcıya gösterir
class YetkiHatasi implements Exception {
  final String mesaj;

  const YetkiHatasi(this.mesaj);

  @override
  String toString() => mesaj;
}

// ---------------- İŞLEM GEÇMİŞİ ----------------
const String islemBasvuruKabul = 'Başvuru kabul edildi';
const String islemBasvuruRet = 'Başvuru reddedildi';
const String islemEtkinlikOlusturuldu = 'Etkinlik talebi gönderildi';
const String islemEtkinlikDuzenlendi = 'Etkinlik düzenlendi';
const String islemEtkinlikOnay = 'Etkinlik talebi sonuçlandı';
const String islemEtkinlikIptal = 'Etkinlik iptal edildi';
const String islemKatilimKarari = 'Katılım başvurusu sonuçlandı';
const String islemYoklama = 'Yoklama alındı';
const String islemEtkinlikPaylasim = 'Etkinlik sonrası paylaşım';
const String islemYoneticiEklendi = 'Yönetici eklendi';
const String islemYoneticiCikarildi = 'Yönetici çıkarıldı';
const String islemYetkiGuncellendi = 'Yetkiler güncellendi';
const String islemBasvuruNotu = 'Başvuruya not eklendi';
const String islemOtomatikOnay = 'Başvuru otomatik onaylandı';
const String islemUyeGorevi = 'Üye görevi değişti';
const String islemUyeAskiya = 'Üye askıya alındı';
const String islemAskiKaldirildi = 'Üyenin askısı kaldırıldı';
const String islemUyeCikarildi = 'Üye kulüpten çıkarıldı';
const String islemDavet = 'Üyelik daveti gönderildi';
const String islemDavetYanit = 'Davet yanıtlandı';
const String islemProfilGuncellendi = 'Kulüp profili güncellendi';
const String islemBaskanlikTalebi = 'Başkanlık devri talebi';
const String islemBaskanlikSonucu = 'Başkanlık talebi sonuçlandı';
const String islemBaskanAtandi = 'Başkan atandı';
const String islemDuyuruYayimlandi = 'Duyuru yayımlandı';
const String islemDuyuruDuzenlendi = 'Duyuru düzenlendi';
const String islemDuyuruSilindi = 'Duyuru silindi';
const String islemAnketKapatildi = 'Anket kapatıldı';
const String islemYorumKaldirildi = 'Yorum kaldırıldı';
const String islemYorumlarKapatildi = 'Yorum ayarı değişti';
const String islemTopluBildirim = 'Toplu bildirim gönderildi';
const String islemYetkisizDeneme = 'Yetkisiz işlem denemesi';

class IslemKaydi {
  String kulupAdi; // kulübün adı değişirse güncellenir
  final String yapanEposta;
  final String yapanAd;
  final String islem; // yukarıdaki işlem türlerinden biri
  final String ayrinti; // ör. "Elif Kaya"
  final DateTime tarih;

  IslemKaydi({
    required this.kulupAdi,
    required this.yapanEposta,
    required this.yapanAd,
    required this.islem,
    required this.ayrinti,
    required this.tarih,
  });

  bool get yetkisiz => islem == islemYetkisizDeneme;
}

// En yeni kayıt en başta
List<IslemKaydi> islemGecmisi = [];

void _kaydet(Kulup kulup, Kullanici? yapan, String islem, String ayrinti) =>
    _kayitEkle(kulup.ad, yapan, islem, ayrinti);

// Kulüp dışındaki yönetim işlemleri (ör. üniversite yönetimi) de aynı geçmişe yazılır;
// bu kayıtlarda kulupAdi alanında işlemin yapıldığı alan durur (ör. "Üniversite yönetimi").
void yonetimIslemiKaydet(String alan, Kullanici? yapan, String islem, String ayrinti) =>
    _kayitEkle(alan, yapan, islem, ayrinti);

List<IslemKaydi> alanIslemGecmisi(String alan) =>
    islemGecmisi.where((kayit) => kayit.kulupAdi == alan).toList();

void _kayitEkle(String alan, Kullanici? yapan, String islem, String ayrinti) {
  IslemKaydi kayit = IslemKaydi(
    kulupAdi: alan,
    yapanEposta: yapan?.eposta ?? '-',
    yapanAd: yapan?.adSoyad ?? 'Giriş yapılmamış',
    islem: islem,
    ayrinti: ayrinti,
    tarih: DateTime.now(),
  );
  islemGecmisi.insert(0, kayit);
  Kulup? kulup = kulupBul(alan);
  if (kulup != null && yapan != null) kulupKaydedici?.islem(kulup, kayit);
}

// Diğer modüllerin yönetim işlemleri (ör. etkinlik_yonetimi.dart) aynı geçmişe yazar
void islemKaydet(Kulup kulup, Kullanici? yapan, String islem, String ayrinti) =>
    _kaydet(kulup, yapan, islem, ayrinti);

List<IslemKaydi> kulupIslemGecmisi(Kulup kulup) =>
    islemGecmisi.where((kayit) => kayit.kulupAdi == kulup.ad).toList();

// ---------------- YETKİ SORGULARI ----------------
Kullanici? kullaniciBul(String eposta) {
  for (Kullanici kullanici in kullanicilar) {
    if (kullanici.eposta == eposta) return kullanici;
  }
  return null;
}

Kulup? kulupBul(String ad) {
  for (Kulup kulup in kulupler) {
    if (kulup.ad == ad) return kulup;
  }
  return null;
}

bool kulupBaskaniMi(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  return kullanici != null && kulup.baskanEposta == kullanici.eposta;
}

KulupYonetici? ekipUyesi(Kulup kulup, String eposta) {
  for (KulupYonetici yonetici in kulup.yonetimEkibi) {
    if (yonetici.eposta == eposta) return yonetici;
  }
  return null;
}

// Kullanıcının BU kulüpteki yetkileri. Başka kulüpteki görevleri sayılmaz;
// üniversite admini de kulüp içi yönetim yetkisine otomatik sahip değildir.
Set<String> kulupYetkileri(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return {};
  if (kulupBaskaniMi(kulup, kullanici)) return tumYetkiler.toSet();
  return Set.of(ekipUyesi(kulup, kullanici.eposta)?.yetkiler ?? <String>{});
}

bool kulupYetkisiVarMi(Kulup kulup, String yetki, [Kullanici? kullanici]) =>
    kulupYetkileri(kulup, kullanici).contains(yetki);

// Kulüpte en az bir yönetim yetkisi var mı? ("Kulübü yönet" butonu için)
bool kulupYoneticisiMi(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return false;
  return kulupBaskaniMi(kulup, kullanici) || ekipUyesi(kulup, kullanici.eposta) != null;
}

// Kullanıcının yönettiği kulüpler (istenirse yalnızca belli bir yetkisi olanlar)
List<Kulup> yonetilenKulupler({String? yetki, Kullanici? kullanici}) {
  kullanici ??= aktifKullanici;
  return kulupler.where((kulup) {
    if (yetki == null) return kulupYoneticisiMi(kulup, kullanici);
    return kulupYetkisiVarMi(kulup, yetki, kullanici);
  }).toList();
}

// Kişinin kulüpteki görev adı ("Başkan", "Başkan yardımcısı"...) ya da null
String? kulupGorevi(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return null;
  if (kulupBaskaniMi(kulup, kullanici)) return 'Kulüp başkanı';
  return ekipUyesi(kulup, kullanici.eposta)?.gorev;
}

// Bir etkinliği düzenleyen kulübün yöneticisi bu etkinliği yönetebilir
bool etkinligiYonetebilirMi(String duzenleyenKulup, [Kullanici? kullanici]) {
  Kulup? kulup = kulupBul(duzenleyenKulup);
  if (kulup == null) return false;
  Set<String> yetkiler = kulupYetkileri(kulup, kullanici);
  return yetkiler.contains(yetkiEtkinlikYonet) || yetkiler.contains(yetkiEtkinlikBasvuruOnayla);
}

// İşlem geçmişini başkan görür (yetki düzenleme yetkisi yalnızca başkandadır)
bool islemGecmisiniGorebilirMi(Kulup kulup, [Kullanici? kullanici]) =>
    kulupYetkisiVarMi(kulup, yetkiYetkiAta, kullanici);

// ---------------- YETKİ KONTROLÜ ----------------
// Yetki yoksa işlemi durdurur ve denemeyi kaydeder
void yetkiGerektir(Kulup kulup, String yetki, String islem, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (kulupYetkisiVarMi(kulup, yetki, yapan)) return;
  _kaydet(kulup, yapan, islemYetkisizDeneme, '$islem (${yetkiAdlari[yetki]} yetkisi yok)');
  throw YetkiHatasi('Bu işlem için "${yetkiAdlari[yetki]}" yetkin yok');
}

// Verilmek istenen yetkiler geçerli mi? Veren kişi her birine sahip olmalı ve
// yetki devredilebilir olmalı.
void _verilebilirMi(Kulup kulup, Set<String> yetkiler, Kullanici? veren) {
  Set<String> verenin = kulupYetkileri(kulup, veren);
  for (String yetki in yetkiler) {
    if (!yetkiAdlari.containsKey(yetki)) {
      throw YetkiHatasi('Tanımsız yetki: $yetki');
    }
    if (devredilemezYetkiler.contains(yetki)) {
      throw YetkiHatasi('"${yetkiAdlari[yetki]}" yetkisi başkana özeldir, verilemez');
    }
    if (!verenin.contains(yetki)) {
      throw YetkiHatasi('Sahip olmadığın "${yetkiAdlari[yetki]}" yetkisini veremezsin');
    }
  }
}

// ---------------- YÖNETİM İŞLEMLERİ ----------------

// Üyelik başvurusunu kabul ya da reddet
void basvuruyuSonuclandir(
  Kulup kulup,
  Basvuru basvuru,
  bool kabul, {
  String? not,
  Kullanici? yapan,
}) {
  yapan ??= aktifKullanici;
  String islem = kabul ? islemBasvuruKabul : islemBasvuruRet;
  yetkiGerektir(kulup, yetkiUyeBasvuruOnayla, islem, yapan: yapan);
  // Başka kulübün başvurusu bu kulübün yöneticisi tarafından sonuçlandırılamaz
  if (basvuru.kulupAdi != kulup.ad) {
    _kaydet(kulup, yapan, islemYetkisizDeneme, '$islem: başka kulübün başvurusu');
    throw const YetkiHatasi('Bu başvuru başka bir kulübe ait');
  }
  if (basvuru.durum != durumBeklemede) {
    throw const YetkiHatasi('Bu başvuru zaten sonuçlandırılmış');
  }

  if (not != null && not.trim().isNotEmpty) basvuru.yoneticiNotu = not.trim();
  if (kabul) {
    basvuru.durum = durumKabul;
    _uyeEkle(kulup, basvuru.adSoyad, kimlik: basvuru.basvuranKimlik);
  } else {
    basvuru.durum = durumRet;
  }
  kulupKaydedici?.basvuru(kulup, basvuru);
  if (kabul) kulupKaydedici?.kulup(kulup);
  // Öğrenciye uygulama içi bildirim
  bildirimler.insert(
    0,
    Bildirim(
      baslik: kabul ? 'Başvurun kabul edildi' : 'Başvurun reddedildi',
      aciklama: !kabul && basvuru.yoneticiNotu.isNotEmpty
          ? '${kulup.ad}: ${basvuru.yoneticiNotu}'
          : '${kulup.ad}: ${basvuru.adSoyad}',
      zaman: 'şimdi',
      ikon: kabul ? Icons.check_circle : Icons.cancel,
      tur: 'basvuru',
      alicilar: _yalniz(basvuru.basvuranEposta),
    ),
  );
  _kaydet(kulup, yapan, islem, basvuru.adSoyad);
}

// Alıcısı bilinmeyen eski kayıtta bildirim önceki gibi herkese görünür
Set<String>? _yalniz(String eposta) => eposta.isEmpty ? null : {eposta};

// Yönetim ekibine yeni yönetici ekle (yetki verilecekse "Yetki verme" de gerekir)
void yoneticiEkle(
  Kulup kulup,
  String eposta,
  String gorev,
  Set<String> yetkiler, {
  Kullanici? yapan,
}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiEkipYonet, islemYoneticiEklendi, yapan: yapan);
  if (yetkiler.isNotEmpty) {
    yetkiGerektir(kulup, yetkiYetkiAta, islemYoneticiEklendi, yapan: yapan);
  }
  Kullanici? hedef = kullaniciBul(eposta);
  if (hedef == null) throw const YetkiHatasi('Bu e-postayla kayıtlı kullanıcı yok');
  if (kulup.baskanEposta == eposta) throw const YetkiHatasi('Başkan zaten kulübün yöneticisi');
  if (ekipUyesi(kulup, eposta) != null) {
    throw const YetkiHatasi('Bu kişi zaten yönetim ekibinde');
  }
  if (gorev.trim().isEmpty) throw const YetkiHatasi('Görev adı boş olamaz');
  // Yönetici olabilmek için önce kulübün üyesi olmak gerekir
  if (!kulup.uyeler.contains(hedef.adSoyad)) {
    throw const YetkiHatasi('Yönetim ekibine yalnızca kulüp üyeleri eklenebilir');
  }
  _verilebilirMi(kulup, yetkiler, yapan);

  kulup.yonetimEkibi.add(KulupYonetici(
    eposta: eposta,
    gorev: gorev.trim(),
    yetkiler: yetkiler,
    kimlik: uyeKimligi(kulup, hedef.adSoyad),
  ));
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemYoneticiEklendi, '${hedef.adSoyad} · ${gorev.trim()}');
}

// Bir yöneticinin görevini ve yetkilerini değiştir
void yoneticiyiGuncelle(
  Kulup kulup,
  String eposta,
  Set<String> yeniYetkiler, {
  String? gorev,
  Kullanici? yapan,
}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiYetkiAta, islemYetkiGuncellendi, yapan: yapan);
  if (kulup.baskanEposta == eposta) {
    throw const YetkiHatasi('Başkanın yetkileri değiştirilemez');
  }
  if (yapan?.eposta == eposta) {
    throw const YetkiHatasi('Kendi yetkilerini değiştiremezsin');
  }
  KulupYonetici? yonetici = ekipUyesi(kulup, eposta);
  if (yonetici == null) throw const YetkiHatasi('Bu kişi yönetim ekibinde değil');
  _verilebilirMi(kulup, yeniYetkiler, yapan);

  yonetici.yetkiler = Set.of(yeniYetkiler);
  if (gorev != null && gorev.trim().isNotEmpty) yonetici.gorev = gorev.trim();
  kulupKaydedici?.kulup(kulup);
  _kaydet(
    kulup,
    yapan,
    islemYetkiGuncellendi,
    '${kullaniciBul(eposta)?.adSoyad ?? eposta} · ${yeniYetkiler.length} yetki',
  );
}

// Yöneticiyi ekipten çıkar (yetkileri de kalkar)
void yoneticiCikar(Kulup kulup, String eposta, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiEkipYonet, islemYoneticiCikarildi, yapan: yapan);
  if (kulup.baskanEposta == eposta) {
    throw const YetkiHatasi(
        'Başkan ekipten çıkarılamaz; başkanlık değişikliği admin onayıyla yapılır');
  }
  if (yapan?.eposta == eposta) throw const YetkiHatasi('Kendini ekipten çıkaramazsın');
  KulupYonetici? yonetici = ekipUyesi(kulup, eposta);
  if (yonetici == null) throw const YetkiHatasi('Bu kişi yönetim ekibinde değil');

  kulup.yonetimEkibi.remove(yonetici);
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemYoneticiCikarildi, kullaniciBul(eposta)?.adSoyad ?? eposta);
}

// ---------------- ÜYELİK ----------------

// Hesabı bilinmeyen örnek üyelerin anahtar öneki ("ad:<Ad Soyad>")
const String uyeAdOneki = 'ad:';

// Üyenin kullanıcı kimliği; hesabı bilinmiyorsa null
String? uyeKimligi(Kulup kulup, String ad) {
  String? anahtar = kulup.uyeAnahtarlari[ad];
  return anahtar == null || anahtar.startsWith(uyeAdOneki) ? null : anahtar;
}

// Listede kullanılmayan görünen ad: "Ali Yılmaz" doluysa "Ali Yılmaz (2)"
String bosUyeAdi(String ad, bool Function(String) dolu) {
  if (!dolu(ad)) return ad;
  int sira = 2;
  while (dolu('$ad ($sira)')) {
    sira++;
  }
  return '$ad ($sira)';
}

// Kimlik verilirse aynı adlı başka bir üye olsa bile kişi ayrı üye olarak eklenir
void _uyeEkle(Kulup kulup, String ad, {String? kimlik}) {
  if (kimlik != null && kulup.uyeAnahtarlari.containsValue(kimlik)) return;
  String gorunen = ad;
  if (kulup.uyeler.contains(ad)) {
    if (kimlik == null) return;
    gorunen = bosUyeAdi(ad, kulup.uyeler.contains);
    kulup.ayniAdliUyeler[gorunen] = ad;
  }
  if (kimlik != null) kulup.uyeAnahtarlari[gorunen] = kimlik;
  kulup.uyeler.add(gorunen);
  kulup.uyeSayisi++;
}

// Bir üye bu adı almadan önce, listedeki aynı adlı başka üyeyi "(2)" ile ayırır
void ayniAdliUyeyiAyir(Kulup kulup, String ad) {
  int sira = kulup.uyeler.indexOf(ad);
  if (sira == -1) return;
  String gorunen = bosUyeAdi(ad, kulup.uyeler.contains);
  kulup.uyeler[sira] = gorunen;
  kulup.ayniAdliUyeler[gorunen] = ad;
  String? anahtar = kulup.uyeAnahtarlari.remove(ad);
  if (anahtar != null) kulup.uyeAnahtarlari[gorunen] = anahtar;
  UyeBilgisi? bilgi = kulup.uyeBilgileri.remove(ad);
  if (bilgi != null) kulup.uyeBilgileri[gorunen] = bilgi;
}

// E-postasını doğrulamamış hesap kulüplere katılamaz (sunucu kuralı da aynıdır)
void _epostaDogrulamasiGerektir(Kullanici kisi) {
  if (!kisi.epostaDogrulandi) {
    throw const YetkiHatasi('Önce e-postanı doğrula: Profil → E-postanı doğrula');
  }
}

// Kişi bu kulübün üyesi mi? (üye listesi ad soyadla tutulur)
bool kulupUyesiMi(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  return kullanici != null && kulup.uyeler.contains(kullanici.adSoyad);
}

// Üye bilgisini değiştirmek için kaydını getirir (yoksa oluşturur)
UyeBilgisi _uyeKaydi(Kulup kulup, String ad) =>
    kulup.uyeBilgileri.putIfAbsent(ad, () => UyeBilgisi());

// Üyenin kulüpte yönetici olup olmadığı (başkan ya da ekip)
bool _yoneticiUye(Kulup kulup, String ad) {
  Kullanici? baskan = kulup.baskanEposta == null ? null : kullaniciBul(kulup.baskanEposta!);
  if (baskan?.adSoyad == ad) return true;
  for (KulupYonetici yonetici in kulup.yonetimEkibi) {
    if (kullaniciBul(yonetici.eposta)?.adSoyad == ad) return true;
  }
  return false;
}

void _uyeGerektir(Kulup kulup, String ad) {
  if (!kulup.uyeler.contains(ad)) throw const YetkiHatasi('Bu kişi kulübün üyesi değil');
}

// Öğrencinin üyelik başvurusu. Alım kapalıysa ya da zaten üyeyse / başvurusu
// bekliyorsa reddedilir. Otomatik onay açıksa başvuru hemen kabul edilir.
// Döner: başvurunun son durumu
String uyelikBasvurusuYap(Kulup kulup, Basvuru basvuru, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yapan == null) throw const YetkiHatasi('Başvuru için giriş yapmalısın');
  if (basvuru.kulupAdi != kulup.ad || basvuru.basvuranEposta != yapan.eposta) {
    throw const YetkiHatasi('Başvuru bilgileri hesabınla eşleşmiyor');
  }
  _epostaDogrulamasiGerektir(yapan);
  if (!kulup.uyelikAcik) throw const YetkiHatasi('Bu kulüp şu an üye almıyor');
  if (kulupUyesiMi(kulup, yapan)) throw const YetkiHatasi('Zaten bu kulübün üyesisin');
  if (bekleyenBasvuruVarMi(kulup, yapan)) {
    throw const YetkiHatasi('Bu kulübe bekleyen bir başvurun var');
  }
  basvurular.add(basvuru);
  if (kulup.otomatikOnay) {
    basvuru.durum = durumKabul;
    _uyeEkle(kulup, yapan.adSoyad);
    kulupKaydedici?.basvuru(kulup, basvuru);
    kulupKaydedici?.kulup(kulup);
    _kaydet(kulup, yapan, islemOtomatikOnay, yapan.adSoyad);
  } else {
    basvuru.durum = durumBeklemede;
    kulupKaydedici?.basvuru(kulup, basvuru);
  }
  return basvuru.durum;
}

bool bekleyenBasvuruVarMi(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return false;
  return basvurular.any(
    (b) =>
        b.kulupAdi == kulup.ad &&
        b.basvuranEposta == kullanici!.eposta &&
        b.durum == durumBeklemede,
  );
}

// Başvuruya yöneticiler için açıklama ekle (ret edilirse öğrenciye neden olarak gider)
void basvuruNotuEkle(Kulup kulup, Basvuru basvuru, String not, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiUyeBasvuruOnayla, islemBasvuruNotu, yapan: yapan);
  if (basvuru.kulupAdi != kulup.ad) throw const YetkiHatasi('Bu başvuru başka bir kulübe ait');
  basvuru.yoneticiNotu = not.trim();
  kulupKaydedici?.basvuru(kulup, basvuru);
  _kaydet(kulup, yapan, islemBasvuruNotu, basvuru.adSoyad);
}

// Üyenin kulüp içi görevini belirle (ör. "Sosyal medya sorumlusu")
void uyeGoreviBelirle(Kulup kulup, String ad, String gorev, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiUyeYonet, islemUyeGorevi, yapan: yapan);
  _uyeGerektir(kulup, ad);
  String yeni = gorev.trim().isEmpty ? gorevUye : gorev.trim();
  if (yeni.length > 40) throw const YetkiHatasi('Görev adı en fazla 40 karakter olabilir');
  _uyeKaydi(kulup, ad).gorev = yeni;
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemUyeGorevi, '$ad · $yeni');
}

// Üyeyi belirli gün sayısı kadar askıya al
void uyeyiAskiyaAl(Kulup kulup, String ad, int gun, String neden, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiUyeAskiya, islemUyeAskiya, yapan: yapan);
  _uyeGerektir(kulup, ad);
  if (yapan?.adSoyad == ad) throw const YetkiHatasi('Kendini askıya alamazsın');
  if (_yoneticiUye(kulup, ad)) {
    throw const YetkiHatasi('Yöneticiler askıya alınamaz; önce yönetim ekibinden çıkar');
  }
  if (gun < 1 || gun > 90) throw const YetkiHatasi('Askı süresi 1-90 gün olmalı');
  UyeBilgisi bilgi = _uyeKaydi(kulup, ad);
  bilgi.askiBitis = bugun.add(Duration(days: gun));
  bilgi.askiNedeni = neden.trim();
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemUyeAskiya, '$ad · $gun gün');
}

void askiyiKaldir(Kulup kulup, String ad, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiUyeAskiya, islemAskiKaldirildi, yapan: yapan);
  _uyeGerektir(kulup, ad);
  UyeBilgisi bilgi = _uyeKaydi(kulup, ad);
  bilgi.askiBitis = null;
  bilgi.askiNedeni = '';
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemAskiKaldirildi, ad);
}

// Üyeyi kulüpten çıkar (yöneticiler önce ekipten çıkarılmalı)
void uyeyiCikar(Kulup kulup, String ad, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiUyeCikar, islemUyeCikarildi, yapan: yapan);
  _uyeGerektir(kulup, ad);
  if (yapan?.adSoyad == ad) throw const YetkiHatasi('Kendini kulüpten çıkaramazsın');
  if (_yoneticiUye(kulup, ad)) {
    throw const YetkiHatasi('Yöneticiler çıkarılamaz; önce yönetim ekibinden çıkar');
  }
  kulup.uyeler.remove(ad);
  kulup.uyeBilgileri.remove(ad);
  kulup.uyeAnahtarlari.remove(ad);
  kulup.ayniAdliUyeler.remove(ad);
  if (kulup.uyeSayisi > 0) kulup.uyeSayisi--;
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemUyeCikarildi, ad);
}

// ---------------- DAVET ----------------

void uyeDavetEt(Kulup kulup, String eposta, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiUyeYonet, islemDavet, yapan: yapan);
  Kullanici? hedef = kullaniciBul(eposta.trim());
  if (hedef == null) throw const YetkiHatasi('Bu e-postayla kayıtlı kullanıcı yok');
  if (kulupUyesiMi(kulup, hedef)) throw const YetkiHatasi('Bu kişi zaten kulübün üyesi');
  if (bekleyenDavet(kulup, hedef) != null) {
    throw const YetkiHatasi('Bu kişiye gönderilmiş bekleyen bir davet var');
  }
  KulupDaveti davet = KulupDaveti(
    kulupAdi: kulup.ad,
    eposta: hedef.eposta,
    davetEden: yapan?.adSoyad ?? '',
    tarih: bugun,
  );
  kulupDavetleri.add(davet);
  kulupKaydedici?.davet(kulup, davet);
  bildirimler.insert(
    0,
    Bildirim(
      baslik: 'Kulüp daveti',
      aciklama: '${kulup.ad} seni üye olmaya davet etti',
      zaman: 'şimdi',
      ikon: Icons.group_add_outlined,
      tur: 'basvuru',
      alicilar: {davet.eposta},
    ),
  );
  _kaydet(kulup, yapan, islemDavet, hedef.adSoyad);
}

KulupDaveti? bekleyenDavet(Kulup kulup, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return null;
  for (KulupDaveti davet in kulupDavetleri) {
    if (davet.kulupAdi == kulup.ad &&
        davet.eposta == kullanici.eposta &&
        davet.durum == davetBekliyor) {
      return davet;
    }
  }
  return null;
}

// Daveti yalnızca davet edilen kişi yanıtlayabilir
void davetiYanitla(Kulup kulup, KulupDaveti davet, bool kabul, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yapan == null || davet.eposta != yapan.eposta || davet.kulupAdi != kulup.ad) {
    throw const YetkiHatasi('Bu davet sana ait değil');
  }
  if (davet.durum != davetBekliyor) throw const YetkiHatasi('Bu davet zaten yanıtlanmış');
  _epostaDogrulamasiGerektir(yapan);
  davet.durum = kabul ? davetKabul : davetRet;
  if (kabul) {
    _uyeEkle(kulup, yapan.adSoyad);
    kulupKaydedici?.davetKabul(kulup, davet);
  } else {
    kulupKaydedici?.davet(kulup, davet);
  }
  _kaydet(kulup, yapan, islemDavetYanit, '${yapan.adSoyad} · ${davet.durum}');
}

// ---------------- KULÜP PROFİLİ ----------------

void kulupProfiliniGuncelle(
  Kulup kulup, {
  required String ad,
  required String kategori,
  required String aciklama,
  required String toplanti,
  required String yer,
  required String eposta,
  required String instagram,
  required bool uyelikAcik,
  required bool otomatikOnay,
  String? logoKaynagi,
  String? kapakKaynagi,
  Kullanici? yapan,
}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiKulupProfiliYonet, islemProfilGuncellendi, yapan: yapan);
  String yeniAd = ad.trim();
  if (yeniAd.length < 3) throw const YetkiHatasi('Kulüp adı en az 3 karakter olmalı');
  if (yeniAd != kulup.ad && kulupBul(yeniAd) != null) {
    throw const YetkiHatasi('Bu adla başka bir kulüp var');
  }
  if (!kulupKategorileri.contains(kategori)) throw const YetkiHatasi('Geçersiz kategori');

  String eskiAd = kulup.ad;
  if (yeniAd != eskiAd) _kulupAdiniTasi(eskiAd, yeniAd);
  kulup
    ..ad = yeniAd
    ..kategori = kategori
    ..aciklama = aciklama.trim()
    ..toplanti = toplanti.trim()
    ..yer = yer.trim()
    ..eposta = eposta.trim()
    ..instagram = instagram.trim()
    ..uyelikAcik = uyelikAcik
    // Alım kapalıyken otomatik onayın anlamı yok
    ..otomatikOnay = uyelikAcik && otomatikOnay
    ..logoKaynagi = logoKaynagi
    ..kapakKaynagi = kapakKaynagi;
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemProfilGuncellendi, yeniAd == eskiAd ? yeniAd : '$eskiAd → $yeniAd');
}

// Kulübe adla bağlı kayıtlar (başvuru, etkinlik, davet, talep, geçmiş) yeni ada taşınır
void _kulupAdiniTasi(String eskiAd, String yeniAd) {
  for (Basvuru basvuru in basvurular) {
    if (basvuru.kulupAdi == eskiAd) basvuru.kulupAdi = yeniAd;
  }
  for (Etkinlik etkinlik in etkinlikler) {
    if (!etkinlik.kisiEtkinligi && etkinlik.duzenleyen == eskiAd) etkinlik.duzenleyen = yeniAd;
  }
  for (KulupDaveti davet in kulupDavetleri) {
    if (davet.kulupAdi == eskiAd) davet.kulupAdi = yeniAd;
  }
  for (BaskanlikTalebi talep in baskanlikTalepleri) {
    if (talep.kulupAdi == eskiAd) talep.kulupAdi = yeniAd;
  }
  for (IslemKaydi kayit in islemGecmisi) {
    if (kayit.kulupAdi == eskiAd) kayit.kulupAdi = yeniAd;
  }
  for (Duyuru duyuru in duyurular) {
    if (duyuru.kulupDuyurusu && duyuru.birim == eskiAd) duyuru.birim = yeniAd;
  }
}

// Profilde e-posta / ad değişince kulüp yönetimindeki bağlar da taşınır
void kulupBaglantilariniGuncelle({
  required String eskiEposta,
  required String yeniEposta,
  required String eskiAd,
  required String yeniAd,
}) {
  for (Kulup kulup in kulupler) {
    if (kulup.baskanEposta == eskiEposta) kulup.baskanEposta = yeniEposta;
    for (KulupYonetici yonetici in kulup.yonetimEkibi) {
      if (yonetici.eposta == eskiEposta) yonetici.eposta = yeniEposta;
    }
    UyeBilgisi? bilgi = kulup.uyeBilgileri.remove(eskiAd);
    if (bilgi != null) kulup.uyeBilgileri[yeniAd] = bilgi;
    // Ad değiştiyse üyenin veritabanı anahtarı yeni ada taşınır ve kulüp kaydedilir
    if (eskiAd != yeniAd && kulup.uyeler.contains(yeniAd)) {
      String? anahtar = kulup.uyeAnahtarlari.remove(eskiAd);
      if (anahtar != null) kulup.uyeAnahtarlari[yeniAd] = anahtar;
      kulupKaydedici?.kulup(kulup);
    }
  }
  for (KulupDaveti davet in kulupDavetleri) {
    if (davet.eposta == eskiEposta) davet.eposta = yeniEposta;
  }
  for (BaskanlikTalebi talep in baskanlikTalepleri) {
    if (talep.yeniBaskanEposta == eskiEposta) talep.yeniBaskanEposta = yeniEposta;
  }
}

// ---------------- BAŞKANLIK ----------------

BaskanlikTalebi? bekleyenBaskanlikTalebi(Kulup kulup) {
  for (BaskanlikTalebi talep in baskanlikTalepleri) {
    if (talep.kulupAdi == kulup.ad && talep.durum == talepBekliyor) return talep;
  }
  return null;
}

// Başkan, yerine geçecek üyeyi önerir. Başkanlık hemen DEĞİŞMEZ:
// talep üniversite admininin onayına gider.
void baskanlikDevriTalebi(Kulup kulup, String yeniEposta, String gerekce, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (!kulupBaskaniMi(kulup, yapan)) {
    _kaydet(kulup, yapan, islemYetkisizDeneme, '$islemBaskanlikTalebi (başkan değil)');
    throw const YetkiHatasi('Başkanlık devrini yalnızca kulüp başkanı talep edebilir');
  }
  Kullanici? aday = kullaniciBul(yeniEposta);
  if (aday == null) throw const YetkiHatasi('Bu e-postayla kayıtlı kullanıcı yok');
  if (aday.eposta == yapan!.eposta) throw const YetkiHatasi('Zaten kulübün başkanısın');
  if (aday.rol == rolAdmin) throw const YetkiHatasi('Üniversite yöneticisi kulüp başkanı olamaz');
  if (!kulupUyesiMi(kulup, aday)) {
    throw const YetkiHatasi('Yeni başkan kulübün üyesi olmalı');
  }
  if (uyeBilgisi(kulup, aday.adSoyad).askida) {
    throw const YetkiHatasi('Askıdaki bir üye başkan olarak önerilemez');
  }
  if (bekleyenBaskanlikTalebi(kulup) != null) {
    throw const YetkiHatasi('Bu kulüp için onay bekleyen bir talep var');
  }
  if (gerekce.trim().length < 10) {
    throw const YetkiHatasi('Gerekçe en az 10 karakter olmalı');
  }
  BaskanlikTalebi talep = BaskanlikTalebi(
    kulupAdi: kulup.ad,
    mevcutBaskanEposta: yapan.eposta,
    yeniBaskanEposta: aday.eposta,
    gerekce: gerekce.trim(),
    tarih: DateTime.now(),
  );
  baskanlikTalepleri.add(talep);
  kulupKaydedici?.talep(kulup, talep);
  _kaydet(kulup, yapan, islemBaskanlikTalebi, '${aday.adSoyad} önerildi');
}

void _adminGerektir(Kulup kulup, Kullanici? yapan, String islem) {
  if (yapan?.rol == rolAdmin) return;
  _kaydet(kulup, yapan, islemYetkisizDeneme, '$islem (üniversite yetkisi gerekir)');
  throw const YetkiHatasi('Bu işlemi yalnızca üniversite yönetimi yapabilir');
}

// Başkanı değiştirir: yeni başkan ekipten çıkar (zaten tam yetkili olur),
// eski başkan sıradan üye olarak kalır. Roller giriş ekranı için güncellenir.
void _baskaniDegistir(Kulup kulup, Kullanici yeni) {
  String? eskiEposta = kulup.baskanEposta;
  kulup.yonetimEkibi.removeWhere((y) => y.eposta == yeni.eposta);
  kulup.baskanEposta = yeni.eposta;
  _uyeEkle(kulup, yeni.adSoyad);
  kulup.baskanKimlik = uyeKimligi(kulup, yeni.adSoyad);
  kulup.uyeBilgileri[yeni.adSoyad]?.askiBitis = null;
  _rolEsitle(yeni);
  Kullanici? eski = eskiEposta == null ? null : kullaniciBul(eskiEposta);
  if (eski != null) _rolEsitle(eski);
}

// Bir kulübün başkanıysa "Kulüp Yöneticisi", değilse "Öğrenci" (admin dokunulmaz)
void _rolEsitle(Kullanici kullanici) {
  if (kullanici.rol == rolAdmin) return;
  bool baskan = kulupler.any((k) => k.baskanEposta == kullanici.eposta);
  kullanici.rol = baskan ? rolKulupYoneticisi : rolOgrenci;
}

// Admin talebi onaylar ya da reddeder
void baskanlikTalebiniSonuclandir(BaskanlikTalebi talep, bool onay, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup? kulup = kulupBul(talep.kulupAdi);
  if (kulup == null) throw const YetkiHatasi('Kulüp bulunamadı');
  _adminGerektir(kulup, yapan, islemBaskanlikSonucu);
  if (talep.durum != talepBekliyor) throw const YetkiHatasi('Bu talep zaten sonuçlandırılmış');
  Kullanici? yeni = kullaniciBul(talep.yeniBaskanEposta);
  if (onay) {
    // Talep beklerken başkan değişmiş ya da aday kulüpten ayrılmışsa onaylanamaz
    if (kulup.baskanEposta != talep.mevcutBaskanEposta) {
      throw const YetkiHatasi('Talepten sonra başkan değişmiş; talep geçersiz');
    }
    if (yeni == null || !kulupUyesiMi(kulup, yeni)) {
      throw const YetkiHatasi('Önerilen kişi artık kulübün üyesi değil');
    }
    _baskaniDegistir(kulup, yeni);
    kulupKaydedici?.kulup(kulup);
  }
  talep.durum = onay ? talepOnay : talepRet;
  kulupKaydedici?.talep(kulup, talep);
  bildirimler.insert(
    0,
    Bildirim(
      baslik: onay ? 'Başkanlık devri onaylandı' : 'Başkanlık devri reddedildi',
      aciklama: '${kulup.ad}: ${yeni?.adSoyad ?? talep.yeniBaskanEposta}',
      zaman: 'şimdi',
      ikon: onay ? Icons.verified_user_outlined : Icons.cancel,
      tur: 'basvuru',
      alicilar: {talep.yeniBaskanEposta, if (kulup.baskanEposta != null) kulup.baskanEposta!},
    ),
  );
  _kaydet(kulup, yapan, islemBaskanlikSonucu, '${yeni?.adSoyad} · ${talep.durum}');
}

// Başkanı olmayan kulübe admin doğrudan başkan atar
void baskanAta(Kulup kulup, String eposta, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  _adminGerektir(kulup, yapan, islemBaskanAtandi);
  if (kulup.baskanEposta != null) {
    throw const YetkiHatasi('Kulübün başkanı var; değişiklik devir talebiyle yapılır');
  }
  Kullanici? yeni = kullaniciBul(eposta);
  if (yeni == null) throw const YetkiHatasi('Bu e-postayla kayıtlı kullanıcı yok');
  if (yeni.rol == rolAdmin) throw const YetkiHatasi('Üniversite yöneticisi kulüp başkanı olamaz');
  if (!kulupUyesiMi(kulup, yeni)) throw const YetkiHatasi('Başkan kulübün üyesi olmalı');
  _baskaniDegistir(kulup, yeni);
  kulupKaydedici?.kulup(kulup);
  _kaydet(kulup, yapan, islemBaskanAtandi, yeni.adSoyad);
}

// Kulübün kayıtlı hesabı olan üyeleri (başkan / yönetici seçimi için)
List<Kullanici> kayitliUyeler(Kulup kulup) =>
    kullanicilar.where((k) => kulup.uyeler.contains(k.adSoyad)).toList();
