import 'package:flutter/material.dart';

import 'modul_e_profil/profil_bilesenleri.dart';
import 'ortak/durum_bilesenleri.dart';
import 'ortak/firebase_baglantisi.dart';
import 'ortak/giris_ekrani.dart';
import 'ortak/gorunum.dart';
import 'ortak/kimlik_servisi.dart';
import 'ortak/tema.dart';
import 'ortak/veri/baglanti.dart';

// Uygulamanın başlangıç noktası. Flutter önce main() fonksiyonunu çalıştırır.
// Önce Firebase bağlantısı kurulur (kurulamazsa uygulama örnek verilerle açılır).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await gorunumuYukle();
  await firebaseBaslat();
  // Doğrulanan e-posta değişikliğinde katılım ve başvurular yeni adrese taşınsın
  epostaDegisince = (eski, yeni, ad) =>
      profilBaglantilariniGuncelle(eskiEposta: eski, yeniEposta: yeni, eskiAd: ad, yeniAd: ad);
  // Kulüpler veritabanında: girişte okunur, her işlemden sonra yazılır
  if (firebaseHazir) veritabaniniBagla();
  runApp(const Kampus360Uygulamasi());
}

// Uygulamanın en dış widget'ı. Tema ve ilk açılacak ekran burada belirlenir.
class Kampus360Uygulamasi extends StatelessWidget {
  const Kampus360Uygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return GorunumKapsami(
      builder: (context) => MaterialApp(
        title: 'Kampüs360',
        debugShowCheckedModeBanner: false, // sağ üstteki "DEBUG" yazısını gizler
        scaffoldMessengerKey: uygulamaMesajlari, // arka plan uyarıları için
        theme: uygulamaTemasi(), // ortak/tema.dart içindeki tema
        builder: (context, ekran) => BaglantiBandi(child: ekran!), // internet yok / yüklenemedi
        home: const GirisEkrani(), // uygulama giriş ekranıyla açılır
      ),
    );
  }
}
