import 'package:flutter/material.dart';

import '../ortak/gorsel_kartlar.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'etkinlik_detay_ekrani.dart';
import 'etkinlik_karti.dart';
import 'etkinlik_olustur_ekrani.dart';
import 'etkinlik_verileri.dart';
import 'etkinlik_yonetimi.dart';

// EKRAN 6a — ETKİNLİKLER (Modül B)
// Yaklaşan / geçmiş etkinlik ve gezileri listeler. Yönetici + butonuyla yeni etkinlik ekler.
class EtkinlikListesiEkrani extends StatefulWidget {
  const EtkinlikListesiEkrani({super.key});

  @override
  State<EtkinlikListesiEkrani> createState() => _EtkinlikListesiEkraniState();
}

class _EtkinlikListesiEkraniState extends State<EtkinlikListesiEkrani> {
  String _aramaMetni = '';
  bool _yaklasanSecili = true; // true: YAKLAŞAN, false: GEÇMİŞ
  bool _gorselGorunum = true; // true: fotoğraflı kartlar, false: kompakt liste
  String? _kategori; // null: tüm kategoriler

  // Sağ alttaki + butonu: Etkinlik Oluştur ekranını açar
  // + butonu: yalnızca bir kulüpte "Etkinlik yönetme" yetkisi olanlara görünür
  // (kulüp yöneticisi ya da üniversitesini doğrulamış öğrenci)
  bool get _olusturabilir => etkinlikOlusturabilirMi();

