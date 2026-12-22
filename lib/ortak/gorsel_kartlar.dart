import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_d_duyurular/duyuru_verileri.dart';
import 'fotograf.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';
import 'yardimcilar.dart';

// FOTOĞRAF ODAKLI KARTLAR
// Kampüs akışı, etkinlikler, kulüpler ve duyurularda kullanılan ortak kart sistemi.
// Fotoğraf kartın tamamını kaplar; yazılar alttaki koyu degrade üstünde beyaz durur.
//
//   KapakGorseli          → fotoğraf (yumuşak belirme, iskelet, yedek kapak)
//   FotoKart              → bütün fotoğraflı kartların ortak iskeleti
//   OneCikanEtkinlikKarti → büyük yatay kart (akışın üst karuseli)
//   KucukEtkinlikKarti    → kare küçük kart (yatay listeler)
//   EtkinlikFotoKarti     → tam genişlik fotoğraflı kart (Etkinlikler, görsel görünüm)
//   KulupKarti            → fotoğraflı kulüp satırı (Kulüpler listesi)
//   DuyuruGorselKarti     → türe göre duyuru kartı (resmî sade, kulüp fotoğraflı, uygulama minimal)
//   YatayKartDizisi       → yatay kaydırılan kart dizisi (isteğe bağlı sayfa göstergesi)
//   KartIskeleti          → görsel yüklenirken görünen iskelet zemin
//   SolukGorsel           → geçmiş içerik için soluk (gri tonlu) fotoğraf

// Ortak ölçüler
class FotoKartOlculeri {
  static const double kose = 20;
  static const double oneCikanYukseklik = 185;
  static const double kucukBoyut = 155;
  static const double kartArasi = 12;
}

// Fotoğraf üstündeki yarı saydam koyu etiket zemini (her fotoğrafta okunur)
const Color _camZemin = Color(0x59000000); // %35 siyah

// Görsel yüklenirken görünen iskelet zemin. Bilerek hareketsizdir: sürekli dönen
// bir animasyon hem pil harcar hem de görsel hızlı yüklendiğinde göz yorar.
class KartIskeleti extends StatelessWidget {
  final double? genislik;
  final double? yukseklik;
  final double kose;

  const KartIskeleti({super.key, this.genislik, this.yukseklik, this.kose = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: genislik,
      height: yukseklik,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kose),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Renkler.acikGri, Renkler.kartZemini, Renkler.acikGri],
        ),
      ),
    );
  }
}

// Kapak görseli. Görsel yoksa veya açılamazsa boş/bozuk alan yerine içeriğin
// kendi renginden ve ikonundan oluşan bir yedek kapak gösterir.
class KapakGorseli extends StatelessWidget {
  final String? gorsel; // görselin adresi (fotograf.dart)
  final IconData ikon; // yedek kapakta görünen ikon
  final Color renk; // yedek kapağın zemin rengi
  final Color ikonRengi;
  final Alignment hizalama; // fotoğraf kırpılırken hangi bölgesi görünsün

