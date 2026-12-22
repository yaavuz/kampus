import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:shared_preferences/shared_preferences.dart';

import 'tema.dart';

// ORTAK ÇEKİRDEK — Görünüm (açık / karanlık mod)
// Kişinin seçimi telefonda saklanır, veritabanına yazılmaz. Renklerin karşılıkları
// tema.dart'taki Renkler sınıfındadır; bu dosya yalnızca hangi modun geçerli olduğuna karar verir.

enum GorunumSecimi {
  telefon('Telefona uy'),
  acik('Açık'),
  karanlik('Karanlık');

  final String ad;
  const GorunumSecimi(this.ad);
}

const String _anahtar = 'gorunum';

// Seçim yapılmadıysa "Açık": güncelleme kimsenin uygulamasını aniden karartmaz
final ValueNotifier<GorunumSecimi> gorunumSecimi = ValueNotifier(GorunumSecimi.acik);

// Uygulama açılırken bir kez çağrılır; okunamazsa açık modla devam edilir
Future<void> gorunumuYukle() async {
  try {
    String? ad = (await SharedPreferences.getInstance()).getString(_anahtar);
    gorunumSecimi.value = GorunumSecimi.values.asNameMap()[ad] ?? GorunumSecimi.acik;
  } catch (hata) {
    debugPrint('Görünüm okunamadı: $hata');
  }
}

// Seçim hemen uygulanır; saklanamazsa yalnızca bu açılışta geçerli olur
Future<void> gorunumSec(GorunumSecimi secim) async {
  gorunumSecimi.value = secim;
  try {
    await (await SharedPreferences.getInstance()).setString(_anahtar, secim.name);
  } catch (hata) {
    debugPrint('Görünüm saklanamadı: $hata');
  }
}

bool karanlikMi(GorunumSecimi secim, Brightness telefon) => switch (secim) {
      GorunumSecimi.acik => false,
      GorunumSecimi.karanlik => true,
      GorunumSecimi.telefon => telefon == Brightness.dark,
    };

// MaterialApp'i sarar. Seçim ya da telefonun ayarı değişince renkleri değiştirir ve açık olan
// ekranları yerlerinde yeniden çizer: sayfa, yazılan metin ve kaydırma konumu korunur.
class GorunumKapsami extends StatefulWidget {
  final WidgetBuilder builder;

  const GorunumKapsami({super.key, required this.builder});

  @override
  State<GorunumKapsami> createState() => _GorunumKapsamiState();
}

class _GorunumKapsamiState extends State<GorunumKapsami> with WidgetsBindingObserver {
  bool get _olmasiGereken => karanlikMi(
        gorunumSecimi.value,
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
      );

  @override
  void initState() {
    super.initState();
    Renkler.karanlik = _olmasiGereken;
    gorunumSecimi.addListener(_uygula);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    gorunumSecimi.removeListener(_uygula);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _uygula();

  void _uygula() {
    if (Renkler.karanlik == _olmasiGereken) return;
    setState(() => Renkler.karanlik = _olmasiGereken);
    // Renkler context'ten okunmadığı için bütün alt parçalar tek tek yenilenir
    void yenile(Element parca) {
      parca.markNeedsBuild();
      parca.visitChildren(yenile);
    }

    (context as Element).visitChildren(yenile);
  }

  @override
  Widget build(BuildContext context) {
    // Telefonun saat ve pil simgeleri zeminde okunsun
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Renkler.karanlik ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Builder(builder: widget.builder),
    );
  }
}
