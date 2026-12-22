import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart' show altPencere;
import '../modul_j_gonderiler/gonderi_islemleri.dart' show icerikSecenekleriGoster;
import '../modul_j_gonderiler/sikayet_verileri.dart' show hedefHikaye;
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'hikaye_bilesenleri.dart';
import 'hikaye_verileri.dart';

// Tam ekran hikâye görüntüleyici
//   - Üstte her hikâye için bir ilerleme çubuğu; süre bitince sıradakine geçer
//   - Sol üçte bire dokun: önceki, sağa dokun: sonraki; basılı tut: duraklat
//   - Sola/sağa kaydır: sonraki/önceki kişi; aşağı çek: kapat
//   - Başkasının hikâyesinde emoji tepkisi ve yanıt; kendi hikâyende görenler ve silme
Route<void> hikayeGoruntuleyiciRotasi(List<HikayeGrubu> gruplar, int baslangic) =>
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, a, b) => HikayeGoruntuleyici(gruplar: gruplar, baslangic: baslangic),
      transitionsBuilder: (context, animasyon, ikincil, child) {
        Animation<double> egri = CurvedAnimation(parent: animasyon, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: egri,
          child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(egri), child: child),
        );
      },
    );

class HikayeGoruntuleyici extends StatefulWidget {
  final List<HikayeGrubu> gruplar;
  final int baslangic;

  const HikayeGoruntuleyici({super.key, required this.gruplar, this.baslangic = 0});

  @override
  State<HikayeGoruntuleyici> createState() => _HikayeGoruntuleyiciState();
}