  const KapakGorseli({
    super.key,
    required this.gorsel,
    required this.ikon,
    required this.renk,
    required this.ikonRengi,
    this.hizalama = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    if (gorsel == null) return _yedekKapak();

    return LayoutBuilder(
      builder: (context, alan) {
        // Görseli kartın gerçek boyutunda çöz: bellek ve çizim maliyeti düşer.
        // Kaynak görseller 800 px olduğundan daha büyük çözmenin faydası yok.
        int? cozumGenisligi;
        if (alan.maxWidth.isFinite) {
          double piksel = alan.maxWidth * MediaQuery.devicePixelRatioOf(context);
          cozumGenisligi = math.min(piksel.round(), 800);
        }
        return Image(
          image: gorselSaglayici(gorsel!, cozumGenisligi: cozumGenisligi),
          fit: BoxFit.cover,
          alignment: hizalama,
          gaplessPlayback: true,
          // Yüklenene kadar iskelet, yüklenince yumuşak belirme
          frameBuilder: (context, child, kare, hemenYuklendi) {
            if (hemenYuklendi) return child;
            return Stack(
              fit: StackFit.expand,
              children: [
                const KartIskeleti(),
                AnimatedOpacity(
                  opacity: kare == null ? 0 : 1,
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOut,
                  child: child,
                ),
              ],
            );
          },
          errorBuilder: (context, hata, iz) => _yedekKapak(),
        );
      },
    );
  }

  Widget _yedekKapak() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [renk, Color.lerp(renk, ikonRengi, 0.35)!],
        ),
      ),
      child: Stack(
        children: [
          // Köşede büyük, soluk ikon: düz renkten daha canlı bir kapak
          Positioned(
            right: -18,
            top: -10,
            child: Icon(ikon, size: 120, color: ikonRengi.withValues(alpha: 0.18)),
          ),
          Center(child: Icon(ikon, size: 40, color: ikonRengi.withValues(alpha: 0.85))),
        ],
      ),
    );
  }
}

// Bütün fotoğraflı kartların ortak iskeleti: fotoğraf + degrade + içerik +
// basınca hafif küçülme. `heroEtiketi` verilirse fotoğraf detay sayfasına
// geçerken kayarak büyür.
class FotoKart extends StatefulWidget {
  final String? gorsel;
  final IconData ikon;
  final Color renk;
  final Color ikonRengi;
  final Widget icerik;
  final void Function()? tiklandi;
  final String? semantik; // ekran okuyucu için kartın özeti
  final double? genislik;
  final double? yukseklik;
  final double kose;
  final Object? heroEtiketi;
  final Alignment hizalama;
  final EdgeInsetsGeometry icBosluk;
  final bool soluk; // geçmiş içerik: fotoğraf gri tonlu gösterilir

  const FotoKart({
    super.key,
    required this.gorsel,
    required this.ikon,
    required this.renk,
    required this.ikonRengi,
    required this.icerik,
    this.tiklandi,
    this.semantik,
    this.genislik,
    this.yukseklik,
    this.kose = FotoKartOlculeri.kose,
    this.heroEtiketi,
    this.hizalama = Alignment.center,
    this.icBosluk = const EdgeInsets.all(14),
    this.soluk = false,
  });

  @override
  State<FotoKart> createState() => _FotoKartState();
}

class _FotoKartState extends State<FotoKart> {
  bool _basili = false;

  @override
  Widget build(BuildContext context) {
    Widget kapak = KapakGorseli(
      gorsel: widget.gorsel,
      ikon: widget.ikon,
      renk: widget.renk,
      ikonRengi: widget.ikonRengi,
      hizalama: widget.hizalama,
    );
    if (widget.heroEtiketi != null) {
      kapak = Hero(tag: widget.heroEtiketi!, child: kapak);
    }
    if (widget.soluk) kapak = SolukGorsel(child: kapak);

    return Semantics(
      button: widget.tiklandi != null,
      label: widget.semantik,
      child: AnimatedScale(
        scale: _basili ? 0.97 : 1,
        duration: Sureler.kisa,
        curve: Curves.easeOut,
        child: Container(
          width: widget.genislik,
          height: widget.yukseklik,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.kose),
            boxShadow: const [
              BoxShadow(color: Color(0x1F000000), blurRadius: 14, offset: Offset(0, 6)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.kose),
            child: Stack(
              fit: StackFit.expand,
              children: [
                kapak,
                // Üstte hafif, altta güçlü koyu degrade: yazı okunur, fotoğraf kararmaz
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x47000000),
                        Color(0x00000000),
                        Color(0x00000000),
                        Color(0x8C000000),
                        Color(0xD9000000),
                      ],
                      stops: [0, 0.3, 0.42, 0.75, 1],
                    ),
                  ),
                ),
                Padding(padding: widget.icBosluk, child: widget.icerik),
                // Dokunma alanı en üstte: kartın her yerine basılabilir
                Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: widget.tiklandi,
                    onHighlightChanged: (basili) => setState(() => _basili = basili),
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: Colors.black.withValues(alpha: 0.08),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Fotoğraf üstündeki küçük etiket (ör. "Gezi", "Dolu")
class CamEtiket extends StatelessWidget {
  final String yazi;
  final IconData? ikon;
  final Color zemin;

  const CamEtiket({super.key, required this.yazi, this.ikon, this.zemin = _camZemin});

  @override
  Widget build(BuildContext context) {
    return TurEtiketi(yazi: yazi, ikon: ikon, zemin: zemin, yaziRengi: Colors.white);
  }
}

// Fotoğraf üstündeki ikonlu küçük bilgi satırı (ör. saat, yer)
class _FotoBilgi extends StatelessWidget {
  final IconData ikon;
  final String yazi;

  const _FotoBilgi({required this.ikon, required this.yazi});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 13, color: Colors.white70),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            yazi,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, height: 1.2, color: Colors.white70),
          ),
        ),
      ],
    );
  }
}

