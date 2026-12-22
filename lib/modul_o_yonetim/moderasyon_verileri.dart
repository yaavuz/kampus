// MODÜL O — YÖNETİM VE MODERASYON: kurallar (Faz 13)
//
// Şikâyet kuyruğu (hedefe göre gruplanmış), şikâyet kararları, kullanıcı hesabını askıya
// alma, moderasyon kayıtları ve istatistikler. Hepsi YALNIZCA üniversite yönetimi rolüyle
// çalışır; yetkisiz deneme kayda geçer.
//
// Yetki rolden gelir (Kullanici.rol). Rol ve askı Firestore'da tutulur ve sunucu kuralları
// aynı denetimleri yeniden yapar (bkz. hesap_deposu.dart, firestore.rules). Şikâyetler ve
// moderasyon kayıtları henüz yalnızca bellekte.

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_yonetimi.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_i_universite/universite_dogrulama.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/sikayet_verileri.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../modul_m_pazar/pazar_verileri.dart';
import '../modul_n_ders_arkadasi/ders_verileri.dart';
import '../modul_p_hikayeler/hikaye_verileri.dart';
import '../modul_q_su_an/su_an_verileri.dart';
import '../ortak/kullanici.dart';

const String alanKullaniciYonetimi = 'Kullanıcı yönetimi';
const String alanSikayetler = 'Şikâyetler';
const String islemHesapAskiyaAlindi = 'Hesap askıya alındı';
const String islemHesapAcildi = 'Hesap yeniden açıldı';
const String islemRolDegisti = 'Rol değişti';
const String islemSikayetKaldirildi = 'Şikâyet: içerik kaldırıldı';
const String islemSikayetYoksayildi = 'Şikâyet: işlem gerekmedi';

// Moderasyon kayıtları ekranında gösterilen alanlar
const List<String> moderasyonAlanlari = [
  alanSikayetler,
  alanGonderiModerasyonu,
  alanGrupModerasyonu,
  alanPazarModerasyonu,
  alanKullaniciYonetimi,
  alanEtkinlikler,
  alanUniversiteYonetimi,
  'Ders arkadaşı',
];

const String kararKaldir = 'kaldir'; // içerik kaldırılır / hesap askıya alınır
const String kararYoksay = 'yoksay'; // kural ihlali yok: gizlenen içerik geri açılır

// Rol ve askıyı veritabanına yazan bağlantı (main.dart bağlar; testlerde ve çevrimdışı
// boştur). Yazılamazsa önceki değere geri döner.
abstract class HesapKaydedici {
  void aski(Kullanici kisi, {required String? onceki});
  void rol(Kullanici kisi, {required String onceki});
}

HesapKaydedici? hesapKaydedici;

Kullanici _yonetici(Kullanici? yapan, String islem) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  if (kisi.rol != rolAdmin) {
    yonetimIslemiKaydet(alanSikayetler, kisi, islemYetkisizDeneme, islem);
    throw const YetkiHatasi('Bu işlemi yalnızca üniversite yönetimi yapabilir.');
  }
  return kisi;
}

Kullanici? _kisi(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k;
  }
  return null;
}

// ---------------- ŞİKÂYET KUYRUĞU ----------------

// Aynı hedefe gelen şikâyetler tek kartta toplanır
class SikayetGrubu {
  final String hedefTuru;
  final String hedefId;
  final List<Sikayet> sikayetler;

  SikayetGrubu(this.hedefTuru, this.hedefId, this.sikayetler);

  bool get bekliyor => sikayetler.any((s) => s.durum == sikayetBekliyor);
  int get kisiSayisi => sikayetler.map((s) => s.bildirenEposta).toSet().length;
  DateTime get sonZaman => sikayetler.map((s) => s.zaman).reduce((a, b) => a.isAfter(b) ? a : b);
  Map<String, int> get nedenler {
    Map<String, int> sayac = {};
    for (Sikayet s in sikayetler) {
      sayac[s.neden] = (sayac[s.neden] ?? 0) + 1;
    }
    return sayac;
  }

