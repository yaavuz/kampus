// MODÜL J — Kampüs gönderileri (sosyal akış)
// Öğrencilerin paylaştığı gönderiler, beğeni, yorum, kaydetme ve akış sıralaması.
//
// Bu dosya "sunucu" rolündedir: ekranlar buradaki fonksiyonları çağırır, kurallar
// burada denetlenir. Firebase bağlanınca:
//   gonderiler/{id}                       → gönderi belgesi (sayaçlar Cloud Functions ile)
//   gonderiler/{id}/begeniler/{uid}       → beğeni (belge kimliği tekrarı engeller)
//   gonderiler/{id}/yorumlar/{id}         → yorumlar
//   kullanicilar/{uid}/kaydedilenler/{id} → kaydedilenler
// ve görünürlük kuralları Security Rules'ta da tekrarlanır (sorgular
// universiteId ve gorunurluk alanlarına göre kurulacak).
//
// Sayaçlar (beğeni, yorum) ayrıca tutulmaz; listelerden hesaplanır. Bu sayede
// silme ve geri alma sonrasında sayılar kendiliğinden tutarlı kalır.

import 'package:flutter/material.dart' show Icons;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/bildirim_servisi.dart';
import '../modul_c_katilim/katilim_verileri.dart' show olayBegeni, olayYorum, olayYanit;
import '../modul_i_universite/universite_verileri.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';
import '../ortak/yardimcilar.dart';
import 'anonim_sahipler.dart';
import 'iliski_verileri.dart';

export 'anonim_sahipler.dart' show AnonimKimlik;

const String gorunurlukUniversite =
    'universite'; // yalnızca aynı üniversitenin doğrulanmış öğrencileri
const String gorunurlukHerkes = 'herkes'; // uygulamadaki herkes

const String gonderiAktif = 'aktif';
const String gonderiGizli = 'gizli'; // şikâyet nedeniyle incelemede
const String gonderiSilindi = 'silindi';

const List<String> gonderiKategorileri = ['Genel', 'Soru', 'Kariyer', 'Ders', 'Sosyal', 'Etkinlik'];

// Akış sekmeleri
const String akisSanaOzel = 'Sana Özel';
const String akisUniversitem = 'Üniversitem';
const String akisTakip = 'Takip Ettiklerim';
const String akisYakinKampusler = 'Yakın Kampüsler';
const String akisPopuler = 'Popüler';
const String akisEnYeniler = 'En Yeniler';
const List<String> akisSekmeleri = [
  akisSanaOzel,
  akisUniversitem,
  akisTakip,
  akisYakinKampusler,
  akisPopuler,
  akisEnYeniler,
];

// Sınırlar
const int enFazlaGonderiUzunlugu = 1000;
const int enFazlaYorumUzunlugu = 500;
const int enFazlaMedya = 4;
const int enFazlaHashtag = 10;
const int gunlukGonderiSiniri = 10;
const int gunlukYorumSiniri = 30;
const Duration ayniGonderiBeklemesi = Duration(minutes: 10);
const int gonderiSayfaBoyutu = 10;
const int gizlemeSikayetSayisi = 3; // bu kadar kişi şikâyet ederse gönderi incelemeye alınır

// Anonim paylaşım sınırları (anonimlik kötüye kullanım serbestliği değildir)
const int gunlukAnonimGonderiSiniri = 3;
const Duration anonimGonderiAraligi = Duration(minutes: 15);
const Duration varsayilanAnonimYasak = Duration(days: 7);

const String alanGonderiModerasyonu = 'Gönderi moderasyonu';
const String islemGonderiKaldirildi = 'Gönderi kaldırıldı';
const String islemGonderiGeriAcildi = 'Gönderi geri açıldı';
const String islemGonderiGizlendi = 'Gönderi incelemeye alındı';
const String islemGonderiYorumuKaldirildi = 'Gönderi yorumu kaldırıldı';
const String islemAnonimSahipGoruldu = 'Anonim gönderi sahibi görüntülendi';
const String islemAnonimYasagiVerildi = 'Anonim paylaşım yasağı verildi';
const String islemAnonimYasagiKalkti = 'Anonim paylaşım yasağı kaldırıldı';

// Saat: testlerde ileri alınabilsin diye değiştirilebilir
DateTime Function() gonderiSaati = DateTime.now;

// ---------------- MODELLER ----------------

class Gonderi {
  final int no;
  // Anonim gönderide BOŞTUR: gerçek sahibin kimliği bu herkese açık belgede tutulmaz,
  // yalnızca anonim_sahipler.dart'taki kısıtlı kayıtta durur.
  String yazarEposta; // yalnızca e-posta değişince (gonderiEpostasiniTasi) güncellenir
  // Anonim gönderide sistemin verdiği takma ad ve avatar; normal gönderide null
  final AnonimKimlik? anonimKimlik;
  final String universiteId; // yazarın gönderi anındaki onaylı üniversitesi
  String metin;
  // Fotoğraflar: 'assets/...' ise uygulamadaki görsel, 'Kamera' / 'Galeri' ise kullanıcının
  // eklediği fotoğrafın kaynağı (gerçek yükleme Storage ile gelecek).
  List<String> medya;
  String kategori;
  String gorunurluk;
  final DateTime olusturma;
  DateTime? guncelleme;
  String durum;
  final Set<String> begenenler; // beğenenlerin e-postaları (kişi başına en çok bir)
  // Grup gönderisinde grubun numarası (grup_verileri.dart); normal gönderide boştur.
  // Grup gönderileri akışta ve profilde ÇIKMAZ; yalnızca grup sayfasında görünür.
  final int? grupNo;
  final bool grupDuyurusu; // grubun sahibi/moderatörü tarafından yayımlanan duyuru

  Gonderi({
    required this.no,
    required this.yazarEposta,
    this.anonimKimlik,
    required this.universiteId,
    required this.metin,
    List<String>? medya,
    this.kategori = 'Genel',
    this.gorunurluk = gorunurlukHerkes,
    required this.olusturma,
    this.guncelleme,
    this.durum = gonderiAktif,
    Set<String>? begenenler,
    this.grupNo,
    this.grupDuyurusu = false,
  })  : medya = medya ?? [],
        begenenler = begenenler ?? {};

  String get id => 'g$no';
  bool get anonim => anonimKimlik != null;
  bool get duzenlendi => guncelleme != null;
  int get begeniSayisi => begenenler.length;
  int get yorumSayisi => gonderiYorumSayisi(this);
  int get kaydedilmeSayisi => gonderiKaydedilmeSayisi(this);
  List<String> get hashtagler => hashtagleriBul(metin);
}

class GonderiYorumu {
  final int no;
  final String gonderiId;
  // Anonim bir gönderinin sahibi kendi gönderisine yorum yazarsa kimliği gizlenir:
  // bu durumda boştur ve `anonimKimlik` gönderininkiyle aynıdır ("Yazar" olarak görünür).
  String yazarEposta;
  final AnonimKimlik? anonimKimlik;
  String metin;
  final DateTime zaman;
  final String? ustYorumId; // cevapsa üst yorumun kimliği (yalnızca tek seviye)
  String durum; // gonderiAktif veya gonderiSilindi

  GonderiYorumu({
    required this.no,
    required this.gonderiId,
    required this.yazarEposta,
    this.anonimKimlik,
    required this.metin,
    required this.zaman,
    this.ustYorumId,
    this.durum = gonderiAktif,
  });

  String get id => 'y$no';
  bool get anonim => anonimKimlik != null;
}

