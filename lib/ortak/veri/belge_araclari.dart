import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'ikon_tablosu.dart';
import 'kisi_kimlikleri.dart';

// Belge alanlarını güvenle okuyan ve iki belge arasındaki farkı bulan küçük araçlar

String yaziOku(Map<String, dynamic> v, String alan, [String yoksa = '']) =>
    v[alan] is String ? v[alan] as String : yoksa;
String? yaziVarsa(Map<String, dynamic> v, String alan) =>
    v[alan] is String ? v[alan] as String : null;
int sayiOku(Map<String, dynamic> v, String alan, [int yoksa = 0]) =>
    v[alan] is num ? (v[alan] as num).toInt() : yoksa;
bool evetMi(Map<String, dynamic> v, String alan, [bool yoksa = false]) =>
    v[alan] is bool ? v[alan] as bool : yoksa;
DateTime zamanOku(Map<String, dynamic> v, String alan) =>
    zamanVarsa(v, alan) ?? DateTime.fromMillisecondsSinceEpoch(0);
DateTime? zamanVarsa(Map<String, dynamic> v, String alan) =>
    v[alan] is Timestamp ? (v[alan] as Timestamp).toDate() : null;
List<String> yaziListesi(Map<String, dynamic> v, String alan) => [
      if (v[alan] is List)
        for (Object? x in v[alan] as List)
          if (x is String) x,
    ];
Map<String, dynamic> haritaOku(Map<String, dynamic> v, String alan) =>
    v[alan] is Map ? (v[alan] as Map).map((a, d) => MapEntry('$a', d)) : {};
Timestamp? zamanYaz(DateTime? z) => z == null ? null : Timestamp.fromDate(z);

// Kişi kümeleri: uygulamada e-posta, veritabanında kimlik
List<String> kimlikler(Iterable<String> epostalar) => [for (String e in epostalar) kimligeCevir(e)];
Set<String> epostalar(Map<String, dynamic> v, String alan) =>
    {for (String k in yaziListesi(v, alan)) epostayaCevir(k)};

bool belgelerAyni(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && belgelerAyni(a[k], b[k]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (!belgelerAyni(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

// update() için fark. [kumeler]: liste alanları; yalnızca eklenen ya da çıkan kişi yazılır.
// [haritalar]: kişi başına kayıt tutan alanlar; yalnızca değişen anahtar yazılır. Böylece aynı
// anda aynı belgeyi değiştiren iki kişi birbirinin kaydını silmez.
Map<FieldPath, Object?> belgeFarki(
  Map<String, dynamic> eski,
  Map<String, dynamic> yeni, {
  Set<String> kumeler = const {},
  Set<String> haritalar = const {},
}) {
  Map<FieldPath, Object?> fark = {};
  yeni.forEach((alan, deger) {
    Object? onceki = eski[alan];
    if (belgelerAyni(deger, onceki)) return;
    FieldPath yol = FieldPath([alan]);
    if (kumeler.contains(alan) && deger is List && onceki is List) {
      List<Object?> eklenen = deger.where((x) => !onceki.contains(x)).toList();
      List<Object?> cikan = onceki.where((x) => !deger.contains(x)).toList();
      if (cikan.isEmpty && eklenen.isNotEmpty) {
        fark[yol] = FieldValue.arrayUnion(eklenen);
        return;
      }
      if (eklenen.isEmpty && cikan.isNotEmpty) {
        fark[yol] = FieldValue.arrayRemove(cikan);
        return;
      }
    }
    if (haritalar.contains(alan) && deger is Map && onceki is Map) {
      deger.forEach((k, d) {
        if (!belgelerAyni(d, onceki[k])) fark[FieldPath([alan, '$k'])] = d;
      });
      for (Object? k in onceki.keys) {
        if (!deger.containsKey(k)) fark[FieldPath([alan, '$k'])] = FieldValue.delete();
      }
      return;
    }
    fark[yol] = deger;
  });
  return fark;
}

// ---------------- İKONLAR ----------------

String ikonAdi(IconData ikon) {
  for (MapEntry<String, IconData> e in ikonTablosu.entries) {
    if (e.value == ikon) return e.key;
  }
  return '';
}

IconData ikonBul(String ad, [IconData yoksa = Icons.notifications]) => ikonTablosu[ad] ?? yoksa;
