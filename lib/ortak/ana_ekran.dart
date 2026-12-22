import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_b_etkinlikler/etkinlik_olustur_ekrani.dart';
import '../modul_d_duyurular/duyuru_olustur_ekrani.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_e_profil/profil_ekrani.dart';
import '../modul_f_kayip_esya/kayip_esya_formu_ekrani.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_h_mesajlar/mesajlar_ekrani.dart';
import '../modul_j_gonderiler/gonderi_olustur_ekrani.dart';
import 'kampus_akisi_ekrani.dart';
import 'kesfet_ekrani.dart';
import 'kullanici.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';

// ORTAK ÇEKİRDEK — Alt menülü ana ekran
// Girişten sonra açılır. Alt menü: Akış · Keşfet · Paylaş · Mesajlar · Profil.
// "Paylaş" bir sekme değil: dokununca kişinin yapabileceği paylaşımlar alttan açılır.
// Bildirimler Akış'ın sağ üstündeki zilde; kulüpler, etkinlikler ve duyurular Keşfet'te.
const int sekmeAkis = 0;
const int sekmeKesfet = 1;
const int sekmePaylas = 2;
const int sekmeMesajlar = 3;
const int sekmeProfil = 4;

class AnaEkran extends StatefulWidget {
  final int baslangicSekmesi; // girişte role göre seçilen ilk sekme
  final String kesfetBolumu; // Keşfet açılırsa hangi bölümle başlasın

  const AnaEkran({
    super.key,
    this.baslangicSekmesi = sekmeAkis,
    this.kesfetBolumu = kesfetEtkinlikler,
  });

  @override
  State<AnaEkran> createState() => _AnaEkranState();
}

class _AnaEkranState extends State<AnaEkran> {
  late int _seciliSekme =
      widget.baslangicSekmesi == sekmePaylas ? sekmeAkis : widget.baslangicSekmesi;
  late String _kesfetBolumu = widget.kesfetBolumu;
  int _kesfetSurumu = 0; // Akış'tan "Tümü" ile gelince Keşfet istenen bölümle yeniden açılır

  // Alt menüde bir sekmeye dokunulunca çalışır
  void _sekmeDegistir(int yeniSekme) {
    if (yeniSekme == sekmePaylas) {
      _paylasPenceresi();
      return;
    }
    setState(() => _seciliSekme = yeniSekme);
  }

