import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_baglantisi.dart';
import 'tema.dart';
import 'veri/belge_araclari.dart';
import 'veri/esitleme.dart';

// FOTOĞRAFLAR — kameradan ya da galeriden gelen gerçek fotoğraflar
//
// Fotoğraf küçültülüp fotograflar/{id} belgesine yazılır (Firestore'un ücretsiz planı; belge
// sınırı 1 MB). Gönderi, mesaj, profil... belgelerinde yalnızca adresi durur:
//   'foto:<id>'        yüklenen fotoğraf
//   'assets/...'       uygulamadaki hazır görsel
//   'Kamera'/'Galeri'  eski kayıtlar: fotoğrafı yok, yerine simge gösterilir
// Mesaj fotoğrafının belgesinde sohbetin iki kişisi de yazar; başkası okuyamaz.

const String koleksiyonFotograflar = 'fotograflar';
const String _onEk = 'foto:';
const int fotografEnFazlaBoyut = 900 * 1000; // bayt; firestore.rules ile aynı
const Duration _yuklemeSuresi = Duration(seconds: 45);

class FotografHatasi implements Exception {
  final String mesaj;
  const FotografHatasi(this.mesaj);
}

final RegExp _adres = RegExp(r'^foto:[A-Za-z0-9]{20}$'); // firestore.rules ile aynı
bool yuklenenFotografMi(String? yol) => yol != null && _adres.hasMatch(yol);

// Ekranda gerçekten gösterilebilecek bir görsel mi? ('Kamera' gibi eski kayıtlar değildir)
bool gorselGosterilirMi(String? yol) =>
    yuklenenFotografMi(yol) || (yol?.startsWith('assets/') ?? false);

// ---------------- SAKLAMA ----------------

final Map<String, Uint8List> _ornekFotograflar = {}; // Firebase bağlı değilken bellekte durur
int _ornekNo = 0;

// Fotoğrafı yükler, adresini döndürür. [kisiler] verilirse (e-posta) yalnızca onlar görebilir.
Future<String> fotografYukle(Uint8List ham, {List<String>? kisiler}) async {
  Uint8List veri = await fotografHazirla(ham);
  if (!firebaseHazir) {
    String yol = '$_onEk${'ornek${++_ornekNo}'.padRight(20, '0')}';
    _ornekFotograflar[yol] = veri;
    return yol;
  }
  String? uid = Esitleyici.oturum?.uid;
  if (uid == null) throw const FotografHatasi('Fotoğraf yüklemek için giriş yap');
  DocumentReference<Belge> belge =
      FirebaseFirestore.instance.collection(koleksiyonFotograflar).doc();
  try {
    await belge.set({
      'sahip': uid,
      'veri': Blob(veri),
      if (kisiler != null) 'kisiler': kimlikler(kisiler),
      'olusturma': FieldValue.serverTimestamp(),
    }).timeout(_yuklemeSuresi);
  } on TimeoutException {
    throw const FotografHatasi('Fotoğraf yüklenemedi. İnternet bağlantını kontrol et');
  } on FirebaseException catch (h) {
    debugPrint('Fotoğraf yüklenemedi: ${h.code}');
    throw const FotografHatasi('Fotoğraf yüklenemedi. Biraz sonra tekrar dene');
  }
  return '$_onEk${belge.id}';
}

Future<Uint8List> fotografOku(String yol) async {
  if (!firebaseHazir) {
    Uint8List? veri = _ornekFotograflar[yol];
    if (veri == null) throw const FotografHatasi('Fotoğraf bulunamadı');
    return veri;
  }
  DocumentReference<Belge> belge =
      FirebaseFirestore.instance.collection(koleksiyonFotograflar).doc(yol.substring(_onEk.length));
  // Fotoğraf değişmez: bu cihazda varsa yeniden indirilmez
  Belge? v;
  try {
    v = (await belge.get(const GetOptions(source: Source.cache))).data();
  } on FirebaseException {
    v = null;
  }
  v ??= (await belge.get()).data();
  if (v?['veri'] case Blob b) return b.bytes;
  throw const FotografHatasi('Fotoğraf bulunamadı');
}

// Kalıcı silinen içeriğin fotoğrafı da silinir. Silinemezse içerik yine de silinmiş sayılır.
void fotografSil(String? yol) {
  if (!yuklenenFotografMi(yol)) return;
  _ornekFotograflar.remove(yol);
  if (!firebaseHazir) return;
  unawaited(FirebaseFirestore.instance
      .collection(koleksiyonFotograflar)
      .doc(yol!.substring(_onEk.length))
      .delete()
      .catchError((Object h) => debugPrint('Fotoğraf silinemedi: $h')));
}

