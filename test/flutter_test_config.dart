import 'dart:async';

import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';

// Bütün testlerden önce çalışır: "bugün" sabit bir güne ayarlanır ki tarihe bağlı
// kuralların sonucu testin çalıştığı güne göre değişmesin.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  bugunSaati = () => DateTime(2026, 11, 24);
  await testMain();
}