// Paylaşım ve düzenleme formunun verisi.
// `anonim` yalnızca bir TALEPTİR: gerçekten anonim olup olamayacağına, takma kimliğe,
// görünürlüğe ve sınırlara sunucu (gonderiPaylas) karar verir; istemciye güvenilmez.
class GonderiBilgisi {
  final String metin;
  final List<String> medya;
  final String kategori;
  final String gorunurluk;
  final bool anonim;
  final int? grupNo; // grup gönderisi: grubun numarası
  final bool grupDuyurusu; // yalnızca grup sahibi/moderatörü için

  const GonderiBilgisi({
    required this.metin,
    this.medya = const [],
    this.kategori = 'Genel',
    this.gorunurluk = gorunurlukHerkes,
    this.anonim = false,
    this.grupNo,
    this.grupDuyurusu = false,
  });
}

// Akışta sıradaki sayfanın başlangıç noktası (Firestore'daki startAfterDocument gibi):
// son gösterilen gönderinin sıralama anahtarı. Aynı gönderi iki kez gelmez.
class GonderiImleci {
  final double puan;
  final DateTime zaman;
  final int no;
  // Puanlar bu andaki saate göre hesaplandı; sonraki sayfalar da aynı anı kullanır,
  // böylece zaman geçse bile sıralama sayfalar arasında kaymaz.
  final DateTime hesapZamani;

  const GonderiImleci({
    required this.puan,
    required this.zaman,
    required this.no,
    required this.hesapZamani,
  });
}

class GonderiSayfasi {
  final List<Gonderi> gonderiler;
  final GonderiImleci? sonraki; // null ise başka sayfa yok

  const GonderiSayfasi(this.gonderiler, this.sonraki);
}

// ---------------- ÖRNEK VERİ ----------------

DateTime _once(Duration sure) => DateTime.now().subtract(sure);
const String _kapak = 'assets/images/kapaklar/';

int _sonGonderiNo = 0;
int _sonYorumNo = 0;
int _yeniGonderiNo() => kayitNo(++_sonGonderiNo);
int _yeniYorumNo() => kayitNo(++_sonYorumNo);

const String _deniz = 'ogrenci@kampus360.edu.tr';
const String _mert = 'yonetici@kampus360.edu.tr';
const String _elif = 'elif@kampus360.edu.tr';
const String _ayse = 'ayse@kampus360.edu.tr';
const String _kampus = 'kampus360-universitesi';
const String _yesilvadi = 'yesilvadi-universitesi';

Gonderi _g(
  String yazar,
  String universite,
  Duration once,
  String metin, {
  String kategori = 'Genel',
  String gorunurluk = gorunurlukHerkes,
  List<String> medya = const [],
  Set<String> begenenler = const {},
}) =>
    Gonderi(
      no: _yeniGonderiNo(),
      yazarEposta: yazar,
      universiteId: universite,
      metin: metin,
      medya: [...medya],
      kategori: kategori,
      gorunurluk: gorunurluk,
      olusturma: _once(once),
      begenenler: {...begenenler},
    );

// Anonim örnek gönderi: görünürlük her zaman "üniversite"; sahip yalnızca kısıtlı kayıtta
Gonderi _ga(
  String sahip,
  String universite,
  Duration once,
  AnonimKimlik kimlik,
  String metin, {
  String kategori = 'Genel',
  Set<String> begenenler = const {},
}) {
  Gonderi gonderi = Gonderi(
    no: _yeniGonderiNo(),
    yazarEposta: '',
    anonimKimlik: kimlik,
    universiteId: universite,
    metin: metin,
    kategori: kategori,
    gorunurluk: gorunurlukUniversite,
    olusturma: _once(once),
    begenenler: {...begenenler},
  );
  anonimSahipKaydet(gonderi.id, sahip);
  return gonderi;
}

// Örnek grup gönderisi: grup sayfasında görünür, akışta ve profilde çıkmaz
Gonderi _gg(
  int grupNo,
  String yazar,
  String universite,
  Duration once,
  String metin, {
  String kategori = 'Genel',
  bool duyuru = false,
  Set<String> begenenler = const {},
}) =>
    Gonderi(
      no: _yeniGonderiNo(),
      yazarEposta: yazar,
      universiteId: universite,
      metin: metin,
      kategori: kategori,
      gorunurluk: gorunurlukUniversite,
      olusturma: _once(once),
      begenenler: {...begenenler},
      grupNo: grupNo,
      grupDuyurusu: duyuru,
    );

// Örnek gruplara (grup_verileri.dart) bağlı gönderiler; duyuru sabitlenmiş gelir
List<Gonderi> _grupOrnekGonderileri() {
  Gonderi duyuru = _gg(
    1,
    _mert,
    _kampus,
    const Duration(days: 2),
    'Çalışma saatimiz her Perşembe 18:00. Yeni gelenler hoş geldiniz, bilgisayarlarınızı getirin.',
    kategori: 'Etkinlik',
    duyuru: true,
    begenenler: {_deniz},
  );
  grupBul(1)?.sabitGonderiler.add(duyuru.id);
  return [
    duyuru,
    _gg(
      1,
      _deniz,
      _kampus,
      const Duration(hours: 5),
      'Durum yönetiminde Provider mı Riverpod mu? Hangisiyle başlamamı önerirsiniz?',
      kategori: 'Soru',
      begenenler: {_mert},
    ),
    _gg(
      1,
      _mert,
      _kampus,
      const Duration(hours: 1),
      'Bu haftanın konusu: widget ağacı ve yeniden çizim. Sorularınızı önceden yazın.',
      kategori: 'Ders',
    ),
    _gg(
      2,
      _deniz,
      _kampus,
      const Duration(days: 1),
      'Bu haftanın makalesi: dikkat mekanizmasına giriş. Okuyup Pazartesi tartışalım.',
      kategori: 'Ders',
    ),
    _gg(
      4,
      _ayse,
      _yesilvadi,
      const Duration(hours: 8),
      'Erasmus başvurusu için dil belgesi tarihlerine dikkat edin, son tarih yaklaşıyor.',
      kategori: 'Kariyer',
    ),
  ];
}

