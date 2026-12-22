import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';

// ENGEL LİSTESİ — engellenen içeriğin sunucudan hiç gelmemesi
//
//   engelListeleri/{uid}   { kisi, kisiler [uid] }   engellediklerim ve beni engelleyenler
//
// Sunucu her içerik okumasında bu listeye bakar (firestore.rules, engelsiz). Kurallar sorguyu
// süzmez, yalnızca kabul ya da reddeder; bu yüzden sorgular da listedekileri dışarıda bırakır.
// Asıl kayıt engellemeler koleksiyonudur: liste ona göre düzeltilir ve sunucu yalnızca
// engellemeler ile tutarlı değişikliği kabul eder. Eski kayıtlar da ilk girişte tamamlanır.

class _EngelListesi {
  final Set<String> kisiler;
  _EngelListesi(this.kisiler);
}

_EngelListesi? _liste;

List<String> _engelliler(Oturum o) =>
    o.admin ? const [] : ((_liste?.kisiler.toList() ?? [])..sort());

// Değişince içerik sorguları yeniden kurulur (Esitleme.sorguDurumu)
String engelDurumu(Oturum o) => _engelliler(o).join(',');

const int _sorguSiniri = 10; // Firestore "şunlar hariç" süzgecinde en çok 10 değer kabul eder

// Sorguyu, [yazarAlani] engel listesinde olmayan kayıtlarla sınırlar. Sınırı aşan liste
// kimlik sırasına göre bölünür: her sorgu kendi aralığına bakar, sonuçlar çakışmaz.
List<Query<Belge>> engelsizSorgular(Query<Belge> sorgu, String yazarAlani, Oturum o) =>
    sorguyuBol(sorgu, yazarAlani, _engelliler(o));

@visibleForTesting
List<Query<Belge>> sorguyuBol(Query<Belge> sorgu, String alan, List<String> engelliler) {
  if (engelliler.isEmpty) return [sorgu];
  List<Query<Belge>> sonuc = [];
  for (int i = 0; i < engelliler.length; i += _sorguSiniri) {
    int son = i + _sorguSiniri;
    Query<Belge> parca =
        sorgu.where(alan, whereNotIn: engelliler.sublist(i, son.clamp(0, engelliler.length)));
    if (i > 0) parca = parca.where(alan, isGreaterThanOrEqualTo: engelliler[i]);
    if (son < engelliler.length) parca = parca.where(alan, isLessThan: engelliler[son]);
    sonuc.add(parca);
  }
  return sonuc;
}

Esitleme<Object> engelListesiEsitlemesi() {
  Esitleyici.durulunca.add(_listeyiDuzelt);
  return Esitleme<_EngelListesi>(
    ad: 'Engel listesi',
    koleksiyon: 'engelListeleri',
    liste: () => [if (_liste != null) _liste!],
    yazilirMi: (_, __) => false, // _listeyiDuzelt yazar
    yaz: (l) => {'kisiler': l.kisiler.toList()..sort()},
    oku: (_, v, __) => _EngelListesi(yaziListesi(v, 'kisiler').toSet()),
    ekle: (l) => _liste = l,
    cikar: (l) {
      if (identical(_liste, l)) _liste = null;
    },
    sorgular: (k, o) => [k.where('kisi', isEqualTo: o.uid)],
  );
}

bool _duzeltiliyor = false;
final Set<String> _reddedilen = {}; // sunucunun kabul etmediği düzeltmeler: ısrar edilmez

// Bekleyen yazma kalmayınca çağrılır: engellemeler ile liste farklıysa iki tarafın listesini
// birlikte düzeltir.
void _listeyiDuzelt() {
  Oturum? o = Esitleyici.oturum;
  if (o == null || _duzeltiliyor) return;
  Set<String> olmasiGereken = {
    for (Engelleme e in engellemeler)
      if (e.engelleyenEposta == o.ben.eposta)
        kimligeCevir(e.engellenenEposta)
      else if (e.engellenenEposta == o.ben.eposta)
        kimligeCevir(e.engelleyenEposta),
  };
  Set<String> simdiki = _liste?.kisiler ?? const {};
  Map<String, bool> fark = {
    for (String k in olmasiGereken.difference(simdiki)) k: true,
    for (String k in simdiki.difference(olmasiGereken)) k: false,
  };
  String isaret(String k) => '${o.uid}|$k|${fark[k]}';
  _reddedilen.retainAll(fark.keys.map(isaret).toSet());
  fark.removeWhere((k, _) => _reddedilen.contains(isaret(k)));
  if (fark.isEmpty) return;
  _duzeltiliyor = true;
  Esitleyici.yazmayiBekle(() async {
    for (MapEntry<String, bool> f in fark.entries) {
      try {
        await _ikiListeyiYaz(o.uid, f.key, ekle: f.value);
      } catch (hata) {
        debugPrint('engelListeleri yazılamadı: $hata');
        _reddedilen.add(isaret(f.key));
      }
    }
  }()
      .whenComplete(() {
    _duzeltiliyor = false;
    Esitleyici.geldi();
  }));
}

Future<void> _ikiListeyiYaz(String ben, String oteki, {required bool ekle}) {
  CollectionReference<Belge> kolon = FirebaseFirestore.instance.collection('engelListeleri');
  WriteBatch toplu = FirebaseFirestore.instance.batch();
  for ((String, String) c in [(ben, oteki), (oteki, ben)]) {
    toplu.set(
      kolon.doc(c.$1),
      {
        'kisi': c.$1,
        'kisiler': ekle ? FieldValue.arrayUnion([c.$2]) : FieldValue.arrayRemove([c.$2]),
      },
      SetOptions(merge: true),
    );
  }
  return toplu.commit();
}
