// MODÜL J — Anonim içeriklerin KISITLI kayıtları ("sunucu tarafı")
//
// Anonim bir gönderinin ya da yorumun gerçek sahibi, herkese açık gönderi belgesinde
// ASLA tutulmaz (Firestore kuralları bir belgenin alanlarını tek tek gizleyemez).
// Bağlantı yalnızca bu dosyadaki kısıtlı kayıtta durur. Firebase bağlanınca:
//   anonimSahipler/{icerikId}  → { sahip } sahibi kendininkini, admin hepsini okur
//   anonimYasaklar/{uid}       → { bitis } admin yazar, kişi kendininkini okur
//   anonimEngeller/{id}        → { engelleyen, hedef } yalnızca engelleyen okur
// Başkasının içeriğinin sahibi öğrenci cihazına hiç inmez. Bellekteki kopyalar dosyaya özel
// (`_`) değişkenlerdedir; ekranlar yalnızca aşağıdaki fonksiyonlarla sorar.
//
// KURAL: `anonimSahibiniBul` yalnızca kural dosyaları (gonderi_verileri, anonim_islemleri)
// tarafından çağrılır. Ekran dosyaları çağırmaz; bunu bir test denetler.

import 'dart:math';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/veri/numara.dart';
import '../ortak/yardimcilar.dart';

// ---------------- TAKMA KİMLİK ----------------

// Anonim içerikte gerçek isim ve fotoğraf yerine gösterilen sistem kimliği.
// Her gönderi için yeniden ve rastgele üretilir: iki anonim gönderi birbirine bağlanamaz.
class AnonimKimlik {
  final String takmaAd; // örn. "Meraklı Tilki"
  final String avatar; // hayvan simgesi (emoji)

  const AnonimKimlik({required this.takmaAd, required this.avatar});
}

const List<String> _sifatlar = [
  'Meraklı',
  'Sakin',
  'Neşeli',
  'Gizemli',
  'Cesur',
  'Uykucu',
  'Hızlı',
  'Bilge',
];

const List<(String, String)> _hayvanlar = [
  ('Baykuş', '🦉'),
  ('Kedi', '🐱'),
  ('Tilki', '🦊'),
  ('Panda', '🐼'),
  ('Yunus', '🐬'),
  ('Kartal', '🦅'),
  ('Ceylan', '🦌'),
  ('Kaplumbağa', '🐢'),
];

// Testlerde sabit tohumlu bir Random verilebilir
Random anonimRastgele = Random.secure();

AnonimKimlik anonimKimlikUret() {
  (String, String) hayvan = _hayvanlar[anonimRastgele.nextInt(_hayvanlar.length)];
  String sifat = _sifatlar[anonimRastgele.nextInt(_sifatlar.length)];
  return AnonimKimlik(takmaAd: '$sifat ${hayvan.$1}', avatar: hayvan.$2);
}

// ---------------- İÇERİK DENETİMİ ----------------

// Anonimlik kötüye kullanım serbestliği değildir. İki katmanlı denetim:
//  1) Kimlik ifşası: telefon, e-posta, bağlantı, kullanıcı adı paylaşılamaz
//     (hem kişiyi hedef göstermeyi hem de yazarı belli etmeyi önler).
//  2) Hakaret, küfür ve tehdit: temel bir kelime denetimi. Gerçek denetim ileride
//     Cloud Functions tarafında yapılacak; şikâyet ve yönetim incelemesi zaten vardır.
final RegExp _telefonBicimi = RegExp(r'(?:\d[\s.\-()]*){10,}');
final RegExp _epostaBicimi = RegExp(r'[\w.+\-]+@[\w\-]+\.[\w.\-]+');
final RegExp _baglantiBicimi = RegExp(
  r'(?:https?://|www\.)\S+|\b[\w\-]+\.(?:com|net|org|edu|tr|io)\b',
  caseSensitive: false,
);
final RegExp _kullaniciAdiBicimi = RegExp(r'(?:^|\s)@\w{3,}');

const List<String> _yasakliKokler = [
  'aptal',
  'salak',
  'gerizekal',
  'şerefsiz',
  'namussuz',
  'orospu',
  'piç',
  'siktir',
  'sikeyim',
  'amk',
  'amına',
  'ibne',
  'pezevenk',
  'öldüreceğim',
  'geberesin',
  'gebertece',
];

final RegExp _yasakliBicimi = RegExp(
  '(?:^|[^\\p{L}])(?:${_yasakliKokler.join('|')})',
  unicode: true,
);

void anonimMetniDenetle(String metin) {
  if (_telefonBicimi.hasMatch(metin) ||
      _epostaBicimi.hasMatch(metin) ||
      _baglantiBicimi.hasMatch(metin) ||
      _kullaniciAdiBicimi.hasMatch(metin)) {
    throw const YetkiHatasi(
      'Anonim paylaşımda telefon, e-posta, bağlantı ya da kullanıcı adı yazılamaz.',
    );
  }
  if (_yasakliBicimi.hasMatch(turkceKucukHarf(metin))) {
    throw const YetkiHatasi(
      'Anonim paylaşımlarda hakaret, küfür ve tehdit içeren ifadeler kullanılamaz.',
    );
  }
}

// ---------------- KISITLI KAYITLAR ----------------

// içerik kimliği ('g15' gönderi, 'y9' yorum) → gerçek sahibinin e-postası
final Map<String, String> _sahipler = {};

// e-posta → anonim paylaşım yasağının bitiş zamanı
final Map<String, DateTime> _yasaklar = {};

