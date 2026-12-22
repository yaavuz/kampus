import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tema.dart';

// Kampüs360 logosu, vektör olarak: üç hilal kemer (sinyal / çatı) ve dört sütun.
// assets/images/kampus360_logo.webp görselinin ölçüleriyle birebir çizildi;
// arka planı yoktur, istenen renkte çizilir (ör. koyu zeminde beyaz) ve her
// boyutta keskin kalır.
//
// Ölçüler logonun 1932 birimlik çizim alanındandır; çizim yalnızca şeklin
// kapladığı kutuya (_alan) sığdırılır, boşluk bırakılmaz.
class Kampus360Logo extends StatelessWidget {
  final double yukseklik;
  final Color renk;

  const Kampus360Logo({super.key, this.yukseklik = 96, this.renk = Renkler.koyu});

  // En-boy oranı: şeklin kapladığı kutu
  static double get oran => _LogoCizici._alan.width / _LogoCizici._alan.height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Kampüs360 logosu',
      image: true,
      child: CustomPaint(
        size: Size(yukseklik * oran, yukseklik),
        painter: _LogoCizici(renk),
      ),
    );
  }
}

// Hilal kemer: üstte dış elips yayı, altta iç elips yayı; uçlarda sivrilerek birleşir
class _Kemer {
  final double merkezX, uc; // yatay merkez ve uçların y konumu
  final double disMerkezY, disYaricapX, disYaricapY;
  final double icMerkezY, icYaricapX, icYaricapY;
  const _Kemer(this.merkezX, this.uc, this.disMerkezY, this.disYaricapX, this.disYaricapY,
      this.icMerkezY, this.icYaricapX, this.icYaricapY);
}

class _LogoCizici extends CustomPainter {
  final Color renk;
  _LogoCizici(this.renk);

  static const Rect _alan = Rect.fromLTRB(404, 144, 1526, 1780);

  static const List<_Kemer> _kemerler = [
    _Kemer(965, 520, 470, 555, 320, 644, 584, 392),
    _Kemer(965, 688, 640, 471, 297, 777, 484, 337),
    _Kemer(966, 833, 790, 400, 262, 900, 407, 285),
  ];

  // Sütunlar: sol kenar, sağ kenar, üst (yuvarlak ucun en üstü); hepsinin altı 1780
  static const List<List<double>> _sutunlar = [
    [700, 784, 805],
    [840, 924, 726],
    [1000, 1084, 720],
    [1148, 1231, 782],
  ];
  static const double _taban = 1780;

  // Elips üzerinde, verilen y'den geçen sol ucun açısı (0 = sağ, saat yönünün tersi yukarı)
  static double _ucAcisi(double merkezY, double yaricapY, double y) {
    double sinus = ((merkezY - y) / yaricapY).clamp(-1.0, 1.0);
    return math.asin(sinus); // sağ uç açısı; sol uç π - bu
  }

  Path _kemerYolu(_Kemer k) {
    const int adim = 48;
    Path yol = Path();
    // Dış yay: sol uçtan tepeden geçerek sağ uca
    double disSag = _ucAcisi(k.disMerkezY, k.disYaricapY, k.uc);
    double disSol = math.pi - disSag;
    for (int i = 0; i <= adim; i++) {
      double a = disSol + (disSag - disSol) * i / adim;
      Offset n = Offset(
          k.merkezX + k.disYaricapX * math.cos(a), k.disMerkezY - k.disYaricapY * math.sin(a));
      i == 0 ? yol.moveTo(n.dx, n.dy) : yol.lineTo(n.dx, n.dy);
    }
    // İç yay: sağ uçtan geri sol uca
    double icSag = _ucAcisi(k.icMerkezY, k.icYaricapY, k.uc);
    double icSol = math.pi - icSag;
    for (int i = 0; i <= adim; i++) {
      double a = icSag + (icSol - icSag) * i / adim;
      yol.lineTo(k.merkezX + k.icYaricapX * math.cos(a), k.icMerkezY - k.icYaricapY * math.sin(a));
    }
    return yol..close();
  }

  Path _sutunYolu(List<double> s) {
    double sol = s[0], sag = s[1], ust = s[2];
    double r = (sag - sol) / 2;
    return Path()
      ..moveTo(sol, _taban)
      ..lineTo(sol, ust + r)
      ..arcToPoint(Offset(sag, ust + r), radius: Radius.circular(r))
      ..lineTo(sag, _taban)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    double olcek = size.height / _alan.height;
    canvas.save();
    canvas.scale(olcek);
    canvas.translate(-_alan.left, -_alan.top);
    Paint boya = Paint()
      ..color = renk
      ..isAntiAlias = true;
    for (_Kemer k in _kemerler) {
      canvas.drawPath(_kemerYolu(k), boya);
    }
    for (List<double> s in _sutunlar) {
      canvas.drawPath(_sutunYolu(s), boya);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LogoCizici eski) => eski.renk != renk;
}