  List<String> get kanit => [for (Sikayet s in sikayetler) ...s.kanit];
}

String sikayetTuruAdi(String tur) => switch (tur) {
      hedefGonderi => 'Gönderi',
      hedefYorum => 'Yorum',
      hedefKullanici => 'Kullanıcı',
      hedefSohbet => 'Sohbet',
      hedefIlan => 'Pazar ilanı',
      hedefDersIlani => 'Ders ilanı',
      hedefHikaye => 'Hikâye',
      hedefSuAn => 'Şu an',
      _ => tur,
    };

// Yönetim için şikâyet kuyruğu: bekleyenler önce, en çok şikâyet alan ve en yeni en üstte.
// Şikâyet edenlerin kimliği listede gösterilmez (yalnızca sayı).
List<SikayetGrubu> sikayetKuyrugu({
  String? hedefTuru,
  bool yalnizcaBekleyen = true,
  Kullanici? yapan,
}) {
  _yonetici(yapan, 'Şikâyet kuyruğu');
  Map<String, SikayetGrubu> gruplar = {};
  for (Sikayet s in sikayetler) {
    if (hedefTuru != null && s.hedefTuru != hedefTuru) continue;
    gruplar
        .putIfAbsent('${s.hedefTuru}|${s.hedefId}', () => SikayetGrubu(s.hedefTuru, s.hedefId, []))
        .sikayetler
        .add(s);
  }
  List<SikayetGrubu> liste = gruplar.values.where((g) => !yalnizcaBekleyen || g.bekliyor).toList();
  liste.sort((a, b) {
    if (a.bekliyor != b.bekliyor) return a.bekliyor ? -1 : 1;
    if (a.kisiSayisi != b.kisiSayisi) return b.kisiSayisi.compareTo(a.kisiSayisi);
    return b.sonZaman.compareTo(a.sonZaman);
  });
  return liste;
}

int bekleyenSikayetSayisi() => sikayetler
    .where((s) => s.durum == sikayetBekliyor)
    .map((s) => '${s.hedefTuru}|${s.hedefId}')
    .toSet()
    .length;

// Hedefin yönetime gösterilen özeti. Anonim içerikte sahibi ASLA yazılmaz.
String sikayetHedefOzeti(SikayetGrubu grup) {
  String kisalt(String metin) => metin.length > 120 ? '${metin.substring(0, 120)}…' : metin;
  switch (grup.hedefTuru) {
    case hedefGonderi:
      Gonderi? g = gonderiBul(grup.hedefId);
      if (g == null) return 'Gönderi bulunamadı';
      String yazar =
          g.anonim ? 'Anonim gönderi' : gonderiYazari(g.yazarEposta)?.adSoyad ?? 'Silinmiş hesap';
      return '$yazar: ${kisalt(g.metin)}';
    case hedefYorum:
      GonderiYorumu? y = yorumBul(grup.hedefId);
      if (y == null) return 'Yorum bulunamadı';
      String yazar = y.anonim ? 'Anonim yorum' : gonderiYazari(y.yazarEposta)?.adSoyad ?? '-';
      return '$yazar: ${kisalt(y.metin)}';
    case hedefKullanici:
      return _kisi(grup.hedefId)?.adSoyad ?? 'Hesap bulunamadı';
    case hedefSohbet:
      Sohbet? s = int.tryParse(grup.hedefId) == null ? null : sohbetBul(int.parse(grup.hedefId));
      // Veritabanında sohbeti yönetim okuyamaz: kişiler şikâyetin kendisinden bulunur
      Iterable<String> kisiler = s?.katilimcilar ??
          {
            for (Sikayet x in grup.sikayetler) ...[x.bildirenEposta, x.hedefKisi ?? ''],
          };
      String adlar = kisiler.map((e) => _kisi(e)?.adSoyad ?? '-').join(' ↔ ');
      return 'Sohbet: $adlar';
    case hedefIlan:
      PazarIlani? i = ilanBul(grup.hedefId);
      return i == null ? 'İlan bulunamadı' : '${i.baslik} · ${fiyatYazisi(i)}';
    case hedefDersIlani:
      DersIlani? d = dersIlaniBul(grup.hedefId);
      return d == null ? 'İlan bulunamadı' : '${d.dersKodu} · ${d.dersAdi}';
    case hedefHikaye || hedefSuAn:
      // İçerik kısa ömürlüdür: yazarı ve kopyası şikâyetle birlikte gelir
      String? yazar = grup.sikayetler.map((x) => x.hedefKisi).nonNulls.firstOrNull;
      bool yayinda = grup.hedefTuru == hedefHikaye
          ? hikayeBul(grup.hedefId) != null
          : aktiviteBul(grup.hedefId) != null;
      return '${_kisi(yazar ?? '')?.adSoyad ?? 'Silinmiş hesap'}'
          '${yayinda ? '' : ' · artık yayında değil'}';
  }
  return grup.hedefId;
}

