import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';

// MODÜL P — KAMPÜS HİKÂYELERİ
// Veritabanı bağlantısı hikaye_esitlemesi.dart dosyasındadır.
// Medya Storage'a yüklenecek; şimdilik uygulamadaki örnek fotoğraflar kullanılıyor.

const String hikayeFoto = 'foto';
const String hikayeVideo = 'video';
const String hikayeYazi = 'yazi';

const Duration hikayeOmru = Duration(hours: 24); // 24 saat sonra kaybolur
const Duration fotoHikayeSuresi = Duration(seconds: 5); // ekranda kalma süresi
const Duration videoHikayeSuresi = Duration(seconds: 10);
const int enFazlaHikayeMetni = 200;
const int enFazlaYanit = 300;
const int enFazlaAktifHikaye = 10;

const List<String> hikayeTepkileri = ['❤️', '😂', '😮', '👏', '🔥', '😢'];

// Yazı hikâyelerinin zeminleri (uygulamanın siyah-gri düzenine uyan koyu tonlar)
const List<int> hikayeZeminleri = [
  0xFF231F20, // uygulama siyahı
  0xFF3D3A3B,
  0xFF5B5657,
  0xFF1F3A34, // koyu yeşil
  0xFF2B3247, // koyu lacivert
  0xFF4A2F2B, // koyu kiremit
];

// Örnek galeri: uygulamadaki kapak fotoğrafları (telefondan seçim: ortak/fotograf_sec.dart)
const List<String> ornekGaleri = [
  'assets/images/kapaklar/kampus.jpg',
  'assets/images/kapaklar/kahvalti.jpg',
  'assets/images/kapaklar/kodlama.jpg',
  'assets/images/kapaklar/muzik.jpg',
  'assets/images/kapaklar/dag.jpg',
  'assets/images/kapaklar/fotograf.jpg',
  'assets/images/kapaklar/kamp_atesi.jpg',
  'assets/images/kapaklar/safranbolu.jpg',
  'assets/images/kapaklar/satranc.jpg',
  'assets/images/kapaklar/sergi.jpg',
  'assets/images/kapaklar/tiyatro.jpg',
  'assets/images/kapaklar/kariyer.jpg',
];

// Saat: testler zamanı ileri alarak 24 saatlik süreyi dener
DateTime Function() hikayeSaati = DateTime.now;

// ---------------- ÖRNEK ÖĞRENCİ PROFİLLERİ ----------------
// Uygulamadaki kullanıcılara ek, yalnızca hikâye ve "Kampüste şu an" için örnek öğrenciler
class OrnekOgrenci {
  final String eposta;
  final String adSoyad;
  final String bolum;
  const OrnekOgrenci(this.eposta, this.adSoyad, this.bolum);
}

const List<OrnekOgrenci> ornekOgrenciler = [
  OrnekOgrenci('zeynep.arslan@kampus360.edu.tr', 'Zeynep Arslan', 'Mimarlık'),
  OrnekOgrenci('burak.ozturk@kampus360.edu.tr', 'Burak Öztürk', 'Makine Mühendisliği'),
  OrnekOgrenci('selin.cakir@kampus360.edu.tr', 'Selin Çakır', 'Psikoloji'),
  OrnekOgrenci('emre.yildiz@kampus360.edu.tr', 'Emre Yıldız', 'Bilgisayar Mühendisliği'),
];

// E-postadan görünen ad (uygulama kullanıcısı ya da örnek öğrenci)
String kisiAdi(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k.adSoyad;
  }
  for (OrnekOgrenci o in ornekOgrenciler) {
    if (o.eposta == eposta) return o.adSoyad;
  }
  return 'Öğrenci';
}

// "az önce", "12 dk", "3 sa"
String kisaZaman(DateTime zaman, [DateTime? simdi]) {
  Duration fark = (simdi ?? hikayeSaati()).difference(zaman);
  if (fark.inMinutes < 1) return 'az önce';
  if (fark.inMinutes < 60) return '${fark.inMinutes} dk';
  if (fark.inHours < 24) return '${fark.inHours} sa';
  return '${fark.inDays} g';
}

