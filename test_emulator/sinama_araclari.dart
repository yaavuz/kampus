import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kampus360/ortak/kimlik_servisi.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/veri/esitleme.dart';

// Uçtan uca sınamaların ortak araçları (bkz. esitleme_sinamasi.dart)

final ValueNotifier<List<String>> rapor = ValueNotifier([]);
final List<String> hatalar = []; // uygulamanın bildirdiği okuma/yazma hataları
int gecen = 0, kalan = 0;

void yaz(String satir) {
  rapor.value = [...rapor.value, satir];
  // ignore: avoid_print
  print('SINAMA $satir');
}

void bekle(bool kosul, String ne) {
  if (!kosul) throw 'beklenmedik: $ne';
}

// Canlı veri gelene kadar bekler
Future<void> gelene(bool Function() kosul, String ne) async {
  for (int i = 0; i < 50; i++) {
    if (kosul()) return;
    await Future.delayed(const Duration(milliseconds: 100));
  }
  throw 'gelmedi: $ne';
}

// Zincirleme yazmalara da zaman tanır; yavaşlık kural hatası sanılmasın diye süresi yazılır
Future<void> yazilsin() async {
  Stopwatch sure = Stopwatch()..start();
  await Future.delayed(const Duration(milliseconds: 1200));
  await Esitleyici.simdiYaz();
  if (sure.elapsedMilliseconds > 2500) yaz('YAVAS yazma ${sure.elapsedMilliseconds} ms');
}

Future<Kullanici> giris(String kisi) async {
  await cikisYap();
  String eposta = kisi.contains('@') ? kisi : '$kisi@kampus360.edu.tr';
  KimlikSonucu s = await girisYap(eposta, 'deneme123');
  if (s.kullanici == null) throw 'giriş: ${s.hata}';
  aktifKullanici = s.kullanici;
  return s.kullanici!;
}

Future<void> sina(String ad, Future<void> Function() islem, {bool hataBeklenir = false}) async {
  hatalar.clear();
  try {
    await islem();
    if (!hataBeklenir && hatalar.isNotEmpty) throw hatalar.join(' | ');
    if (hataBeklenir && hatalar.isEmpty) throw 'sunucu reddetmeliydi';
    gecen++;
    yaz('GECTI $ad');
  } catch (h) {
    kalan++;
    yaz('KALDI $ad -> $h');
  }
}
