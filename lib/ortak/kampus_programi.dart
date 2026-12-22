import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_karti.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_yonetimi.dart';
import '../modul_c_katilim/katilim_karti.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import 'ay_takvimi.dart';
import 'gorsel_kartlar.dart';
import 'kullanici.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';
import 'yardimcilar.dart';

const String programYaklasanlar = 'Yaklaşanlar';
const String programTakvim = 'Takvim';
const String programKatilimlarim = 'Katılımlarım';

const int _enFazlaYaklasan = 4;

// Giriş yapan kişinin henüz bitmemiş etkinliklerdeki kayıtları (yedekler dahil), tarihe göre
List<Katilim> yaklasanKatilimlarim() {
  String? eposta = aktifKullanici?.eposta;
  return [
    for (Katilim k in katilimlar)
      if (k.eposta == eposta && yaklasanMi(k.etkinlik, bugun)) k,
  ]..sort((a, b) => a.etkinlik.tarih.compareTo(b.etkinlik.tarih));
}

// Kampüs görünümündeki etkinlik bölümü: yaklaşanlar listesi, takvim ve kişinin katılımları.
class KampusProgrami extends StatefulWidget {
  final List<Etkinlik> yaklasanlar; // aramaya göre süzülmüş ve sıralı gelir
  final void Function(Etkinlik etkinlik, String yer) etkinlikAc;

  const KampusProgrami({super.key, required this.yaklasanlar, required this.etkinlikAc});

  @override
  State<KampusProgrami> createState() => _KampusProgramiState();
}

class _KampusProgramiState extends State<KampusProgrami> {
  String _gorunum = programYaklasanlar;
  DateTime? _gun; // takvimde seçilen gün

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KompaktSegment(
          secenekler: const [programYaklasanlar, programTakvim, programKatilimlarim],
          secili: _gorunum,
          degisti: (gorunum) => setState(() => _gorunum = gorunum),
        ),
        const SizedBox(height: Olculer.boslukM),
        ...switch (_gorunum) {
          programTakvim => _takvim(),
          programKatilimlarim => _katilimlarim(),
          _ => _yaklasanlar(),
        },
      ],
    );
  }

  Widget _kart(Etkinlik etkinlik, String yer) => EtkinlikKarti(
        etkinlik: etkinlik,
        gecmis: !yaklasanMi(etkinlik, bugun),
        heroEtiketi: etkinlikHeroEtiketi(etkinlik, yer),
        tiklandi: () => widget.etkinlikAc(etkinlik, yer),
      );

  List<Widget> _yaklasanlar() {
    if (widget.yaklasanlar.isEmpty) {
      return const [
        BosDurum(
          ikon: Icons.event_outlined,
          baslik: 'Yaklaşan etkinlik yok',
          aciklama: 'Kulüpler yeni etkinlik yayımladığında burada görünür.',
          veri: ['etkinlikler'],
        ),
      ];
    }
    return [
      for (Etkinlik e in widget.yaklasanlar.take(_enFazlaYaklasan)) _kart(e, 'akis-yaklasan'),
    ];
  }

  List<Widget> _takvim() {
    // Geçmiş günler de görünür; iptal edilen ve yayımlanmamış etkinlikler takvimde yer almaz
    List<Etkinlik> hepsi = [
      for (Etkinlik e in etkinlikler)
        if (e.yayinda && !e.iptalEdildi && etkinlikGorunurMu(e)) e,
    ];
    DateTime gun = _gun ?? widget.yaklasanlar.firstOrNull?.tarih ?? bugun;
    List<Etkinlik> gununkiler = hepsi.where((e) => ayniGunMu(e.tarih, gun)).toList()
      ..sort((a, b) => a.tarih.compareTo(b.tarih));
    return [
      Kart(
        child: AyTakvimi(
          bugun: bugun,
          secili: gun,
          secildi: (yeni) => setState(() => _gun = yeni),
          isaretliMi: (g) => hepsi.any((e) => ayniGunMu(e.tarih, g)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: Olculer.boslukXs, bottom: Olculer.boslukS),
        child: Text(tarihYazisi(gun), style: YaziStilleri.etiket),
      ),
      if (gununkiler.isEmpty)
        const BosYazi('Bu günde etkinlik yok', veri: ['etkinlikler'])
      else
        for (Etkinlik e in gununkiler) _kart(e, 'akis-takvim'),
    ];
  }

  List<Widget> _katilimlarim() {
    List<Katilim> liste = yaklasanKatilimlarim();
    if (liste.isEmpty) {
      return const [
        BosDurum(
          ikon: Icons.event_available_outlined,
          baslik: 'Yaklaşan katılımın yok',
          aciklama: 'Katıldığın ve yedek listesinde olduğun etkinlikler burada görünür.',
          veri: ['katilimlar', 'etkinlikler'],
        ),
      ];
    }
    return [
      for (Katilim k in liste)
        KatilimKarti(
          katilim: k,
          heroEtiketi: etkinlikHeroEtiketi(k.etkinlik, 'akis-katilim'),
          tiklandi: () => widget.etkinlikAc(k.etkinlik, 'akis-katilim'),
        ),
    ];
  }
}
