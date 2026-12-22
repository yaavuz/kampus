import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../modul_p_hikayeler/hikaye_verileri.dart' show hikayeSaati;
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';

// MODÜL Q — KAMPÜSTE ŞU AN
// Öğrencilerin anlık aktiviteleri. Veritabanı bağlantısı: modul_p_hikayeler/hikaye_esitlemesi.dart

class AktiviteKategorisi {
  final String ad;
  final String emoji;
  const AktiviteKategorisi(this.emoji, this.ad);
}

const List<AktiviteKategorisi> aktiviteKategorileri = [
  AktiviteKategorisi('☕', 'Kahve içiyorum'),
  AktiviteKategorisi('📚', 'Ders çalışıyorum'),
  AktiviteKategorisi('🍔', 'Yemek yiyorum'),
  AktiviteKategorisi('⚽', 'Spor yapıyorum'),
  AktiviteKategorisi('🎮', 'Oyun oynuyorum'),
  AktiviteKategorisi('👥', 'Arkadaş arıyorum'),
  AktiviteKategorisi('🎉', 'Etkinlikteyim'),
  AktiviteKategorisi('✨', 'Diğer'),
];

const List<String> kampusKonumlari = [
  'Merkez Kütüphane',
  'Kampüs Kafe',
  'Yemekhane',
  'Spor Salonu',
  'Öğrenci Merkezi',
  'Mühendislik Fakültesi',
  'Kampüs Göleti',
  'Konferans Salonu',
];

const Duration aktiviteOmru = Duration(hours: 4); // "şu an": 4 saat sonra akıştan kalkar
const int enFazlaAktiviteMetni = 140;

AktiviteKategorisi kategoriBul(String ad) =>
    aktiviteKategorileri.firstWhere((k) => k.ad == ad, orElse: () => aktiviteKategorileri.last);

class Aktivite {
  final int no;
  final String yazarEposta;
  final String kategori;
  final String metin;
  final String konum;
  final String? gorsel;
  final DateTime olusturma;
  final Set<String> katilanlar;
  final List<Mesaj> mesajlar = []; // grup sohbeti, eskiden yeniye (yalnızca katılanlara gelir)

  Aktivite({
    required this.no,
    required this.yazarEposta,
    required this.kategori,
    this.metin = '',
    required this.konum,
    this.gorsel,
    required this.olusturma,
    Set<String>? katilanlar,
  }) : katilanlar = katilanlar ?? {};

  String get id => 'aktivite-$no';
  AktiviteKategorisi get tur => kategoriBul(kategori);
}

class AktiviteBilgisi {
  final String kategori;
  final String metin;
  final String konum;
  final String? gorsel;
  const AktiviteBilgisi({
    required this.kategori,
    this.metin = '',
    required this.konum,
    this.gorsel,
  });
}

int _sonNo = 0;

List<Aktivite> ornekAktiviteler() {
  DateTime simdi = hikayeSaati();
  Aktivite a(String eposta, String kategori, int dakika, String konum,
          {String metin = '', String? gorsel, Set<String>? katilanlar}) =>
      Aktivite(
        no: ++_sonNo,
        yazarEposta: eposta,
        kategori: kategori,
        metin: metin,
        konum: konum,
        gorsel: gorsel,
        olusturma: simdi.subtract(Duration(minutes: dakika)),
        katilanlar: katilanlar,
      );
  return [
    a('selin.cakir@kampus360.edu.tr', 'Kahve içiyorum', 8, 'Kampüs Kafe',
        metin: 'Pencere kenarındayım, gelen olursa masa geniş 🙂',
        katilanlar: {'zeynep.arslan@kampus360.edu.tr'}),
    a('emre.yildiz@kampus360.edu.tr', 'Ders çalışıyorum', 25, 'Merkez Kütüphane',
        metin: 'Veri Yapıları finaline çalışıyoruz, 2. kat sessiz salon.',
        katilanlar: {'yonetici@kampus360.edu.tr', 'burak.ozturk@kampus360.edu.tr'}),
    a('burak.ozturk@kampus360.edu.tr', 'Spor yapıyorum', 50, 'Spor Salonu',
        metin: 'Halı saha için 2 kişi eksiğiz ⚽', gorsel: 'assets/images/kapaklar/kampus.jpg'),
    a('yonetici@kampus360.edu.tr', 'Arkadaş arıyorum', 75, 'Öğrenci Merkezi',
        metin: 'Hackathon için takım arkadaşı arıyorum.'),
    a('zeynep.arslan@kampus360.edu.tr', 'Yemek yiyorum', 110, 'Yemekhane',
        katilanlar: {'selin.cakir@kampus360.edu.tr'}),
    // 5 saat önce: süresi dolmuş, akışta görünmez
    a('emre.yildiz@kampus360.edu.tr', 'Oyun oynuyorum', 300, 'Öğrenci Merkezi',
        metin: 'Masa tenisi'),
  ];
}

