import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'gonderi_detay_ekrani.dart';
import 'gonderi_karti.dart';
import 'gonderi_verileri.dart';

// EKRAN 14b — KAYDETTİKLERİM (Modül J)
// Profil → Kaydettiklerim. Silinen ya da artık göremediğin gönderiler listede yer almaz.
class KaydedilenlerEkrani extends StatefulWidget {
  const KaydedilenlerEkrani({super.key});

  @override
  State<KaydedilenlerEkrani> createState() => _KaydedilenlerEkraniState();
}

class _KaydedilenlerEkraniState extends State<KaydedilenlerEkrani> {
  @override
  Widget build(BuildContext context) {
    List<Gonderi> liste = kaydedilenGonderiler();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          children: [
            const FormUstBasligi(
              baslik: 'Kaydettiklerim',
              aciklama: 'Sonra bakmak için kaydettiğin gönderiler',
            ),
            const SizedBox(height: Olculer.boslukL),
            if (liste.isEmpty)
              const BosDurum(
                ikon: Icons.bookmark_border,
                baslik: 'Henüz bir şey kaydetmedin',
                aciklama: 'Gönderilerdeki yer imi simgesine dokunarak kaydedebilirsin.',
                veri: ['kaydedilenler', 'gonderiler'],
              ),
            for (Gonderi gonderi in liste)
              GonderiKarti(
                key: ValueKey(gonderi.id),
                gonderi: gonderi,
                degisti: () => setState(() {}),
                tiklandi: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => GonderiDetayEkrani(gonderi: gonderi)),
                  );
                  if (mounted) setState(() {});
                },
              ),
          ],
        ),
      ),
    );
  }
}
