import 'dart:async';

import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart' show islemYap;
import '../modul_h_mesajlar/mesaj_bilesenleri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart' show Mesaj;
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../modul_p_hikayeler/hikaye_verileri.dart' show kisiAdi;
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'su_an_verileri.dart';

// "Kampüste şu an" grup sohbeti: paylaşımın sahibi ile katılanlar yazışır.
// Paylaşım silinince, süresi dolunca ya da katılmaktan vazgeçince kapanır.
// Kişinin adına dokununca profili açılır (şikâyet ve engelleme oradadır).
class SuAnSohbetEkrani extends StatefulWidget {
  final String aktiviteId;
  const SuAnSohbetEkrani({super.key, required this.aktiviteId});

  @override
  State<SuAnSohbetEkrani> createState() => _SuAnSohbetEkraniState();
}

class _SuAnSohbetEkraniState extends State<SuAnSohbetEkrani> {
  final _metin = TextEditingController();
  Timer? _dakika;

  @override
  void initState() {
    super.initState();
    _dakika = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _dakika?.cancel();
    _metin.dispose();
    super.dispose();
  }

  void _gonder(Aktivite aktivite) {
    if (_metin.text.trim().isEmpty) return;
    if (islemYap(context, () => suAnMesajiGonder(aktivite, _metin.text))) {
      _metin.clear();
      setState(() {});
    }
  }

  Future<void> _profilAc(String eposta) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => KisiProfiliEkrani(eposta: eposta)),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Her çizimde yeniden bulunur: sunucudan yenilenen kayıt ya da silinen paylaşım yakalanır
    Aktivite? aktivite = aktiviteBul(widget.aktiviteId);
    bool acik = aktivite != null && suAnSohbetindeMi(aktivite);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Olculer.sayfaKenari,
                vertical: Olculer.boslukM,
              ),
              child: Row(
                children: [
                  const GeriButonu(),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          acik ? '${aktivite.tur.emoji} ${aktivite.tur.ad}' : 'Grup sohbeti',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                        ),
                        if (acik)
                          Text(
                            '${aktivite.konum} · ${aktivite.katilanlar.length + 1} kişi · '
                            '${kalanSure(aktivite)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YaziStilleri.bilgi,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Renkler.gri),
            if (acik) ...[
              Expanded(child: _mesajlar(aktivite)),
              MesajYazmaAlani(
                kontrolcu: _metin,
                gonder: () => _gonder(aktivite),
                enFazlaUzunluk: enFazlaSuAnMesaji,
              ),
            ] else
              const Padding(
                padding: EdgeInsets.all(Olculer.sayfaKenari),
                child: BilgiKutusu(
                  ikon: Icons.timer_off_outlined,
                  baslik: 'Sohbet kapandı',
                  aciklama: 'Paylaşım kalktı, süresi doldu ya da artık katılmıyorsun.',
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _mesajlar(Aktivite aktivite) {
    List<Mesaj> liste = suAnMesajlari(aktivite).reversed.toList();
    if (liste.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(Olculer.sayfaKenari),
          child: BosYazi(
            'Buluşmak için ilk mesajı yaz. Sohbet, paylaşımla birlikte kapanır.',
            veri: ['suAnMesajlari'],
            hizalama: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.all(Olculer.sayfaKenari),
      itemCount: liste.length,
      itemBuilder: (context, sira) {
        Mesaj m = liste[sira];
        bool benim = m.gonderenEposta == aktifKullanici?.eposta;
        return MesajBalonu(
          mesaj: m,
          gonderenAdi: benim ? null : kisiAdi(m.gonderenEposta),
          gonderenTiklandi: benim ? null : () => _profilAc(m.gonderenEposta),
        );
      },
    );
  }
}