List<Aktivite> aktiviteler = ornekAktiviteler();

Aktivite? aktiviteBul(String id) => aktiviteler.where((a) => a.id == id).firstOrNull;

bool aktiviteSuresiDolduMu(Aktivite aktivite) =>
    !hikayeSaati().isBefore(aktivite.olusturma.add(aktiviteOmru));

// "3 sa kaldı", "25 dk kaldı"
String kalanSure(Aktivite aktivite) {
  // Yarım dakika pay: yeni paylaşımda "3 sa" değil "4 sa" yazsın
  Duration kalan =
      aktivite.olusturma.add(aktiviteOmru).difference(hikayeSaati()) + const Duration(seconds: 30);
  if (kalan.inHours >= 1) return '${kalan.inHours} sa kaldı';
  if (kalan.inMinutes >= 1) return '${kalan.inMinutes} dk kaldı';
  return 'bitmek üzere';
}

bool aktiviteGorunurMu(Aktivite aktivite, Kullanici? izleyen) =>
    !aktiviteSuresiDolduMu(aktivite) &&
    (izleyen == null ||
        aktivite.yazarEposta == izleyen.eposta ||
        !engelVarMi(izleyen.eposta, aktivite.yazarEposta));

// En yeni paylaşım üstte; isteğe bağlı kategori süzgeci
List<Aktivite> aktiviteAkisi({String? kategori, Kullanici? izleyen}) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  return [
    for (Aktivite a in aktiviteler)
      if (aktiviteGorunurMu(a, kisi) && (kategori == null || a.kategori == kategori)) a,
  ]..sort((a, b) => b.olusturma.compareTo(a.olusturma));
}

bool aktiviteEkleyebilirMi(Kullanici? kisi) => kisi != null && kisi.rol != rolAdmin;

Kullanici _giris(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Önce giriş yapmalısın.');
  return kisi;
}

Aktivite aktivitePaylas(AktiviteBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!aktiviteEkleyebilirMi(kisi)) {
    throw const YetkiHatasi('Üniversite yönetimi hesabıyla aktivite paylaşılamaz.');
  }
  if (!aktiviteKategorileri.any((k) => k.ad == bilgi.kategori)) {
    throw const YetkiHatasi('Bir kategori seç.');
  }
  if (!kampusKonumlari.contains(bilgi.konum)) throw const YetkiHatasi('Kampüste bir konum seç.');
  String metin = bilgi.metin.trim();
  if (metin.length > enFazlaAktiviteMetni) {
    throw const YetkiHatasi('En fazla $enFazlaAktiviteMetni karakter yazabilirsin.');
  }
  Aktivite aktivite = Aktivite(
    no: kayitNo(++_sonNo),
    yazarEposta: kisi.eposta,
    kategori: bilgi.kategori,
    metin: metin,
    konum: bilgi.konum,
    gorsel: bilgi.gorsel,
    olusturma: hikayeSaati(),
  );
  aktiviteler.add(aktivite);
  return aktivite;
}