// Şikâyet edilen kişi (sohbet ve kullanıcı şikâyetlerinde askıya alma için)
Kullanici? sikayetEdilenKisi(SikayetGrubu grup) {
  switch (grup.hedefTuru) {
    case hedefKullanici:
      return _kisi(grup.hedefId);
    case hedefSohbet:
      Sohbet? s = int.tryParse(grup.hedefId) == null ? null : sohbetBul(int.parse(grup.hedefId));
      if (s == null) {
        String? hedef = grup.sikayetler.map((x) => x.hedefKisi).nonNulls.firstOrNull;
        return hedef == null ? null : _kisi(hedef);
      }
      // Şikâyet eden olmayan katılımcı
      Set<String> bildirenler = grup.sikayetler.map((x) => x.bildirenEposta).toSet();
      for (String e in s.katilimcilar) {
        if (!bildirenler.contains(e)) return _kisi(e);
      }
      return null;
  }
  return null;
}

String kaldirmaEylemi(String hedefTuru) => switch (hedefTuru) {
      hedefKullanici || hedefSohbet => 'Hesabı askıya al',
      hedefDersIlani => 'İlanı kapat',
      _ => 'İçeriği kaldır',
    };

// Şikâyeti sonuçlandırır. kararKaldir: içerik kaldırılır (kişi şikâyetinde hesap askıya alınır);
// kararYoksay: kural ihlali yok, şikâyet yüzünden gizlenen içerik yeniden yayına alınır.
void sikayetiSonuclandir(SikayetGrubu grup, String karar, {String neden = '', Kullanici? yapan}) {
  Kullanici yonetici = _yonetici(yapan, 'Şikâyet kararı');
  if (karar != kararKaldir && karar != kararYoksay) throw const YetkiHatasi('Geçersiz karar.');
  if (!grup.bekliyor) throw const YetkiHatasi('Bu şikâyet zaten incelendi.');
  String gerekce = neden.trim();

  if (karar == kararKaldir) {
    switch (grup.hedefTuru) {
      case hedefGonderi:
        Gonderi? g = gonderiBul(grup.hedefId);
        if (g != null) gonderiyiSil(g, yapan: yonetici);
      case hedefYorum:
        GonderiYorumu? y = yorumBul(grup.hedefId);
        if (y != null) yorumuSil(y, yapan: yonetici);
      case hedefIlan:
        PazarIlani? i = ilanBul(grup.hedefId);
        if (i != null && i.durum != ilanKaldirildi) {
          ilaniKaldir(i, yapan: yonetici, neden: gerekce);
        }
      case hedefDersIlani:
        DersIlani? d = dersIlaniBul(grup.hedefId);
        if (d != null && d.aktif) dersIlaniniKapat(d, yapan: yonetici);
      case hedefHikaye:
        Hikaye? h = hikayeBul(grup.hedefId);
        if (h != null) hikayeyiSil(h, yapan: yonetici);
      case hedefSuAn:
        Aktivite? a = aktiviteBul(grup.hedefId);
        if (a != null) aktiviteyiSil(a, yapan: yonetici);
      case hedefKullanici || hedefSohbet:
        Kullanici? kisi = sikayetEdilenKisi(grup);
        if (kisi == null) throw const YetkiHatasi('Şikâyet edilen hesap bulunamadı.');
        if (kisi.askiNedeni == null) {
          hesabiAskiyaAl(kisi.eposta, gerekce.isEmpty ? 'Şikâyet sonucu' : gerekce,
              yapan: yonetici);
        }
    }
  } else {
    // Şikâyet yüzünden gizlenen içerik geri açılır
    if (grup.hedefTuru == hedefGonderi) {
      Gonderi? g = gonderiBul(grup.hedefId);
      if (g != null && g.durum == gonderiGizli) gizliGonderiyiGeriAc(g, yapan: yonetici);
    } else if (grup.hedefTuru == hedefIlan) {
      PazarIlani? i = ilanBul(grup.hedefId);
      if (i != null && i.durum == ilanIncelemede) ilaniIncelemedenCikar(i, yapan: yonetici);
    }
  }

  for (Sikayet s in grup.sikayetler) {
    s.durum = sikayetIncelendi;
  }
  sikayetSonuclaninca?.call(grup.hedefTuru, grup.hedefId);
  yonetimIslemiKaydet(
    alanSikayetler,
    yonetici,
    karar == kararKaldir ? islemSikayetKaldirildi : islemSikayetYoksayildi,
    '${sikayetTuruAdi(grup.hedefTuru)} · ${grup.hedefId}'
    '${gerekce.isEmpty ? '' : ' · $gerekce'}',
  );
}