  // Akış'taki "Tümü" bağlantıları Keşfet'in ilgili bölümünü açar
  void _kesfeteGit(String bolum) {
    setState(() {
      _kesfetBolumu = bolum;
      _kesfetSurumu++;
      _seciliSekme = sekmeKesfet;
    });
  }

  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  // Kişinin yetkisine göre paylaşım seçenekleri (yetki asıl ekranlarda tekrar kontrol edilir)
  Future<void> _paylasPenceresi() async {
    Kullanici? kullanici = aktifKullanici;
    List<(IconData, String, String, Widget)> secenekler = [
      // Öğrenci gönderisi: herkes (admin hariç); üniversite doğrulaması formda istenir
      if (kullanici?.rol != rolAdmin)
        (
          Icons.edit_note,
          'Gönderi',
          'Kampüsle bir şey paylaş, fotoğraf ekle',
          const GonderiOlusturEkrani(),
        ),
      if (kullanici?.rol != rolAdmin)
        (
          Icons.visibility_off_outlined,
          'Anonim gönderi',
          'Adın ve fotoğrafın görünmeden paylaş',
          const GonderiOlusturEkrani(anonimBaslat: true),
        ),
      if (yonetilenKulupler(yetki: yetkiEtkinlikYonet).isNotEmpty)
        (
          Icons.event_outlined,
          'Etkinlik talebi',
          'Kulübün adına, üniversite onayıyla',
          const EtkinlikOlusturEkrani(),
        ),
      if (yonetilenKulupler(yetki: yetkiDuyuruYayimla).isNotEmpty)
        (
          Icons.campaign_outlined,
          'Kulüp duyurusu',
          'İsteğe bağlı anketle',
          const DuyuruOlusturEkrani(),
        ),
      if (kullanici?.rol == rolAdmin)
        (
          Icons.verified_outlined,
          'Resmî duyuru',
          'Üniversite adına',
          const DuyuruOlusturEkrani(),
        ),
      (
        Icons.travel_explore_outlined,
        'Kayıp eşya ilanı',
        'Kaybettiğin ya da bulduğun eşya',
        const KayipEsyaFormuEkrani(),
      ),
    ];
    Widget? secilen = await altPencere<Widget>(
      context,
      baslik: 'Paylaş',
      aciklama: 'Ne paylaşmak istiyorsun?',
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var (ikon, baslik, aciklama, ekran) in secenekler)
            ProfilSatiri(
              ikon: ikon,
              baslik: baslik,
              aciklama: aciklama,
              tiklandi: () => Navigator.pop(pencere, ekran),
            ),
        ],
      ),
    );
    if (secilen != null && mounted) await _ekranAc(secilen);
  }

  @override
  Widget build(BuildContext context) {
    // Sekmelerde gösterilecek ekranlar (Paylaş sekmesinin ekranı yok)
    Widget ekran = switch (_seciliSekme) {
      sekmeKesfet => KesfetEkrani(
          key: ValueKey('kesfet-$_kesfetSurumu'),
          baslangic: _kesfetBolumu,
        ),
      sekmeMesajlar => MesajlarEkrani(degisti: () => setState(() {})),
      sekmeProfil => const ProfilEkrani(sekmede: true),
      _ => KampusAkisiEkrani(kesfeteGit: _kesfeteGit, degisti: () => setState(() {})),
    };

    return Scaffold(
      body: SafeArea(child: ekran),
      bottomNavigationBar: _AltMenu(
        seciliSekme: _seciliSekme,
        sekmeDegistir: _sekmeDegistir,
        okunmamisMesaj: okunmamisSohbetSayisi(),
      ),
    );
  }
}

// Phosphor ikonları. Yazı tipi dosyaları phosphor_flutter paketinden gelir.
// Not: paketin kendi Dart sınıfları (PhosphorIconsRegular vb.) Flutter 3.50'de
// derlenmiyor (IconData artık "final" sınıf), bu yüzden aynı kod noktalarını
// standart IconData ile tanımlıyoruz. Regular ve Fill aynı kod noktasını kullanır.
// (Sabit/const olmaları gerekir: release derlemesinde kullanılmayan ikonlar atılır.)
class _PhosphorIkon {
  static const String _r = 'PhosphorRegular';
  static const String _f = 'PhosphorFill';
  static const String _p = 'phosphor_flutter';

  static const IconData house = IconData(0xe2c2, fontFamily: _r, fontPackage: _p);
  static const IconData houseFill = IconData(0xe2c2, fontFamily: _f, fontPackage: _p);
  static const IconData compass = IconData(0xe1c8, fontFamily: _r, fontPackage: _p);
  static const IconData compassFill = IconData(0xe1c8, fontFamily: _f, fontPackage: _p);
  static const IconData plus = IconData(0xe3d4, fontFamily: _r, fontPackage: _p);
  static const IconData chat = IconData(0xe16e, fontFamily: _r, fontPackage: _p);
  static const IconData chatFill = IconData(0xe16e, fontFamily: _f, fontPackage: _p);
  static const IconData user = IconData(0xe4c2, fontFamily: _r, fontPackage: _p);
  static const IconData userFill = IconData(0xe4c2, fontFamily: _f, fontPackage: _p);
}

// Alt menüdeki bir sekme: etiket, pasif (Regular) ve aktif (Fill) ikon
class _SekmeBilgisi {
  final String etiket;
  final IconData ikon;
  final IconData aktifIkon;

  const _SekmeBilgisi(this.etiket, this.ikon, this.aktifIkon);
}

