import 'package:flutter/material.dart';

import '../ortak/gorsel_kartlar.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'katilim_verileri.dart';

// Katılım kartı: etkinlik görseli, ad, tarih ve kişinin katılım durumu (yedekse sırası).
// Bildirimler'de ve Kampüs'ün "Katılımlarım" bölümünde kullanılır.
class KatilimKarti extends StatelessWidget {
  final Katilim katilim;
  final Object heroEtiketi;
  final void Function() tiklandi;

  const KatilimKarti({
    super.key,
    required this.katilim,
    required this.heroEtiketi,
    required this.tiklandi,
  });

  @override
  Widget build(BuildContext context) {
    bool katiliyor = katilim.durum == durumKatiliyor;
    return Kart(
      tiklandi: tiklandi,
      child: Row(
        children: [
          // Etkinliğin kapak fotoğrafı (yoksa renkli yedek kapak)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 64,
              height: 64,
              child: Hero(
                tag: heroEtiketi,
                child: KapakGorseli(
                  gorsel: katilim.etkinlik.kapak,
                  ikon: katilim.etkinlik.ikon,
                  renk: katilim.etkinlik.renk,
                  ikonRengi: katilim.etkinlik.ikonRengi,
                ),
              ),
            ),
          ),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  katilim.etkinlik.ad,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                BilgiEtiketi(
                  ikon: Icons.calendar_today_outlined,
                  yazi: '${katilim.etkinlik.tarih.day} ${aylar[katilim.etkinlik.tarih.month - 1]}'
                      ' · ${saatYazisi(katilim.etkinlik.tarih)}',
                ),
                const SizedBox(height: Olculer.boslukS),
                if (katilim.etkinlik.iptalEdildi)
                  const DurumEtiketi('Etkinlik iptal edildi', Renkler.kirmizi, Icons.event_busy)
                else if (katilim.durum == durumKatilimOnayBekliyor)
                  const DurumEtiketi('Onay bekleniyor', Renkler.sari, Icons.hourglass_top)
                else if (katilim.durum == durumKatilimRet)
                  const DurumEtiketi('Reddedildi', Renkler.kirmizi, Icons.cancel)
                else
                  DurumEtiketi(
                    katiliyor ? 'Katılıyorsun' : 'Yedek · ${katilim.yedekSirasi}. sıra',
                    katiliyor ? Renkler.yesil : Renkler.sari,
                    katiliyor ? Icons.check_circle : Icons.hourglass_bottom,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Durum etiketi: açık renkli zemin üstünde koyu tonlu yazı (ör. yeşil "Katılıyorsun")
class DurumEtiketi extends StatelessWidget {
  final String yazi;
  final Color renk;
  final IconData? ikon;

  const DurumEtiketi(this.yazi, this.renk, this.ikon, {super.key});

  @override
  Widget build(BuildContext context) => TurEtiketi(
        yazi: yazi,
        ikon: ikon,
        zemin: renk.withValues(alpha: 0.14),
        yaziRengi: DurumRenkleri.okunur(renk), // sarı zeminde sarı yazı okunmaz
      );
}
