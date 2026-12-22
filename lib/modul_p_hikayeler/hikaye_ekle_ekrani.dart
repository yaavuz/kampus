import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'hikaye_bilesenleri.dart';
import 'hikaye_verileri.dart';

// Yeni hikâye: fotoğraf, video ya da yazı. Önizleme ekranın büyük kısmını kaplar;
// altta tür seçimi ve örnek galeri (ya da yazı zeminleri) bulunur.
// Paylaşınca `true` ile kapanır.
class HikayeEkleEkrani extends StatefulWidget {
  const HikayeEkleEkrani({super.key});

  @override
  State<HikayeEkleEkrani> createState() => _HikayeEkleEkraniState();
}

class _HikayeEkleEkraniState extends State<HikayeEkleEkrani> {
  String _tur = hikayeFoto;
  String? _gorsel;
  int _zemin = hikayeZeminleri.first;
  final TextEditingController _metin = TextEditingController();
  bool _paylasiliyor = false;

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  bool get _hazir => _tur == hikayeYazi ? _metin.text.trim().isNotEmpty : _gorsel != null;

  Future<void> _paylas() async {
    setState(() => _paylasiliyor = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    try {
      hikayePaylas(HikayeBilgisi(tur: _tur, gorsel: _gorsel, metin: _metin.text, zemin: _zemin));
      Navigator.pop(context, true);
    } on YetkiHatasi catch (hata) {
      setState(() => _paylasiliyor = false);
      mesajGoster(context, hata.mesaj);
    }
  }

  Future<void> _galeridenSec() async {
    String? secilen = _tur == hikayeVideo
        ? await ornekGaleridenSec(context, video: true)
        : await fotografSec(context);
    if (secilen != null && mounted) setState(() => _gorsel = secilen);
  }

  Future<void> _telefondan({required bool kamera}) async {
    String? secilen = await fotografAlVeYukle(context, kamera: kamera);
    if (secilen != null && mounted) setState(() => _gorsel = secilen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _ustCubuk(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukS),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Olculer.kartKose),
                  child: AnimatedSwitcher(
                    duration: Sureler.normal,
                    child: KeyedSubtree(
                      key: ValueKey('$_tur-$_gorsel-$_zemin'),
                      child: _onizleme(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: Olculer.boslukM),
            _altSecimler(),
            _turSecici(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  Olculer.boslukL, Olculer.boslukS, Olculer.boslukL, Olculer.boslukM),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  key: const ValueKey('hikaye-paylas'),
                  onPressed: _hazir && !_paylasiliyor ? _paylas : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Renkler.koyu,
                    // Henüz yazı ya da görsel yokken de beyaz; yalnızca biraz soluk
                    disabledBackgroundColor: const Color(0xE6FFFFFF),
                    disabledForegroundColor: Renkler.yaziGrisi,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                  child: _paylasiliyor
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Renkler.koyu),
                        )
                      : Text('Hikâyende paylaş', style: YaziStilleri.buton),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ustCubuk() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukXs, vertical: 2),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Vazgeç',
              onPressed: () => Navigator.pop(context, false),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
            const Expanded(
              child: Text(
                'Yeni hikâye',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: YaziAgirligi.altBaslik),
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
      );

  Widget _onizleme() {
    if (_tur == hikayeYazi) {
      return Container(
        color: Color(_zemin),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(Olculer.boslukXl),
        child: TextField(
          key: const ValueKey('hikaye-metni'),
          controller: _metin,
          onChanged: (_) => setState(() {}),
          maxLength: enFazlaHikayeMetni,
          maxLines: null,
          textAlign: TextAlign.center,
          cursorColor: Colors.white,
          style: const TextStyle(
              color: Colors.white, fontSize: 26, height: 1.3, fontWeight: YaziAgirligi.altBaslik),
          decoration: const InputDecoration(
            hintText: 'Bir şeyler yaz…',
            hintStyle: TextStyle(color: Color(0x80FFFFFF)),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            counterStyle: TextStyle(color: Color(0x80FFFFFF)),
          ),
        ),
      );
    }
    if (_gorsel == null) {
      return GestureDetector(
        key: const ValueKey('hikaye-medya-sec'),
        onTap: _galeridenSec,
        child: Container(
          color: const Color(0xFF1A1A1A),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(Olculer.boslukXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _tur == hikayeVideo ? Icons.videocam_outlined : Icons.add_photo_alternate_outlined,
                color: Colors.white,
                size: 40,
              ),
              const SizedBox(height: Olculer.boslukM),
              Text(
                _tur == hikayeVideo ? 'Bir video seç' : 'Bir fotoğraf seç',
                style: const TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: YaziAgirligi.altBaslik),
              ),
              const SizedBox(height: Olculer.boslukXs),
              Text(
                _tur == hikayeVideo
                    ? 'Aşağıdaki örnek videolardan seçebilirsin'
                    : 'Kameradan, galeriden ya da örneklerden',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        HikayeGorseli(yol: _gorsel!, yukleniyorRengi: const Color(0xFF1A1A1A)),
        if (_tur == hikayeVideo)
          const Center(
            child: Icon(Icons.play_circle_outline, color: Color(0xCCFFFFFF), size: 64),
          ),
        Positioned(
          top: Olculer.boslukS,
          right: Olculer.boslukS,
          child: IconButton.filled(
            tooltip: 'Medyayı kaldır',
            onPressed: () => setState(() => _gorsel = null),
            style: IconButton.styleFrom(backgroundColor: const Color(0x66000000)),
            icon: const Icon(Icons.close, color: Colors.white, size: 18),
          ),
        ),
        Positioned(
          left: Olculer.boslukM,
          right: Olculer.boslukM,
          bottom: Olculer.boslukM,
          child: TextField(
            key: const ValueKey('hikaye-aciklama'),
            controller: _metin,
            maxLength: enFazlaHikayeMetni,
            textAlign: TextAlign.center,
            cursorColor: Colors.white,
            style: const TextStyle(color: Colors.white, fontSize: 16),
            decoration: InputDecoration(
              hintText: 'Açıklama ekle…',
              hintStyle: const TextStyle(color: Color(0xB3FFFFFF)),
              counterText: '',
              filled: true,
              fillColor: const Color(0x59000000),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Fotoğraf/video için yatay örnek galeri; yazı için zemin renkleri
  Widget _altSecimler() {
    if (_tur == hikayeYazi) {
      return SizedBox(
        height: 44,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int renk in hikayeZeminleri)
              Semantics(
                button: true,
                selected: renk == _zemin,
                label: 'Zemin rengi',
                child: GestureDetector(
                  onTap: () => setState(() => _zemin = renk),
                  child: AnimatedContainer(
                    duration: Sureler.normal,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    width: renk == _zemin ? 34 : 28,
                    height: renk == _zemin ? 34 : 28,
                    decoration: BoxDecoration(
                      color: Color(renk),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: renk == _zemin ? Colors.white : const Color(0x66FFFFFF),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return SizedBox(
      height: 64,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukM),
        children: [
          // Telefondan video yüklenemez: video hikâyede yalnızca örnekler var
          if (_tur != hikayeVideo) ...[
            _galeriKutusu(
              anahtar: 'hikaye-kamera',
              tiklandi: () => _telefondan(kamera: true),
              child: const Icon(Icons.photo_camera_outlined, color: Colors.white),
            ),
            _galeriKutusu(
              anahtar: 'hikaye-telefon-galerisi',
              tiklandi: () => _telefondan(kamera: false),
              child: const Icon(Icons.photo_library_outlined, color: Colors.white),
            ),
          ],
          for (String yol in ornekGaleri)
            _galeriKutusu(
              anahtar: 'hikaye-galeri-$yol',
              secili: yol == _gorsel,
              tiklandi: () => setState(() => _gorsel = yol),
              child: HikayeGorseli(yol: yol, yukleniyorRengi: const Color(0xFF1A1A1A)),
            ),
        ],
      ),
    );
  }

  Widget _galeriKutusu({
    required String anahtar,
    required VoidCallback tiklandi,
    required Widget child,
    bool secili = false,
  }) {
    return GestureDetector(
      key: ValueKey(anahtar),
      onTap: tiklandi,
      child: AnimatedContainer(
        duration: Sureler.normal,
        width: 56,
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: secili ? Colors.white : Colors.transparent, width: 2),
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Center(child: child)),
      ),
    );
  }

  Widget _turSecici() {
    const Map<String, String> adlar = {
      hikayeFoto: 'Fotoğraf',
      hikayeVideo: 'Video',
      hikayeYazi: 'Yazı',
    };
    return Padding(
      padding: const EdgeInsets.only(top: Olculer.boslukS),
      // Çok dar ekranda seçici küçülür, taşmaz
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (MapEntry<String, String> e in adlar.entries)
              Semantics(
                button: true,
                selected: e.key == _tur,
                child: GestureDetector(
                  key: ValueKey('hikaye-tur-${e.key}'),
                  onTap: () => setState(() => _tur = e.key),
                  child: AnimatedContainer(
                    duration: Sureler.normal,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: e.key == _tur ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      e.value,
                      style: TextStyle(
                        color: e.key == _tur ? Renkler.koyu : const Color(0xB3FFFFFF),
                        fontSize: 13,
                        fontWeight: YaziAgirligi.vurgu,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