List<Gonderi> gonderiler = [
  _g(
      _deniz,
      _kampus,
      const Duration(minutes: 35),
      'Flutter Atölyesi için kaydını yaptıran var mı? Bilgisayarlarınızı getirmeyi unutmayın. '
      '#flutter #atölye',
      kategori: 'Etkinlik',
      medya: ['${_kapak}kodlama.jpg'],
      begenenler: {_mert, _elif}),
  _g(
      _mert,
      _kampus,
      const Duration(hours: 2),
      'Yazılım kulübü olarak bu dönem üç workshop planlıyoruz. Hangi konuyu görmek istersiniz? '
      '#yazılım #öneri',
      kategori: 'Soru',
      begenenler: {_deniz, _elif, _ayse}),
  _g(_ayse, _yesilvadi, const Duration(hours: 4),
      'Kampüs fotoğraf yürüyüşünden birkaç kare. Sonbahar en güzel halinde. #fotoğraf #sonbahar',
      kategori: 'Sosyal',
      medya: ['${_kapak}fotograf.jpg', '${_kapak}kampus.jpg'],
      begenenler: {_deniz, _mert}),
  _g(
      _deniz,
      _kampus,
      const Duration(hours: 9),
      'Final haftası için ders notlarını Drive\'da topluyorum. Eksik konu olursa yazın. '
      '#dersnotu #final',
      kategori: 'Ders',
      gorunurluk: gorunurlukUniversite,
      begenenler: {_elif}),
  _g(
      _mert,
      _kampus,
      const Duration(days: 1, hours: 1),
      'Kariyer Söyleşisi için konuşmacılar belli oldu. Kontenjan hızlı doluyor, '
      'kaydınızı yaptırın. #kariyer',
      kategori: 'Kariyer',
      medya: ['${_kapak}kariyer.jpg'],
      begenenler: {_deniz, _elif, _ayse}),
  _g(
      _ayse,
      _yesilvadi,
      const Duration(days: 1, hours: 5),
      'Grafik tasarım bölümünde portfolyo haftası başlıyor. Gelip bakmak isteyen herkese açık. '
      '#tasarım #portfolyo',
      kategori: 'Etkinlik',
      begenenler: {_deniz}),
  _g(_deniz, _kampus, const Duration(days: 2),
      'Yurtta sessiz çalışma saatleri hakkında fikri olan var mı? Önerilere açığım.',
      kategori: 'Soru', gorunurluk: gorunurlukUniversite),
  _g(
      _mert,
      _kampus,
      const Duration(days: 3),
      'Hackathon takımları kuruluyor. Takımı olmayanlar yorumlara yazsın, eşleştirelim. '
      '#hackathon #yazılım',
      kategori: 'Etkinlik',
      medya: ['${_kapak}kodlama.jpg'],
      begenenler: {_deniz, _ayse}),
  _g(_ayse, _yesilvadi, const Duration(days: 3, hours: 6),
      'Bu hafta sonu kampüste satranç turnuvası var. Katılmak isteyenler yazsın. #satranç',
      kategori: 'Sosyal', medya: ['${_kapak}satranc.jpg'], begenenler: {_mert}),
  _g(_deniz, _kampus, const Duration(days: 4),
      'Safranbolu gezisinden dönenler, çektiğiniz fotoğrafları paylaşın. #gezi #safranbolu',
      kategori: 'Sosyal', medya: ['${_kapak}safranbolu.jpg'], begenenler: {_mert, _elif}),
  _g(_mert, _kampus, const Duration(days: 5),
      'Staj ilanlarını bir yerde toplamayı düşünüyoruz. İlan gören paylaşsın. #staj #kariyer',
      kategori: 'Kariyer', begenenler: {_deniz}),
  _g(_ayse, _yesilvadi, const Duration(days: 6),
      'Müzik topluluğu için gitar çalan arkadaşlar arıyoruz. #müzik',
      kategori: 'Sosyal', medya: ['${_kapak}muzik.jpg']),
  _g(_deniz, _kampus, const Duration(days: 8),
      'Kamp ateşi gecesinden güzel anılar kaldı. Teşekkürler herkese. #kamp',
      kategori: 'Sosyal', medya: ['${_kapak}kamp_atesi.jpg'], begenenler: {_mert, _elif, _ayse}),
  _g(_mert, _kampus, const Duration(days: 10),
      'Dönem başı kulüp tanıtım günlerine herkes davetli. #kulüp',
      kategori: 'Etkinlik', begenenler: {_deniz}),
  // Anonim örnekler: herkese açık belgede sahip yok, bağlantı kısıtlı kayıtta
  _ga(
      _deniz,
      _kampus,
      const Duration(hours: 3),
      const AnonimKimlik(takmaAd: 'Sakin Baykuş', avatar: '🦉'),
      'Bu dönem derslere odaklanmakta çok zorlanıyorum. Motivasyon önerisi olan var mı? '
      'Burada yazınca bile biraz rahatladım.',
      kategori: 'Sosyal',
      begenenler: {_mert, _elif}),
  _ga(
      _ayse,
      _yesilvadi,
      const Duration(hours: 7),
      const AnonimKimlik(takmaAd: 'Meraklı Tilki', avatar: '🦊'),
      'Yemekhane fiyatları bu dönem fark edilir derecede arttı. Aynı şeyi hisseden başka biri var mı?',
      kategori: 'Soru',
      begenenler: {}),
  // Grup gönderileri en sonda: önceki gönderilerin sırası ve numaraları değişmez
  ..._grupOrnekGonderileri(),
];

GonderiYorumu _y(
  Gonderi gonderi,
  String yazar,
  Duration once,
  String metin, {
  GonderiYorumu? ust,
}) =>
    GonderiYorumu(
      no: _yeniYorumNo(),
      gonderiId: gonderi.id,
      yazarEposta: yazar,
      metin: metin,
      zaman: _once(once),
      ustYorumId: ust?.id,
    );

List<GonderiYorumu> gonderiYorumlari = _ornekYorumlar();

List<GonderiYorumu> _ornekYorumlar() {
  GonderiYorumu mertinYorumu =
      _y(gonderiler[0], _mert, const Duration(minutes: 20), 'Ben de geleceğim, görüşürüz!');
  return [
    mertinYorumu,
    _y(gonderiler[0], _deniz, const Duration(minutes: 12), 'Harika, sizi bekliyoruz.',
        ust: mertinYorumu),
    _y(gonderiler[1], _deniz, const Duration(hours: 1, minutes: 30),
        'Bence mobil uygulama geliştirme ve Git eğitimi çok iyi olur.'),
    _y(gonderiler[1], _ayse, const Duration(hours: 1), 'Yapay zekâya giriş de olsun.'),
    _y(gonderiler[4], _elif, const Duration(hours: 20), 'Kaydımı yaptırdım.'),
    ..._anonimOrnekYorumlari(),
  ];
}

// Anonim gönderiye yorum: başkası gerçek adıyla yazar; gönderi sahibi kimliği gizli kalır
List<GonderiYorumu> _anonimOrnekYorumlari() {
  Gonderi anonim = gonderiler[14];
  GonderiYorumu mertinYorumu = _y(
    anonim,
    _mert,
    const Duration(hours: 2, minutes: 30),
    'Pomodoro tekniği bana çok yardımcı oldu, denemeni öneririm.',
  );
  GonderiYorumu sahibinYorumu = GonderiYorumu(
    no: _yeniYorumNo(),
    gonderiId: anonim.id,
    yazarEposta: '',
    anonimKimlik: anonim.anonimKimlik,
    metin: 'Deneyeceğim, teşekkürler!',
    zaman: _once(const Duration(hours: 2)),
    ustYorumId: mertinYorumu.id,
  );
  anonimSahipKaydet(sahibinYorumu.id, _deniz);
  return [mertinYorumu, sahibinYorumu];
}

// Kullanıcı e-postası → kaydettiği gönderi kimlikleri (en son kaydedilen başta)
Map<String, List<String>> kaydedilenler = {
  _deniz: ['g2'],
};

// Profilde e-posta değişince gönderi, yorum, beğeni ve kaydedilenler yeni adrese taşınır.
// Anonim içeriklerde yazarEposta zaten boştur; onların sahipliği anonim_sahipler.dart'ta taşınır.
void gonderiEpostasiniTasi(String eski, String yeni) {
  for (Gonderi g in gonderiler) {
    if (g.yazarEposta == eski) g.yazarEposta = yeni;
    if (g.begenenler.remove(eski)) g.begenenler.add(yeni);
  }
  for (GonderiYorumu y in gonderiYorumlari) {
    if (y.yazarEposta == eski) y.yazarEposta = yeni;
  }
  List<String>? kayitlar = kaydedilenler.remove(eski);
  if (kayitlar != null) kaydedilenler[yeni] = kayitlar;
}

// ---------------- YARDIMCILAR ----------------