// ---------------- YÜKLEMEYE HAZIRLIK ----------------

// Konum gibi gizli bilgileri siler ve boyutu sınıra indirir
Future<Uint8List> fotografHazirla(Uint8List ham) async {
  Uint8List? temiz = gizliBilgileriSil(ham);
  if (temiz != null && temiz.length <= fotografEnFazlaBoyut) return temiz;
  // JPEG değil (ör. ekran görüntüsü) ya da çok büyük: yeniden çizilir, gerekirse küçültülür
  try {
    for (int kenar in const [1080, 800, 600, 420, 300]) {
      Uint8List png = await _yenidenCiz(ham, kenar);
      if (png.length <= fotografEnFazlaBoyut) return png;
    }
  } catch (h) {
    debugPrint('Fotoğraf açılamadı: $h');
    throw const FotografHatasi('Bu fotoğraf açılamadı. Başka bir fotoğraf seç');
  }
  throw const FotografHatasi('Bu fotoğraf çok büyük. Başka bir fotoğraf seç');
}

Future<Uint8List> _yenidenCiz(Uint8List ham, int enUzunKenar) async {
  ui.ImmutableBuffer tampon = await ui.ImmutableBuffer.fromUint8List(ham);
  ui.Codec cozucu = await ui.instantiateImageCodecWithSize(
    tampon,
    getTargetSize: (en, boy) {
      double oran = math.min(1, enUzunKenar / math.max(en, boy));
      return ui.TargetImageSize(
        width: math.max(1, (en * oran).round()),
        height: math.max(1, (boy * oran).round()),
      );
    },
  );
  ui.Image resim = (await cozucu.getNextFrame()).image;
  ByteData? png = await resim.toByteData(format: ui.ImageByteFormat.png);
  resim.dispose();
  cozucu.dispose();
  return png!.buffer.asUint8List();
}

// Telefonlar fotoğrafın içine çekildiği konumu ve cihaz bilgisini yazar. JPEG'den bunları
// siler; yalnızca fotoğrafın hangi yöne döndürüleceği kalır. JPEG değilse ya da yapısı
// bozuksa null döner.
Uint8List? gizliBilgileriSil(Uint8List v) {
  if (v.length < 4 || v[0] != 0xFF || v[1] != 0xD8) return null;
  BytesBuilder govde = BytesBuilder();
  int yon = 1;
  int i = 2;
  bool bitti = false;
  while (!bitti) {
    if (i + 4 > v.length) {
      if (i + 2 == v.length && v[i] == 0xFF && v[i + 1] == 0xD9) break;
      return null;
    }
    if (v[i] != 0xFF) return null;
    int im = v[i + 1];
    if (im == 0xFF) {
      i++; // dolgu baytı
      continue;
    }
    if (im == 0xD9) break;
    int son = i + 2 + ((v[i + 2] << 8) | v[i + 3]);
    if (son < i + 4 || son > v.length) return null;
    Uint8List parca = Uint8List.sublistView(v, i, son);
    if (im == 0xE1) {
      yon = _exifYonu(parca) ?? yon;
    } else {
      bool ekBilgi = (im >= 0xE2 && im <= 0xEF && im != 0xEE) || im == 0xFE;
      bool renkProfili =
          im == 0xE2 && parca.length > 15 && String.fromCharCodes(parca, 4, 15) == 'ICC_PROFILE';
      if (!ekBilgi || renkProfili) govde.add(parca);
    }
    i = son;
    if (im == 0xDA) {
      // Görüntü verisi: bir sonraki gerçek işarete kadar olduğu gibi
      int bas = i;
      while (i + 1 < v.length &&
          !(v[i] == 0xFF && v[i + 1] != 0 && !(v[i + 1] >= 0xD0 && v[i + 1] <= 0xD7))) {
        i++;
      }
      bitti = i + 1 >= v.length;
      govde.add(Uint8List.sublistView(v, bas, bitti ? v.length : i));
    }
  }
  return (BytesBuilder()
        ..add(const [0xFF, 0xD8])
        ..add(yon == 1 ? const [] : _yonExifi(yon))
        ..add(govde.takeBytes())
        ..add(const [0xFF, 0xD9]))
      .takeBytes();
}

// EXIF'teki yön (1-8); yoksa null
int? _exifYonu(Uint8List p) {
  const int bas = 10; // işaret + boy + "Exif\0\0"
  if (p.length < bas + 8 || String.fromCharCodes(p, 4, 8) != 'Exif') return null;
  ByteData d = ByteData.sublistView(p, bas);
  Endian sira = d.getUint8(0) == 0x49 ? Endian.little : Endian.big;
  int dizin = d.getUint32(4, sira);
  if (dizin + 2 > d.lengthInBytes) return null;
  int adet = d.getUint16(dizin, sira);
  for (int n = 0; n < adet; n++) {
    int yer = dizin + 2 + n * 12;
    if (yer + 12 > d.lengthInBytes) return null;
    if (d.getUint16(yer, sira) == 0x0112) {
      int yon = d.getUint16(yer + 8, sira);
      return yon >= 1 && yon <= 8 ? yon : null;
    }
  }
  return null;
}