// Alt menü: Phosphor ikonlu, sade iOS tarzı. Ortadaki "Paylaş" siyah kare butondur.
class _AltMenu extends StatelessWidget {
  final int seciliSekme;
  final void Function(int) sekmeDegistir;
  final int okunmamisMesaj;

  const _AltMenu({
    required this.seciliSekme,
    required this.sekmeDegistir,
    required this.okunmamisMesaj,
  });

  static const Duration _sure = Duration(milliseconds: 180);

  static const List<_SekmeBilgisi> _sekmeler = [
    _SekmeBilgisi('Akış', _PhosphorIkon.house, _PhosphorIkon.houseFill),
    _SekmeBilgisi('Keşfet', _PhosphorIkon.compass, _PhosphorIkon.compassFill),
    _SekmeBilgisi('Paylaş', _PhosphorIkon.plus, _PhosphorIkon.plus),
    _SekmeBilgisi('Mesajlar', _PhosphorIkon.chat, _PhosphorIkon.chatFill),
    _SekmeBilgisi('Profil', _PhosphorIkon.user, _PhosphorIkon.userFill),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      // Beyaz zemin, üstte ince ayırıcı çizgi
      decoration: BoxDecoration(
        color: Renkler.zemin,
        border: Border(top: BorderSide(color: Renkler.gri, width: 0.5)),
      ),
      child: SafeArea(
        top: false, // telefonun alt çubuğu / çentiği için pay bırakılır
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Olculer.boslukXs,
            6,
            Olculer.boslukXs,
            Olculer.boslukXs,
          ),
          child: Row(
            children: [
              for (int i = 0; i < _sekmeler.length; i++)
                Expanded(
                  child: _sekmeOgesi(
                    _sekmeler[i],
                    secili: i == seciliSekme,
                    paylas: i == sekmePaylas,
                    rozet: i == sekmeMesajlar ? okunmamisMesaj : 0,
                    tiklandi: () => sekmeDegistir(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sekmeOgesi(
    _SekmeBilgisi sekme, {
    required bool secili,
    required bool paylas,
    required int rozet,
    required VoidCallback tiklandi,
  }) {
    final Color renk = secili ? Renkler.petrolYazi : Renkler.yaziGrisi;

    // İkon: aktifken Fill, pasifken Regular; geçişte kısa bir solma
    Widget ikon = AnimatedSwitcher(
      duration: _sure,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: Icon(
        secili ? sekme.aktifIkon : sekme.ikon,
        key: ValueKey(secili),
        size: 24,
        color: renk,
      ),
    );

    // Sayı 0 ise rozet hiç çizilmez
    if (rozet > 0) {
      ikon = Stack(
        clipBehavior: Clip.none,
        children: [
          ikon,
          Positioned(top: -4, right: -9, child: SayiRozeti(sayi: rozet)),
        ],
      );
    }

    // Paylaş: kapsül yerine petrol kare içinde beyaz artı
    Widget kapsul = paylas
        ? Container(
            width: 44,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Renkler.petrol,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(sekme.ikon, size: 20, color: Colors.white),
          )
        : AnimatedContainer(
            duration: _sure,
            curve: Curves.easeOut,
            width: 56,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: secili ? Renkler.petrolAcik : Colors.transparent,
              borderRadius: BorderRadius.circular(15),
            ),
            child: ikon,
          );

    return Semantics(
      button: true,
      selected: secili,
      label: rozet > 0 ? '${sekme.etiket}, $rozet okunmamış' : sekme.etiket,
      excludeSemantics: true,
      child: InkWell(
        onTap: tiklandi,
        borderRadius: BorderRadius.circular(Olculer.kose),
        // Material dalgası yerine sade dokunuş
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              kapsul,
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: _sure,
                style: TextStyle(
                  fontFamily: YaziTipi.ana,
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: YaziAgirligi.vurgu, // Inter Medium
                  color: paylas ? Renkler.petrolYazi : renk,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown, // çok dar ekranda kelime kesilmesin
                  child: Text(sekme.etiket, maxLines: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
