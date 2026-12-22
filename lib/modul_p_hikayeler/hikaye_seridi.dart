import 'package:flutter/material.dart';

import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'hikaye_bilesenleri.dart';
import 'hikaye_ekle_ekrani.dart';
import 'hikaye_goruntuleyici.dart';
import 'hikaye_verileri.dart';

// Akışın en üstündeki yatay hikâye şeridi.
// İlk sırada kendi daireni görürsün: hikâyen yoksa "Hikâye ekle", varsa hikâyelerin açılır
// (sağ alttaki + her zaman yeni hikâye ekler). Sonra görülmemişler, en sonda soluk görülmüşler.
class HikayeSeridi extends StatefulWidget {
  const HikayeSeridi({super.key});

  @override
  State<HikayeSeridi> createState() => _HikayeSeridiState();
}

class _HikayeSeridiState extends State<HikayeSeridi> {
  static const double _daire = 68;

  Future<void> _ekle() async {
    bool? paylasildi = await Navigator.push<bool>(
      context,
      MaterialPageRoute(fullscreenDialog: true, builder: (context) => const HikayeEkleEkrani()),
    );
    if (!mounted) return;
    setState(() {});
    if (paylasildi == true) mesajGoster(context, 'Hikâyen paylaşıldı · 24 saat görünür');
  }

  Future<void> _ac(List<HikayeGrubu> gruplar, int sira) async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar(); // alttaki mesaj hikâyeyi örtmesin
    await Navigator.push(context, hikayeGoruntuleyiciRotasi(gruplar, sira));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? kisi = aktifKullanici;
    if (kisi == null) return const SizedBox.shrink();
    List<HikayeGrubu> gruplar = hikayeGruplari(kisi);
    HikayeGrubu? kendim =
        gruplar.isNotEmpty && gruplar.first.yazarEposta == kisi.eposta ? gruplar.first : null;
    List<HikayeGrubu> digerleri = kendim == null ? gruplar : gruplar.sublist(1);
    bool ekleyebilir = hikayeEkleyebilirMi(kisi);
    if (!ekleyebilir && digerleri.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: _daire + 30,
      child: ListView(
        key: const ValueKey('hikaye-seridi'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari - 4),
        children: [
          if (ekleyebilir) _kendiDairem(kisi, kendim, gruplar),
          for (int i = 0; i < digerleri.length; i++)
            _daireOge(
              key: ValueKey('hikaye-grup-${digerleri[i].yazarEposta}'),
              eposta: digerleri[i].yazarEposta,
              yazi: kisiAdi(digerleri[i].yazarEposta).split(' ').first,
              durum: digerleri[i].gorulduMu(kisi) ? HalkaDurumu.goruldu : HalkaDurumu.gorulmedi,
              tiklandi: () => _ac(gruplar, gruplar.indexOf(digerleri[i])),
            ),
        ],
      ),
    );
  }

  Widget _kendiDairem(Kullanici kisi, HikayeGrubu? kendim, List<HikayeGrubu> gruplar) {
    return _daireOge(
      key: const ValueKey('hikaye-ekle'),
      eposta: kisi.eposta,
      yazi: kendim == null ? 'Hikâye ekle' : 'Hikâyen',
      durum: kendim == null ? HalkaDurumu.yok : HalkaDurumu.gorulmedi,
      tiklandi: kendim == null ? _ekle : () => _ac(gruplar, 0),
      rozet: Semantics(
        button: true,
        label: 'Yeni hikâye ekle',
        child: GestureDetector(
          key: const ValueKey('hikaye-ekle-arti'),
          onTap: _ekle,
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Renkler.petrol,
              shape: BoxShape.circle,
              border: Border.all(color: Renkler.zemin, width: 2),
            ),
            child: const Icon(Icons.add, size: 14, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _daireOge({
    required Key key,
    required String eposta,
    required String yazi,
    required HalkaDurumu durum,
    required VoidCallback tiklandi,
    Widget? rozet,
  }) {
    return Semantics(
      key: key,
      button: true,
      label: durum == HalkaDurumu.gorulmedi ? '$yazi, yeni hikâye' : yazi,
      child: GestureDetector(
        onTap: tiklandi,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: _daire + 12,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  HikayeHalkasi(
                    durum: durum,
                    boyut: _daire,
                    child: YuvarlakAvatar(eposta: eposta, boyut: _daire),
                  ),
                  if (rozet != null) Positioned(right: -2, bottom: -2, child: rozet),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                yazi,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: YaziStilleri.yardimci.copyWith(
                  color: durum == HalkaDurumu.goruldu ? Renkler.yaziGrisi : Renkler.siyah,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