// ---------------- MODEL ----------------

class HikayeYaniti {
  final String yazarEposta;
  final String metin;
  final DateTime zaman;
  const HikayeYaniti(this.yazarEposta, this.metin, this.zaman);
}

class Hikaye {
  final int no;
  final String yazarEposta;
  final String tur; // hikayeFoto, hikayeVideo, hikayeYazi
  final String? gorsel; // foto/video için medya yolu
  final String metin; // yazı hikâyesinde ana metin, diğerlerinde açıklama
  final int zemin; // yazı hikâyesinin zemin rengi
  final DateTime olusturma;
  final Set<String> gorenler;
  final Map<String, String> tepkiler; // e-posta → emoji
  final List<HikayeYaniti> yanitlar;

  Hikaye({
    required this.no,
    required this.yazarEposta,
    required this.tur,
    this.gorsel,
    this.metin = '',
    this.zemin = 0xFF231F20,
    required this.olusturma,
    Set<String>? gorenler,
    Map<String, String>? tepkiler,
    List<HikayeYaniti>? yanitlar,
  })  : gorenler = gorenler ?? {},
        tepkiler = tepkiler ?? {},
        yanitlar = yanitlar ?? [];

  String get id => 'hikaye-$no';
  Duration get sure => tur == hikayeVideo ? videoHikayeSuresi : fotoHikayeSuresi;
  DateTime get bitis => olusturma.add(hikayeOmru);
}

// Bir kişinin aktif hikâyeleri (eskiden yeniye), şeritte tek daire
class HikayeGrubu {
  final String yazarEposta;
  final List<Hikaye> hikayeler;
  HikayeGrubu(this.yazarEposta, this.hikayeler);

  bool gorulduMu(Kullanici izleyen) =>
      yazarEposta == izleyen.eposta || hikayeler.every((h) => h.gorenler.contains(izleyen.eposta));

  // Görüntüleyici ilk görülmemiş hikâyeden başlar; hepsi görüldüyse baştan
  int ilkGorulmemis(Kullanici izleyen) {
    int sira = hikayeler.indexWhere((h) => !h.gorenler.contains(izleyen.eposta));
    return sira < 0 || yazarEposta == izleyen.eposta ? 0 : sira;
  }
}

class HikayeBilgisi {
  final String tur;
  final String? gorsel;
  final String metin;
  final int zemin;
  const HikayeBilgisi({required this.tur, this.gorsel, this.metin = '', this.zemin = 0xFF231F20});
}

// ---------------- ÖRNEK VERİ ----------------

int _sonNo = 0;

List<Hikaye> ornekHikayeler() {
  DateTime simdi = hikayeSaati();
  DateTime once(int dakika) => simdi.subtract(Duration(minutes: dakika));
  Hikaye h(String eposta, String tur, int dakika,
          {String? gorsel, String metin = '', int zemin = 0xFF231F20, Set<String>? gorenler}) =>
      Hikaye(
        no: ++_sonNo,
        yazarEposta: eposta,
        tur: tur,
        gorsel: gorsel,
        metin: metin,
        zemin: zemin,
        olusturma: once(dakika),
        gorenler: gorenler,
      );
  const String mert = 'yonetici@kampus360.edu.tr';
  const String ayse = 'ayse@kampus360.edu.tr';
  const String deniz = 'ogrenci@kampus360.edu.tr';
  return [
    h('zeynep.arslan@kampus360.edu.tr', hikayeFoto, 35,
        gorsel: 'assets/images/kapaklar/sergi.jpg', metin: 'Atölye sergisi kuruluyor 🎨'),
    h('zeynep.arslan@kampus360.edu.tr', hikayeYazi, 20,
        metin: 'Yarın 14.00\'te sergi açılışı, herkesi bekleriz!', zemin: 0xFF2B3247),
    h(mert, hikayeFoto, 95,
        gorsel: 'assets/images/kapaklar/kodlama.jpg', metin: 'Workshop hazırlıkları'),
    h('burak.ozturk@kampus360.edu.tr', hikayeVideo, 140,
        gorsel: 'assets/images/kapaklar/dag.jpg', metin: 'Hafta sonu kampı'),
    h(ayse, hikayeFoto, 300,
        gorsel: 'assets/images/kapaklar/kahvalti.jpg',
        metin: 'Kantinde kahvaltı ☕',
        gorenler: {deniz}),
    h('selin.cakir@kampus360.edu.tr', hikayeYazi, 600,
        metin: 'Final haftası herkese kolay gelsin 📚', zemin: 0xFF1F3A34, gorenler: {deniz}),
    h('emre.yildiz@kampus360.edu.tr', hikayeFoto, 1100,
        gorsel: 'assets/images/kapaklar/satranc.jpg', metin: 'Satranç turnuvası finali'),
    // 26 saat önce: süresi dolmuş, hiçbir yerde görünmez (24 saat simülasyonu)
    h('emre.yildiz@kampus360.edu.tr', hikayeFoto, 26 * 60,
        gorsel: 'assets/images/kapaklar/tiyatro.jpg', metin: 'Dünkü oyun'),
  ];
}

