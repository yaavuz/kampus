import 'package:flutter/material.dart';

import '../ortak/gorsel_kartlar.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'kulup_detay_ekrani.dart';
import 'kulup_verileri.dart';

// EKRAN 3a — KULÜPLER (Modül A)
// Kulüpler aranır ve kategoriye göre filtrelenir. Karta dokununca kulüp detayı açılır.
class KulupListesiEkrani extends StatefulWidget {
  const KulupListesiEkrani({super.key});

  @override
  State<KulupListesiEkrani> createState() => _KulupListesiEkraniState();
}

class _KulupListesiEkraniState extends State<KulupListesiEkrani> {
  String _aramaMetni = '';
  String _seciliKategori = 'TÜMÜ';
  final List<String> _kategoriler = ['TÜMÜ', 'TEKNOLOJİ', 'SANAT', 'SPOR', 'GEZİ'];

  @override
  Widget build(BuildContext context) {
    // Gösterilecek kulüpleri seç: doğrulanmış + kategoriye uygun + aramaya uygun
    List<Kulup> liste = [];
    for (Kulup kulup in kulupler) {
      bool kategoriUygun =
          _seciliKategori == 'TÜMÜ' || turkceBuyukHarf(kulup.kategori) == _seciliKategori;
      bool aramaUygun = aramayaUyuyorMu(kulup.ad, _aramaMetni);
      if (kulup.dogrulandi && kategoriUygun && aramaUygun) {
        liste.add(kulup);
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: [
        const AnaSayfaBasligi(
          baslik: 'Kulüpler',
          altBaslik: 'Kampüsteki öğrenci toplulukları',
        ),
        const SizedBox(height: Olculer.boslukL),
        AramaKutusu(
          ipucu: 'Kulüp ara',
          aramaDegisti: (yeniMetin) => setState(() => _aramaMetni = yeniMetin),
        ),
        const SizedBox(height: Olculer.boslukM),
        // Kategori filtresi (değerler aynı, ekranda sade yazılar)
        KompaktSegment(
          secenekler: _kategoriler,
          etiketler: const {
            'TÜMÜ': 'Tümü',
            'TEKNOLOJİ': 'Teknoloji',
            'SANAT': 'Sanat',
            'SPOR': 'Spor',
            'GEZİ': 'Gezi',
          },
          secili: _seciliKategori,
          degisti: (kategori) => setState(() => _seciliKategori = kategori),
        ),
        const SizedBox(height: Olculer.boslukL),
        // Filtre değişince liste kısa bir solma ile geçer
        AnimatedSwitcher(
          duration: Sureler.normal,
          child: KeyedSubtree(
            key: ValueKey(_seciliKategori),
            child: liste.isEmpty
                ? BosDurum(
                    ikon: Icons.groups_outlined,
                    baslik: _aramaMetni.isNotEmpty ? 'Sonuç bulunamadı' : 'Bu kategoride kulüp yok',
                    aciklama: _aramaMetni.isNotEmpty
                        ? 'Farklı bir kelimeyle aramayı dene.'
                        : 'Başka bir kategori seçebilirsin.',
                    veri: const ['kulupler'],
                  )
                : Column(
                    children: [
                      for (Kulup kulup in liste)
                        KulupKarti(
                          kulup: kulup,
                          heroEtiketi: kulupHeroEtiketi(kulup),
                          tiklandi: () => _kulupAc(kulup),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  // Kulüp detayını açar; dönünce üye sayısı değişmiş olabilir diye ekranı yeniler
  Future<void> _kulupAc(Kulup kulup) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KulupDetayEkrani(kulup: kulup, heroEtiketi: kulupHeroEtiketi(kulup)),
      ),
    );
    setState(() {});
  }
}