final RegExp _hashtagBicimi = RegExp(r'#([\p{L}\p{N}_]{2,30})', unicode: true);

// "#Flutter ve #atölye" → ["flutter", "atölye"] (küçük harf, tekrarsız)
List<String> hashtagleriBul(String metin) {
  List<String> bulunanlar = [];
  for (RegExpMatch eslesme in _hashtagBicimi.allMatches(metin)) {
    String etiket = turkceKucukHarf(eslesme.group(1)!);
    if (!bulunanlar.contains(etiket)) bulunanlar.add(etiket);
  }
  return bulunanlar;
}

Kullanici _girisGerekli(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

Kullanici? gonderiYazari(String eposta) {
  for (Kullanici kisi in kullanicilar) {
    if (kisi.eposta == eposta) return kisi;
  }
  return null;
}

Gonderi? gonderiBul(String id) {
  for (Gonderi gonderi in gonderiler) {
    if (gonderi.id == id) return gonderi;
  }
  return null;
}

// ---------------- SAHİPLİK (anonim içerik dahil) ----------------

// Gönderinin gerçek sahibinin e-postası. YALNIZCA bu dosyadaki kurallar kullanır;
// anonim gönderide kısıtlı kayda bakar. Ekranlara asla verilmez (bkz. gonderiSahibiMi).
String _gercekSahip(Gonderi gonderi) =>
    gonderi.anonim ? (anonimSahibiniBul(gonderi.id) ?? '') : gonderi.yazarEposta;

String _gercekYorumSahibi(GonderiYorumu yorum) =>
    yorum.anonim ? (anonimSahibiniBul(yorum.id) ?? '') : yorum.yazarEposta;

// "Bu gönderi benim mi?" Ekranlar yalnızca bu bool'u görür: kimin yazdığını değil,
// sorulan kişinin yazıp yazmadığını öğrenirler. (Firebase'de bu, yalnızca çağıranın
// kendisi için yanıt veren bir callable function olacak.)
bool gonderiSahibiMi(Gonderi gonderi, [Kullanici? kisi]) {
  Kullanici? aday = kisi ?? aktifKullanici;
  return aday != null && _gercekSahip(gonderi) == aday.eposta;
}

bool yorumSahibiMi(GonderiYorumu yorum, [Kullanici? kisi]) {
  Kullanici? aday = kisi ?? aktifKullanici;
  return aday != null && _gercekYorumSahibi(yorum) == aday.eposta;
}

// Yorumu gönderinin sahibi mi yazdı? ("Yazar" etiketi için.) Yalnızca herkese açık alanlara
// bakar: anonim gönderide yalnızca sahibi anonim yorum yazabilir, kimliği açığa çıkmaz.
bool yorumuGonderiSahibiYazdiMi(GonderiYorumu yorum) {
  if (yorum.anonim) return true;
  Gonderi? gonderi = gonderiBul(yorum.gonderiId);
  return gonderi != null &&
      gonderi.yazarEposta.isNotEmpty &&
      yorum.yazarEposta == gonderi.yazarEposta;
}

// Engel kuralı: normal içerikte iki yönlü kişi engeli; anonim içerikte yalnızca
// "anonim engel" (tek yönlü, gerçek hesabı etkilemez). Normal engelin anonim içeriği
// gizlemesi kimliği ele verirdi: engelledikten sonra hangi anonim gönderinin kaybolduğuna
// bakarak yazarı tahmin etmek mümkün olurdu.
bool _gonderiEngelli(Kullanici kisi, Gonderi gonderi) => gonderi.anonim
    ? anonimEngelVarMi(kisi.eposta, anonimEngelAnahtari(gonderi.id, gonderi.id))
    : engelVarMi(kisi.eposta, gonderi.yazarEposta);

bool _yorumEngelli(Kullanici kisi, GonderiYorumu yorum) => yorum.anonim
    ? anonimEngelVarMi(kisi.eposta, anonimEngelAnahtari(yorum.id, yorum.gonderiId))
    : engelVarMi(kisi.eposta, yorum.yazarEposta);

bool _ayniGun(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

// "az önce", "35 dk", "2 sa", "3 g", "12 Kas"
String gonderiZamani(DateTime zaman) {
  Duration fark = gonderiSaati().difference(zaman);
  if (fark.inMinutes < 1) return 'az önce';
  if (fark.inMinutes < 60) return '${fark.inMinutes} dk';
  if (fark.inHours < 24) return '${fark.inHours} sa';
  if (fark.inDays < 7) return '${fark.inDays} g';
  return '${zaman.day} ${aylar[zaman.month - 1]}';
}

// ---------------- GÖRÜNÜRLÜK ----------------

// Bu kişi gönderiyi görebilir mi? (Firestore'da aynı kural Security Rules'ta da olacak.)
//   - silinen hiç görünmez; incelemedeki yalnızca yazarına ve yönetime görünür
//   - engel varsa (iki yönlü) görünmez
//   - "üniversite" görünürlüğü yalnızca aynı üniversitenin doğrulanmış öğrencilerine açık
bool gonderiGorunurMu(Gonderi gonderi, [Kullanici? izleyen]) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null || gonderi.durum == gonderiSilindi) return false;
  bool yonetim = kisi.rol == rolAdmin;
  bool sahip = gonderiSahibiMi(gonderi, kisi);
  // Grup gönderisi: grubun içeriğini göremeyen (üye değil, atılmış, grup kapalı) kişi, yazarı
  // bile olsa göremez; yönetim her zaman görür. Karar grup_verileri.dart'ta verilir.
  int? grupNo = gonderi.grupNo;
  if (grupNo != null && !yonetim && !grupIcerigiGorunurMu(grupNo, kisi)) return false;
  if (gonderi.durum == gonderiGizli) return yonetim || sahip;
  if (yonetim || sahip) return true;
  if (_gonderiEngelli(kisi, gonderi)) return false;
  if (grupNo != null) return true;
  if (gonderi.gorunurluk == gorunurlukUniversite) {
    return kullaniciUniversitesi(kisi)?.id == gonderi.universiteId;
  }
  return true;
}

// ---------------- AKIŞ ----------------

// "Sana Özel" puanı. Açıklanabilir ve basit: etkileşim + yakınlık, zamanla azalır.
//   etkileşim = beğeni + 2 × yorum + 1,5 × kaydetme
//   yakınlık  = takip ettiğin yazar +30, kendi üniversiten +20, ilgi alanına uyan +10
//   puan, gönderi yaşlandıkça azalır: her gün yarıya yakın düşer
double gonderiPuani(Gonderi gonderi, [Kullanici? kisi, DateTime? simdi]) {
  Kullanici? izleyen = kisi ?? aktifKullanici;
  return _puan(
    gonderi,
    simdi ?? gonderiSaati(),
    yorum: gonderi.yorumSayisi,
    kaydetme: gonderi.kaydedilmeSayisi,
    izleyen: izleyen == null ? null : _IzleyenBilgisi(izleyen),
  );
}

// Akışta izleyene ait bilgiler bir kez hesaplanır (gönderi başına yeniden değil)
class _IzleyenBilgisi {
  final Set<String> takipEdilen;
  final String? universiteId;
  final List<String> ilgiler;

  _IzleyenBilgisi(Kullanici kisi)
      : takipEdilen = takipEdilenler(kisi.eposta),
        universiteId = kullaniciUniversitesi(kisi)?.id,
        ilgiler = [for (String alan in kisi.ilgiAlanlari) turkceKucukHarf(alan)];
}

