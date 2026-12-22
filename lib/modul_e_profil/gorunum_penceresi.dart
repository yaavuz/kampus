import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/gorunum.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// Profil → Görünüm: Telefona uy / Açık / Karanlık. Seçim hemen uygulanır.
Future<void> gorunumPenceresiAc(BuildContext context) => altPencere<void>(
      context,
      baslik: 'Görünüm',
      aciklama: 'Seçimin yalnızca bu telefonda geçerli olur.',
      icerik: (pencere, yenile) => SatirGrubu(
        satirlar: [
          for (GorunumSecimi secim in GorunumSecimi.values)
            Semantics(
              selected: secim == gorunumSecimi.value,
              child: GrupSatiri(
                ikon: switch (secim) {
                  GorunumSecimi.telefon => Icons.smartphone_outlined,
                  GorunumSecimi.acik => Icons.light_mode_outlined,
                  GorunumSecimi.karanlik => Icons.dark_mode_outlined,
                },
                baslik: secim.ad,
                sag: secim == gorunumSecimi.value
                    ? Icon(Icons.check, size: 20, color: Renkler.petrolYazi)
                    : null,
                okVar: false,
                tiklandi: () {
                  Navigator.pop(pencere);
                  gorunumSec(secim);
                },
              ),
            ),
        ],
      ),
    );