  Future<void> _yeniEtkinlikTiklandi() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EtkinlikOlusturEkrani()),
    );
    setState(() {}); // geri dönünce yeni etkinlik listede görünsün
  }

  @override
  Widget build(BuildContext context) {
    // Aramaya uyan etkinlikleri yaklaşan / geçmiş olarak ikiye ayır
    List<Etkinlik> yaklasanlar = [];
    List<Etkinlik> gecmisler = [];
    for (Etkinlik etkinlik in etkinlikler) {
      // Onay bekleyen / reddedilen etkinlikleri yalnızca kulübün yöneticileri görür
      if (!etkinlikGorunurMu(etkinlik)) continue;
      if (!aramayaUyuyorMu(etkinlik.ad, _aramaMetni)) continue;
      if (_kategori != null && etkinlik.kategori != _kategori) continue;
      if (yaklasanMi(etkinlik, bugun)) {
        yaklasanlar.add(etkinlik);
      } else {
        gecmisler.add(etkinlik);
      }
    }
    // Yaklaşanlar: en yakın tarih üstte. Geçmişler: en yeni üstte.
    yaklasanlar.sort((a, b) => a.tarih.compareTo(b.tarih));
    gecmisler.sort((a, b) => b.tarih.compareTo(a.tarih));
    List<Etkinlik> liste = _yaklasanSecili ? yaklasanlar : gecmisler;

    // Seçicideki yazılar sayıyla birlikte (ör. "Yaklaşan · 3")
    String yaklasanYazisi = 'Yaklaşan · ${yaklasanlar.length}';
    String gecmisYazisi = 'Geçmiş · ${gecmisler.length}';

    return Scaffold(
      // + butonu sadece yöneticilere görünür (öğrenci için null = buton yok)
      floatingActionButton: _olusturabilir
          ? FloatingActionButton(
              onPressed: _yeniEtkinlikTiklandi,
              backgroundColor: Renkler.petrol,
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              child: const Icon(Icons.add, size: 32),
            )
          : null,
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          Olculer.sayfaKenari,
          Olculer.boslukL,
          Olculer.sayfaKenari,
          // + butonu son kartın üstünü kapatmasın
          _olusturabilir ? 96 : Olculer.boslukXl,
        ),
        children: [
          AnaSayfaBasligi(
            baslik: 'Etkinlikler',
            altBaslik: 'Kampüsteki etkinlik ve geziler',
            sag: _GorunumSecici(
              gorsel: _gorselGorunum,
              degisti: (gorsel) => setState(() => _gorselGorunum = gorsel),
            ),
          ),
          const SizedBox(height: Olculer.boslukL),
          AramaKutusu(
            ipucu: 'Etkinlik veya gezi ara',
            aramaDegisti: (yeniMetin) => setState(() => _aramaMetni = yeniMetin),
          ),
          const SizedBox(height: Olculer.boslukM),
          KompaktSegment(
            secenekler: const ['Tümü', ...etkinlikKategorileri],
            secili: _kategori ?? 'Tümü',
            degisti: (kategori) => setState(() => _kategori = kategori == 'Tümü' ? null : kategori),
          ),
          const SizedBox(height: Olculer.boslukS),
          _ZamanSecici(
            yaklasanYazisi: yaklasanYazisi,
            gecmisYazisi: gecmisYazisi,
            yaklasanSecili: _yaklasanSecili,
            degisti: (yaklasan) => setState(() => _yaklasanSecili = yaklasan),
          ),
          const SizedBox(height: Olculer.boslukS),
          // Liste veya görünüm değişince kısa bir solma ile geçiş
          AnimatedSwitcher(
            duration: Sureler.normal,
            child: Column(
              key: ValueKey('$_yaklasanSecili-$_gorselGorunum'),
              children: [
                if (liste.isEmpty)
                  BosDurum(
                    ikon: Icons.event_busy,
                    baslik: _aramaMetni.isNotEmpty || _kategori != null
                        ? 'Sonuç bulunamadı'
                        : (_yaklasanSecili ? 'Yaklaşan etkinlik yok' : 'Geçmiş etkinlik yok'),
                    aciklama: _aramaMetni.isNotEmpty || _kategori != null
                        ? 'Farklı bir kelime ya da kategori dene.'
                        : 'Yeni etkinlikler eklendiğinde burada görünecek.',
                    veri: const ['etkinlikler'],
                  ),
                for (Etkinlik etkinlik in liste) _kart(etkinlik),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Seçili görünüme göre fotoğraflı kart ya da kompakt liste kartı
  Widget _kart(Etkinlik etkinlik) {
    Object hero = etkinlikHeroEtiketi(etkinlik, 'liste');
    Future<void> ac() async {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EtkinlikDetayEkrani(etkinlik: etkinlik, heroEtiketi: hero),
        ),
      );
      setState(() {});
    }

    if (_gorselGorunum) {
      return EtkinlikFotoKarti(
        etkinlik: etkinlik,
        gecmis: !_yaklasanSecili,
        heroEtiketi: hero,
        tiklandi: ac,
      );
    }
    return EtkinlikKarti(
      etkinlik: etkinlik,
      gecmis: !_yaklasanSecili,
      heroEtiketi: hero,
      tiklandi: ac,
    );
  }
}

// Listenin başlığı: solda "Yaklaşan · 5", sağda "Geçmiş · 2". Seçili olan başlık gibi
// görünür, öteki dokunulunca listeyi değiştirir.
class _ZamanSecici extends StatelessWidget {
  final String yaklasanYazisi;
  final String gecmisYazisi;
  final bool yaklasanSecili;
  final void Function(bool yaklasan) degisti;

  const _ZamanSecici({
    required this.yaklasanYazisi,
    required this.gecmisYazisi,
    required this.yaklasanSecili,
    required this.degisti,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: _secenek(yaklasanYazisi, true)),
        const SizedBox(width: Olculer.boslukM),
        Flexible(child: _secenek(gecmisYazisi, false)),
      ],
    );
  }

  Widget _secenek(String yazi, bool deger) {
    bool aktif = yaklasanSecili == deger;
    return Semantics(
      button: true,
      selected: aktif,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => degisti(deger),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44), // rahat dokunma alanı
          child: Align(
            alignment: deger ? Alignment.centerLeft : Alignment.centerRight,
            widthFactor: 1,
            child: Text(
              yazi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: aktif
                  ? YaziStilleri.altBaslik
                  : YaziStilleri.etiket.copyWith(color: Renkler.petrolYazi),
            ),
          ),
        ),
      ),
    );
  }
}

// Başlığın sağındaki görünüm seçici: fotoğraflı kartlar / kompakt liste
class _GorunumSecici extends StatelessWidget {
  final bool gorsel;
  final void Function(bool) degisti;

  const _GorunumSecici({required this.gorsel, required this.degisti});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Renkler.acikGri,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _secenek(Icons.view_agenda_outlined, 'Fotoğraflı görünüm', true),
          _secenek(Icons.view_list_outlined, 'Liste görünümü', false),
        ],
      ),
    );
  }

  Widget _secenek(IconData ikon, String aciklama, bool deger) {
    bool aktif = gorsel == deger;
    return Semantics(
      button: true,
      selected: aktif,
      label: aciklama,
      child: Tooltip(
        message: aciklama,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => degisti(deger),
          child: AnimatedContainer(
            duration: Sureler.normal,
            curve: Curves.easeOut,
            width: 38,
            height: 32,
            decoration: BoxDecoration(
              color: aktif ? Renkler.petrol : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(ikon, size: 18, color: aktif ? Colors.white : Renkler.yaziGrisi),
          ),
        ),
      ),
    );
  }
}
