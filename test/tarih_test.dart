import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';

// "Bugün" sabit değil: saat ilerleyince tarihe bağlı kurallar da ilerler
void main() {
  test('gün geçince askı biter ve etkinlik geçmişe düşer', () {
    DateTime Function() eski = bugunSaati;
    addTearDown(() => bugunSaati = eski);
    UyeBilgisi aski = UyeBilgisi(askiBitis: bugun.add(const Duration(days: 3)));
    Etkinlik atolye = etkinlikler.firstWhere((e) => e.ad == 'Flutter Atölyesi');
    expect(aski.askida, isTrue);
    expect(yaklasanMi(atolye, bugun), isTrue);

    DateTime ileri = bugun.add(const Duration(days: 5));
    bugunSaati = () => ileri;
    expect(aski.askida, isFalse);
    expect(yaklasanMi(atolye, bugun), isFalse);
  });
}