// Etkinliğin türüne uygun etiket ikonu
IconData etkinlikTurIkonu(Etkinlik etkinlik) =>
    etkinlik.tur == 'Gezi' ? Icons.landscape_outlined : Icons.event_outlined;

// "28 Kasım · 14:00"
String etkinlikZamani(Etkinlik etkinlik) =>
    '${etkinlik.tarih.day} ${aylar[etkinlik.tarih.month - 1]} · ${saatYazisi(etkinlik.tarih)}';

// Detay sayfasına geçişte aynı fotoğrafı eşlemek için Hero etiketi
Object etkinlikHeroEtiketi(Etkinlik etkinlik, String yer) => 'etkinlik-$yer-${etkinlik.ad}';

// Doluluğa göre gerçek veriden durum etiketi: "Dolu", "Son 7 yer" veya yok
String? kontenjanEtiketi(Etkinlik etkinlik) {
  int kalan = etkinlik.kontenjan - etkinlik.katilimciSayisi;
  if (kalan <= 0) return 'Dolu';
  if (kalan <= etkinlik.kontenjan * 0.25) return 'Son $kalan yer';
  return null;
}

// Büyük yatay etkinlik kartı: üstte tür ve kontenjan durumu, altta başlık,
// tarih-saat ve yer. Genişliği bulunduğu alana göre ayarlanır.
class OneCikanEtkinlikKarti extends StatelessWidget {
  final Etkinlik etkinlik;
  final void Function() tiklandi;
  final Object? heroEtiketi;

  const OneCikanEtkinlikKarti({
    super.key,
    required this.etkinlik,
    required this.tiklandi,
    this.heroEtiketi,
  });

  @override
  Widget build(BuildContext context) {
    String? durum = kontenjanEtiketi(etkinlik);
    return FotoKart(
      gorsel: etkinlik.kapak,
      ikon: etkinlik.ikon,
      renk: etkinlik.renk,
      ikonRengi: etkinlik.ikonRengi,
      tiklandi: tiklandi,
      heroEtiketi: heroEtiketi,
      yukseklik: FotoKartOlculeri.oneCikanYukseklik,
      icBosluk: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      semantik: '${etkinlik.ad}, ${etkinlikZamani(etkinlik)}, ${etkinlik.yer}',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CamEtiket(yazi: etkinlik.tur, ikon: etkinlikTurIkonu(etkinlik)),
              const Spacer(),
              if (durum != null)
                CamEtiket(
                  yazi: durum,
                  // Dolu etkinlik kırmızı, son yerler koyu: dikkat çeker ama bağırmaz
                  zemin: durum == 'Dolu' ? Renkler.kirmizi : Renkler.koyu,
                ),
            ],
          ),
          const Spacer(),
          Text(
            etkinlik.ad,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: YaziTipi.baslik,
              fontSize: 20,
              height: 1.2,
              fontWeight: YaziAgirligi.anaBaslik,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(child: _FotoBilgi(ikon: Icons.schedule, yazi: etkinlikZamani(etkinlik))),
              const SizedBox(width: Olculer.boslukM),
              Flexible(child: _FotoBilgi(ikon: Icons.place_outlined, yazi: etkinlik.yer)),
            ],
          ),
        ],
      ),
    );
  }
}