double _puan(Gonderi gonderi, DateTime simdi,
    {required int yorum, required int kaydetme, _IzleyenBilgisi? izleyen}) {
  double puan = 1 + gonderi.begeniSayisi + 2 * yorum + 1.5 * kaydetme;
  if (izleyen != null) {
    if (izleyen.takipEdilen.contains(gonderi.yazarEposta)) puan += 30;
    if (izleyen.universiteId == gonderi.universiteId) puan += 20;
    if (izleyen.ilgiler.isNotEmpty) {
      String icerik = turkceKucukHarf('${gonderi.metin} ${gonderi.kategori}');
      if (izleyen.ilgiler.any(icerik.contains)) puan += 10;
    }
  }
  double yasGun = simdi.difference(gonderi.olusturma).inMinutes / (60 * 24);
  if (yasGun < 0) yasGun = 0;
  return puan / (1 + yasGun);
}

// Yorum ve kaydetme sayıları akış için tek geçişte çıkarılır. (Önceden her gönderi için bütün
// yorumlar taranıyordu: 2000 gönderi / 8000 yorumda akış ~1,5 sn sürüyordu.)
// Firebase'de bu sayılar gönderi belgesindeki sayaçlardan okunur (Cloud Functions günceller).
class _AkisSayaclari {
  final Map<String, int> yorum = {};
  final Map<String, int> kaydetme = {};

  _AkisSayaclari() {
    Map<String, GonderiYorumu> yorumlar = {for (GonderiYorumu y in gonderiYorumlari) y.id: y};
    for (GonderiYorumu y in gonderiYorumlari) {
      if (y.durum != gonderiAktif) continue;
      // Üst yorumu silinen cevap sayılmaz (_yorumGorunur ile aynı kural)
      if (y.ustYorumId != null && yorumlar[y.ustYorumId]?.durum != gonderiAktif) continue;
      yorum[y.gonderiId] = (yorum[y.gonderiId] ?? 0) + 1;
    }
    for (List<String> liste in kaydedilenler.values) {
      for (String id in liste.toSet()) {
        kaydetme[id] = (kaydetme[id] ?? 0) + 1;
      }
    }
  }
}

// Sekmenin gönderileri, sıralı ve görünürlük süzgecinden geçmiş
List<MapEntry<Gonderi, double>> _siraliGonderiler(
  String sekme,
  Kullanici kisi,
  String arama,
  DateTime simdi,
) {
  Universite? benimUniversitem = kullaniciUniversitesi(kisi);
  _IzleyenBilgisi izleyen = _IzleyenBilgisi(kisi);
  Set<String> takipEdilen = izleyen.takipEdilen;
  DateTime haftaOnce = simdi.subtract(const Duration(days: 7));
  List<MapEntry<Gonderi, double>> sonuc = [];
  _AkisSayaclari? sayac; // yalnızca puan gereken sekmelerde hesaplanır

  for (Gonderi gonderi in gonderiler) {
    // Grup gönderileri genel akışta çıkmaz; yalnızca grup sayfasında listelenir
    if (gonderi.grupNo != null) continue;
    if (!gonderiGorunurMu(gonderi, kisi) || gonderi.durum != gonderiAktif) continue;
    if (arama.trim().isNotEmpty && !_aramayaUyuyor(gonderi, arama)) continue;
    bool kendiUniversitem = benimUniversitem?.id == gonderi.universiteId;

    double? puan = switch (sekme) {
      akisUniversitem => kendiUniversitem ? 0 : null,
      akisTakip => takipEdilen.contains(gonderi.yazarEposta) ? 0 : null,
      // Başka üniversitelerin herkese açık gönderileri
      akisYakinKampusler => !kendiUniversitem && gonderi.gorunurluk == gorunurlukHerkes ? 0 : null,
      akisPopuler => gonderi.olusturma.isAfter(haftaOnce)
          ? (gonderi.begeniSayisi + 2 * ((sayac ??= _AkisSayaclari()).yorum[gonderi.id] ?? 0))
              .toDouble()
          : null,
      akisEnYeniler => 0,
      _ => _puan(
          gonderi,
          simdi,
          yorum: (sayac ??= _AkisSayaclari()).yorum[gonderi.id] ?? 0,
          kaydetme: sayac.kaydetme[gonderi.id] ?? 0,
          izleyen: izleyen,
        ), // Sana Özel
    };
    if (puan != null) sonuc.add(MapEntry(gonderi, puan));
  }

  // Puan, sonra zaman, sonra numara (büyükten küçüğe): sıralama her zaman kesindir
  sonuc.sort((a, b) {
    int puanFarki = b.value.compareTo(a.value);
    if (puanFarki != 0) return puanFarki;
    int zamanFarki = b.key.olusturma.compareTo(a.key.olusturma);
    return zamanFarki != 0 ? zamanFarki : b.key.no.compareTo(a.key.no);
  });
  return sonuc;
}

bool _aramayaUyuyor(Gonderi gonderi, String arama) {
  // Anonim gönderide yazar adı yoktur; takma ada göre aranabilir
  String yazarAdi = gonderi.anonim
      ? gonderi.anonimKimlik!.takmaAd
      : gonderiYazari(gonderi.yazarEposta)?.adSoyad ?? '';
  String aranan = arama.trim();
  if (aranan.startsWith('#')) {
    return gonderi.hashtagler.contains(turkceKucukHarf(aranan.substring(1)));
  }
  return aramayaUyuyorMu(gonderi.metin, aranan) ||
      aramayaUyuyorMu(yazarAdi, aranan) ||
      gonderi.hashtagler.contains(turkceKucukHarf(aranan));
}

// Akışın bir sayfasını getirir. `imlec` bir önceki sayfanın `sonraki` değeridir;
// verilmezse ilk sayfa gelir. Tüm gönderiler tek seferde istemciye verilmez.
GonderiSayfasi gonderiAkisi(
  String sekme, {
  GonderiImleci? imlec,
  int adet = gonderiSayfaBoyutu,
  String arama = '',
  Kullanici? izleyen,
}) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null) return const GonderiSayfasi([], null);
  DateTime hesapZamani = imlec?.hesapZamani ?? gonderiSaati();
  List<MapEntry<Gonderi, double>> sirali = _siraliGonderiler(sekme, kisi, arama, hesapZamani);

  if (imlec != null) {
    // İmlecin arkasındakiler: puanı düşük, ya da eşitse daha eski/küçük numaralı
    sirali = sirali.where((e) {
      int puanFarki = e.value.compareTo(imlec.puan);
      if (puanFarki != 0) return puanFarki < 0;
      int zamanFarki = e.key.olusturma.compareTo(imlec.zaman);
      return zamanFarki != 0 ? zamanFarki < 0 : e.key.no < imlec.no;
    }).toList();
  }

  List<MapEntry<Gonderi, double>> sayfa = sirali.take(adet).toList();
  GonderiImleci? sonraki;
  if (sirali.length > adet && sayfa.isNotEmpty) {
    MapEntry<Gonderi, double> son = sayfa.last;
    sonraki = GonderiImleci(
      puan: son.value,
      zaman: son.key.olusturma,
      no: son.key.no,
      hesapZamani: hesapZamani,
    );
  }
  return GonderiSayfasi([for (MapEntry<Gonderi, double> e in sayfa) e.key], sonraki);
}

// ---------------- PAYLAŞMA, DÜZENLEME, SİLME ----------------