List<Hikaye> hikayeler = ornekHikayeler();

// ---------------- KURALLAR ----------------

Hikaye? hikayeBul(String id) => hikayeler.where((h) => h.id == id).firstOrNull;

bool hikayeSuresiDolduMu(Hikaye hikaye, [DateTime? simdi]) =>
    !(simdi ?? hikayeSaati()).isBefore(hikaye.bitis);

// Kalan süre ("18 sa kaldı" gibi göstermek için)
Duration hikayeKalanSure(Hikaye hikaye) {
  Duration kalan = hikaye.bitis.difference(hikayeSaati());
  return kalan.isNegative ? Duration.zero : kalan;
}

bool hikayeGorunurMu(Hikaye hikaye, Kullanici izleyen) =>
    !hikayeSuresiDolduMu(hikaye) &&
    (hikaye.yazarEposta == izleyen.eposta || !engelVarMi(izleyen.eposta, hikaye.yazarEposta));

// Şerit sırası: önce kendi hikâyen, sonra görülmemişler (en yeni başta), sonra görülmüşler
List<HikayeGrubu> hikayeGruplari(Kullanici izleyen) {
  Map<String, List<Hikaye>> kisiler = {};
  for (Hikaye h in hikayeler) {
    if (hikayeGorunurMu(h, izleyen)) kisiler.putIfAbsent(h.yazarEposta, () => []).add(h);
  }
  List<HikayeGrubu> gruplar = [
    for (MapEntry<String, List<Hikaye>> e in kisiler.entries)
      HikayeGrubu(e.key, e.value..sort((a, b) => a.olusturma.compareTo(b.olusturma))),
  ];
  DateTime son(HikayeGrubu g) => g.hikayeler.last.olusturma;
  int oncelik(HikayeGrubu g) => g.yazarEposta == izleyen.eposta
      ? 0
      : g.gorulduMu(izleyen)
          ? 2
          : 1;
  gruplar.sort((a, b) {
    int fark = oncelik(a).compareTo(oncelik(b));
    return fark != 0 ? fark : son(b).compareTo(son(a));
  });
  return gruplar;
}

HikayeGrubu? kendiHikayelerim(Kullanici izleyen) {
  List<HikayeGrubu> gruplar = hikayeGruplari(izleyen);
  return gruplar.isNotEmpty && gruplar.first.yazarEposta == izleyen.eposta ? gruplar.first : null;
}

// Yönetim hesabı kişisel hikâye paylaşmaz (gönderilerdeki kuralla aynı)
bool hikayeEkleyebilirMi(Kullanici? kisi) => kisi != null && kisi.rol != rolAdmin;

Kullanici _giris(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Önce giriş yapmalısın.');
  return kisi;
}

void hikayeyiGorulduYap(Hikaye hikaye, Kullanici izleyen) {
  if (hikaye.yazarEposta != izleyen.eposta) hikaye.gorenler.add(izleyen.eposta);
}

