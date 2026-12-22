import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_h_mesajlar/sohbet_ekrani.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart' show gonderiZamani;
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'eslesme_verileri.dart';

// EKRAN 15b — EŞLEŞMELERİM (Modül K)
// Karşılıklı beğenilerin sonucu. Eşleşme istenirse buradan sonlandırılır.
class EslesmelerimEkrani extends StatefulWidget {
  const EslesmelerimEkrani({super.key});

  @override
  State<EslesmelerimEkrani> createState() => _EslesmelerimEkraniState();
}

class _EslesmelerimEkraniState extends State<EslesmelerimEkrani> {
  Future<void> _profilAc(Kullanici kisi) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => KisiProfiliEkrani(eposta: kisi.eposta)),
    );
    if (mounted) setState(() {});
  }

  // Eşleşme sonrası sohbet: varsa mevcut sohbeti, yoksa yenisini açar
  Future<void> _mesajGonder(EslesmeOzeti ozet) async {
    Sohbet? sohbet;
    if (!islemYap(context, () => sohbet = sohbetBaslat(ozet.kisi))) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SohbetEkrani(sohbet: sohbet!)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _sonlandir(EslesmeOzeti ozet) async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: '${ozet.kisi.adSoyad} ile eşleşme sonlansın mı?',
      aciklama: 'Eşleşme listenden kalkar. Tekrar eşleşmek için ikinizin de birbirinizi '
          'yeniden beğenmesi gerekir.',
      onayYazisi: 'Sonlandır',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    islemYap(
      context,
      () => eslesmeyiSonlandir(ozet.eslesme.no),
      basariMesaji: 'Eşleşme sonlandırıldı',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    List<EslesmeOzeti> liste = eslesmelerim();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          children: [
            const FormUstBasligi(
              baslik: 'Eşleşmelerim',
              aciklama: 'Birbirinizi beğendiniz. Kimin kimi önce beğendiği görünmez.',
            ),
            const SizedBox(height: Olculer.boslukL),
            if (liste.isEmpty)
              const BosDurum(
                ikon: Icons.favorite_border,
                baslik: 'Henüz eşleşmen yok',
                aciklama: 'Keşfet → Kişiler\'de beğendiklerin seni de beğenirse burada görünür.',
                veri: ['eslesmeler'],
              ),
            for (EslesmeOzeti ozet in liste)
              Kart(
                tiklandi: () => _profilAc(ozet.kisi),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ProfilFotografi(
                          adSoyad: ozet.kisi.adSoyad,
                          fotograf: ozet.kisi.fotograf,
                          boyut: 44,
                        ),
                        const SizedBox(width: Olculer.boslukM),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ozet.kisi.adSoyad,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                              ),
                              Text(
                                'Eşleştiniz · ${gonderiZamani(ozet.eslesme.zaman)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: YaziStilleri.bilgi,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _mesajGonder(ozet),
                            style: TextButton.styleFrom(
                              foregroundColor: Renkler.petrolYazi,
                              minimumSize: const Size(0, 44),
                            ),
                            child: Text('Mesaj gönder', style: YaziStilleri.etiket),
                          ),
                          TextButton(
                            onPressed: () => _sonlandir(ozet),
                            style: TextButton.styleFrom(
                              foregroundColor: Renkler.petrolYazi,
                              minimumSize: const Size(0, 44),
                            ),
                            child: Text('Eşleşmeyi sonlandır', style: YaziStilleri.etiket),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
