import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../firebase_options.dart';

// Firebase bağlantısı (proje: kampus360-kbu207)
// Uygulama açılırken bir kez çağrılır. Bağlantı kurulamazsa (internet yok, ayar
// dosyası eksik, desteklenmeyen platform) uygulama çökmez: firebaseHazir false kalır
// ve modüller şimdiki gibi bellekteki örnek verilerle çalışmaya devam eder.
// Modüller veritabanına tek tek taşınırken bu bayrağa bakar.
bool firebaseHazir = false;
String? firebaseHatasi; // bağlantı kurulamadıysa nedeni (geliştirici için)

// Yerel deneme: gerçek veritabanına dokunmadan bu bilgisayardaki emülatörlerle çalışır.
//   firebase emulators:start --only auth,firestore --project demo-kampus360
//   flutter run -d chrome --dart-define=EMULATOR=true
const bool _emulator = bool.fromEnvironment('EMULATOR');
bool get yerelDeneme => _emulator; // emülatör gerçek e-posta göndermez; ekran bunu söyler

Future<void> firebaseBaslat() async {
  try {
    FirebaseOptions ayarlar = DefaultFirebaseOptions.currentPlatform;
    // Sahte anahtar ve "demo-" projesi: gerçek Firebase'e yanlışlıkla bağlanılamaz
    if (_emulator) {
      ayarlar = ayarlar.copyWith(apiKey: 'emulator', projectId: 'demo-kampus360');
    }
    await Firebase.initializeApp(options: ayarlar);
    if (_emulator) {
      await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
      FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8085);
    }
    firebaseHazir = true;
  } catch (hata) {
    firebaseHazir = false;
    firebaseHatasi = '$hata';
    debugPrint('Firebase başlatılamadı, örnek verilerle devam ediliyor: $hata');
  }
}

// Ekrandan bağımsız arka plan uyarıları (ör. veritabanına yazılamayan bir değişiklik).
// main.dart bu anahtarı MaterialApp'e verir.
final GlobalKey<ScaffoldMessengerState> uygulamaMesajlari = GlobalKey<ScaffoldMessengerState>();

void arkaPlanHatasiGoster(String mesaj) {
  ScaffoldMessengerState? mesajlar = uygulamaMesajlari.currentState;
  if (mesajlar == null) return;
  mesajlar
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(mesaj), duration: const Duration(seconds: 6)));
}