List<int> _yonExifi(int yon) => [
      0xFF, 0xE1, 0x00, 0x22, 0x45, 0x78, 0x69, 0x66, 0, 0, // Exif
      0x4D, 0x4D, 0x00, 0x2A, 0, 0, 0, 8, // başlık
      0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, yon, 0, 0, 0, 0, 0, 0, // tek kayıt: yön
    ];

// ---------------- GÖSTERME ----------------

// Adrese göre görsel kaynağı; Image(image: ...) ile kullanılır
ImageProvider<Object> gorselSaglayici(String yol, {int? cozumGenisligi}) =>
    ResizeImage.resizeIfNeeded(
        cozumGenisligi, null, yuklenenFotografMi(yol) ? YuklenenFotograf(yol) : AssetImage(yol));

class YuklenenFotograf extends ImageProvider<YuklenenFotograf> {
  final String yol;
  const YuklenenFotograf(this.yol);

  @override
  Future<YuklenenFotograf> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(YuklenenFotograf key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(codec: _coz(decode), scale: 1);

  Future<ui.Codec> _coz(ImageDecoderCallback decode) async {
    try {
      return await decode(await ui.ImmutableBuffer.fromUint8List(await fotografOku(yol)));
    } catch (_) {
      // Bağlantı gelince yeniden denenebilsin diye hatalı sonuç bellekte tutulmaz
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is YuklenenFotograf && other.yol == yol;

  @override
  int get hashCode => yol.hashCode;
}

// Bulunduğu kutuyu dolduran fotoğraf. Açılamazsa ya da eski kayıtsa yerine simge görünür.
class Fotograf extends StatelessWidget {
  final String yol;
  final BoxFit kaplama;

  const Fotograf({super.key, required this.yol, this.kaplama = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    if (!gorselGosterilirMi(yol)) {
      return _simge(yol == 'Kamera' ? Icons.photo_camera_outlined : Icons.photo_outlined);
    }
    return Image(
      image: gorselSaglayici(yol),
      fit: kaplama,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      frameBuilder: (context, child, kare, hemen) =>
          hemen || kare != null ? child : ColoredBox(color: Renkler.acikGri),
      errorBuilder: (context, hata, iz) => _simge(Icons.broken_image_outlined),
    );
  }

  Widget _simge(IconData ikon) => ColoredBox(
        color: Renkler.acikGri,
        child: Center(child: Icon(ikon, color: Renkler.yaziGrisi)),
      );
}

// Yuvarlak profil fotoğrafı. Fotoğraf yoksa, açılana kadar ya da açılamazsa [yedek] görünür.
class YuvarlakFotograf extends StatelessWidget {
  final String? yol;
  final double boyut;
  final Widget yedek;

  const YuvarlakFotograf({super.key, required this.yol, required this.boyut, required this.yedek});

  @override
  Widget build(BuildContext context) {
    if (!gorselGosterilirMi(yol)) return yedek;
    double piksel = boyut * MediaQuery.devicePixelRatioOf(context);
    return Stack(
      children: [
        yedek,
        Positioned.fill(
          child: ClipOval(
            child: Image(
              image: gorselSaglayici(yol!, cozumGenisligi: math.min((piksel * 2).round(), 1080)),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (context, hata, iz) => const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

// Formlarda seçilen fotoğrafın önizlemesi; gösterilecek fotoğraf yoksa yer kaplamaz
class FotografOnizleme extends StatelessWidget {
  final String? yol;
  final double yukseklik;

  const FotografOnizleme({super.key, required this.yol, this.yukseklik = 140});

  @override
  Widget build(BuildContext context) {
    if (!gorselGosterilirMi(yol)) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Olculer.boslukS),
      child: Semantics(
        image: true,
        label: 'Seçilen fotoğraf',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(height: yukseklik, width: double.infinity, child: Fotograf(yol: yol!)),
        ),
      ),
    );
  }
}

// Fotoğrafı tam ekran açar; iki parmakla yakınlaştırılır
void fotografiBuyut(BuildContext context, String yol) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          leading: const CloseButton(),
        ),
        body: InteractiveViewer(
          maxScale: 5,
          child: Center(child: Image(image: gorselSaglayici(yol), fit: BoxFit.contain)),
        ),
      ),
    ),
  );
}
