import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'gonderi_detay_ekrani.dart';
import 'gonderi_karti.dart';
import 'gonderi_olustur_ekrani.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';

// MODÜL J — GÖNDERİ AKIŞI
// Akış ekranının "Gönderiler" görünümü: paylaşma kutusu, arama ve sayfalı gönderi listesi.
// Hangi gönderilerin geleceği (Sana Özel, Üniversitem, Takip Ettiklerim, Yakın Kampüsler,
// Popüler, En Yeniler) başlığın altındaki AkisMenusu'nden seçilir. 10'ar 10'ar yüklenir.
// Üst ekranın ListView'ına yerleştirilir; kendi kaydırması yoktur.
class GonderiAkisi extends StatefulWidget {
  final String sekme; // akisSekmeleri'nden biri

  const GonderiAkisi({super.key, this.sekme = akisSanaOzel});

  @override
  State<GonderiAkisi> createState() => _GonderiAkisiState();
}

class _GonderiAkisiState extends State<GonderiAkisi> {
  String get _sekme => widget.sekme;
  String _arama = '';
  List<Gonderi> _liste = [];
  GonderiImleci? _imlec;
  int _surum = -1; // en son yüklenen akisSurumu

  @override
  void didUpdateWidget(GonderiAkisi eski) {
    super.didUpdateWidget(eski);
    if (eski.sekme != widget.sekme) _yukle(bastan: true);
  }

  // İlk sayfayı (ya da şu ana kadar yüklenen kadarını) yeniden getirir
  void _yukle({bool bastan = false}) {
    int adet = bastan ? gonderiSayfaBoyutu : math.max(_liste.length, gonderiSayfaBoyutu);
    GonderiSayfasi sayfa = gonderiAkisi(_sekme, adet: adet, arama: _arama);
    _liste = sayfa.gonderiler;
    _imlec = sayfa.sonraki;
    _surum = akisSurumu;
  }

  void _dahaFazla() {
    GonderiSayfasi sayfa = gonderiAkisi(_sekme, imlec: _imlec, arama: _arama);
    setState(() {
      _liste = [..._liste, ...sayfa.gonderiler];
      _imlec = sayfa.sonraki;
    });
  }

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Takip, engel, paylaşma, silme gibi bir değişiklik olduysa liste yenilenir
    // (boşsa her çizimde bakılır: kayıtlar sonradan gelmiş olabilir)
    if (_surum != akisSurumu || _liste.isEmpty) _yukle();
    Kullanici? kullanici = aktifKullanici;
    bool yonetim = kullanici?.rol == rolAdmin;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kullanici != null && !yonetim) _paylasmaKutusu(kullanici),
          const SizedBox(height: Olculer.boslukM),
          AramaKutusu(
            ipucu: 'Gönderilerde ara (#etiket de olur)',
            aramaDegisti: (metin) => setState(() {
              _arama = metin;
              _yukle(bastan: true);
            }),
          ),
          const SizedBox(height: Olculer.boslukM),
          if (_liste.isEmpty) _bosDurum(kullanici),
          for (Gonderi gonderi in _liste)
            GonderiKarti(
              key: ValueKey(gonderi.id),
              gonderi: gonderi,
              degisti: () => setState(() {}),
              tiklandi: () => _ac(GonderiDetayEkrani(gonderi: gonderi)),
            ),
          if (_imlec != null)
            IkincilButon(yazi: 'Daha fazla göster', ikon: Icons.expand_more, tiklandi: _dahaFazla),
        ],
      ),
    );
  }

  // "Aklında ne var?" kutusu: paylaşma ekranını açar
  Widget _paylasmaKutusu(Kullanici kullanici) {
    return Kart(
      disBosluk: EdgeInsets.zero,
      tiklandi: () => _ac(const GonderiOlusturEkrani()),
      child: Row(
        children: [
          ProfilFotografi(adSoyad: kullanici.adSoyad, fotograf: kullanici.fotograf, boyut: 36),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Text('Kampüsle bir şey paylaş', style: YaziStilleri.yardimci),
          ),
          Icon(Icons.add_photo_alternate_outlined, color: Renkler.petrolYazi),
        ],
      ),
    );
  }

  Widget _bosDurum(Kullanici? kullanici) {
    if (_arama.trim().isNotEmpty) {
      return const BosDurum(
        ikon: Icons.search_off,
        baslik: 'Sonuç bulunamadı',
        aciklama: 'Farklı bir kelime ya da #etiket dene.',
        veri: ['gonderiler'],
      );
    }
    if (_sekme == akisUniversitem && !universiteDogrulandiMi(kullanici)) {
      return Column(
        children: [
          const BosDurum(
            ikon: Icons.school_outlined,
            baslik: 'Üniversiteni doğrula',
            aciklama: 'Üniversitenin akışını görmek için üniversite e-postanla '
                'öğrenci olduğunu doğrula.',
          ),
          if (kullanici?.rol != rolAdmin)
            AnaButon(
              yazi: 'Üniversiteni doğrula',
              tiklandi: () => _ac(const UniversiteDogrulamaEkrani()),
            ),
        ],
      );
    }
    if (_sekme == akisTakip) {
      return const BosDurum(
        ikon: Icons.people_outline,
        baslik: 'Takip ettiklerinden gönderi yok',
        aciklama: 'Bir gönderideki ⋯ menüsünden kişileri takip edebilirsin; '
            'paylaştıkları burada görünür.',
        veri: ['gonderiler', 'takipler'],
      );
    }
    return const BosDurum(
      ikon: Icons.forum_outlined,
      baslik: 'Henüz gönderi yok',
      aciklama: 'İlk gönderiyi sen paylaş.',
      veri: ['gonderiler'],
    );
  }
}

// Akışın süzgeci: başlığın altında açılır menü
class AkisMenusu extends StatelessWidget {
  final String secili;
  final void Function(String) degisti;

  const AkisMenusu({super.key, required this.secili, required this.degisti});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: PopupMenuButton<String>(
        key: const ValueKey('akis-menusu'),
        tooltip: 'Gönderileri süz',
        initialValue: secili,
        onSelected: degisti,
        position: PopupMenuPosition.under,
        color: Renkler.zemin,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Olculer.kartKose)),
        itemBuilder: (context) => [
          for (String sekme in akisSekmeleri)
            PopupMenuItem<String>(
              value: sekme,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      sekme,
                      style: TextStyle(
                        fontFamily: YaziTipi.ana,
                        fontSize: 15,
                        fontWeight: sekme == secili ? YaziAgirligi.altBaslik : YaziAgirligi.normal,
                        color: sekme == secili ? Renkler.petrolYazi : Renkler.siyah,
                      ),
                    ),
                  ),
                  if (sekme == secili) Icon(Icons.check, size: 18, color: Renkler.petrolYazi),
                ],
              ),
            ),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.only(left: 14, right: 8),
          decoration: BoxDecoration(
            color: Renkler.petrolAcik,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  secili,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: YaziAgirligi.altBaslik,
                    color: Renkler.petrolYazi,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.keyboard_arrow_down, size: 20, color: Renkler.petrolYazi),
            ],
          ),
        ),
      ),
    );
  }
}
