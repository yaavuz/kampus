import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// EKRAN 8d — KULÜP DOĞRULAMA (Modül D, admin)
// Yeni açılan kulüpler admin onayından sonra Kulüpler listesinde görünür.
class KulupDogrulamaEkrani extends StatefulWidget {
  const KulupDogrulamaEkrani({super.key});

  @override
  State<KulupDogrulamaEkrani> createState() => _KulupDogrulamaEkraniState();
}

class _KulupDogrulamaEkraniState extends State<KulupDogrulamaEkrani> {
  void _onayla(Kulup kulup) {
    setState(() {
      kulup.dogrulandi = true; // artık Kulüpler listesinde görünür
    });
    kulupKaydedici?.kulup(kulup);
    mesajGoster(context, '${kulup.ad} doğrulandı');
  }

  void _reddet(Kulup kulup) {
    setState(() {
      kulupler.remove(kulup); // listeden tamamen çıkar
    });
    kulupKaydedici?.kulupSilindi(kulup);
    mesajGoster(context, '${kulup.ad} reddedildi');
  }

  @override
  Widget build(BuildContext context) {
    List<Kulup> bekleyenler = [];
    List<Kulup> dogrulananlar = [];
    for (Kulup kulup in kulupler) {
      if (kulup.dogrulandi) {
        dogrulananlar.add(kulup);
      } else {
        bekleyenler.add(kulup);
      }
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GeriButonu(),
              const SizedBox(height: 12),
              const Center(child: SayfaBasligi(baslik: 'KULÜP DOĞRULAMA')),
              BolumBasligi(yazi: 'ONAY BEKLEYENLER (${bekleyenler.length})'),
              if (bekleyenler.isEmpty)
                const BosYazi('Onay bekleyen kulüp yok',
                    veri: ['kulupler'], stil: TextStyle(fontSize: 12)),
              for (Kulup kulup in bekleyenler)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Renkler.karanlik ? Renkler.kartZemini : Renkler.gri,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ResimKutusu(
                            ikon: kulup.ikon,
                            arkaPlanRengi: kulup.renk,
                            ikonRengi: kulup.ikonRengi,
                            genislik: 60,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  kulup.ad,
                                  style: const TextStyle(
                                      fontSize: 14, fontWeight: YaziAgirligi.altBaslik),
                                ),
                                Text(
                                  'Kategori: ${kulup.kategori} · Kurucu: ${kulup.uyeler.first}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                Text(
                                  kulup.aciklama,
                                  style: TextStyle(fontSize: 11, color: Renkler.yaziGrisi),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: SiyahButon(yazi: 'ONAYLA', tiklandi: () => _onayla(kulup)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: CerceveliButon(yazi: 'REDDET', tiklandi: () => _reddet(kulup)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              BolumBasligi(yazi: 'DOĞRULANMIŞ KULÜPLER (${dogrulananlar.length})'),
              for (Kulup kulup in dogrulananlar)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Icon(Icons.verified, color: Renkler.yesilYazi, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(kulup.ad, style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
