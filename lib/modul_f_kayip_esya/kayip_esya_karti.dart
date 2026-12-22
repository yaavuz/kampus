import 'package:flutter/material.dart';

import '../ortak/fotograf.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'kayip_esya_verileri.dart';

// Kayıp / Bulundu etiketi: kayıp kırmızı, bulunan yeşil tonlu
Widget kayipEsyaTurEtiketi(KayipEsya esya) {
  if (esya.cozuldu) {
    return TurEtiketi(
      yazi: durumCozuldu,
      ikon: Icons.check_circle_outline,
      zemin: Renkler.acikGri,
      yaziRengi: Renkler.yaziGrisi,
    );
  }
  bool kayip = esya.tur == turKayip;
  return TurEtiketi(
    yazi: kayip ? 'Kayıp' : 'Bulundu',
    ikon: kayip ? Icons.search : Icons.back_hand_outlined,
    zemin: kayip ? DurumRenkleri.hataZemini : DurumRenkleri.basariZemini,
    yaziRengi: kayip ? DurumRenkleri.hataYazisi : Renkler.yesilYazi,
  );
}

// Eşyanın küçük görseli: fotoğrafı, yoksa kategorinin renk ve ikonu. Fotoğrafı saklanmamış
// eski kayıtta koyu zemin + fotoğraf ikonu görünür.
class EsyaGorseli extends StatelessWidget {
  final KayipEsya esya;
  final double boyut;

  const EsyaGorseli({super.key, required this.esya, this.boyut = 64});

  @override
  Widget build(BuildContext context) {
    EsyaKategorisi kategori = kategoriBilgisi(esya.kategori);
    bool fotografli = esya.fotograf != null;
    if (gorselGosterilirMi(esya.fotograf)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox.square(dimension: boyut, child: Fotograf(yol: esya.fotograf!)),
      );
    }
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        color: fotografli ? Renkler.koyu : kategori.renk,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        fotografli ? Icons.image_outlined : kategori.ikon,
        size: boyut * 0.42,
        color: fotografli ? Colors.white : kategori.ikonRengi,
      ),
    );
  }
}

// Listede bir kayıp eşya duyurusu: görsel + başlık + tür + konum/tarih
class KayipEsyaKarti extends StatelessWidget {
  final KayipEsya esya;
  final void Function() tiklandi;

  const KayipEsyaKarti({super.key, required this.esya, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${esya.tur}: ${esya.baslik}, ${esya.konum}, ${kisaTarih(esya.tarih)}',
      excludeSemantics: true,
      button: true,
      child: Opacity(
        // Sahibine ulaşan duyurular soluk görünür
        opacity: esya.cozuldu ? 0.6 : 1,
        child: Kart(
          tiklandi: tiklandi,
          child: Row(
            children: [
              EsyaGorseli(esya: esya),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    kayipEsyaTurEtiketi(esya),
                    const SizedBox(height: 6),
                    Text(
                      esya.baslik,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: Olculer.boslukM,
                      runSpacing: 2,
                      children: [
                        BilgiEtiketi(ikon: Icons.place_outlined, yazi: esya.konum),
                        BilgiEtiketi(
                          ikon: Icons.schedule,
                          yazi: kisaTarih(esya.tarih),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
            ],
          ),
        ),
      ),
    );
  }
}
