// MODÜL L — Gruplar ve topluluklar: veri modelleri, örnek veriler ve görünürlük kuralları
//
// Öğrencilerin kendi açtığı ilgi grupları (resmî Kulüpler modülünden ayrıdır): yazılım,
// müzik, Erasmus, ders notları… Üç tür vardır:
//   • Açık grup   : aynı üniversitenin doğrulanmış öğrencileri görür ve doğrudan katılır.
//   • Onaylı grup : görünür, katılmak için başvurulur; sahip/moderatör onaylar.
//   • Özel grup   : listede ve aramada YOKTUR; yalnızca davetle katılınır.
//
// Roller: sahip (her grupta tek kişi) · moderatör · üye. Gruplar kurulduğu üniversiteye
// bağlıdır; üyelik ve içerik yetkisi istemciye değil, kişinin doğrulanmış üniversitesine bağlıdır.
//
// Firebase bağlanınca: gruplar/{grupId} (tür, sahip, universiteId) ve gruplar/{grupId}/uyeler/{uid}
// (rol). Security Rules üyelik belgesine bakarak okuma/yazma izni verir; rol değişiklikleri ve
// başvuru onayı yalnızca sahip/moderatör uid'siyle yapılabilir (rolün kendisi istemciden gelmez).

import 'package:flutter/material.dart' show Icons;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';

const String grupAcik = 'acik';
const String grupOnayli = 'onayli';
const String grupOzel = 'ozel';
const List<String> grupTurleri = [grupAcik, grupOnayli, grupOzel];

String grupTuruAdi(String tur) => switch (tur) {
      grupAcik => 'Açık grup',
      grupOnayli => 'Onaylı katılım',
      _ => 'Özel (davetle)',
    };

String grupTuruAciklamasi(String tur) => switch (tur) {
      grupAcik => 'Üniversitendeki herkes görür ve doğrudan katılır',
      grupOnayli => 'Herkes görür, katılmak için başvurulur ve sahip onaylar',
      _ => 'Listede görünmez, yalnızca davet edilenler katılır',
    };

const List<String> grupKategorileri = [
  'Yazılım',
  'Teknoloji',
  'Girişimcilik',
  'Müzik',
  'Sinema',
  'Spor',
  'Oyun',
  'Erasmus',
  'Kariyer',
  'Ders notları',
  'Üniversite kulüpleri',
  'Yapay zekâ',
];

const String grupRolSahip = 'sahip';
const String grupRolModerator = 'moderator';
const String grupRolUye = 'uye';

String grupRolAdi(String rol) => switch (rol) {
      grupRolSahip => 'Sahip',
      grupRolModerator => 'Moderatör',
      _ => 'Üye',
    };

const String grupAktif = 'aktif';
const String grupKapali = 'kapali';

// Sınırlar
const int enAzGrupAdi = 3;
const int enFazlaGrupAdi = 40;
const int enFazlaGrupAciklamasi = 300;
const int enFazlaSahipOlunanGrup = 3;
const int enFazlaUyeOlunanGrup = 20;
const int enFazlaGrupUyesi = 500;
const int enFazlaSabitGonderi = 3;

// Saat: sınırları test edebilmek için değiştirilebilir
DateTime Function() grupSaati = DateTime.now;

// ---------------- MODELLER ----------------

class GrupUyesi {
  String eposta;
  String rol;
  final DateTime katilma;

  GrupUyesi({required this.eposta, this.rol = grupRolUye, required this.katilma});
}

// Onaylı gruba katılma başvurusu
class GrupIstegi {
  String eposta;
  final DateTime zaman;

  GrupIstegi({required this.eposta, required this.zaman});
}

// Özel gruba (ya da herhangi bir gruba) davet
class GrupDavet {
  String eposta;
  String davetEdenEposta;
  final DateTime zaman;

  GrupDavet({required this.eposta, required this.davetEdenEposta, required this.zaman});
}

