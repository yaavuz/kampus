import 'package:flutter/material.dart';

import 'form_bilesenleri.dart';
import 'kampus_motifi.dart';
import 'tema.dart';
import 'veri/veri_durumu.dart';

// EKRAN DURUMLARI: boş, yükleniyor, hata, internet yok
// Bir liste boşsa ekran BosDurum'u koyar ve verinin hangi bölümlerden geldiğini söyler
// (ör. veri: ['gonderiler']). Hangi durumun gösterileceğine burası karar verir; böylece
// okunamayan bir liste "henüz bir şey yok" diye görünmez.

const String _internetYok = 'İnternet bağlantısı yok';

void _yenidenDene() => VeriDurumu.ornek.tekrarDene();

// 1) Liste boşken: ikon, başlık, kısa açıklama. Yüklenirken iskelet, hatada "Tekrar dene".
class BosDurum extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? aciklama;
  final List<String> veri;

  const BosDurum({
    super.key,
    required this.ikon,
    required this.baslik,
    this.aciklama,
    this.veri = const [],
  });

  @override
  Widget build(BuildContext context) {
    if (veri.isEmpty) return _DurumGorunumu(ikon: ikon, baslik: baslik, aciklama: aciklama);
    return ListenableBuilder(
      listenable: VeriDurumu.ornek,
      builder: (context, _) => switch (VeriDurumu.ornek.durum(veri)) {
        BolumDurumu.yukleniyor => const YukleniyorIskeleti(),
        BolumDurumu.cevrimdisi => const _DurumGorunumu(
            ikon: Icons.wifi_off_outlined,
            baslik: _internetYok,
            aciklama: 'Bağlantı gelince burası kendiliğinden yenilenir.',
          ),
        BolumDurumu.hata => const _DurumGorunumu(
            ikon: Icons.error_outline,
            baslik: 'Burası yüklenemedi',
            aciklama: 'Kayıtların silinmedi. Biraz sonra yeniden deneyebilirsin.',
            tekrarDene: true,
          ),
        BolumDurumu.hazir => _DurumGorunumu(ikon: ikon, baslik: baslik, aciklama: aciklama),
      },
    );
  }
}

class _DurumGorunumu extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? aciklama;
  final bool tekrarDene;

  const _DurumGorunumu({
    required this.ikon,
    required this.baslik,
    this.aciklama,
    this.tekrarDene = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Olculer.boslukXxl, horizontal: Olculer.boslukL),
      child: Column(
        children: [
          // Logodaki sütun ve dalgalar; ikon ortada, sütunların önünde durur
          SizedBox(
            width: 176,
            height: 96,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                const Positioned(top: 0, child: KampusMotifi(genislik: 176, yukseklik: 88)),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Renkler.petrol,
                    shape: BoxShape.circle,
                    border: Border.all(color: Renkler.zemin, width: 3),
                  ),
                  child: Icon(ikon, size: 20, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: Olculer.boslukM),
          Text(
            baslik,
            textAlign: TextAlign.center,
            style: YaziStilleri.bolumBasligi,
          ),
          if (aciklama != null) ...[
            const SizedBox(height: Olculer.boslukXs),
            Text(aciklama!, textAlign: TextAlign.center, style: YaziStilleri.yardimci),
          ],
          if (tekrarDene) ...[
            const SizedBox(height: Olculer.boslukL),
            const IkincilButon(yazi: 'Tekrar dene', ikon: Icons.refresh, tiklandi: _yenidenDene),
          ],
        ],
      ),
    );
  }
}

// 2) Bölüm başlığının altındaki tek satırlık boş yazı (ör. "Henüz yorum yok")
class BosYazi extends StatelessWidget {
  final String yazi;
  final List<String> veri;
  final TextStyle? stil;
  final TextAlign? hizalama;

  const BosYazi(
    this.yazi, {
    super.key,
    required this.veri,
    this.stil,
    this.hizalama,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: VeriDurumu.ornek,
      builder: (context, _) => Text(
        switch (VeriDurumu.ornek.durum(veri)) {
          BolumDurumu.yukleniyor => 'Yükleniyor…',
          BolumDurumu.cevrimdisi => _internetYok,
          BolumDurumu.hata => 'Burası yüklenemedi',
          BolumDurumu.hazir => yazi,
        },
        textAlign: hizalama,
        style: stil ?? YaziStilleri.yardimci,
      ),
    );
  }
}

// 3) Yüklenirken kartların yerini tutan gri iskelet
class YukleniyorIskeleti extends StatelessWidget {
  final int adet;

  const YukleniyorIskeleti({super.key, this.adet = 3});

