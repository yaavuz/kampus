import 'package:flutter/material.dart';

import 'tema.dart';
import 'yardimcilar.dart';

const List<String> _gunKisaltmalari = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

bool ayniGunMu(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

// Aylık takvim: hafta pazartesi başlar, işaretli günlerin altında nokta durur.
// Kampüs takviminde ve duyurunun son geçerlilik günü seçilirken kullanılır.
class AyTakvimi extends StatefulWidget {
  final DateTime bugun;
  final DateTime? secili;
  final void Function(DateTime gun) secildi;
  final bool Function(DateTime gun)? isaretliMi;
  final DateTime? enErken; // bundan önceki günler seçilemez

  const AyTakvimi({
    super.key,
    required this.bugun,
    required this.secili,
    required this.secildi,
    this.isaretliMi,
    this.enErken,
  });

  @override
  State<AyTakvimi> createState() => _AyTakvimiState();
}

class _AyTakvimiState extends State<AyTakvimi> {
  late DateTime _ay = DateTime(
    (widget.secili ?? widget.bugun).year,
    (widget.secili ?? widget.bugun).month,
  );

  void _ayDegistir(int fark) => setState(() => _ay = DateTime(_ay.year, _ay.month + fark));

  @override
  Widget build(BuildContext context) {
    int bosluk = _ay.weekday - 1; // ayın ilk gününden önceki boş kutular
    int gunSayisi = DateTime(_ay.year, _ay.month + 1, 0).day;
    int hafta = ((bosluk + gunSayisi) / 7).ceil();
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${aylar[_ay.month - 1]} ${_ay.year}', style: YaziStilleri.kartBasligi),
            ),
            IconButton(
              tooltip: 'Önceki ay',
              onPressed: () => _ayDegistir(-1),
              icon: Icon(Icons.chevron_left, color: Renkler.siyah),
            ),
            IconButton(
              tooltip: 'Sonraki ay',
              onPressed: () => _ayDegistir(1),
              icon: Icon(Icons.chevron_right, color: Renkler.siyah),
            ),
          ],
        ),
        Row(
          children: [
            for (String gun in _gunKisaltmalari)
              Expanded(
                child: Text(gun, textAlign: TextAlign.center, style: YaziStilleri.bilgi),
              ),
          ],
        ),
        const SizedBox(height: Olculer.boslukXs),
        for (int h = 0; h < hafta; h++)
          Row(
            children: [
              for (int g = 0; g < 7; g++) Expanded(child: _gun(h * 7 + g - bosluk + 1, gunSayisi)),
            ],
          ),
      ],
    );
  }

  Widget _gun(int sayi, int gunSayisi) {
    if (sayi < 1 || sayi > gunSayisi) return const SizedBox(height: 44);
    DateTime gun = DateTime(_ay.year, _ay.month, sayi);
    DateTime? enErken = widget.enErken;
    bool kapali =
        enErken != null && gun.isBefore(DateTime(enErken.year, enErken.month, enErken.day));
    bool secili = widget.secili != null && ayniGunMu(gun, widget.secili!);
    bool bugunMu = ayniGunMu(gun, widget.bugun);
    bool isaretli = widget.isaretliMi?.call(gun) ?? false;
    Color yazi = secili
        ? Colors.white
        : kapali
            ? DurumRenkleri.pasifYazi
            : Renkler.siyah;
    return Semantics(
      button: true,
      enabled: !kapali,
      selected: secili,
      label: '${tarihYazisi(gun)}${bugunMu ? ', bugün' : ''}${isaretli ? ', etkinlik var' : ''}',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('gun-${gun.year}-${gun.month}-${gun.day}'),
        behavior: HitTestBehavior.opaque,
        onTap: kapali ? null : () => widget.secildi(gun),
        child: SizedBox(
          height: 44,
          child: Center(
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: secili ? Renkler.petrol : null,
                shape: BoxShape.circle,
                border:
                    bugunMu && !secili ? Border.all(color: Renkler.petrolYazi, width: 1.5) : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    '$sayi',
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                    style: TextStyle(
                      fontSize: 14,
                      height: 1,
                      fontWeight: isaretli || bugunMu ? YaziAgirligi.altBaslik : YaziAgirligi.vurgu,
                      color: yazi,
                    ),
                  ),
                  if (isaretli)
                    Positioned(
                      bottom: 5,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: secili ? Colors.white : Renkler.petrolYazi,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