class Grup {
  final int no;
  String ad;
  String aciklama;
  String kategori;
  String tur;
  final String universiteId; // kurulduğu andaki sahibinin onaylı üniversitesi
  final DateTime olusturma;
  String durum;
  String kapatmaNedeni; // yönetim kapattıysa nedeni
  final List<GrupUyesi> uyeler;
  final List<GrupIstegi> istekler;
  final List<GrupDavet> davetler;
  final Set<String> yasaklilar; // gruptan atılıp yeniden katılamayacak kişiler (e-posta)
  final List<String> sabitGonderiler; // sabitlenen gönderi kimlikleri (en yeni sabit başta)

  Grup({
    required this.no,
    required this.ad,
    this.aciklama = '',
    required this.kategori,
    required this.tur,
    required this.universiteId,
    required this.olusturma,
    this.durum = grupAktif,
    this.kapatmaNedeni = '',
    List<GrupUyesi>? uyeler,
    List<GrupIstegi>? istekler,
    List<GrupDavet>? davetler,
    Set<String>? yasaklilar,
    List<String>? sabitGonderiler,
  })  : uyeler = uyeler ?? [],
        istekler = istekler ?? [],
        davetler = davetler ?? [],
        yasaklilar = yasaklilar ?? {},
        sabitGonderiler = sabitGonderiler ?? [];

  bool get aktif => durum == grupAktif;
  int get uyeSayisi => uyeler.length;

  // Her grupta tam bir sahip vardır (bkz. grup_islemleri.dart: devir ve kapatma)
  String get sahipEposta {
    for (GrupUyesi u in uyeler) {
      if (u.rol == grupRolSahip) return u.eposta;
    }
    return '';
  }
}

// ---------------- ÖRNEK VERİ ----------------

const String _deniz = 'ogrenci@kampus360.edu.tr';
const String _mert = 'yonetici@kampus360.edu.tr';
const String _ayse = 'ayse@kampus360.edu.tr';
const String _kampus = 'kampus360-universitesi';
const String _yesilvadi = 'yesilvadi-universitesi';

DateTime _once(Duration sure) => DateTime.now().subtract(sure);

int _sonGrupNo = 0;
int yeniGrupNo() => kayitNo(++_sonGrupNo);

// Örnek gruplar (gönderileri gonderi_verileri.dart'taki örnek gönderilerde, grupNo ile bağlı):
//   1 Flutter Çalışma Grubu   açık    sahip Mert · üye Deniz
//   2 Yapay Zekâ Okuma Grubu  onaylı  sahip Deniz
//   3 Mezunlarla Kariyer      özel    sahip Mert · Deniz davetli
//   4 Erasmus Buluşması       açık    sahip Ayşe (başka üniversite)
List<Grup> gruplar = [
  Grup(
    no: yeniGrupNo(),
    ad: 'Flutter Çalışma Grubu',
    aciklama: 'Haftalık çalışma saatleri, kod incelemeleri ve proje fikirleri.',
    kategori: 'Yazılım',
    tur: grupAcik,
    universiteId: _kampus,
    olusturma: _once(const Duration(days: 40)),
    uyeler: [
      GrupUyesi(eposta: _mert, rol: grupRolSahip, katilma: _once(const Duration(days: 40))),
      GrupUyesi(eposta: _deniz, katilma: _once(const Duration(days: 30))),
    ],
  ),
  Grup(
    no: yeniGrupNo(),
    ad: 'Yapay Zekâ Okuma Grubu',
    aciklama: 'Her hafta bir makale okuyup tartışıyoruz. Başvurular onayla alınır.',
    kategori: 'Yapay zekâ',
    tur: grupOnayli,
    universiteId: _kampus,
    olusturma: _once(const Duration(days: 20)),
    uyeler: [
      GrupUyesi(eposta: _deniz, rol: grupRolSahip, katilma: _once(const Duration(days: 20)))
    ],
  ),
  Grup(
    no: yeniGrupNo(),
    ad: 'Mezunlarla Kariyer',
    aciklama: 'Davetle katılınan, mezun sohbetleri ve staj fırsatları grubu.',
    kategori: 'Kariyer',
    tur: grupOzel,
    universiteId: _kampus,
    olusturma: _once(const Duration(days: 10)),
    uyeler: [GrupUyesi(eposta: _mert, rol: grupRolSahip, katilma: _once(const Duration(days: 10)))],
    davetler: [
      GrupDavet(eposta: _deniz, davetEdenEposta: _mert, zaman: _once(const Duration(days: 1))),
    ],
  ),
  Grup(
    no: yeniGrupNo(),
    ad: 'Erasmus Buluşması',
    aciklama: 'Erasmus başvuru deneyimleri ve ev arkadaşı ilanları.',
    kategori: 'Erasmus',
    tur: grupAcik,
    universiteId: _yesilvadi,
    olusturma: _once(const Duration(days: 15)),
    uyeler: [GrupUyesi(eposta: _ayse, rol: grupRolSahip, katilma: _once(const Duration(days: 15)))],
  ),
];