List<String> _metniDenetle(GonderiBilgisi bilgi) {
  String metin = bilgi.metin.trim();
  if (metin.isEmpty && bilgi.medya.isEmpty) {
    throw const YetkiHatasi('Gönderi boş olamaz. Bir şeyler yaz ya da fotoğraf ekle.');
  }
  if (metin.length > enFazlaGonderiUzunlugu) {
    throw const YetkiHatasi('Gönderi en fazla $enFazlaGonderiUzunlugu karakter olabilir.');
  }
  if (bilgi.medya.length > enFazlaMedya) {
    throw const YetkiHatasi('En fazla $enFazlaMedya fotoğraf ekleyebilirsin.');
  }
  if (!gonderiKategorileri.contains(bilgi.kategori)) {
    throw const YetkiHatasi('Geçerli bir kategori seç.');
  }
  if (bilgi.gorunurluk != gorunurlukUniversite && bilgi.gorunurluk != gorunurlukHerkes) {
    throw const YetkiHatasi('Geçerli bir görünürlük seç.');
  }
  List<String> etiketler = hashtagleriBul(metin);
  if (etiketler.length > enFazlaHashtag) {
    throw const YetkiHatasi('En fazla $enFazlaHashtag etiket kullanabilirsin.');
  }
  return etiketler;
}

Gonderi gonderiPaylas(GonderiBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi(
      'Üniversite yönetimi hesabıyla kişisel gönderi paylaşılamaz. Resmî duyuru yayımlayabilirsin.',
    );
  }
  Universite? universite = kullaniciUniversitesi(kisi);
  if (universite == null) {
    throw const YetkiHatasi('Gönderi paylaşmak için önce üniversiteni doğrulamalısın.');
  }
  _metniDenetle(bilgi);
  int? grupNo = bilgi.grupNo;
  if (grupNo != null) {
    // Grup gönderisi: anonim olamaz; üyelik, rol ve grubun açık olması burada denetlenir
    if (bilgi.anonim) throw const YetkiHatasi('Grup gönderileri anonim paylaşılamaz.');
    grupYazmaYetkisiniDenetle(grupNo, kisi, duyuru: bilgi.grupDuyurusu);
    if (grupBul(grupNo)?.universiteId != universite.id) {
      throw const YetkiHatasi('Bu grup başka bir üniversiteye ait.');
    }
  } else if (bilgi.grupDuyurusu) {
    throw const YetkiHatasi('Duyuru yalnızca bir grupta yayımlanabilir.');
  }

  // Spam koruması: günlük sınır ve aynı gönderiyi art arda paylaşmayı engelleme.
  // Anonim gönderiler de sahibinin sınırına sayılır (kısıtlı kayıt üzerinden).
  DateTime simdi = gonderiSaati();
  Iterable<Gonderi> benimkiler = gonderiler.where((g) => _gercekSahip(g) == kisi.eposta);
  if (bilgi.anonim) _anonimPaylasimiDenetle(bilgi, kisi, simdi, benimkiler);
  if (benimkiler.where((g) => _ayniGun(g.olusturma, simdi)).length >= gunlukGonderiSiniri) {
    throw const YetkiHatasi('Bugünlük en fazla $gunlukGonderiSiniri gönderi paylaşabilirsin.');
  }
  String normal = turkceKucukHarf(bilgi.metin.trim());
  bool tekrar = normal.isNotEmpty &&
      benimkiler.any(
        (g) =>
            turkceKucukHarf(g.metin.trim()) == normal &&
            simdi.difference(g.olusturma) < ayniGonderiBeklemesi,
      );
  if (tekrar) throw const YetkiHatasi('Aynı gönderiyi kısa süre içinde tekrar paylaşamazsın.');

  // Anonimlik kararı SUNUCUDA verilir: takma kimliği sistem üretir, görünürlüğü
  // "üniversite" olarak sistem sabitler; istemcinin gönderdiği değerler yok sayılır.
  AnonimKimlik? kimlik = bilgi.anonim ? anonimKimlikUret() : null;
  Gonderi gonderi = Gonderi(
    no: _yeniGonderiNo(),
    yazarEposta: bilgi.anonim ? '' : kisi.eposta,
    anonimKimlik: kimlik,
    universiteId: universite.id,
    metin: bilgi.metin.trim(),
    medya: [...bilgi.medya],
    kategori: bilgi.kategori,
    gorunurluk: bilgi.anonim || grupNo != null ? gorunurlukUniversite : bilgi.gorunurluk,
    olusturma: simdi,
    grupNo: grupNo,
    grupDuyurusu: grupNo != null && bilgi.grupDuyurusu,
  );
  if (bilgi.anonim) anonimSahipKaydet(gonderi.id, kisi.eposta);
  gonderiler.insert(0, gonderi);
  akisiYenile();
  if (gonderi.grupDuyurusu) grupDuyurusunuBildir(grupBul(grupNo!)!, kisi, gonderi.id);
  return gonderi;
}

// Anonim paylaşımın ek kuralları: yasak, fotoğraf yok, kimlik ifşası ve hakaret denetimi,
// günlük sınır ve iki anonim gönderi arasında bekleme süresi.
void _anonimPaylasimiDenetle(
  GonderiBilgisi bilgi,
  Kullanici kisi,
  DateTime simdi,
  Iterable<Gonderi> benimkiler,
) {
  DateTime? yasakBitisi = anonimYasakBitisi(kisi.eposta, simdi);
  if (yasakBitisi != null) {
    throw YetkiHatasi(
      'Anonim paylaşım hakkın ${yasakBitisi.day} ${aylar[yasakBitisi.month - 1]} '
      'tarihine kadar kapatıldı.',
    );
  }
  if (bilgi.medya.isNotEmpty) {
    throw const YetkiHatasi('Anonim gönderilerde fotoğraf paylaşılamaz.');
  }
  anonimMetniDenetle(bilgi.metin);
  List<Gonderi> anonimlerim = benimkiler.where((g) => g.anonim).toList();
  if (anonimlerim.where((g) => _ayniGun(g.olusturma, simdi)).length >= gunlukAnonimGonderiSiniri) {
    throw const YetkiHatasi(
      'Bugünlük en fazla $gunlukAnonimGonderiSiniri anonim gönderi paylaşabilirsin.',
    );
  }
  for (Gonderi g in anonimlerim) {
    if (simdi.difference(g.olusturma) < anonimGonderiAraligi) {
      throw YetkiHatasi(
        'Anonim gönderiler arasında en az ${anonimGonderiAraligi.inMinutes} dakika beklemelisin.',
      );
    }
  }
}

void gonderiyiDuzenle(Gonderi gonderi, GonderiBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (gonderi.durum == gonderiSilindi) throw const YetkiHatasi('Bu gönderi silinmiş.');
  if (!gonderiSahibiMi(gonderi, kisi)) {
    throw const YetkiHatasi('Yalnızca kendi gönderini düzenleyebilirsin.');
  }
  // Grup gönderisini düzenlemek için hâlâ grubun üyesi olmak gerekir; duyuru bilgisi değişmez
  if (gonderi.grupNo != null) {
    grupYazmaYetkisiniDenetle(gonderi.grupNo!, kisi, duyuru: gonderi.grupDuyurusu);
  }
  if (bilgi.anonim != gonderi.anonim) {
    throw const YetkiHatasi('Anonimlik gönderi paylaşıldıktan sonra değiştirilemez.');
  }
  _metniDenetle(bilgi);
  if (gonderi.anonim) {
    if (bilgi.medya.isNotEmpty) {
      throw const YetkiHatasi('Anonim gönderilerde fotoğraf paylaşılamaz.');
    }
    anonimMetniDenetle(bilgi.metin);
  }
  gonderi
    ..metin = bilgi.metin.trim()
    ..medya = [...bilgi.medya]
    ..kategori = bilgi.kategori
    // Anonim gönderi her zaman "üniversite" görünürlüğünde kalır
    ..gorunurluk =
        gonderi.anonim || gonderi.grupNo != null ? gorunurlukUniversite : bilgi.gorunurluk
    ..guncelleme = gonderiSaati();
  akisiYenile();
}

