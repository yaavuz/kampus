import 'package:flutter/material.dart';

import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'pazar_ilan_detay_ekrani.dart';
import 'pazar_ilan_formu_ekrani.dart';
import 'pazar_verileri.dart';

// MODÜL M — ÖĞRENCİ PAZARI (Keşfet bölümü)
// Kendi üniversitendeki ilanlar; kategori ve arama ile süzülür, "İlanlarım" kendi ilanlarını
// (kaldırılanlar hariç) gösterir.
class PazarEkrani extends StatefulWidget {
  const PazarEkrani({super.key});

  @override
  State<PazarEkrani> createState() => _PazarEkraniState();
}

class _PazarEkraniState extends State<PazarEkrani> {
  static const String tumu = 'Tümü';
  static const String benim = 'İlanlarım';

  String _kategori = tumu;
  String _arama = '';

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    bool admin = ben?.rol == rolAdmin;
    List<Widget> icerik = [
      AnaSayfaBasligi(
        baslik: 'Pazar',
        altBaslik: admin ? 'Bütün üniversitelerin ilanları' : 'Kampüsünde al, sat, paylaş',
        sag: ilanVerebilirMi()
            ? IconButton(
                tooltip: 'İlan ver',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _ac(const PazarIlanFormuEkrani()),
              )
            : null,
      ),
      const SizedBox(height: Olculer.boslukL),
    ];

    if (ben == null || (!admin && !ilanVerebilirMi(ben))) {
      icerik.addAll([
        const BilgiKutusu(
          ikon: Icons.school_outlined,
          baslik: 'Önce üniversiteni doğrula',
          aciklama: 'Pazar yalnızca aynı üniversitenin doğrulanmış öğrencilerine açık. '
              'İlanları görmek ve ilan vermek için öğrenci olduğunu doğrula.',
          uyari: true,
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(
          yazi: 'Üniversiteni doğrula',
          tiklandi: () => _ac(const UniversiteDogrulamaEkrani()),
        ),
      ]);
    } else {
      List<PazarIlani> liste = pazarListesi(
        kategori: _kategori == tumu || _kategori == benim ? null : _kategori,
        arama: _arama,
        yalnizcaBenim: _kategori == benim,
      );
      icerik.addAll([
        AramaKutusu(
          ipucu: 'Kitap, not, eşya ara',
          aramaDegisti: (yazi) => setState(() => _arama = yazi),
        ),
        const SizedBox(height: Olculer.boslukM),
        KompaktSegment(
          secenekler: [tumu, ...pazarKategorileri, if (!admin) benim],
          etiketler: const {pazarKitap: 'Kitap', pazarNotlar: 'Notlar', pazarEsya: 'Eşya'},
          secili: _kategori,
          degisti: (yeni) => setState(() => _kategori = yeni),
        ),
        const SizedBox(height: Olculer.boslukL),
        Text('${liste.length} ilan', style: YaziStilleri.bilgi),
        const SizedBox(height: Olculer.boslukS),
        if (liste.isEmpty)
          BosDurum(
            ikon: Icons.storefront_outlined,
            baslik: _kategori == benim ? 'Henüz ilan vermedin' : 'Bu filtreye uyan ilan yok',
            aciklama: _kategori == benim
                ? 'Kullanmadığın kitabı ya da eşyayı sağ üstten ilana çıkarabilirsin.'
                : 'Başka bir kategori seç ya da farklı bir kelime ara.',
            veri: const ['pazarIlanlari'],
          ),
        for (PazarIlani ilan in liste)
          PazarIlanKarti(
            key: ValueKey(ilan.id),
            ilan: ilan,
            tiklandi: () => _ac(PazarIlanDetayEkrani(ilan: ilan)),
          ),
      ]);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: icerik,
    );
  }
}

Color ilanDurumRengi(String durum) => switch (durum) {
      ilanSatista => Renkler.yesil,
      ilanRezerve => Renkler.sari,
      ilanSatildi => Renkler.yaziGrisi,
      _ => Renkler.kirmizi,
    };

class PazarIlanKarti extends StatelessWidget {
  final PazarIlani ilan;
  final VoidCallback tiklandi;

  const PazarIlanKarti({super.key, required this.ilan, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    return Kart(
      tiklandi: tiklandi,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Renkler.acikGri,
              borderRadius: BorderRadius.circular(Olculer.kartKose),
              border: Border.all(color: Renkler.gri),
            ),
            child: gorselGosterilirMi(ilan.fotograf)
                ? Fotograf(yol: ilan.fotograf!)
                : Icon(pazarKategoriIkonu(ilan.kategori)),
          ),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ilan.baslik,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi,
                ),
                const SizedBox(height: 2),
                Text(
                  '${ilan.kategori} · ${ilan.teslimYeri.isEmpty ? 'Kampüste teslim' : ilan.teslimYeri}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(fiyatYazisi(ilan), style: YaziStilleri.etiket),
                    if (ilan.durum != ilanSatista)
                      DurumRozeti(yazi: ilan.durum, renk: ilanDurumRengi(ilan.durum)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
