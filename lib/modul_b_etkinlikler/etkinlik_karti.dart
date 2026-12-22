import 'package:flutter/material.dart';

import '../ortak/gorsel_kartlar.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'etkinlik_verileri.dart';

// MODÜL B — Etkinlik kartı
// Etkinlikler ekranının liste görünümünde kullanılan kompakt kart.
// Solda tarih rozetli kapak fotoğrafı, sağda tür, ad, saat/yer ve kontenjan çubuğu.
class EtkinlikKarti extends StatelessWidget {
  final Etkinlik etkinlik;
  final void Function() tiklandi; // karta dokununca ne olacağı dışarıdan verilir
  final bool gecmis; // geçmiş etkinlikler soluk gösterilir
  final Object? heroEtiketi; // detay sayfasına geçişte fotoğraf kayarak büyür

  const EtkinlikKarti({
    super.key,
    required this.etkinlik,
    required this.tiklandi,
    this.gecmis = false,
    this.heroEtiketi,
  });

  @override
  Widget build(BuildContext context) {
    Widget icerik = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _KucukKapak(etkinlik: etkinlik, heroEtiketi: heroEtiketi, gecmis: gecmis),
        const SizedBox(width: Olculer.boslukM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Tür etiketi (Etkinlik / Gezi); geçmişse "Tamamlandı"
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  TurEtiketi(yazi: etkinlik.tur, ikon: etkinlik.ikon),
                  if (gecmis) TurEtiketi(yazi: 'Tamamlandı', yaziRengi: Renkler.yaziGrisi),
                  if (etkinlikDurumYazisi(etkinlik) != null)
                    TurEtiketi(
                      yazi: etkinlikDurumYazisi(etkinlik)!,
                      zemin: etkinlik.iptalEdildi ? DurumRenkleri.hataZemini : Renkler.koyu,
                      yaziRengi: etkinlik.iptalEdildi ? DurumRenkleri.hataYazisi : Colors.white,
                    ),
                ],
              ),
              const SizedBox(height: Olculer.boslukS),
              Text(
                etkinlik.ad,
                style: YaziStilleri.kartBasligi,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: Olculer.boslukM,
                runSpacing: 4,
                children: [
                  BilgiEtiketi(ikon: Icons.schedule, yazi: saatYazisi(etkinlik.tarih)),
                  BilgiEtiketi(ikon: Icons.place_outlined, yazi: etkinlik.yer),
                ],
              ),
              const SizedBox(height: Olculer.boslukM),
              _KontenjanCubugu(etkinlik: etkinlik),
            ],
          ),
        ),
      ],
    );

    return Semantics(
      label: '${etkinlik.ad}, ${tarihYazisi(etkinlik.tarih)} ${saatYazisi(etkinlik.tarih)}',
      child: Kart(
        tiklandi: tiklandi,
        child: gecmis ? Opacity(opacity: 0.6, child: icerik) : icerik,
      ),
    );
  }
}

// Kartın solundaki kapak fotoğrafı; sol üstünde küçük tarih rozeti (ör. 28 Kas)
class _KucukKapak extends StatelessWidget {
  final Etkinlik etkinlik;
  final Object? heroEtiketi;
  final bool gecmis;

  const _KucukKapak({required this.etkinlik, this.heroEtiketi, this.gecmis = false});

  @override
  Widget build(BuildContext context) {
    Widget kapak = KapakGorseli(
      gorsel: etkinlik.kapak,
      ikon: etkinlik.ikon,
      renk: etkinlik.renk,
      ikonRengi: etkinlik.ikonRengi,
    );
    if (heroEtiketi != null) kapak = Hero(tag: heroEtiketi!, child: kapak);
    if (gecmis) kapak = SolukGorsel(child: kapak);

    String ay = aylar[etkinlik.tarih.month - 1].substring(0, 3);
    return SizedBox(
      width: 92,
      height: 112,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            kapak,
            Positioned(
              left: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Text(
                      '${etkinlik.tarih.day}',
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.1,
                        fontWeight: YaziAgirligi.anaBaslik,
                        color: Renkler.koyu,
                      ),
                    ),
                    Text(
                      ay,
                      style: const TextStyle(
                        fontSize: 10,
                        height: 1.1,
                        fontWeight: YaziAgirligi.altBaslik,
                        color: Renkler.koyuGri,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Kontenjan: ince doluluk çubuğu ve yanında "32/40 kişi" ya da "Dolu"
class _KontenjanCubugu extends StatelessWidget {
  final Etkinlik etkinlik;

  const _KontenjanCubugu({required this.etkinlik});

  @override
  Widget build(BuildContext context) {
    bool dolu = kontenjanDoluMu(etkinlik);
    double oran = etkinlik.kontenjan == 0
        ? 0
        : (etkinlik.katilimciSayisi / etkinlik.kontenjan).clamp(0.0, 1.0);

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: oran,
              minHeight: 4,
              backgroundColor: Renkler.gri,
              color: Renkler.petrolYazi,
            ),
          ),
        ),
        const SizedBox(width: Olculer.boslukS),
        // Flexible: çok dar ekranda yazı kısalır, satır taşmaz
        Flexible(
          child: Text(
            dolu
                ? 'Dolu · ${etkinlik.katilimciSayisi}/${etkinlik.kontenjan}'
                : '${etkinlik.katilimciSayisi}/${etkinlik.kontenjan} kişi',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: dolu ? YaziAgirligi.altBaslik : YaziAgirligi.vurgu,
              color: dolu ? Renkler.siyah : Renkler.yaziGrisi,
            ),
          ),
        ),
      ],
    );
  }
}
