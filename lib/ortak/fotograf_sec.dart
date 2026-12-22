import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_p_hikayeler/hikaye_bilesenleri.dart';
import 'fotograf.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';

// FOTOĞRAF SEÇME — bütün modüller fotoğrafı buradan alır: kamera, galeri ya da örnek fotoğraflar

const String fotografKaldirildi = ''; // fotografSec: kişi "Fotoğrafı kaldır" dedi

// Kamerayı / galeriyi açar. Vazgeçilirse null. Testler kamera olmadan çalışsın diye değiştirilebilir.
Future<Uint8List?> Function({required bool kamera}) fotografAl = _telefondanAl;

Future<Uint8List?> _telefondanAl({required bool kamera}) async {
  XFile? dosya = await ImagePicker().pickImage(
    source: kamera ? ImageSource.camera : ImageSource.gallery,
    maxWidth: 1080,
    maxHeight: 1080,
    imageQuality: 72,
    requestFullMetadata: false,
  );
  return dosya?.readAsBytes();
}

// Seçenekleri gösterir, seçileni yükler ve adresini döndürür. Vazgeçilirse ya da yüklenemezse
// null. [kisiler]: fotoğrafı yalnızca bu kişiler (e-posta) görebilir.
Future<String?> fotografSec(
  BuildContext context, {
  String baslik = 'Fotoğraf ekle',
  List<String>? kisiler,
  bool kaldirilabilir = false,
}) async {
  String? secim = await altPencere<String>(
    context,
    baslik: baslik,
    icerik: (pencere, yenile) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfilSatiri(
          ikon: Icons.photo_camera_outlined,
          baslik: 'Kamerayla çek',
          tiklandi: () => Navigator.pop(pencere, 'kamera'),
        ),
        ProfilSatiri(
          ikon: Icons.photo_library_outlined,
          baslik: 'Galeriden seç',
          tiklandi: () => Navigator.pop(pencere, 'galeri'),
        ),
        ProfilSatiri(
          ikon: Icons.collections_outlined,
          baslik: 'Örnek fotoğraflar',
          tiklandi: () => Navigator.pop(pencere, 'ornek'),
        ),
        if (kaldirilabilir)
          ProfilSatiri(
            ikon: Icons.delete_outline,
            baslik: 'Fotoğrafı kaldır',
            tiklandi: () => Navigator.pop(pencere, 'kaldir'),
          ),
      ],
    ),
  );
  if (secim == null || !context.mounted) return null;
  if (secim == 'kaldir') return fotografKaldirildi;
  if (secim == 'ornek') return ornekGaleridenSec(context);
  return fotografAlVeYukle(context, kamera: secim == 'kamera', kisiler: kisiler);
}

Future<String?> fotografAlVeYukle(
  BuildContext context, {
  required bool kamera,
  List<String>? kisiler,
}) async {
  Uint8List? ham;
  try {
    ham = await fotografAl(kamera: kamera);
  } on PlatformException catch (h) {
    debugPrint('Fotoğraf alınamadı: ${h.code}');
    if (context.mounted) {
      mesajGoster(
        context,
        kamera
            ? 'Kamera açılamadı. Telefonun ayarlarından kamera iznini kontrol et'
            : 'Galeri açılamadı. Telefonun ayarlarından fotoğraf iznini kontrol et',
      );
    }
    return null;
  }
  if (ham == null || !context.mounted) return null;

  // Yüklenirken ekrana dokunulmasın
  NavigatorState gezgin = Navigator.of(context, rootNavigator: true);
  DialogRoute<void> bekleme = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: Renkler.zemin,
          borderRadius: BorderRadius.circular(Olculer.kartKose),
          child: Padding(
            padding: const EdgeInsets.all(Olculer.boslukXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: Olculer.boslukL),
                Text('Fotoğraf yükleniyor', style: YaziStilleri.etiket),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  gezgin.push(bekleme);
  try {
    return await fotografYukle(ham, kisiler: kisiler);
  } on FotografHatasi catch (h) {
    if (context.mounted) mesajGoster(context, h.mesaj);
    return null;
  } finally {
    if (bekleme.isActive) gezgin.removeRoute(bekleme);
  }
}