Hikaye hikayePaylas(HikayeBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!hikayeEkleyebilirMi(kisi)) {
    throw const YetkiHatasi('Üniversite yönetimi hesabıyla hikâye paylaşılamaz.');
  }
  String metin = bilgi.metin.trim();
  if (bilgi.tur == hikayeYazi) {
    if (metin.isEmpty) throw const YetkiHatasi('Hikâyene bir şeyler yaz.');
  } else if (bilgi.tur == hikayeFoto || bilgi.tur == hikayeVideo) {
    if (bilgi.gorsel == null) {
      throw YetkiHatasi(
          bilgi.tur == hikayeVideo ? 'Önce bir video seç.' : 'Önce bir fotoğraf seç.');
    }
  } else {
    throw const YetkiHatasi('Geçerli bir hikâye türü seç.');
  }
  if (metin.length > enFazlaHikayeMetni) {
    throw const YetkiHatasi('Hikâye metni en fazla $enFazlaHikayeMetni karakter olabilir.');
  }
  int aktif =
      hikayeler.where((h) => h.yazarEposta == kisi.eposta && !hikayeSuresiDolduMu(h)).length;
  if (aktif >= enFazlaAktifHikaye) {
    throw const YetkiHatasi('Aynı anda en fazla $enFazlaAktifHikaye hikâyen olabilir.');
  }
  Hikaye hikaye = Hikaye(
    no: kayitNo(++_sonNo),
    yazarEposta: kisi.eposta,
    tur: bilgi.tur,
    gorsel: bilgi.tur == hikayeYazi ? null : bilgi.gorsel,
    metin: metin,
    zemin: bilgi.zemin,
    olusturma: hikayeSaati(),
  );
  hikayeler.add(hikaye);
  return hikaye;
}

// Hikâyeyi sahibi siler; yönetim de şikâyet üzerine kaldırabilir
void hikayeyiSil(Hikaye hikaye, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (hikaye.yazarEposta != kisi.eposta && kisi.rol != rolAdmin) {
    throw const YetkiHatasi('Yalnızca kendi hikâyeni silebilirsin.');
  }
  hikayeler.remove(hikaye);
  fotografSil(hikaye.gorsel);
}

// Aynı emojiye tekrar basmak tepkiyi kaldırır; farklı emoji öncekinin yerine geçer.
// Dönen değer: geçerli tepki (kaldırıldıysa null).
String? hikayeyeTepkiVer(Hikaye hikaye, String emoji, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (hikaye.yazarEposta == kisi.eposta) {
    throw const YetkiHatasi('Kendi hikâyene tepki veremezsin.');
  }
  if (!hikayeTepkileri.contains(emoji)) throw const YetkiHatasi('Geçersiz tepki.');
  if (!hikayeGorunurMu(hikaye, kisi)) throw const YetkiHatasi('Bu hikâye artık yok.');
  if (hikaye.tepkiler[kisi.eposta] == emoji) {
    hikaye.tepkiler.remove(kisi.eposta);
    return null;
  }
  hikaye.tepkiler[kisi.eposta] = emoji;
  return emoji;
}

HikayeYaniti hikayeyeYanitVer(Hikaye hikaye, String metin, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (hikaye.yazarEposta == kisi.eposta) {
    throw const YetkiHatasi('Kendi hikâyene yanıt veremezsin.');
  }
  String temiz = metin.trim();
  if (temiz.isEmpty) throw const YetkiHatasi('Yanıt boş olamaz.');
  if (temiz.length > enFazlaYanit) {
    throw const YetkiHatasi('Yanıt en fazla $enFazlaYanit karakter olabilir.');
  }
  if (!hikayeGorunurMu(hikaye, kisi)) throw const YetkiHatasi('Bu hikâye artık yok.');
  HikayeYaniti yanit = HikayeYaniti(kisi.eposta, temiz, hikayeSaati());
  hikaye.yanitlar.add(yanit);
  return yanit;
}
