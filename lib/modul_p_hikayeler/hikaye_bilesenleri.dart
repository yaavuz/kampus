import 'package:flutter/material.dart';

import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/tema.dart';
import 'hikaye_verileri.dart';

// Hikâye ve "Kampüste şu an" ekranlarının ortak küçük bileşenleri

// Yuvarlak profil fotoğrafı; yoksa baş harfler. Ton kişiye göre sabit.
class YuvarlakAvatar extends StatelessWidget {
  final String eposta;
  final double boyut;

  const YuvarlakAvatar({super.key, required this.eposta, this.boyut = 40});

  @override
  Widget build(BuildContext context) {
    String ad = kisiAdi(eposta);
    String? fotograf = kullanicilar.where((k) => k.eposta == eposta).firstOrNull?.fotograf;
    Widget basHarf = Container(
      width: boyut,
      height: boyut,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Renkler.avatarTonu(ad), shape: BoxShape.circle),
      child: Text(
        basHarfler(ad),
        style: TextStyle(
          color: Colors.white,
          fontSize: boyut * 0.34,
          fontWeight: YaziAgirligi.altBaslik,
        ),
      ),
    );
    return YuvarlakFotograf(yol: fotograf, boyut: boyut, yedek: basHarf);
  }
}

enum HalkaDurumu { yok, gorulmedi, goruldu }

// Avatarın çevresindeki halka: görülmemiş hikâyede mandalina, görülende ince soluk çizgi
class HikayeHalkasi extends StatelessWidget {
  final HalkaDurumu durum;
  final double boyut; // halka dahil dış çap
  final Widget child;

  const HikayeHalkasi({super.key, required this.durum, required this.boyut, required this.child});

  @override
  Widget build(BuildContext context) {
    BoxDecoration? halka = switch (durum) {
      HalkaDurumu.gorulmedi => const BoxDecoration(
          shape: BoxShape.circle,
          color: Renkler.mandalina,
        ),
      HalkaDurumu.goruldu => BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Renkler.gri, width: 1.5),
        ),
      HalkaDurumu.yok => null,
    };
    double kalinlik = durum == HalkaDurumu.gorulmedi ? 2.5 : 1.5;
    return AnimatedOpacity(
      duration: Sureler.normal,
      opacity: durum == HalkaDurumu.goruldu ? 0.6 : 1,
      child: Container(
        width: boyut,
        height: boyut,
        decoration: halka,
        padding: EdgeInsets.all(durum == HalkaDurumu.yok ? 0 : kalinlik),
        child: Container(
          decoration: BoxDecoration(color: Renkler.zemin, shape: BoxShape.circle),
          padding: EdgeInsets.all(durum == HalkaDurumu.yok ? 0 : 2),
          child: ClipOval(child: FittedBox(child: child)),
        ),
      ),
    );
  }
}

// Medya görseli: yüklenene kadar sade bir yükleniyor görünümü
class HikayeGorseli extends StatelessWidget {
  final String yol;
  final BoxFit kaplama;
  final Color? yukleniyorRengi;

  const HikayeGorseli({
    super.key,
    required this.yol,
    this.kaplama = BoxFit.cover,
    this.yukleniyorRengi,
  });

  @override
  Widget build(BuildContext context) {
    return Image(
      image: gorselSaglayici(yol),
      fit: kaplama,
      width: double.infinity,
      height: double.infinity,
      frameBuilder: (context, child, kare, hemen) {
        if (hemen || kare != null) {
          return AnimatedOpacity(opacity: 1, duration: Sureler.normal, child: child);
        }
        return ColoredBox(
          color: yukleniyorRengi ?? Renkler.acikGri,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2, color: Renkler.yaziGrisi),
            ),
          ),
        );
      },
      errorBuilder: (context, hata, iz) => ColoredBox(
        color: yukleniyorRengi ?? Renkler.acikGri,
        child: Center(child: Icon(Icons.broken_image_outlined, color: Renkler.yaziGrisi)),
      ),
    );
  }
}

// Örnek galeri: uygulamadaki hazır fotoğraflardan seçim. Telefonun kendi kamerası ve galerisi
// ortak/fotograf_sec.dart'ta. Video yükleme yoktur; video hikâyede yalnızca örnekler seçilir.
Future<String?> ornekGaleridenSec(BuildContext context, {bool video = false}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Renkler.zemin,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari, Olculer.boslukM, Olculer.sayfaKenari, Olculer.boslukL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration:
                    BoxDecoration(color: Renkler.gri, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: Olculer.boslukL),
            Text(video ? 'Video seç' : 'Fotoğraf seç', style: YaziStilleri.kartBasligi),
            const SizedBox(height: Olculer.boslukXs),
            Text(
                video
                    ? 'Örnek videolar · telefondan video yüklenemiyor'
                    : 'Uygulamadaki örnek fotoğraflar',
                style: YaziStilleri.yardimci),
            const SizedBox(height: Olculer.boslukM),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.55),
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                children: [
                  for (String yol in ornekGaleri)
                    GestureDetector(
                      key: ValueKey('galeri-$yol'),
                      onTap: () => Navigator.pop(context, yol),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            HikayeGorseli(yol: yol),
                            if (video)
                              const Positioned(
                                right: 6,
                                bottom: 6,
                                child: Icon(Icons.play_circle_fill, color: Colors.white, size: 20),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
