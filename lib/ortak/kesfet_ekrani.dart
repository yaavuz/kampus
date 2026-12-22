import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_listesi_ekrani.dart';
import '../modul_b_etkinlikler/etkinlik_listesi_ekrani.dart';
import '../modul_d_duyurular/duyurular_ekrani.dart';
import '../modul_k_kisiler/kisiler_ekrani.dart';
import '../modul_l_gruplar/gruplar_ekrani.dart';
import '../modul_m_pazar/pazar_ekrani.dart';
import '../modul_n_ders_arkadasi/ders_arkadasi_ekrani.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';

// ORTAK ÇEKİRDEK — KEŞFET
// Alt menünün "Keşfet" sekmesi. Etkinlikler, Kulüpler, Duyurular, Kişiler, Gruplar, Pazar ve
// Ders arkadaşı ekranları
// üstteki seçimle aynı sekmede açılır (ekranların kendisi değişmedi).
const String kesfetEtkinlikler = 'Etkinlikler';
const String kesfetKulupler = 'Kulüpler';
const String kesfetDuyurular = 'Duyurular';
const String kesfetKisiler = 'Kişiler';
const String kesfetGruplar = 'Gruplar';
const String kesfetPazar = 'Pazar';
const String kesfetDersArkadasi = 'Ders arkadaşı';

class KesfetEkrani extends StatefulWidget {
  final String baslangic; // ilk açılacak bölüm

  const KesfetEkrani({super.key, this.baslangic = kesfetEtkinlikler});

  @override
  State<KesfetEkrani> createState() => _KesfetEkraniState();
}

class _KesfetEkraniState extends State<KesfetEkrani> {
  late String _secili = widget.baslangic;

  @override
  Widget build(BuildContext context) {
    Widget icerik = switch (_secili) {
      kesfetKulupler => const KulupListesiEkrani(),
      kesfetDuyurular => const DuyurularEkrani(),
      kesfetKisiler => const KisilerEkrani(),
      kesfetGruplar => const GruplarEkrani(),
      kesfetPazar => const PazarEkrani(),
      kesfetDersArkadasi => const DersArkadasiEkrani(),
      _ => const EtkinlikListesiEkrani(),
    };

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukM,
            Olculer.sayfaKenari,
            0,
          ),
          child: KompaktSegment(
            secenekler: const [
              kesfetEtkinlikler,
              kesfetKulupler,
              kesfetDuyurular,
              kesfetKisiler,
              kesfetGruplar,
              kesfetPazar,
              kesfetDersArkadasi,
            ],
            secili: _secili,
            degisti: (bolum) => setState(() => _secili = bolum),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: Sureler.normal,
            child: KeyedSubtree(key: ValueKey(_secili), child: icerik),
          ),
        ),
      ],
    );
  }
}
