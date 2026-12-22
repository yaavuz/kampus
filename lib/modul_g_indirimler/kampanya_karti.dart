import 'package:flutter/material.dart';

import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'indirim_verileri.dart';

// İşletme logosu yerine baş harfli renkli kutu (kurgusal işletmeler)
class IsletmeLogosu extends StatelessWidget {
  final Kampanya kampanya;
  final double boyut;

  const IsletmeLogosu({super.key, required this.kampanya, this.boyut = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kampanya.renk,
        borderRadius: BorderRadius.circular(boyut * 0.22),
      ),
      child: Text(
        kampanya.isletme.characters.first,
        style: TextStyle(
          fontSize: boyut * 0.42,
          fontWeight: YaziAgirligi.anaBaslik,
          color: kampanya.yaziRengi,
        ),
      ),
    );
  }
}

// Kalan süre etiketi: son 7 gün sarı, sona eren gri, diğerleri beyaz
Widget kalanSureEtiketi(Kampanya kampanya) {
  if (kampanya.sonaErdi) {
    return TurEtiketi(
      yazi: 'Sona erdi',
      zemin: Renkler.acikGri,
      yaziRengi: Renkler.yaziGrisi,
    );
  }
  return TurEtiketi(
    yazi: kalanSureYazisi(kampanya),
    ikon: Icons.schedule,
    zemin: kampanya.yakindaBitiyor ? DurumRenkleri.uyariZemini : Renkler.zemin,
    yaziRengi: kampanya.yakindaBitiyor ? DurumRenkleri.uyariYazisi : Renkler.siyah,
  );
}

// Listede bir kampanya: logo + işletme + başlık + oran + kalan süre + kaydet
class KampanyaKarti extends StatelessWidget {
  final Kampanya kampanya;
  final void Function() tiklandi;
  final void Function() kaydetTiklandi;

  const KampanyaKarti({
    super.key,
    required this.kampanya,
    required this.tiklandi,
    required this.kaydetTiklandi,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: kampanya.sonaErdi ? 0.6 : 1,
      child: Kart(
        tiklandi: tiklandi,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IsletmeLogosu(kampanya: kampanya),
            const SizedBox(width: Olculer.boslukM),
            Expanded(
              child: Semantics(
                label: '${kampanya.isletme}: ${kampanya.baslik}, ${kalanSureYazisi(kampanya)}',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kampanya.isletme,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.bilgi,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      kampanya.baslik,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: Olculer.boslukS),
                    Wrap(
                      spacing: Olculer.boslukS,
                      runSpacing: Olculer.boslukXs,
                      children: [
                        TurEtiketi(
                          yazi: kampanya.oran,
                          ikon: Icons.local_offer_outlined,
                          zemin: Renkler.petrol,
                          yaziRengi: Colors.white,
                        ),
                        kalanSureEtiketi(kampanya),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: kaydetTiklandi,
              tooltip: kampanya.kaydedildi ? 'Kaydedilenlerden çıkar' : 'Kaydet',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                kampanya.kaydedildi ? Icons.bookmark : Icons.bookmark_border,
                size: 22,
                color: Renkler.siyah,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
