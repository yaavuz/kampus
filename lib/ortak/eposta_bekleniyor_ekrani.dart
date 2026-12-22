import 'package:flutter/material.dart';

import 'firebase_baglantisi.dart';
import 'form_bilesenleri.dart';
import 'tema.dart';

// Kayıttan sonra: hesap açıldı, doğrulama bağlantısı e-postaya gitti.
// Doğrulamadan da giriş yapılabilir; kulüp ve üniversite işlemleri doğrulama ister.
class EpostaBekleniyorEkrani extends StatelessWidget {
  final String eposta;
  final bool gonderildi; // false: hesap açıldı ama bağlantı gönderilemedi

  const EpostaBekleniyorEkrani({super.key, required this.eposta, required this.gonderildi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Olculer.boslukXl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Olculer.formMaksGenislik),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(color: Renkler.petrolAcik, shape: BoxShape.circle),
                    child: Icon(
                      Icons.mark_email_unread_outlined,
                      size: 32,
                      color: Renkler.petrolYazi,
                    ),
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  Text(
                    'Hesabın açıldı',
                    textAlign: TextAlign.center,
                    style: YaziStilleri.anaBaslik,
                  ),
                  const SizedBox(height: Olculer.boslukS),
                  Text(
                    yerelDeneme
                        ? 'Yerel deneme sürümündesin: gerçek e-posta gönderilmez.'
                        : gonderildi
                            ? '$eposta adresine doğrulama bağlantısı gönderdik. Gelmediyse gereksiz '
                                'klasörüne bak.'
                            : 'Doğrulama bağlantısı şu an gönderilemedi. Giriş yaptıktan sonra '
                                'Profil → E-postanı doğrula ile yeniden isteyebilirsin.',
                    textAlign: TextAlign.center,
                    style: YaziStilleri.metin,
                  ),
                  const SizedBox(height: Olculer.boslukL),
                  const BilgiKutusu(
                    ikon: Icons.info_outline,
                    baslik: 'Doğrulamadan da giriş yapabilirsin',
                    aciklama: 'Kulüplere katılmak ve üniversiteni doğrulamak için gerekir.',
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  AnaButon(yazi: 'Giriş yap', tiklandi: () => Navigator.pop(context)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
