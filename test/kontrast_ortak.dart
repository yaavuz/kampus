import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/ortak/tema.dart';

// Ekrandaki yazı ve ikonların, arkalarındaki zeminle kontrastını ölçen ortak yardımcı.
// Zemin, üst parçalardaki ilk opak renge kadar karıştırılarak bulunur. Fotoğraf üstündeki
// yazılar ölçülemez (fotoğraf bir üst parça değildir); onlar her modda aynı renktedir.

double kontrast(Color a, Color b) {
  double x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Color _zemin(Element yazi) {
  List<Color> katmanlar = [];
  yazi.visitAncestorElements((ust) {
    Widget w = ust.widget;
    Color? renk;
    if (w is ColoredBox) renk = w.color;
    if (w is DecoratedBox && w.decoration is BoxDecoration) {
      BoxDecoration d = w.decoration as BoxDecoration;
      renk = d.color ?? d.gradient?.colors.last;
    }
    if (w is DecoratedBox && w.decoration is ShapeDecoration) {
      renk = (w.decoration as ShapeDecoration).color;
    }
    if (w is Material && w.type != MaterialType.transparency) {
      renk = w.color ?? Theme.of(ust).colorScheme.surface;
    }
    if (renk == null || renk.a == 0) return true;
    katmanlar.add(renk);
    return renk.a < 1;
  });
  Color sonuc = Renkler.zemin;
  for (Color k in katmanlar.reversed) {
    sonuc = Color.alphaBlend(k, sonuc);
  }
  return sonuc;
}

// Okunmayan yazıların listesi: küçük yazıda 4,5, büyük yazıda ve ikonda 3'ün altı.
// Pasif düğme ve alan yazıları ölçülmez (WCAG de bunları dışarıda tutar).
const List<Color> _pasifler = [Colors.white38, Colors.white10]; // Flutter'ın pasif açılır listesi

List<String> okunmayanlar(WidgetTester tester) {
  Set<String> sonuc = {};
  for (Element e in find.byType(RichText).evaluate()) {
    void incele(InlineSpan span, TextStyle? ust) {
      TextStyle? stil = ust?.merge(span.style) ?? span.style;
      if (span is! TextSpan) return;
      String yazi = (span.text ?? '').trim();
      Color? renk = stil?.color;
      if (yazi.isNotEmpty &&
          renk != null &&
          renk.a > 0 &&
          renk != DurumRenkleri.pasifYazi &&
          !_pasifler.contains(renk)) {
        String aile = stil?.fontFamily ?? '';
        bool ikon = aile == 'MaterialIcons' || aile.startsWith('packages/phosphor');
        double boyut = stil?.fontSize ?? 14;
        bool buyuk = boyut >= 24 ||
            (boyut >= 18.5 && (stil?.fontWeight ?? FontWeight.w400).value >= FontWeight.w700.value);
        Color zemin = _zemin(e);
        double oran = kontrast(Color.alphaBlend(renk, zemin), zemin);
        if (oran < (ikon || buyuk ? 3 : 4.5)) {
          sonuc.add('${ikon ? 'ikon ${yazi.codeUnits.first.toRadixString(16)}' : '"$yazi"'}: '
              '${oran.toStringAsFixed(1)} '
              '(${renk.toARGB32().toRadixString(16)} / ${zemin.toARGB32().toRadixString(16)})');
        }
      }
      for (InlineSpan alt in span.children ?? const []) {
        incele(alt, stil);
      }
    }

    incele((e.widget as RichText).text, null);
  }
  return sonuc.toList();
}