// ---------------- KULLANICI YÖNETİMİ ----------------

void hesabiAskiyaAl(String eposta, String neden, {Kullanici? yapan}) {
  Kullanici yonetici = _yonetici(yapan, 'Hesap askıya alma');
  Kullanici? kisi = _kisi(eposta);
  if (kisi == null) throw const YetkiHatasi('Hesap bulunamadı.');
  if (kisi.rol == rolAdmin) throw const YetkiHatasi('Yönetim hesabı askıya alınamaz.');
  String gerekce = neden.trim();
  if (gerekce.length < 3) throw const YetkiHatasi('Askıya alma için bir gerekçe yaz.');
  if (gerekce.length > 200) throw const YetkiHatasi('Gerekçe en fazla 200 karakter olabilir.');
  if (kisi.askiNedeni != null) throw const YetkiHatasi('Hesap zaten askıda.');
  kisi.askiNedeni = gerekce;
  hesapKaydedici?.aski(kisi, onceki: null);
  // Oturum açıksa kapanır (başka cihazdaki oturuma sunucu veri vermez)
  if (aktifKullanici?.eposta == kisi.eposta) aktifKullanici = null;
  yonetimIslemiKaydet(
      alanKullaniciYonetimi, yonetici, islemHesapAskiyaAlindi, '${kisi.adSoyad} · $gerekce');
}

void hesabiAc(String eposta, {Kullanici? yapan}) {
  Kullanici yonetici = _yonetici(yapan, 'Hesap açma');
  Kullanici? kisi = _kisi(eposta);
  if (kisi == null) throw const YetkiHatasi('Hesap bulunamadı.');
  if (kisi.askiNedeni == null) throw const YetkiHatasi('Hesap askıda değil.');
  String? onceki = kisi.askiNedeni;
  kisi.askiNedeni = null;
  hesapKaydedici?.aski(kisi, onceki: onceki);
  yonetimIslemiKaydet(alanKullaniciYonetimi, yonetici, islemHesapAcildi, kisi.adSoyad);
}

