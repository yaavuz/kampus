import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'anonim_islemleri.dart';
import 'gonderi_detay_ekrani.dart';
import 'gonderi_karti.dart';
import 'gonderi_verileri.dart';

// EKRAN 14d — ANONİM GÖNDERİLERİM (Modül J)
// Anonim gönderilerin profilinde görünmez; kendi anonim gönderilerini buradan yönetirsin
// (düzenle, sil). Bu liste yalnızca sana gösterilir.
class AnonimGonderilerimEkrani extends StatefulWidget {
  const AnonimGonderilerimEkrani({super.key});

  @override
  State<AnonimGonderilerimEkrani> createState() => _AnonimGonderilerimEkraniState();
}

class _AnonimGonderilerimEkraniState extends State<AnonimGonderilerimEkrani> {
  @override
  Widget build(BuildContext context) {
    List<Gonderi> liste = benimAnonimGonderilerim();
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
              baslik: 'Anonim gönderilerim',
              aciklama: 'Yalnızca sen görürsün; kimse bu gönderilerin sana ait olduğunu göremez.',
            ),
            const SizedBox(height: Olculer.boslukL),
            if (liste.isEmpty)
              const BosDurum(
                ikon: Icons.visibility_off_outlined,
                baslik: 'Anonim gönderin yok',
                aciklama: 'Paylaş menüsünde "Anonim paylaş" anahtarını açarak anonim '
                    'gönderi paylaşabilirsin.',
                veri: ['gonderiler', 'anonimSahipler'],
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