// Yazar kendi gönderisini, yönetim herhangi bir gönderiyi kaldırabilir (iz kalır: durum silindi)
void gonderiyiSil(Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  bool yazar = gonderiSahibiMi(gonderi, kisi);
  bool yonetim = kisi.rol == rolAdmin;
  // Grup sahibi her gönderiyi, moderatör yalnızca üyelerin gönderilerini kaldırabilir
  bool grupYoneticisi = gonderi.grupNo != null &&
      grupIcerigiYonetebilirMi(gonderi.grupNo!, kisi, gonderi.yazarEposta);
  if (!yazar && !yonetim && !grupYoneticisi) {
    yonetimIslemiKaydet(alanGonderiModerasyonu, kisi, islemYetkisizDeneme, gonderi.id);
    throw const YetkiHatasi('Yalnızca kendi gönderini silebilirsin.');
  }
  if (gonderi.durum == gonderiSilindi) return;
  gonderi.durum = gonderiSilindi;
  akisiYenile();
  if (!yazar && grupYoneticisi && !yonetim) {
    yonetimIslemiKaydet(
      alanGrupModerasyonu,
      kisi,
      islemGrupGonderisiKaldirildi,
      '${grupBul(gonderi.grupNo!)?.ad ?? '-'} · ${gonderi.id}',
    );
  } else if (!yazar) {
    yonetimIslemiKaydet(
      alanGonderiModerasyonu,
      kisi,
      islemGonderiKaldirildi,
      // Anonim gönderide kayıt da sahibi ele vermez
      gonderi.anonim
          ? '${gonderi.id} · anonim gönderi'
          : '${gonderiYazari(gonderi.yazarEposta)?.adSoyad ?? '-'} · ${gonderi.id}',
    );
  }
}

// Yeterli şikâyet gelen gönderi inceleme bitene kadar akıştan çıkar
void gonderiyiIncelemeyeAl(Gonderi gonderi) {
  if (gonderi.durum != gonderiAktif) return;
  gonderi.durum = gonderiGizli;
  akisiYenile();
  gonderiGizlenmesiniKaydet(gonderi.id);
}

void gonderiGizlenmesiniKaydet(String gonderiId) => yonetimIslemiKaydet(
      alanGonderiModerasyonu,
      null,
      islemGonderiGizlendi,
      '$gonderiId · $gizlemeSikayetSayisi şikâyet',
    );

// Yönetim incelemeden sonra gönderiyi yeniden yayına alır
void gizliGonderiyiGeriAc(Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (kisi.rol != rolAdmin) {
    yonetimIslemiKaydet(alanGonderiModerasyonu, kisi, islemYetkisizDeneme, gonderi.id);
    throw const YetkiHatasi('Bu işlemi yalnızca üniversite yönetimi yapabilir.');
  }
  if (gonderi.durum != gonderiGizli) throw const YetkiHatasi('Bu gönderi incelemede değil.');
  gonderi.durum = gonderiAktif;
  akisiYenile();
  yonetimIslemiKaydet(alanGonderiModerasyonu, kisi, islemGonderiGeriAcildi, gonderi.id);
}

// ---------------- BEĞENİ VE KAYDETME ----------------

void _etkilesimKontrol(Gonderi gonderi, Kullanici kisi) {
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabı gönderilerle etkileşime giremez.');
  }
  if (!gonderiGorunurMu(gonderi, kisi) || gonderi.durum != gonderiAktif) {
    throw const YetkiHatasi('Bu gönderiye ulaşamıyorsun.');
  }
  // Grup gönderisine beğeni, yorum ve kaydetme yalnızca grubun üyelerine açıktır
  if (gonderi.grupNo != null) grupEtkilesimYetkisiniDenetle(gonderi.grupNo!, kisi);
}

bool begendiMi(Gonderi gonderi, [Kullanici? kisi]) {
  Kullanici? izleyen = kisi ?? aktifKullanici;
  return izleyen != null && gonderi.begenenler.contains(izleyen.eposta);
}

// Beğenir ya da beğeniyi geri alır; sonucu (artık beğeniyor mu) döndürür.
// Aynı kişi aynı gönderiyi iki kez beğenemez: küme tekrarı kabul etmez.
bool begeniyiDegistir(Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  _etkilesimKontrol(gonderi, kisi);
  // Sahibin kendi anonim gönderisini beğenmesi, beğenenler listesinde sahibi aday gösterirdi
  if (gonderi.anonim && gonderiSahibiMi(gonderi, kisi)) {
    throw const YetkiHatasi('Kendi anonim gönderini beğenemezsin.');
  }
  String sahip = _gercekSahip(gonderi);
  String kaynak = 'begeni:${gonderi.id}:${kisi.eposta}';
  if (gonderi.begenenler.remove(kisi.eposta)) {
    okunmamisBildirimiGeriAl(kaynak, sahip);
    return false;
  }
  gonderi.begenenler.add(kisi.eposta);
  if (_gorebilir(gonderi, sahip)) {
    bildirimGonder(
      alici: sahip,
      olay: olayBegeni,
      baslik: 'Gönderin beğenildi',
      aciklama: gonderi.anonim
          ? '${kisi.adSoyad} anonim gönderini beğendi'
          : '${kisi.adSoyad} gönderini beğendi',
      ikon: Icons.favorite_border,
      kaynak: kaynak,
      yapan: kisi.eposta,
    );
  }
  return true;
}

// Bildirim alıcısı içeriği hâlâ görebiliyor mu? (gruptan çıkan, engellenen… bildirim almaz)
bool _gorebilir(Gonderi gonderi, String eposta) {
  if (eposta.isEmpty) return false;
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return gonderiGorunurMu(gonderi, k);
  }
  return false;
}

// Yorum ve yanıt bildirimleri: yanıtlanan yorumun sahibine "yanıt", gönderinin sahibine
// "yorum" gider; aynı kişiye ikisi birden gitmez. Anonim yazarın adı açıklanmaz.
void _yorumBildirimleri(
    Gonderi gonderi, GonderiYorumu yorum, Kullanici yazan, GonderiYorumu? ust, bool gizliYazar) {
  // Bildirimin göndereni alıcıya görünür: anonim yazar göndermez, alıcının uygulaması
  // yanıtı görünce kendisi oluşturur (anonimBildirimleriTamamla)
  if (gizliYazar && genelNumara) return;
  String ad = gizliYazar ? 'Gönderinin yazarı' : yazan.adSoyad;
  String? yanitlanan;
  if (ust != null) {
    String hedef = _gercekYorumSahibi(ust);
    if (_gorebilir(gonderi, hedef)) {
      yanitlanan = hedef;
      bildirimGonder(
        alici: hedef,
        olay: olayYanit,
        baslik: 'Yorumuna yanıt',
        aciklama: '$ad yorumuna yanıt verdi',
        ikon: Icons.reply,
        kaynak: 'yanit:${yorum.id}:$hedef',
        yapan: yazan.eposta,
      );
    }
  }
  String sahip = _gercekSahip(gonderi);
  if (sahip != yanitlanan && _gorebilir(gonderi, sahip)) {
    bildirimGonder(
      alici: sahip,
      olay: olayYorum,
      baslik: 'Yeni yorum',
      aciklama: '$ad gönderine yorum yaptı',
      ikon: Icons.chat_bubble_outline,
      kaynak: 'yorum:${yorum.id}:$sahip',
      yapan: yazan.eposta,
    );
  }
}