class _HikayeGoruntuleyiciState extends State<HikayeGoruntuleyici>
    with SingleTickerProviderStateMixin {
  // Görüntüleyici açıkken liste değişmesin diye kopya (silinen hikâye buradan da çıkarılır)
  late final List<HikayeGrubu> _gruplar = [
    for (HikayeGrubu g in widget.gruplar) HikayeGrubu(g.yazarEposta, List.of(g.hikayeler)),
  ];
  late int _grup = widget.baslangic.clamp(0, _gruplar.length - 1);
  int _sira = 0;
  late final AnimationController _ilerleme = AnimationController(vsync: this)
    ..addStatusListener((durum) {
      if (durum == AnimationStatus.completed) _sonraki();
    });
  final TextEditingController _yanit = TextEditingController();
  final FocusNode _odak = FocusNode();
  double _surukleme = 0; // aşağı çekme miktarı
  String? _ucanEmoji; // tepki verilince ortada beliren emoji
  int _emojiSayaci = 0;
  String? _bilgi; // görüntüleyicinin içinde kısa süre görünen bilgi (alt çubuğu örtmez)
  Timer? _bilgiZamanlayici;
  bool _kapaniyor = false;

  Kullanici get _kisi => aktifKullanici!;
  HikayeGrubu get _grupNesnesi => _gruplar[_grup];
  Hikaye get _hikaye => _grupNesnesi.hikayeler[_sira];

  @override
  void initState() {
    super.initState();
    _sira = _grupNesnesi.ilkGorulmemis(_kisi);
    _odak.addListener(() => _odak.hasFocus ? _durdur() : _devam());
    _baslat();
  }

  @override
  void dispose() {
    _bilgiZamanlayici?.cancel();
    _ilerleme.dispose();
    _yanit.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _baslat() {
    hikayeyiGorulduYap(_hikaye, _kisi);
    _ilerleme
      ..duration = _hikaye.sure
      ..forward(from: 0);
  }

  void _durdur() => _ilerleme.stop();

  void _devam() {
    if (mounted && !_kapaniyor && !_odak.hasFocus) _ilerleme.forward();
  }

  void _kapat() {
    if (_kapaniyor) return;
    _kapaniyor = true;
    _ilerleme.stop();
    Navigator.of(context).pop();
  }

  void _sonraki() {
    if (_sira < _grupNesnesi.hikayeler.length - 1) {
      setState(() => _sira++);
    } else if (_grup < _gruplar.length - 1) {
      setState(() {
        _grup++;
        _sira = _grupNesnesi.ilkGorulmemis(_kisi);
      });
    } else {
      _kapat();
      return;
    }
    _baslat();
  }

  void _onceki() {
    setState(() {
      if (_sira > 0) {
        _sira--;
      } else if (_grup > 0) {
        _grup--;
        _sira = 0;
      }
    });
    _baslat();
  }

  void _kisiyeGec(int yon) {
    int yeni = _grup + yon;
    if (yeni < 0) return;
    if (yeni >= _gruplar.length) return _kapat();
    setState(() {
      _grup = yeni;
      _sira = _grupNesnesi.ilkGorulmemis(_kisi);
    });
    _baslat();
  }

  void _dokunuldu(TapUpDetails ayrinti) {
    if (_odak.hasFocus) return _odak.unfocus();
    double genislik = MediaQuery.of(context).size.width;
    ayrinti.globalPosition.dx < genislik / 3 ? _onceki() : _sonraki();
  }

  void _bilgiGoster(String yazi) {
    _bilgiZamanlayici?.cancel();
    setState(() => _bilgi = yazi);
    _bilgiZamanlayici = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _bilgi = null);
    });
  }

  void _tepki(String emoji) {
    try {
      String? sonuc = hikayeyeTepkiVer(_hikaye, emoji, yapan: _kisi);
      setState(() {
        _ucanEmoji = sonuc;
        _emojiSayaci++;
      });
    } on YetkiHatasi catch (hata) {
      _bilgiGoster(hata.mesaj);
    }
  }

  void _gonder() {
    try {
      hikayeyeYanitVer(_hikaye, _yanit.text, yapan: _kisi);
      _yanit.clear();
      _odak.unfocus();
      _bilgiGoster('Yanıtın ${kisiAdi(_hikaye.yazarEposta).split(' ').first} için gönderildi');
    } on YetkiHatasi catch (hata) {
      _bilgiGoster(hata.mesaj);
    }
  }

  Future<void> _silmeyiSor() async {
    _durdur();
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'Hikâye silinsin mi?',
      aciklama: 'Bu hikâye herkesten kaldırılır. Bu işlem geri alınamaz.',
      onayYazisi: 'Sil',
      tehlikeli: true,
    );
    if (!mounted) return;
    if (!onay) return _devam();
    Hikaye silinen = _hikaye;
    hikayeyiSil(silinen, yapan: _kisi);
    _grupNesnesi.hikayeler.remove(silinen);
    if (_grupNesnesi.hikayeler.isEmpty) {
      mesajGoster(context, 'Hikâye silindi'); // görüntüleyici kapanıyor: akışta gösterilir
      return _kapat();
    }
    _bilgiGoster('Hikâye silindi');
    setState(() => _sira = math.min(_sira, _grupNesnesi.hikayeler.length - 1));
    _baslat();
  }

  // Başkasının hikâyesi: şikâyet et ya da kişiyi engelle
  Future<void> _secenekler() async {
    _durdur();
    Hikaye h = _hikaye;
    bool engellendi = await icerikSecenekleriGoster(
      context,
      hedefTuru: hedefHikaye,
      hedefId: h.id,
      yazarEposta: h.yazarEposta,
      sikayetBasligi: 'Hikâyeyi şikâyet et',
    );
    if (!mounted) return;
    if (!engellendi) return _devam();
    // Engellenen kişinin hikâyeleri hemen kalkar, sıradaki kişiye geçilir
    if (_gruplar.length == 1) return _kapat();
    setState(() {
      _gruplar.removeAt(_grup);
      _grup = math.min(_grup, _gruplar.length - 1);
      _sira = _grupNesnesi.ilkGorulmemis(_kisi);
    });
    _baslat();
  }

  Future<void> _gorenleriGoster() async {
    _durdur();
    Hikaye h = _hikaye;
    List<String> gorenler = h.gorenler.toList();
    await altPencere<void>(
      context,
      baslik: 'Görüntüleyenler',
      aciklama: '${gorenler.length} kişi gördü · ${h.tepkiler.length} tepki · '
          '${h.yanitlar.length} yanıt',
      icerik: (context, yenile) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (gorenler.isEmpty)
            const BosDurum(
              ikon: Icons.visibility_outlined,
              baslik: 'Henüz kimse görmedi',
              aciklama: 'Hikâyeni görenler burada listelenir.',
              veri: ['hikayeGorulmeleri'],
            ),
          for (String eposta in gorenler)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  YuvarlakAvatar(eposta: eposta, boyut: 36),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: Text(kisiAdi(eposta),
                        style: YaziStilleri.metin, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (h.tepkiler[eposta] != null)
                    Text(h.tepkiler[eposta]!, style: const TextStyle(fontSize: 20)),
                ],
              ),
            ),
          if (h.yanitlar.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukL),
            Text('Yanıtlar', style: YaziStilleri.kartBasligi),
            for (HikayeYaniti y in h.yanitlar.reversed)
              Padding(
                padding: const EdgeInsets.only(top: Olculer.boslukS),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    YuvarlakAvatar(eposta: y.yazarEposta, boyut: 28),
                    const SizedBox(width: Olculer.boslukS),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(
                            text: '${kisiAdi(y.yazarEposta)}  ',
                            style: const TextStyle(fontWeight: YaziAgirligi.altBaslik),
                          ),
                          TextSpan(text: y.metin),
                        ]),
                        style: YaziStilleri.metin,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
    _devam();
  }

  @override
  Widget build(BuildContext context) {
    Hikaye h = _hikaye;
    bool kendim = h.yazarEposta == _kisi.eposta;
    // Masaüstü: Esc kapatır, ok tuşları önceki/sonraki hikâyeye geçer
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _kapat,
        const SingleActivator(LogicalKeyboardKey.arrowRight): _sonraki,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _onceki,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Transform.translate(
              offset: Offset(0, _surukleme),
              child: Opacity(
                opacity: (1 - _surukleme / 500).clamp(0.4, 1.0),
                child: Column(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        key: const ValueKey('hikaye-alani'),
                        behavior: HitTestBehavior.opaque,
                        onTapUp: _dokunuldu,
                        onLongPressStart: (_) => _durdur(),
                        onLongPressEnd: (_) => _devam(),
                        onVerticalDragUpdate: (d) =>
                            setState(() => _surukleme = math.max(0, _surukleme + d.delta.dy)),
                        onVerticalDragEnd: (d) {
                          if (_surukleme > 120 || (d.primaryVelocity ?? 0) > 800) return _kapat();
                          setState(() => _surukleme = 0);
                        },
                        onHorizontalDragEnd: (d) {
                          double hiz = d.primaryVelocity ?? 0;
                          if (hiz < -250) _kisiyeGec(1);
                          if (hiz > 250) _kisiyeGec(-1);
                        },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(Olculer.kartKose),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 200),
                                  child: KeyedSubtree(key: ValueKey(h.id), child: _icerik(h)),
                                ),
                                const Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  height: 190,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        // Belirli bir çizgide bitmesin diye giderek yavaşlar
                                        colors: [
                                          Color(0x66000000),
                                          Color(0x4D000000),
                                          Color(0x1F000000),
                                          Color(0x08000000),
                                          Color(0x00000000),
                                        ],
                                        stops: [0, 0.3, 0.62, 0.82, 1],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: Olculer.boslukS,
                                  left: Olculer.boslukS,
                                  right: Olculer.boslukXs,
                                  child: Column(
                                    children: [
                                      _ilerlemeCubuklari(),
                                      const SizedBox(height: Olculer.boslukS),
                                      _ust(h, kendim),
                                    ],
                                  ),
                                ),
                                if (h.tur != hikayeYazi && h.metin.isNotEmpty) _aciklama(h.metin),
                                if (_ucanEmoji != null) _ucanEmojiKatmani(_ucanEmoji!),
                                Positioned(
                                  top: 64,
                                  left: Olculer.boslukL,
                                  right: Olculer.boslukL,
                                  child: IgnorePointer(
                                    child: AnimatedOpacity(
                                      duration: Sureler.normal,
                                      opacity: _bilgi == null ? 0 : 1,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: Olculer.boslukL, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: const Color(0xCC000000),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            _bilgi ?? '',
                                            textAlign: TextAlign.center,
                                            style:
                                                const TextStyle(color: Colors.white, fontSize: 14),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    kendim ? _kendiAltCubugum(h) : _yanitCubugu(h),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _icerik(Hikaye h) {
    switch (h.tur) {
      case hikayeYazi:
        return Container(
          color: Color(h.zemin),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(Olculer.boslukXxl),
          child: Text(
            h.metin,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              height: 1.3,
              fontWeight: YaziAgirligi.altBaslik,
            ),
          ),
        );
      case hikayeVideo:
        // Video önizlemesi: gerçek oynatıcı Firebase/Storage aşamasında. Şimdilik kare
        // hikâye süresince yavaşça yakınlaşır.
        return AnimatedBuilder(
          animation: _ilerleme,
          builder: (context, child) =>
              Transform.scale(scale: 1 + 0.08 * _ilerleme.value, child: child),
          child: HikayeGorseli(yol: h.gorsel!, yukleniyorRengi: const Color(0xFF1A1A1A)),
        );
      default:
        return HikayeGorseli(yol: h.gorsel!, yukleniyorRengi: const Color(0xFF1A1A1A));
    }
  }

  Widget _ilerlemeCubuklari() {
    int adet = _grupNesnesi.hikayeler.length;
    return AnimatedBuilder(
      animation: _ilerleme,
      builder: (context, _) => Row(
        children: [
          for (int i = 0; i < adet; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: SizedBox(
                    height: 2.5,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(color: Color(0x4DFFFFFF)),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: i < _sira
                              ? 1
                              : i == _sira
                                  ? _ilerleme.value
                                  : 0,
                          child: const ColoredBox(color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ust(Hikaye h, bool kendim) {
    const TextStyle beyaz =
        TextStyle(color: Colors.white, fontSize: 14, fontWeight: YaziAgirligi.altBaslik);
    return Row(
      children: [
        YuvarlakAvatar(eposta: h.yazarEposta, boyut: 32),
        const SizedBox(width: Olculer.boslukS),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  kendim ? 'Hikâyen' : kisiAdi(h.yazarEposta),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: beyaz,
                ),
              ),
              const SizedBox(width: Olculer.boslukS),
              Text(
                kisaZaman(h.olusturma),
                style: const TextStyle(color: Color(0xB3FFFFFF), fontSize: 13),
              ),
              if (h.tur == hikayeVideo) ...[
                const SizedBox(width: 6),
                const Icon(Icons.videocam_outlined, size: 16, color: Color(0xB3FFFFFF)),
              ],
            ],
          ),
        ),
        if (kendim || _kisi.rol == rolAdmin)
          IconButton(
            tooltip: 'Hikâyeyi sil',
            onPressed: _silmeyiSor,
            icon: const Icon(Icons.more_horiz, color: Colors.white),
          )
        else
          IconButton(
            key: const ValueKey('hikaye-secenekler'),
            tooltip: 'Seçenekler',
            onPressed: _secenekler,
            icon: const Icon(Icons.more_horiz, color: Colors.white),
          ),
        IconButton(
          tooltip: 'Kapat',
          onPressed: _kapat,
          icon: const Icon(Icons.close, color: Colors.white),
        ),
      ],
    );
  }

  Widget _aciklama(String metin) => Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0x99000000), Color(0x00000000)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                Olculer.boslukL, Olculer.boslukXxl, Olculer.boslukL, Olculer.boslukL),
            child: Text(
              metin,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.35),
            ),
          ),
        ),
      );

  Widget _ucanEmojiKatmani(String emoji) => IgnorePointer(
        child: Center(
          child: TweenAnimationBuilder<double>(
            key: ValueKey(_emojiSayaci),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            onEnd: () => setState(() => _ucanEmoji = null),
            builder: (context, t, child) => Opacity(
              opacity: (1 - t).clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, -60 * t),
                child: Transform.scale(scale: 0.6 + 0.9 * t, child: child),
              ),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 72)),
          ),
        ),
      );

  Widget _yanitCubugu(Hikaye h) {
    String? benimTepkim = h.tepkiler[_kisi.eposta];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          Olculer.boslukM, Olculer.boslukS, Olculer.boslukS, Olculer.boslukS),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (String emoji in hikayeTepkileri)
                Semantics(
                  button: true,
                  selected: benimTepkim == emoji,
                  label: 'Tepki $emoji',
                  child: GestureDetector(
                    key: ValueKey('tepki-$emoji'),
                    onTap: () => _tepki(emoji),
                    child: AnimatedContainer(
                      duration: Sureler.normal,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: benimTepkim == emoji ? const Color(0x33FFFFFF) : Colors.transparent,
                      ),
                      child: AnimatedScale(
                        duration: Sureler.normal,
                        scale: benimTepkim == emoji ? 1.15 : 1,
                        child: Text(emoji, style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('hikaye-yanit'),
                  controller: _yanit,
                  focusNode: _odak,
                  maxLength: enFazlaYanit,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _gonder(),
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  cursorColor: Colors.white,
                  decoration: InputDecoration(
                    hintText: '${kisiAdi(h.yazarEposta).split(' ').first} için yanıt yaz…',
                    hintStyle: const TextStyle(color: Color(0x99FFFFFF)),
                    counterText: '',
                    filled: false,
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: Olculer.boslukL, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: Color(0x66FFFFFF)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: const BorderSide(color: Colors.white),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Yanıtı gönder',
                onPressed: _gonder,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kendiAltCubugum(Hikaye h) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukS, vertical: Olculer.boslukXs),
      child: Row(
        children: [
          TextButton.icon(
            key: const ValueKey('hikaye-gorenler'),
            onPressed: _gorenleriGoster,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            icon: const Icon(Icons.visibility_outlined, size: 20),
            label: Text(
              '${h.gorenler.length} görüntülenme'
              '${h.tepkiler.isEmpty ? '' : ' · ${h.tepkiler.length} tepki'}',
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Sil',
            onPressed: _silmeyiSor,
            icon: const Icon(Icons.delete_outline, color: Colors.white),
          ),
        ],
      ),
    );
  }
}