  @override
  Widget build(BuildContext context) {
    Widget cizgi(double oran) => FractionallySizedBox(
          widthFactor: oran,
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              color: Renkler.gri,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        );
    return Semantics(
      label: 'Yükleniyor',
      child: Column(
        children: [
          for (int i = 0; i < adet; i++)
            Container(
              margin: const EdgeInsets.only(bottom: Olculer.kartArasi),
              padding: const EdgeInsets.all(Olculer.kartIcBosluk),
              decoration: BoxDecoration(
                color: Renkler.acikGri,
                borderRadius: BorderRadius.circular(Olculer.kartKose),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: Renkler.gri, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [cizgi(0.6), const SizedBox(height: Olculer.boslukS), cizgi(0.9)],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// 4) Bütün ekranların üstündeki ince bant (main.dart, MaterialApp.builder). İnternet yokken ve
// bazı bölümler okunamadığında görünür; bağlantı dönünce kısa süre "Yeniden bağlandın" der.
class BaglantiBandi extends StatefulWidget {
  final Widget child;

  const BaglantiBandi({super.key, required this.child});

  @override
  State<BaglantiBandi> createState() => _BaglantiBandiState();
}

class _BaglantiBandiState extends State<BaglantiBandi> {
  final VeriDurumu _durum = VeriDurumu.ornek;
  late bool _cevrimdisiydi = _durum.cevrimdisi;
  int _donus = 0; // kaçıncı kez yeniden bağlandı (eski zamanlayıcı yenisini kapatmasın)
  bool _dondu = false;

  @override
  void initState() {
    super.initState();
    _durum.addListener(_degisti);
  }

  @override
  void dispose() {
    _durum.removeListener(_degisti);
    super.dispose();
  }

  void _degisti() {
    if (!mounted) return;
    bool dondu = _cevrimdisiydi && !_durum.cevrimdisi;
    _cevrimdisiydi = _durum.cevrimdisi;
    setState(() {
      if (dondu) _dondu = true;
      if (_durum.cevrimdisi) _dondu = false;
    });
    if (!dondu) return;
    int sira = ++_donus;
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && sira == _donus) setState(() => _dondu = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    List<String> okunamayan = _durum.okunamayanlar;
    Widget? bant;
    if (_durum.cevrimdisi) {
      bant = _bant(
          Icons.wifi_off_outlined, 'İnternet yok. Yaptığın değişiklikler bağlanınca gönderilir.');
    } else if (_durum.deneniyor) {
      bant = _bant(Icons.sync, 'Yeniden yükleniyor…');
    } else if (okunamayan.isNotEmpty && !_durum.girisSuruyor) {
      String adlar = okunamayan.length > 2
          ? '${okunamayan.take(2).join(', ')} ve ${okunamayan.length - 2} bölüm daha'
          : okunamayan.join(', ');
      bant = _bant(Icons.error_outline, 'Yüklenemedi: $adlar', dugme: true);
    } else if (_dondu) {
      bant = _bant(Icons.wifi, 'Yeniden bağlandın');
    }
    // Ağaç bant varken de yokken de aynı kalır; yoksa açık ekranlar sıfırlanırdı
    return Column(
      children: [
        bant ?? const SizedBox.shrink(),
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: bant != null, // üst güvenli alanı bant kullandı
            child: widget.child,
          ),
        ),
      ],
    );
  }

  Widget _bant(IconData ikon, String yazi, {bool dugme = false}) {
    return Material(
      color: Renkler.koyu,
      child: SafeArea(
        bottom: false,
        child: Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukL),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  Icon(ikon, size: 18, color: Colors.white),
                  const SizedBox(width: Olculer.boslukS),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Olculer.boslukS),
                      child: Text(yazi, style: YaziStilleri.etiket.copyWith(color: Colors.white)),
                    ),
                  ),
                  if (dugme)
                    TextButton(
                      onPressed: _yenidenDene,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text('Tekrar dene'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 5) Giriş düğmesinin altında: hesap açıldı, kampüs bilgileri okunuyor
class GirisYukleniyorYazisi extends StatelessWidget {
  final TextStyle? stil;

  const GirisYukleniyorYazisi({super.key, this.stil});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: VeriDurumu.ornek,
      builder: (context, _) => VeriDurumu.ornek.girisSuruyor
          ? Padding(
              padding: const EdgeInsets.only(top: Olculer.boslukM),
              child: Text(
                'Kampüs bilgilerin yükleniyor…',
                textAlign: TextAlign.center,
                style: stil ?? YaziStilleri.yardimci,
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