bool kaydettiMi(Gonderi gonderi, [Kullanici? kisi]) {
  Kullanici? izleyen = kisi ?? aktifKullanici;
  return izleyen != null && (kaydedilenler[izleyen.eposta]?.contains(gonderi.id) ?? false);
}

int gonderiKaydedilmeSayisi(Gonderi gonderi) =>
    kaydedilenler.values.where((liste) => liste.contains(gonderi.id)).length;

bool kaydetmeyiDegistir(Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  List<String> liste = kaydedilenler.putIfAbsent(kisi.eposta, () => []);
  if (liste.remove(gonderi.id)) return false;
  _etkilesimKontrol(gonderi, kisi);
  liste.insert(0, gonderi.id);
  return true;
}

// Kaydettiklerim: hâlâ görebildiğin gönderiler, en son kaydedilen başta
List<Gonderi> kaydedilenGonderiler([Kullanici? kisi]) {
  Kullanici? izleyen = kisi ?? aktifKullanici;
  if (izleyen == null) return [];
  return [
    for (String id in kaydedilenler[izleyen.eposta] ?? const <String>[])
      if (gonderiBul(id) case Gonderi g
          when gonderiGorunurMu(g, izleyen) && g.durum == gonderiAktif)
        g,
  ];
}

// ---------------- YORUMLAR ----------------

bool _yorumGorunur(GonderiYorumu yorum) {
  if (yorum.durum != gonderiAktif) return false;
  if (yorum.ustYorumId == null) return true;
  GonderiYorumu? ust = yorumBul(yorum.ustYorumId!);
  return ust != null && ust.durum == gonderiAktif; // üst yorum silinince cevaplar da gizlenir
}

GonderiYorumu? yorumBul(String id) {
  for (GonderiYorumu yorum in gonderiYorumlari) {
    if (yorum.id == id) return yorum;
  }
  return null;
}

int gonderiYorumSayisi(Gonderi gonderi) =>
    gonderiYorumlari.where((y) => y.gonderiId == gonderi.id && _yorumGorunur(y)).length;

// Ana yorumlar eskiden yeniye; engelleme olan kişilerin yorumları gizlenir
List<GonderiYorumu> gonderiAnaYorumlari(Gonderi gonderi, [Kullanici? izleyen]) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  return [
    for (GonderiYorumu y in gonderiYorumlari)
      if (y.gonderiId == gonderi.id &&
          y.ustYorumId == null &&
          _yorumGorunur(y) &&
          (kisi == null || !_yorumEngelli(kisi, y)))
        y,
  ]..sort((a, b) => a.zaman.compareTo(b.zaman));
}

List<GonderiYorumu> yorumCevaplari(GonderiYorumu ust, [Kullanici? izleyen]) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  return [
    for (GonderiYorumu y in gonderiYorumlari)
      if (y.ustYorumId == ust.id && _yorumGorunur(y) && (kisi == null || !_yorumEngelli(kisi, y)))
        y,
  ]..sort((a, b) => a.zaman.compareTo(b.zaman));
}

GonderiYorumu yorumYap(Gonderi gonderi, String metin,
    {GonderiYorumu? cevaplanan, Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  _etkilesimKontrol(gonderi, kisi);
  if (kullaniciUniversitesi(kisi) == null) {
    throw const YetkiHatasi('Yorum yapmak için önce üniversiteni doğrulamalısın.');
  }
  String temiz = metin.trim();
  if (temiz.isEmpty) throw const YetkiHatasi('Yorum boş olamaz.');
  if (temiz.length > enFazlaYorumUzunlugu) {
    throw const YetkiHatasi('Yorum en fazla $enFazlaYorumUzunlugu karakter olabilir.');
  }
  // Anonim gönderinin sahibi kendi gönderisine yazarsa kimliği gizlenir ve içerik
  // anonim içerik kurallarına (kimlik ifşası, hakaret denetimi) tabi olur.
  bool sahipYorumu = gonderi.anonim && gonderiSahibiMi(gonderi, kisi);
  if (sahipYorumu) anonimMetniDenetle(temiz);

  // Cevap verilen yorum bu gönderiye ait ve görünür olmalı; cevaba cevap ana yoruma bağlanır
  GonderiYorumu? ust = cevaplanan;
  if (ust != null) {
    if (ust.gonderiId != gonderi.id || !_yorumGorunur(ust)) {
      throw const YetkiHatasi('Cevap verdiğin yorum artık yok.');
    }
    if (_yorumEngelli(kisi, ust)) {
      throw const YetkiHatasi('Bu kullanıcıya cevap veremezsin.');
    }
    if (ust.ustYorumId != null) ust = yorumBul(ust.ustYorumId!);
  }

  DateTime simdi = gonderiSaati();
  int bugunku = gonderiYorumlari
      .where((y) => _gercekYorumSahibi(y) == kisi.eposta && _ayniGun(y.zaman, simdi))
      .length;
  if (bugunku >= gunlukYorumSiniri) {
    throw const YetkiHatasi('Bugünlük en fazla $gunlukYorumSiniri yorum yapabilirsin.');
  }

  GonderiYorumu yorum = GonderiYorumu(
    no: _yeniYorumNo(),
    gonderiId: gonderi.id,
    yazarEposta: sahipYorumu ? '' : kisi.eposta,
    anonimKimlik: sahipYorumu ? gonderi.anonimKimlik : null,
    metin: temiz,
    zaman: simdi,
    ustYorumId: ust?.id,
  );
  if (sahipYorumu) anonimSahipKaydet(yorum.id, kisi.eposta);
  gonderiYorumlari.add(yorum);
  _yorumBildirimleri(gonderi, yorum, kisi, ust, sahipYorumu);
  return yorum;
}

// Yorumu yazarı, gönderinin sahibi ya da yönetim kaldırabilir
bool yorumuKaldirabilirMi(GonderiYorumu yorum, [Kullanici? kisi]) {
  Kullanici? izleyen = kisi ?? aktifKullanici;
  if (izleyen == null) return false;
  if (izleyen.rol == rolAdmin || yorumSahibiMi(yorum, izleyen)) return true;
  Gonderi? gonderi = gonderiBul(yorum.gonderiId);
  if (gonderi != null &&
      gonderi.grupNo != null &&
      grupIcerigiYonetebilirMi(gonderi.grupNo!, izleyen, yorum.yazarEposta)) {
    return true;
  }
  return gonderi != null && gonderiSahibiMi(gonderi, izleyen);
}

void yorumuSil(GonderiYorumu yorum, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  if (!yorumuKaldirabilirMi(yorum, kisi)) {
    throw const YetkiHatasi('Bu yorumu kaldırma yetkin yok.');
  }
  if (yorum.durum == gonderiSilindi) return;
  yorum.durum = gonderiSilindi;
  if (kisi.rol == rolAdmin && !yorumSahibiMi(yorum, kisi)) {
    yonetimIslemiKaydet(alanGonderiModerasyonu, kisi, islemGonderiYorumuKaldirildi, yorum.id);
  }
}