// Kare küçük etkinlik kartı: üstte küçük tür etiketi, altta ad ve tarih
class KucukEtkinlikKarti extends StatelessWidget {
  final Etkinlik etkinlik;
  final void Function() tiklandi;
  final double boyut;
  final Object? heroEtiketi;

  const KucukEtkinlikKarti({
    super.key,
    required this.etkinlik,
    required this.tiklandi,
    this.boyut = FotoKartOlculeri.kucukBoyut,
    this.heroEtiketi,
  });

  @override
  Widget build(BuildContext context) {
    return FotoKart(
      gorsel: etkinlik.kapak,
      ikon: etkinlik.ikon,
      renk: etkinlik.renk,
      ikonRengi: etkinlik.ikonRengi,
      tiklandi: tiklandi,
      heroEtiketi: heroEtiketi,
      genislik: boyut,
      yukseklik: boyut,
      kose: 18,
      icBosluk: const EdgeInsets.all(12),
      semantik: '${etkinlik.ad}, ${etkinlikZamani(etkinlik)}',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CamEtiket(yazi: etkinlik.tur),
          const Spacer(),
          Text(
            etkinlik.ad,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              height: 1.25,
              fontWeight: YaziAgirligi.altBaslik,
              letterSpacing: -0.2,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            etkinlikZamani(etkinlik),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, height: 1.2, color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

// Geçmiş içerik için soluk fotoğraf: renkleri büyük ölçüde gri tona çeker
class SolukGorsel extends StatelessWidget {
  final Widget child;

  const SolukGorsel({super.key, required this.child});

  // %20 doygunluk: renk izi kalır, ama "bitti" olduğu hemen anlaşılır
  static const List<double> _matris = [
    0.4252, 0.5722, 0.0026, 0, 0, //
    0.1702, 0.8272, 0.0026, 0, 0, //
    0.1702, 0.5722, 0.2576, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(colorFilter: const ColorFilter.matrix(_matris), child: child);
  }
}

// Kısa ay adı: "Kasım" → "Kas"
String kisaAy(DateTime tarih) => aylar[tarih.month - 1].substring(0, 3);

// Fotoğraf üstündeki tarih kutusu: büyük gün, altında kısa ay
class _FotoTarihKutusu extends StatelessWidget {
  final DateTime tarih;

  const _FotoTarihKutusu({required this.tarih});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '${tarih.day}',
            style: const TextStyle(
              fontFamily: YaziTipi.baslik,
              fontSize: 18,
              height: 1.1,
              fontWeight: YaziAgirligi.anaBaslik,
              color: Renkler.koyu,
            ),
          ),
          Text(
            kisaAy(tarih),
            style: const TextStyle(
              fontSize: 11,
              height: 1.2,
              fontWeight: YaziAgirligi.altBaslik,
              color: Renkler.koyuGri,
            ),
          ),
        ],
      ),
    );
  }
}

// Fotoğraf üstünde kontenjan: ince beyaz doluluk çubuğu ve "32/40 kişi"
class _FotoKontenjan extends StatelessWidget {
  final Etkinlik etkinlik;

  const _FotoKontenjan({required this.etkinlik});