// ---------------- SORGULAR ----------------

Grup? grupBul(int no) {
  for (Grup g in gruplar) {
    if (g.no == no) return g;
  }
  return null;
}

GrupUyesi? grupUyeligi(Grup grup, String eposta) {
  for (GrupUyesi u in grup.uyeler) {
    if (u.eposta == eposta) return u;
  }
  return null;
}

bool grupUyesiMi(Grup grup, [Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  return k != null && grupUyeligi(grup, k.eposta) != null;
}

// Sahip ya da moderatör (üye yönetimi ve içerik denetimi yapabilenler)
bool grupYoneticisiMi(Grup grup, [Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  if (k == null) return false;
  String? rol = grupUyeligi(grup, k.eposta)?.rol;
  return rol == grupRolSahip || rol == grupRolModerator;
}

bool grupSahibiMi(Grup grup, [Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  return k != null && grupUyeligi(grup, k.eposta)?.rol == grupRolSahip;
}

GrupDavet? bekleyenGrupDaveti(Grup grup, [Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  if (k == null) return null;
  for (GrupDavet d in grup.davetler) {
    if (d.eposta == k.eposta) return d;
  }
  return null;
}

GrupIstegi? bekleyenGrupIstegi(Grup grup, [Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  if (k == null) return null;
  for (GrupIstegi i in grup.istekler) {
    if (i.eposta == k.eposta) return i;
  }
  return null;
}

// Kişi bu grupla aynı üniversitenin doğrulanmış öğrencisi mi?
bool _ayniUniversite(Grup grup, Kullanici kisi) =>
    kullaniciUniversitesi(kisi)?.id == grup.universiteId;

// Grubun kendisi (ad, açıklama, üye sayısı) bu kişiye gösterilir mi?
//   • kapatılan grup yalnızca üniversite yönetimine görünür
//   • özel grup yalnızca üyelere, davetlilere ve yönetime görünür (listede/aramada yoktur)
//   • açık/onaylı grup aynı üniversitenin doğrulanmış öğrencilerine görünür; atılan görmez
bool grupGorunurMu(Grup grup, [Kullanici? izleyen]) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null) return false;
  if (kisi.rol == rolAdmin) return true;
  if (!grup.aktif) return false; // kapatılan grup yalnızca yönetime görünür
  if (grupUyesiMi(grup, kisi)) return true;
  if (grup.yasaklilar.contains(kisi.eposta)) return false;
  if (grup.tur == grupOzel) return bekleyenGrupDaveti(grup, kisi) != null;
  return _ayniUniversite(grup, kisi);
}

// Grubun gönderileri bu kişiye gösterilir mi? (gonderiGorunurMu bunu çağırır)
//   • üyeler her zaman görür; açık grubun gönderilerini aynı üniversitenin öğrencileri de okur
//     (katılmadan yorum/beğeni yapamazlar); onaylı ve özel grubun içeriği yalnızca üyelere açıktır
bool grupIcerigiGorunurMu(int grupNo, Kullanici kisi) {
  Grup? grup = grupBul(grupNo);
  if (grup == null) return false;
  if (kisi.rol == rolAdmin) return true;
  if (!grup.aktif) return false;
  if (grupUyesiMi(grup, kisi)) return true;
  if (grup.yasaklilar.contains(kisi.eposta)) return false;
  return grup.tur == grupAcik && _ayniUniversite(grup, kisi);
}

// Grupta gönderi yazma yetkisi (gonderiPaylas bunu çağırır). Duyuru yalnızca sahip/moderatör.
void grupYazmaYetkisiniDenetle(int grupNo, Kullanici kisi, {bool duyuru = false}) {
  Grup? grup = grupBul(grupNo);
  if (grup == null || !grup.aktif) throw const YetkiHatasi('Bu grup artık yok.');
  if (!grupUyesiMi(grup, kisi)) throw const YetkiHatasi('Bu grupta paylaşmak için üye olmalısın.');
  if (duyuru && !grupYoneticisiMi(grup, kisi)) {
    throw const YetkiHatasi('Grup duyurusunu yalnızca sahip ve moderatörler yayımlayabilir.');
  }
}

// Grup gönderisine beğeni, yorum ve kaydetme: yalnızca aktif grubun üyeleri (açık grubu
// okuyan ama katılmayan öğrenci etkileşime giremez).
void grupEtkilesimYetkisiniDenetle(int grupNo, Kullanici kisi) {
  Grup? grup = grupBul(grupNo);
  if (grup == null || !grup.aktif) throw const YetkiHatasi('Bu grup artık yok.');
  if (!grupUyesiMi(grup, kisi)) {
    throw const YetkiHatasi('Etkileşim için gruba katılmalısın.');
  }
}

// Grup yöneticisi, bu kişinin içeriğini kaldırabilir mi?
//   sahip: herkesinkini · moderatör: yalnızca sıradan üyelerinkini (sahibin ve diğer
//   moderatörlerin içeriğine dokunamaz)
bool grupIcerigiYonetebilirMi(int grupNo, Kullanici yapan, String icerikSahibiEposta) {
  Grup? grup = grupBul(grupNo);
  if (grup == null || !grup.aktif) return false;
  String? rol = grupUyeligi(grup, yapan.eposta)?.rol;
  if (rol == grupRolSahip) return true;
  if (rol != grupRolModerator) return false;
  String? hedefRol = grupUyeligi(grup, icerikSahibiEposta)?.rol;
  return hedefRol == null || hedefRol == grupRolUye;
}

// Denetim kaydı
const String alanGrupModerasyonu = 'Grup moderasyonu';
const String islemGrupGonderisiKaldirildi = 'Grup gönderisi kaldırıldı';
const String islemGrupKapatildi = 'Grup kapatıldı';

// Grup duyurusu: üyelere (yazar hariç) tek bildirim. Gönderi içeriği bildirime yazılmaz.
void grupDuyurusunuBildir(Grup grup, Kullanici yazar, String gonderiId) {
  Set<String> alicilar = {
    for (GrupUyesi u in grup.uyeler)
      if (u.eposta != yazar.eposta) u.eposta,
  };
  // Sunucu bir kişiden en çok 50 alıcılı bildirim kabul eder: kalabalık grup parça parça
  List<String> hepsi = alicilar.toList();
  for (int bas = 0; bas < hepsi.length; bas += 50) {
    _duyuruBildirimi(grup, gonderiId, hepsi.skip(bas).take(50).toSet());
  }
}

void _duyuruBildirimi(Grup grup, String gonderiId, Set<String> alicilar) {
  bildirimler.insert(
    0,
    Bildirim(
      baslik: '${grup.ad}: yeni duyuru',
      aciklama: 'Grup yöneticisi bir duyuru yayımladı.',
      zaman: 'şimdi',
      ikon: Icons.campaign_outlined,
      tur: 'genel',
      alicilar: alicilar,
      kaynak: 'grupduyuru:$gonderiId',
      olay: olayGrupDuyurusu,
    ),
  );
}