// Yönetimde olmayan kişinin rolü: bir kulübün başkanıysa "Kulüp Yöneticisi", değilse "Öğrenci".
// Bu rol elle verilmez; kulübe başkan atanınca kendiliğinden gelir.
String adminDisiRol(Kullanici kisi) => kulupler.any((k) =>
        k.baskanEposta == kisi.eposta || (kisi.kimlik != null && k.baskanKimlik == kisi.kimlik))
    ? rolKulupYoneticisi
    : rolOgrenci;

// Kişiyi üniversite yönetimine alır ya da yönetimden çıkarır
void yonetimRolunuDegistir(String eposta, bool admin, {Kullanici? yapan}) {
  Kullanici yonetici = _yonetici(yapan, 'Rol değiştirme');
  Kullanici? kisi = _kisi(eposta);
  if (kisi == null) throw const YetkiHatasi('Hesap bulunamadı.');
  if (kisi.eposta == yonetici.eposta) throw const YetkiHatasi('Kendi rolünü değiştiremezsin.');
  if (admin && kisi.askiNedeni != null) {
    throw const YetkiHatasi('Askıdaki hesap yönetime alınamaz.');
  }
  if (admin == (kisi.rol == rolAdmin)) throw const YetkiHatasi('Kişi zaten bu rolde.');
  String onceki = kisi.rol;
  kisi.rol = admin ? rolAdmin : adminDisiRol(kisi);
  hesapKaydedici?.rol(kisi, onceki: onceki);
  yonetimIslemiKaydet(
      alanKullaniciYonetimi, yonetici, islemRolDegisti, '${kisi.adSoyad} · ${kisi.rol}');
}

// Yönetimin gördüğü kullanıcı listesi: ad ya da e-posta araması; askıdakiler önce
List<Kullanici> yonetimKullanicilari(
    {String arama = '', bool yalnizcaAskida = false, Kullanici? yapan}) {
  _yonetici(yapan, 'Kullanıcı listesi');
  String aranan = arama.trim().toLowerCase();
  List<Kullanici> liste = kullanicilar.where((k) {
    if (yalnizcaAskida && k.askiNedeni == null) return false;
    return aranan.isEmpty ||
        k.adSoyad.toLowerCase().contains(aranan) ||
        k.eposta.toLowerCase().contains(aranan);
  }).toList();
  liste.sort((a, b) {
    if ((a.askiNedeni == null) != (b.askiNedeni == null)) return a.askiNedeni != null ? -1 : 1;
    return a.adSoyad.compareTo(b.adSoyad);
  });
  return liste;
}

// Kullanıcı hakkında yönetimin gördüğü özet (anonim içerikler sayılmaz: kimliği ele verir)
class KullaniciOzeti {
  final int gonderi;
  final int sikayetEdildi;
  final int pazarIlani;
  final String universite;

  const KullaniciOzeti(this.gonderi, this.sikayetEdildi, this.pazarIlani, this.universite);
}

KullaniciOzeti kullaniciOzeti(Kullanici kisi) => KullaniciOzeti(
      gonderiler
          .where((g) => !g.anonim && g.yazarEposta == kisi.eposta && g.durum != gonderiSilindi)
          .length,
      sikayetler.where((s) => s.hedefTuru == hedefKullanici && s.hedefId == kisi.eposta).length,
      pazarIlanlari.where((i) => i.saticiEposta == kisi.eposta && i.acik).length,
      kullaniciUniversitesi(kisi)?.ad ?? 'Doğrulanmamış',
    );

// ---------------- İNCELEMEDEKİ VE ANONİM İÇERİK ----------------

List<Gonderi> incelemedekiGonderiler({Kullanici? yapan}) {
  _yonetici(yapan, 'İncelemedeki gönderiler');
  return gonderiler.where((g) => g.durum == gonderiGizli).toList();
}