  @override
  Widget build(BuildContext context) {
    bool dolu = kontenjanDoluMu(etkinlik);
    double oran = etkinlik.kontenjan == 0
        ? 0
        : (etkinlik.katilimciSayisi / etkinlik.kontenjan).clamp(0.0, 1.0);
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: oran,
              minHeight: 3,
              backgroundColor: Colors.white24,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: Olculer.boslukS),
        Flexible(
          child: Text(
            dolu
                ? 'Dolu · ${etkinlik.katilimciSayisi}/${etkinlik.kontenjan}'
                : '${etkinlik.katilimciSayisi}/${etkinlik.kontenjan} kişi',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.2,
              fontWeight: dolu ? YaziAgirligi.altBaslik : YaziAgirligi.vurgu,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

// Tam genişlikte fotoğraflı etkinlik kartı (Etkinlikler ekranı, görsel görünüm):
// üstte tarih kutusu ve tür etiketi, altta başlık, saat-yer ve kontenjan.
// Geçmiş etkinlikte fotoğraf soluklaşır ve "Tamamlandı" etiketi çıkar.
class EtkinlikFotoKarti extends StatelessWidget {
  final Etkinlik etkinlik;
  final void Function() tiklandi;
  final bool gecmis;
  final Object? heroEtiketi;

  const EtkinlikFotoKarti({
    super.key,
    required this.etkinlik,
    required this.tiklandi,
    this.gecmis = false,
    this.heroEtiketi,
  });

  static const double yukseklik = 210;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Olculer.kartArasi + 2),
      child: FotoKart(
        gorsel: etkinlik.kapak,
        ikon: etkinlik.ikon,
        renk: etkinlik.renk,
        ikonRengi: etkinlik.ikonRengi,
        tiklandi: tiklandi,
        heroEtiketi: heroEtiketi,
        soluk: gecmis,
        yukseklik: yukseklik,
        icBosluk: const EdgeInsets.fromLTRB(14, 14, 16, 16),
        semantik: '${etkinlik.ad}, ${etkinlikZamani(etkinlik)}, ${etkinlik.yer}'
            '${gecmis ? ', tamamlandı' : ''}',
        icerik: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FotoTarihKutusu(tarih: etkinlik.tarih),
                const SizedBox(width: Olculer.boslukS),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.end,
                    children: [
                      CamEtiket(yazi: etkinlik.tur, ikon: etkinlikTurIkonu(etkinlik)),
                      if (gecmis) const CamEtiket(yazi: 'Tamamlandı', zemin: Renkler.koyu),
                      if (etkinlikDurumYazisi(etkinlik) != null)
                        CamEtiket(
                          yazi: etkinlikDurumYazisi(etkinlik)!,
                          zemin: etkinlik.iptalEdildi ? Renkler.kirmizi : Renkler.koyu,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              etkinlik.ad,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: YaziTipi.baslik,
                fontSize: 19,
                height: 1.2,
                fontWeight: YaziAgirligi.anaBaslik,
                letterSpacing: -0.4,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Flexible(child: _FotoBilgi(ikon: Icons.schedule, yazi: saatYazisi(etkinlik.tarih))),
                const SizedBox(width: Olculer.boslukM),
                Flexible(child: _FotoBilgi(ikon: Icons.place_outlined, yazi: etkinlik.yer)),
              ],
            ),
            const SizedBox(height: Olculer.boslukS),
            _FotoKontenjan(etkinlik: etkinlik),
          ],
        ),
      ),
    );
  }
}

// Kulüp satırı (Kulüpler listesi): solda kare fotoğraf; sağda ad, tek satır açıklama,
// kategori ve üye sayısı.
class KulupKarti extends StatelessWidget {
  final Kulup kulup;
  final void Function() tiklandi;
  final Object? heroEtiketi;

  const KulupKarti({
    super.key,
    required this.kulup,
    required this.tiklandi,
    this.heroEtiketi,
  });

