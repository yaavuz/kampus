import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'tema.dart';

// Giriş ekranının tam ekran, sessiz ve döngülü video arka planı.
//   1. Önce poster görseli görünür (videonun ilk karesi) — video yüklenene kadar
//   2. Video hazır olunca posterin üstünde yumuşakça belirir ve sessiz döngüde oynar
//   3. Video yüklenemezse (ağ, tarayıcı, test ortamı) poster statik arka plan olarak kalır
//   4. Cihazda "hareketi azalt" açıksa video oynatılmaz, poster gösterilir
//   5. Dikey ekranda (telefon) 9:16 sürüm oynar: her sahne kişiler kadrajda kalacak
//      şekilde ayrı ayrı kırpıldı ve daha küçüktür (mobil veri için). Ekran döndürülünce
//      uygun sürüme geçilir.
// Videonun son karesi ilk karesiyle aynıdır; döngü geçişi fark edilmez.
// Kaynaklar: assets/video/KAYNAKLAR.md
const String girisVideosu = 'assets/video/giris_arka_plan.mp4'; // 1920x1080, yatay
const String girisPosteri = 'assets/video/giris_poster.jpg';
const String girisVideosuDikey = 'assets/video/giris_arka_plan_dikey.mp4'; // 720x1280
const String girisPosteriDikey = 'assets/video/giris_poster_dikey.jpg';

class GirisArkaPlani extends StatefulWidget {
  const GirisArkaPlani({super.key});

  @override
  State<GirisArkaPlani> createState() => _GirisArkaPlaniState();
}

class _GirisArkaPlaniState extends State<GirisArkaPlani> {
  VideoPlayerController? _video;
  bool _oynuyor = false;
  bool? _dikey; // oynayan sürüm: true = 9:16 telefon, false = 16:9

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    bool hareketAzalt = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    Size ekran = MediaQuery.sizeOf(context);
    bool dikey = ekran.width < ekran.height;
    if (_dikey == dikey) return;
    // İlk açılış ya da ekran döndü: uygun sürüme geç
    _dikey = dikey;
    _video?.dispose();
    _video = null;
    _oynuyor = false;
    if (!hareketAzalt) _baslat(dikey);
  }

  Future<void> _baslat(bool dikey) async {
    VideoPlayerController video = VideoPlayerController.asset(
      dikey ? girisVideosuDikey : girisVideosu,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true), // arka plandaki müziği kesmesin
    );
    _video = video;
    try {
      await video.initialize();
      await video.setVolume(0); // sessiz: tarayıcılar yalnızca sessiz videoyu otomatik oynatır
      await video.setLooping(true);
      await video.play();
      // Bu arada ekran dönüp başka sürüme geçildiyse bu sonucu yok say
      if (mounted && _video == video) setState(() => _oynuyor = video.value.isPlaying);
    } catch (_) {
      // Video açılamadı: poster statik arka plan olarak kalır
      if (mounted && _video == video) setState(() => _oynuyor = false);
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    VideoPlayerController? video = _video;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Poster: her zaman en altta (yüklenme ve hata durumu için)
        Image.asset(
          _dikey == true ? girisPosteriDikey : girisPosteri,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, hata, iz) => const ColoredBox(color: Renkler.koyu),
        ),
        if (video != null && video.value.isInitialized)
          AnimatedOpacity(
            opacity: _oynuyor ? 1 : 0,
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOut,
            // object-fit: cover, ortalanmış
            child: ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: video.value.size.width,
                  height: video.value.size.height,
                  child: VideoPlayer(video),
                ),
              ),
            ),
          ),
        // Hafif siyah saydam degrade: form her sahnede okunur kalsın
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x59000000), Color(0x40000000), Color(0x8C000000)],
              stops: [0, 0.45, 1],
            ),
          ),
        ),
      ],
    );
  }
}