List<PazarIlani> incelemedekiIlanlar({Kullanici? yapan}) {
  _yonetici(yapan, 'İncelemedeki ilanlar');
  return pazarIlanlari.where((i) => i.durum == ilanIncelemede).toList();
}

// Anonim içerik moderasyonu: yayındaki anonim gönderiler, sahipleri gösterilmeden
List<Gonderi> anonimGonderilerYonetim({Kullanici? yapan}) {
  _yonetici(yapan, 'Anonim gönderiler');
  List<Gonderi> liste = gonderiler.where((g) => g.anonim && g.durum != gonderiSilindi).toList();
  liste.sort((a, b) => b.olusturma.compareTo(a.olusturma));
  return liste;
}

bool gonderiSikayetliMi(Gonderi gonderi) =>
    sikayetler.any((s) => s.hedefTuru == hedefGonderi && s.hedefId == gonderi.id);

// ---------------- KAYITLAR VE İSTATİSTİKLER ----------------

List<IslemKaydi> moderasyonKayitlari(
    {String? alan, bool yalnizcaYetkisiz = false, Kullanici? yapan}) {
  _yonetici(yapan, 'Moderasyon kayıtları');
  return islemGecmisi.where((k) {
    if (alan != null ? k.kulupAdi != alan : !moderasyonAlanlari.contains(k.kulupAdi)) {
      return false;
    }
    return !yalnizcaYetkisiz || k.yetkisiz;
  }).toList();
}

class YonetimIstatistikleri {
  final int kullanici;
  final int dogrulanmis;
  final int askida;
  final int gonderi;
  final int anonimGonderi;
  final int incelemedeGonderi;
  final int yorum;
  final int aktifGrup;
  final int yaklasanEtkinlik;
  final int acikIlan;
  final int acikDersIlani;
  final int bekleyenSikayet;
  final Map<String, int> universiteBasina; // üniversite adı → doğrulanmış öğrenci

  const YonetimIstatistikleri({
    required this.kullanici,
    required this.dogrulanmis,
    required this.askida,
    required this.gonderi,
    required this.anonimGonderi,
    required this.incelemedeGonderi,
    required this.yorum,
    required this.aktifGrup,
    required this.yaklasanEtkinlik,
    required this.acikIlan,
    required this.acikDersIlani,
    required this.bekleyenSikayet,
    required this.universiteBasina,
  });
}

YonetimIstatistikleri yonetimIstatistikleri({Kullanici? yapan}) {
  _yonetici(yapan, 'İstatistikler');
  DateTime simdi = DateTime.now();
  Iterable<Gonderi> yayinda = gonderiler.where((g) => g.durum == gonderiAktif);
  return YonetimIstatistikleri(
    kullanici: kullanicilar.where((k) => k.rol != rolAdmin).length,
    dogrulanmis: kullanicilar.where(universiteDogrulandiMi).length,
    askida: kullanicilar.where((k) => k.askiNedeni != null).length,
    gonderi: yayinda.length,
    anonimGonderi: yayinda.where((g) => g.anonim).length,
    incelemedeGonderi: gonderiler.where((g) => g.durum == gonderiGizli).length,
    yorum: gonderiYorumlari.where((y) => y.durum == gonderiAktif).length,
    aktifGrup: gruplar.where((g) => g.aktif).length,
    yaklasanEtkinlik: etkinlikler.where((e) => !e.iptalEdildi && e.tarih.isAfter(simdi)).length,
    acikIlan: pazarIlanlari.where((i) => i.acik).length,
    acikDersIlani: dersIlanlari.where((d) => d.aktif).length,
    bekleyenSikayet: bekleyenSikayetSayisi(),
    universiteBasina: {
      for (Universite u in universiteler) u.ad: dogrulanmisOgrenciler(u).length,
    },
  );
}