bool aktiviteyeKatildiMi(Aktivite aktivite, Kullanici? kisi) =>
    kisi != null && aktivite.katilanlar.contains(kisi.eposta);

// Katıl / vazgeç. Dönen değer: işlemden sonra katılıyor mu?
bool aktiviteKatiliminiDegistir(Aktivite aktivite, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (aktivite.yazarEposta == kisi.eposta) {
    throw const YetkiHatasi('Kendi paylaşımına katılımcı olarak eklenemezsin.');
  }
  if (!aktiviteEkleyebilirMi(kisi)) {
    throw const YetkiHatasi('Üniversite yönetimi hesabıyla katılım bildirilemez.');
  }
  if (!aktiviteGorunurMu(aktivite, kisi)) throw const YetkiHatasi('Bu paylaşımın süresi doldu.');
  if (aktivite.katilanlar.remove(kisi.eposta)) return false;
  aktivite.katilanlar.add(kisi.eposta);
  return true;
}

// ---------------- GRUP SOHBETİ ----------------
// Paylaşımın sahibi ile katılanlar yazışır. Biri katılınca açılır, paylaşımla birlikte kapanır.
// Birebir mesajların modeli ve sınırları kullanılır (modul_h_mesajlar/mesaj_verileri.dart).

const int enFazlaSuAnMesaji = 500;

bool suAnSohbetindeMi(Aktivite aktivite, [Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi != null &&
      aktivite.katilanlar.isNotEmpty &&
      (aktivite.yazarEposta == kisi.eposta || aktivite.katilanlar.contains(kisi.eposta)) &&
      aktiviteGorunurMu(aktivite, kisi);
}

// Engellediğim ya da beni engelleyen katılımcının mesajları görünmez
List<Mesaj> suAnMesajlari(Aktivite aktivite, [Kullanici? izleyen]) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null || !suAnSohbetindeMi(aktivite, kisi)) return [];
  return [
    for (Mesaj m in aktivite.mesajlar)
      if (m.gonderenEposta == kisi.eposta || !engelVarMi(kisi.eposta, m.gonderenEposta)) m,
  ];
}

Mesaj suAnMesajiGonder(Aktivite aktivite, String metin, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (aktiviteSuresiDolduMu(aktivite)) {
    throw const YetkiHatasi('Paylaşımın süresi doldu, sohbet kapandı.');
  }
  if (!suAnSohbetindeMi(aktivite, kisi)) {
    throw const YetkiHatasi('Bu sohbete yalnızca katılanlar yazabilir.');
  }
  String temiz = metin.trim();
  if (temiz.isEmpty) throw const YetkiHatasi('Boş mesaj gönderilemez');
  if (temiz.length > enFazlaSuAnMesaji) {
    throw const YetkiHatasi('Mesaj en fazla $enFazlaSuAnMesaji karakter olabilir');
  }
  DateTime simdi = hikayeSaati();
  DateTime sinir = simdi.subtract(const Duration(minutes: 1));
  int sonDakika = aktiviteler
      .expand((a) => a.mesajlar)
      .where((m) => m.gonderenEposta == kisi.eposta && m.zaman.isAfter(sinir))
      .length;
  if (sonDakika >= mesajDakikaSiniri) {
    throw const YetkiHatasi('Çok hızlı mesaj gönderiyorsun. Birkaç saniye bekle');
  }
  Mesaj mesaj = Mesaj(gonderenEposta: kisi.eposta, metin: temiz, zaman: simdi);
  aktivite.mesajlar.add(mesaj);
  return mesaj;
}

// Paylaşımı sahibi siler; yönetim de şikâyet üzerine kaldırabilir
void aktiviteyiSil(Aktivite aktivite, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (aktivite.yazarEposta != kisi.eposta && kisi.rol != rolAdmin) {
    throw const YetkiHatasi('Yalnızca kendi paylaşımını silebilirsin.');
  }
  aktiviteler.remove(aktivite);
}