class AnonimEngelKaydi {
  final int no;
  final String engelleyen;
  final String sahip;
  final AnonimKimlik kimlik;
  final DateTime zaman;

  const AnonimEngelKaydi(this.no, this.engelleyen, this.sahip, this.kimlik, this.zaman);
}

final List<AnonimEngelKaydi> _engeller = [];
int _sonEngelNo = 0;

// Yalnızca veritabanı eşitlemesi (gonderi_esitlemesi.dart) kullanır; ekranlara verilmez
Map<String, String> get anonimSahipKayitlari => _sahipler;
Map<String, DateTime> get anonimYasakKayitlari => _yasaklar;
List<AnonimEngelKaydi> get anonimEngelKayitlari => _engeller;

// Engelin bağlandığı anahtar: sahibi biliniyorsa sahibi, bilinmiyorsa gönderinin kendisi
String anonimEngelAnahtari(String icerikId, String gonderiId) =>
    anonimSahibiniBul(icerikId) ?? 'icerik:$gonderiId';

// ---- sahiplik ----

void anonimSahipKaydet(String icerikId, String eposta) {
  _sahipler[icerikId] = eposta;
}

// Gerçek sahibin e-postası. YALNIZCA kural fonksiyonları çağırır; asla ekrana verilmez.
String? anonimSahibiniBul(String icerikId) => _sahipler[icerikId];

// Bu kişinin anonim olarak yazdığı içeriklerin kimlikleri
List<String> anonimIcerikKimlikleri(String eposta) => [
      for (MapEntry<String, String> kayit in _sahipler.entries)
        if (kayit.value == eposta) kayit.key,
    ];

// Profilde e-posta değişince sahiplik, yasak ve engel kayıtları yeni adrese taşınır
void anonimEpostayiTasi(String eski, String yeni) {
  for (String id in _sahipler.keys.toList()) {
    if (_sahipler[id] == eski) _sahipler[id] = yeni;
  }
  DateTime? yasak = _yasaklar.remove(eski);
  if (yasak != null) _yasaklar[yeni] = yasak;
  List<AnonimEngelKaydi> yeniler = [
    for (AnonimEngelKaydi e in _engeller)
      (e.engelleyen == eski || e.sahip == eski)
          ? AnonimEngelKaydi(
              e.no,
              e.engelleyen == eski ? yeni : e.engelleyen,
              e.sahip == eski ? yeni : e.sahip,
              e.kimlik,
              e.zaman,
            )
          : e,
  ];
  _engeller
    ..clear()
    ..addAll(yeniler);
}

// ---- yasak ----

DateTime? anonimYasakBitisi(String eposta, DateTime simdi) {
  DateTime? bitis = _yasaklar[eposta];
  if (bitis == null) return null;
  if (!bitis.isAfter(simdi)) {
    _yasaklar.remove(eposta);
    return null;
  }
  return bitis;
}

void anonimYasagiKaydet(String eposta, DateTime bitis) {
  _yasaklar[eposta] = bitis;
}

bool anonimYasagiKaldir(String eposta) => _yasaklar.remove(eposta) != null;

// ---- anonim engel ----
// Anonim bir içeriği engelleyen kişi, o sahibin YALNIZCA anonim içeriklerini görmez.
// Tek yönlüdür ve sahibin gerçek hesabını etkilemez: aksi halde gerçek gönderilerin
// kaybolması ya da engellenen kişinin akışının değişmesi kimliği ele verirdi.

// Ekranlara verilen özet: sahibin kimliğini içermez
class AnonimEngelOzeti {
  final int no;
  final AnonimKimlik kimlik; // engellenirken gösterilen takma kimlik
  final DateTime zaman;

  const AnonimEngelOzeti(this.no, this.kimlik, this.zaman);
}

bool anonimEngelVarMi(String izleyen, String? sahip) =>
    sahip != null &&
    sahip.isNotEmpty &&
    _engeller.any((e) => e.engelleyen == izleyen && e.sahip == sahip);

void anonimEngelEkle(String engelleyen, String sahip, AnonimKimlik kimlik, DateTime zaman) {
  if (anonimEngelVarMi(engelleyen, sahip)) return;
  _engeller.add(AnonimEngelKaydi(kayitNo(++_sonEngelNo), engelleyen, sahip, kimlik, zaman));
}

List<AnonimEngelOzeti> anonimEngellerim(String engelleyen) => [
      for (AnonimEngelKaydi e in _engeller)
        if (e.engelleyen == engelleyen) AnonimEngelOzeti(e.no, e.kimlik, e.zaman),
    ];

bool anonimEngeliKaldir(String engelleyen, int no) {
  int onceki = _engeller.length;
  _engeller.removeWhere((e) => e.no == no && e.engelleyen == engelleyen);
  return _engeller.length != onceki;
}

// ---------------- TEST YEDEĞİ ----------------

// Testler kayıtları işlem sonrası eski haline getirebilsin diye anlık görüntü
class AnonimYedek {
  final Map<String, String> _s;
  final Map<String, DateTime> _y;
  final List<AnonimEngelKaydi> _e;

  AnonimYedek._(this._s, this._y, this._e);
}

AnonimYedek anonimKayitlariniYedekle() =>
    AnonimYedek._({..._sahipler}, {..._yasaklar}, [..._engeller]);

void anonimKayitlariniGeriYukle(AnonimYedek yedek) {
  _sahipler
    ..clear()
    ..addAll(yedek._s);
  _yasaklar
    ..clear()
    ..addAll(yedek._y);
  _engeller
    ..clear()
    ..addAll(yedek._e);
}