  @override
  Widget build(BuildContext context) {
    Widget kapak = KapakGorseli(
      gorsel: kulup.kapak,
      ikon: kulup.ikon,
      renk: kulup.renk,
      ikonRengi: kulup.ikonRengi,
    );
    if (heroEtiketi != null) kapak = Hero(tag: heroEtiketi!, child: kapak);
    return Kart(
      tiklandi: tiklandi,
      child: Row(
        children: [
          SizedBox.square(
            dimension: 72,
            child: ClipRRect(borderRadius: BorderRadius.circular(12), child: kapak),
          ),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kulup.ad,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi,
                ),
                if (kulup.aciklama.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    kulup.aciklama,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.yardimci,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '${kulup.kategori} · ${kulup.uyeSayisi} üye',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Form ekranlarının üstündeki özet kartı (üyelik başvurusu, katılım formu):
// dokunulamaz, kısa fotoğraflı kart. "Neye başvuruyorum?" sorusunu yanıtlar.
class KulupOzetKarti extends StatelessWidget {
  final Kulup kulup;

  const KulupOzetKarti({super.key, required this.kulup});

  @override
  Widget build(BuildContext context) {
    return FotoKart(
      gorsel: kulup.kapak,
      ikon: kulup.ikon,
      renk: kulup.renk,
      ikonRengi: kulup.ikonRengi,
      yukseklik: 150,
      kose: 18,
      icBosluk: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      semantik: '${kulup.ad}, ${kulup.kategori}, ${kulup.uyeSayisi} üye',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CamEtiket(yazi: kulup.kategori),
          const Spacer(),
          Text(
            kulup.ad,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: YaziTipi.baslik,
              fontSize: 19,
              height: 1.2,
              fontWeight: YaziAgirligi.anaBaslik,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          _FotoBilgi(ikon: Icons.people_outline, yazi: '${kulup.uyeSayisi} üye'),
        ],
      ),
    );
  }
}

class EtkinlikOzetKarti extends StatelessWidget {
  final Etkinlik etkinlik;

  const EtkinlikOzetKarti({super.key, required this.etkinlik});

  @override
  Widget build(BuildContext context) {
    return FotoKart(
      gorsel: etkinlik.kapak,
      ikon: etkinlik.ikon,
      renk: etkinlik.renk,
      ikonRengi: etkinlik.ikonRengi,
      yukseklik: 190,
      kose: 18,
      icBosluk: const EdgeInsets.fromLTRB(14, 14, 16, 16),
      semantik: '${etkinlik.ad}, ${etkinlikZamani(etkinlik)}, ${etkinlik.yer}',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FotoTarihKutusu(tarih: etkinlik.tarih),
              const SizedBox(width: Olculer.boslukS),
              Expanded(
                child: Align(
                  alignment: Alignment.topRight,
                  child: CamEtiket(yazi: etkinlik.tur, ikon: etkinlikTurIkonu(etkinlik)),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            etkinlik.ad,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: YaziTipi.baslik,
              fontSize: 19,
              height: 1.2,
              fontWeight: YaziAgirligi.anaBaslik,
              letterSpacing: -0.4,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(child: _FotoBilgi(ikon: Icons.schedule, yazi: saatYazisi(etkinlik.tarih))),
              const SizedBox(width: Olculer.boslukM),
              Flexible(child: _FotoBilgi(ikon: Icons.place_outlined, yazi: etkinlik.yer)),
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          _FotoKontenjan(etkinlik: etkinlik),
        ],
      ),
    );
  }
}

// Kulüp detayına geçişte aynı fotoğrafı eşlemek için Hero etiketi
Object kulupHeroEtiketi(Kulup kulup) => 'kulup-${kulup.ad}';

// Duyuru detayına geçişte aynı fotoğrafı eşlemek için Hero etiketi
Object duyuruHeroEtiketi(Duyuru duyuru, String yer) => 'duyuru-$yer-${duyuru.baslik}';

// Duyuru kartı: türe göre üç ayrı düzen.
//  • Resmî     → fotoğrafsız, sade ve ciddi: siyah "Resmî" etiketi, başlık, özet, birim
//  • Kulüp     → tam fotoğraflı, canlı: kulüp adı, başlık ve tarih fotoğraf üstünde
//  • Uygulama  → minimal: siyah ikon kutusu, başlık ve kısa açıklama
// Kulüp duyurusunun fotoğrafı yoksa kulübün rengi ve ikonuyla yedek kapak görünür.
class DuyuruGorselKarti extends StatelessWidget {
  final Duyuru duyuru;
  final void Function() tiklandi;
  final Object? heroEtiketi; // yalnızca fotoğraflı (kulüp) kartta kullanılır
  final double fotoYuksekligi;
  final bool altBosluk; // listede kartlar arası boşluk

  const DuyuruGorselKarti({
    super.key,
    required this.duyuru,
    required this.tiklandi,
    this.heroEtiketi,
    this.fotoYuksekligi = 190,
    this.altBosluk = true,
  });

  @override
  Widget build(BuildContext context) {
    if (duyuru.uygulama) return _uygulamaKarti();
    if (duyuru.resmi) return _resmiKart();

    Widget kart = FotoKart(
      gorsel: duyuru.gorsel,
      ikon: duyuru.ikon,
      renk: duyuru.renk,
      ikonRengi: duyuru.ikonRengi,
      tiklandi: tiklandi,
      heroEtiketi: heroEtiketi,
      yukseklik: fotoYuksekligi,
      icBosluk: const EdgeInsets.fromLTRB(14, 14, 16, 16),
      semantik: 'Kulüp duyurusu: ${duyuru.baslik}, ${duyuru.birim}, ${duyuru.tarih}',
      icerik: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CamEtiket(yazi: 'Kulüp', ikon: Icons.groups_outlined),
          const Spacer(),
          _FotoBilgi(ikon: Icons.groups_outlined, yazi: duyuru.birim),
          const SizedBox(height: 4),
          Text(
            duyuru.baslik,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: YaziTipi.baslik,
              fontSize: 18,
              height: 1.2,
              fontWeight: YaziAgirligi.anaBaslik,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${duyuru.ozet} · ${duyuru.tarih}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, height: 1.2, color: Colors.white70),
          ),
        ],
      ),
    );
    return altBosluk
        ? Padding(padding: const EdgeInsets.only(bottom: Olculer.kartArasi + 2), child: kart)
        : kart;
  }

  // Resmî duyuru: fotoğrafsız, sade ve ciddi
  Widget _resmiKart() {
    return Kart(
      tiklandi: tiklandi,
      disBosluk: altBosluk ? const EdgeInsets.only(bottom: Olculer.kartArasi) : EdgeInsets.zero,
      icBosluk: const EdgeInsets.all(Olculer.boslukL),
      child: Semantics(
        label: 'Resmî duyuru: ${duyuru.baslik}, ${duyuru.birim}, ${duyuru.tarih}',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TurEtiketi(
                  yazi: 'Resmî',
                  ikon: Icons.verified_outlined,
                  zemin: Renkler.petrol,
                  yaziRengi: Colors.white,
                ),
                const SizedBox(width: Olculer.boslukS),
                Expanded(
                  child: Text(
                    duyuru.tarih,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.bilgi,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Olculer.boslukM),
            Text(
              duyuru.baslik,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: YaziStilleri.kartBasligi.copyWith(fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              duyuru.ozet,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, height: 1.35, color: Renkler.yaziGrisi),
            ),
            const SizedBox(height: Olculer.boslukM),
            Divider(height: 1, thickness: 1, color: Renkler.gri),
            const SizedBox(height: Olculer.boslukS + 2),
            Row(
              children: [
                Icon(Icons.account_balance_outlined, size: 14, color: Renkler.yaziGrisi),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    duyuru.birim,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.bilgi.copyWith(fontWeight: YaziAgirligi.vurgu),
                  ),
                ),
                Text(
                  'Detaylar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: YaziAgirligi.vurgu,
                    color: Renkler.petrolYazi,
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: Renkler.petrolYazi),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Uygulama duyurusu: minimal, ikonlu
  Widget _uygulamaKarti() {
    return Kart(
      tiklandi: tiklandi,
      disBosluk: altBosluk ? const EdgeInsets.only(bottom: Olculer.kartArasi) : EdgeInsets.zero,
      child: Semantics(
        label: 'Uygulama duyurusu: ${duyuru.baslik}, ${duyuru.tarih}',
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Renkler.petrol,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(duyuru.ikon, size: 22, color: Colors.white),
            ),
            const SizedBox(width: Olculer.boslukM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const TurEtiketi(yazi: 'Uygulama', ikon: Icons.phone_iphone),
                      const SizedBox(width: Olculer.boslukS),
                      Expanded(
                        child: Text(
                          duyuru.tarih,
                          textAlign: TextAlign.end,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.bilgi,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    duyuru.baslik,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    duyuru.ozet,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, height: 1.35, color: Renkler.yaziGrisi),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Yatay kaydırılan kart dizisi.
//  • sayfali: true  → kartlar ekranın ~%86'sı genişliğinde, birer birer kayar,
//                     yanlarda komşu kartlar görünür, altta sayfa göstergesi olur.
//  • sayfali: false → sabit genişlikli kartlar serbestçe kayar (küçük kartlar).
// Dizi sayfa kenarına kadar uzanır; ilk ve son kart sayfa kenarı boşluğuyla hizalanır.
class YatayKartDizisi extends StatefulWidget {
  final int adet;
  final double yukseklik;
  final Widget Function(BuildContext context, int sira) kartOlustur;
  final bool sayfali;

  const YatayKartDizisi({
    super.key,
    required this.adet,
    required this.yukseklik,
    required this.kartOlustur,
    this.sayfali = false,
  });

  @override
  State<YatayKartDizisi> createState() => _YatayKartDizisiState();
}

class _YatayKartDizisiState extends State<YatayKartDizisi> {
  final PageController _sayfaKontrol = PageController(viewportFraction: 0.86);
  int _seciliSayfa = 0;

  @override
  void dispose() {
    _sayfaKontrol.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Gölgeler kesilmesin diye listeye alttan-üstten biraz pay bırakılır
    const double golgePayi = 6;

    // Web ve masaüstünde fareyle sürükleyerek de kaydırılabilsin
    // (Flutter varsayılan olarak yalnızca dokunmayla kaydırır)
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      child: widget.sayfali ? _sayfaliDizi(golgePayi) : _serbestDizi(golgePayi),
    );
  }

  Widget _serbestDizi(double golgePayi) {
    return SizedBox(
      height: widget.yukseklik + golgePayi * 2,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari, vertical: golgePayi),
        itemCount: widget.adet,
        separatorBuilder: (context, sira) => const SizedBox(width: FotoKartOlculeri.kartArasi),
        itemBuilder: widget.kartOlustur,
      ),
    );
  }

  Widget _sayfaliDizi(double golgePayi) {
    return Column(
      children: [
        SizedBox(
          height: widget.yukseklik + golgePayi * 2,
          child: PageView.builder(
            controller: _sayfaKontrol,
            itemCount: widget.adet,
            onPageChanged: (sayfa) => setState(() => _seciliSayfa = sayfa),
            itemBuilder: (context, sira) => Padding(
              padding: EdgeInsets.symmetric(
                horizontal: FotoKartOlculeri.kartArasi / 2,
                vertical: golgePayi,
              ),
              child: widget.kartOlustur(context, sira),
            ),
          ),
        ),
        if (widget.adet > 1) ...[
          const SizedBox(height: Olculer.boslukS),
          _SayfaGostergesi(adet: widget.adet, secili: _seciliSayfa),
        ],
      ],
    );
  }
}

// Karusel altındaki noktalar: seçili olan uzun kapsül olur
class _SayfaGostergesi extends StatelessWidget {
  final int adet;
  final int secili;

  const _SayfaGostergesi({required this.adet, required this.secili});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$adet karttan ${secili + 1}. kart',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (int i = 0; i < adet; i++)
            AnimatedContainer(
              duration: Sureler.normal,
              curve: Curves.easeOut,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == secili ? 18 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == secili ? Renkler.petrolYazi : Renkler.gri,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
}
