import 'package:flutter/material.dart';

import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'anonim_bilesenleri.dart';
import 'anonim_islemleri.dart';
import 'anonim_sahipler.dart' show AnonimEngelOzeti;
import 'gonderi_verileri.dart' show gonderiZamani;
import 'iliski_verileri.dart';

// EKRAN 14c — ENGELLEDİĞİM KİŞİLER (Modül J)
// Profil → Engellediğim kişiler. Engel buradan kaldırılır. Anonim içerik üzerinden
// engellediğin kişiler kimlikleri olmadan, engellediğin andaki takma adlarıyla listelenir.
class EngellenenlerEkrani extends StatefulWidget {
  const EngellenenlerEkrani({super.key});

  @override
  State<EngellenenlerEkrani> createState() => _EngellenenlerEkraniState();
}

class _EngellenenlerEkraniState extends State<EngellenenlerEkrani> {
  @override
  Widget build(BuildContext context) {
    List<Kullanici> liste = engellediklerim();
    List<AnonimEngelOzeti> anonimler = benimAnonimEngellerim();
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
              baslik: 'Engellediğim kişiler',
              aciklama: 'Birbirinizin gönderilerini ve yorumlarını görmezsiniz.',
            ),
            const SizedBox(height: Olculer.boslukL),
            if (liste.isEmpty && anonimler.isEmpty)
              const BosDurum(
                ikon: Icons.block,
                baslik: 'Kimseyi engellemedin',
                aciklama:
                    'Rahatsız edici biri olursa gönderisindeki ⋯ menüsünden engelleyebilirsin.',
                veri: ['engellemeler', 'anonimEngeller'],
              ),
            for (Kullanici kisi in liste)
              _satir(
                avatar: ProfilFotografi(adSoyad: kisi.adSoyad, fotograf: kisi.fotograf, boyut: 40),
                ad: kisi.adSoyad,
                kaldir: () {
                  engeliKaldir(kisi.eposta);
                  setState(() {});
                  mesajGoster(context, '${kisi.adSoyad} için engel kaldırıldı');
                },
              ),
            if (anonimler.isNotEmpty) ...[
              const BolumBasligi(yazi: 'Anonim kişiler'),
              for (AnonimEngelOzeti engel in anonimler)
                _satir(
                  avatar: AnonimAvatar(kimlik: engel.kimlik, boyut: 40),
                  ad: engel.kimlik.takmaAd,
                  altYazi: 'Anonim · ${gonderiZamani(engel.zaman)} önce engellendi',
                  kaldir: () {
                    anonimEngelimiKaldir(engel.no);
                    setState(() {});
                    mesajGoster(context, '${engel.kimlik.takmaAd} için engel kaldırıldı');
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _satir({
    required Widget avatar,
    required String ad,
    String? altYazi,
    required void Function() kaldir,
  }) {
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              avatar,
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                    ),
                    if (altYazi != null)
                      Text(
                        altYazi,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: YaziStilleri.bilgi,
                      ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: kaldir,
              style: TextButton.styleFrom(
                foregroundColor: Renkler.petrolYazi,
                minimumSize: const Size(0, 44),
              ),
              child: Text('Engeli kaldır', style: YaziStilleri.etiket),
            ),
          ),
        ],
      ),
    );
  }
}
