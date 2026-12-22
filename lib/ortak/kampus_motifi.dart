import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tema.dart';

// KAMPÜS MOTİFİ: logodaki sütunlar ve üstlerindeki dalgalar (kampüs + sinyal).
// Boş ekranlarda ve etkinlik biletinde süs olarak kullanılır; anlam taşımadığı için
// ekran okuyucuya söylenmez.
class KampusMotifi extends StatelessWidget {
  final double genislik;
  final double yukseklik;
  final Color? renk;

  const KampusMotifi({
    super.key,
    required this.genislik,
    required this.yukseklik,
    this.renk,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(genislik, yukseklik),
        painter: _MotifCizici(renk ?? Renkler.petrolAcik),
      ),
    );
  }
}

class _MotifCizici extends CustomPainter {
  final Color renk;
  const _MotifCizici(this.renk);

  static const int _sutunSayisi = 9;
  static const int _dalgaSayisi = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset merkez = Offset(size.width / 2, size.height);
    final double kalinlik = size.width * 0.035;
    final double enBuyuk = math.min(size.width / 2, size.height) - kalinlik / 2;

    // Dalgalar: aynı merkezden açılan yarım halkalar
    final Paint cizgi = Paint()
      ..color = renk
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = kalinlik;
    double yaricap = enBuyuk;
    for (int i = 0; i < _dalgaSayisi; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: merkez, radius: yaricap),
        math.pi * 1.14,
        math.pi * 0.72,
        false,
        cizgi,
      );
      yaricap -= kalinlik * 2.1;
    }

    // Sütunlar: en içteki dalganın altını dolduran, tepesi yuvarlak çubuklar
    final Paint dolgu = Paint()..color = renk;
    final double adim = yaricap * 2 / _sutunSayisi;
    for (int i = 0; i < _sutunSayisi; i++) {
      double x = merkez.dx - yaricap + adim * (i + 0.5);
      double uzaklik = x - merkez.dx;
      double boy = math.sqrt(math.max(0, yaricap * yaricap - uzaklik * uzaklik));
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(x - adim * 0.3, size.height - boy, x + adim * 0.3, size.height),
          topLeft: Radius.circular(adim * 0.3),
          topRight: Radius.circular(adim * 0.3),
        ),
        dolgu,
      );
    }
  }

  @override
  bool shouldRepaint(_MotifCizici eski) => eski.renk != renk;
}

// ETKİNLİK BİLETİ: üstte etkinlik (petrol zemin, motif), yırtma çizgisi, altta katılım kodu.
class EtkinlikBileti extends StatelessWidget {
  final String durum; // ör. "Katılıyorsun"
  final String baslik;
  final String zaman;
  final String yer;
  final String kod;

  const EtkinlikBileti({
    super.key,
    required this.durum,
    required this.baslik,
    required this.zaman,
    required this.yer,
    required this.kod,
  });

  @override
  Widget build(BuildContext context) {
    final TextStyle acik = YaziStilleri.yardimci.copyWith(color: Colors.white);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Olculer.kartKose),
      child: Column(
        children: [
          ColoredBox(
            color: Renkler.petrolKoyu,
            child: Stack(
              children: [
                const Positioned(
                  right: -26,
                  bottom: 0,
                  child: KampusMotifi(genislik: 170, yukseklik: 85, renk: Color(0x1FFFFFFF)),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(Olculer.boslukL),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(durum, style: YaziStilleri.etiket.copyWith(color: Colors.white)),
                      const SizedBox(height: Olculer.boslukXs),
                      Text(baslik, style: YaziStilleri.altBaslik.copyWith(color: Colors.white)),
                      const SizedBox(height: Olculer.boslukM),
                      Text(zaman, style: acik),
                      const SizedBox(height: 2),
                      Text(yer, style: acik),
                    ],
                  ),
                ),
              ],
            ),
          ),
          CustomPaint(
              size: const Size(double.infinity, 20),
              painter: _YirtmaCizgisi(Renkler.petrolAcik, Renkler.petrolYazi)),
          Container(
            width: double.infinity,
            color: Renkler.petrolAcik,
            padding: const EdgeInsets.fromLTRB(
              Olculer.boslukL,
              Olculer.boslukXs,
              Olculer.boslukL,
              Olculer.boslukL,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Katılım kodun', style: YaziStilleri.bilgi),
                const SizedBox(height: Olculer.boslukXs),
                SelectableText(
                  kod,
                  style: YaziStilleri.anaBaslik.copyWith(letterSpacing: 6),
                ),
                const SizedBox(height: Olculer.boslukXs),
                Text('Girişte görevliye bu kodu göster.', style: YaziStilleri.bilgi),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Biletin iki parçası arasındaki kesik çizgi; iki yanda yarım daire çentik
class _YirtmaCizgisi extends CustomPainter {
  final Color zeminRengi;
  final Color cizgiRengi;

  const _YirtmaCizgisi(this.zeminRengi, this.cizgiRengi);

  @override
  void paint(Canvas canvas, Size size) {
    final double orta = size.height / 2;
    final double r = orta - 1;
    Path zemin = Path()..addRect(Offset.zero & size);
    Path centik = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, orta), radius: r))
      ..addOval(Rect.fromCircle(center: Offset(size.width, orta), radius: r));
    canvas.drawPath(
      Path.combine(PathOperation.difference, zemin, centik),
      Paint()..color = zeminRengi,
    );
    final Paint cizgi = Paint()
      ..color = cizgiRengi.withValues(alpha: 0.4)
      ..strokeWidth = 1.5;
    for (double x = r + 8; x + 5 < size.width - r - 6; x += 10) {
      canvas.drawLine(Offset(x, orta), Offset(x + 5, orta), cizgi);
    }
  }

  @override
  bool shouldRepaint(_YirtmaCizgisi eski) =>
      eski.zeminRengi != zeminRengi || eski.cizgiRengi != cizgiRengi;
}
