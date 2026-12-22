import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../modul_c_katilim/bildirim_servisi.dart';
import '../modul_c_katilim/katilim_verileri.dart' show olayEslesme;
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/firebase_baglantisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import '../ortak/veri/numara.dart';
import 'engel_listesi.dart';
import 'eslesme_verileri.dart';

// TAKİP, ENGEL VE EŞLEŞMELERİN VERİTABANI BAĞLANTISI (Modül J ve K)
//
//   takipler/{kim_kimi}        engellemeler/{kim_kimi}
//   engelListeleri/{uid}       sunucunun engelli içeriği vermemesi için (engel_listesi.dart)
//   tepkiler/{kim_kime}        beğen / geç. YALNIZCA sahibi okur.
//   eslesmeler/{a_b}           sunucu bu kaydı ancak iki taraf da birbirini beğendiyse kabul
//                              eder; böylece kimse karşı tarafın beğenisini öğrenemez.
// Belge kimliği çiftten üretilir: aynı ilişki iki kez kaydedilemez.

String _cift(String a, String b) => '${kimligeCevir(a)}_${kimligeCevir(b)}';

List<String> _siraliKimlikler(String a, String b) => [kimligeCevir(a), kimligeCevir(b)]..sort();

Eslesme _yeniEslesme(String a, String b, int no, DateTime zaman) => a.compareTo(b) <= 0
    ? Eslesme(no: no, birinciEposta: a, ikinciEposta: b, zaman: zaman)
    : Eslesme(no: no, birinciEposta: b, ikinciEposta: a, zaman: zaman);

List<Esitleme<Object>> iliskiEsitlemeleri() {
  eslesmeDenemesi = _eslesmeyiDene;
  return [
    Esitleme<Takip>(
      ad: 'Takip',
      koleksiyon: 'takipler',
      liste: () => takipler,
      ornekleriYukle: true,
      kimlikUret: (t) => _cift(t.takipEdenEposta, t.takipEdilenEposta),
      yaz: (t) => {
        'eden': kimligeCevir(t.takipEdenEposta),
        'edilen': kimligeCevir(t.takipEdilenEposta),
        'zaman': zamanYaz(t.zaman),
      },
      oku: (_, v, __) => Takip(
        takipEdenEposta: epostayaCevir(yaziOku(v, 'eden')),
        takipEdilenEposta: epostayaCevir(yaziOku(v, 'edilen')),
        zaman: zamanOku(v, 'zaman'),
      ),
      sorgular: (k, _) => [k],
    ),
    Esitleme<Engelleme>(
      ad: 'Engelleme',
      koleksiyon: 'engellemeler',
      liste: () => engellemeler,
      kimlikUret: (e) => _cift(e.engelleyenEposta, e.engellenenEposta),
      yaz: (e) => {
        'engelleyen': kimligeCevir(e.engelleyenEposta),
        'engellenen': kimligeCevir(e.engellenenEposta),
        'zaman': zamanYaz(e.zaman),
      },
      oku: (_, v, __) => Engelleme(
        engelleyenEposta: epostayaCevir(yaziOku(v, 'engelleyen')),
        engellenenEposta: epostayaCevir(yaziOku(v, 'engellenen')),
        zaman: zamanOku(v, 'zaman'),
      ),
      sorgular: (k, o) => [
        k.where('engelleyen', isEqualTo: o.uid),
        k.where('engellenen', isEqualTo: o.uid),
      ],
    ),
    engelListesiEsitlemesi(), // içerik sorgularından önce okunmalı
    Esitleme<Tepki>(
      ad: 'Beğeni',
      koleksiyon: 'tepkiler',
      liste: () => tepkiler,
      ornekleriYukle: true,
      kimlikUret: (t) => _cift(t.kimEposta, t.kimeEposta),
      yaz: (t) => {
        'kim': kimligeCevir(t.kimEposta),
        'kime': kimligeCevir(t.kimeEposta),
        'tur': t.tur,
        'zaman': zamanYaz(t.zaman),
      },
      oku: (_, v, __) => Tepki(
        kimEposta: epostayaCevir(yaziOku(v, 'kim')),
        kimeEposta: epostayaCevir(yaziOku(v, 'kime')),
        tur: yaziOku(v, 'tur'),
        zaman: zamanOku(v, 'zaman'),
      ),
      sorgular: (k, o) => [k.where('kim', isEqualTo: o.uid)],
    ),
    Esitleme<Eslesme>(
      ad: 'Eşleşme',
      koleksiyon: 'eslesmeler',
      liste: () => eslesmeler,
      kimlikUret: (e) => _siraliKimlikler(e.birinciEposta, e.ikinciEposta).join('_'),
      yaz: (e) => {
        'no': e.no,
        'kisiler': _siraliKimlikler(e.birinciEposta, e.ikinciEposta),
        'zaman': zamanYaz(e.zaman),
        'aktif': e.aktif,
        'bitis': zamanYaz(e.bitis),
      },
      oku: (_, v, __) {
        List<String> k = yaziListesi(v, 'kisiler');
        if (k.length != 2) return null;
        return _yeniEslesme(
            epostayaCevir(k[0]), epostayaCevir(k[1]), sayiOku(v, 'no'), zamanOku(v, 'zaman'))
          ..aktif = evetMi(v, 'aktif')
          ..bitis = zamanVarsa(v, 'bitis');
      },
      sorgular: (k, o) => [k.where('kisiler', arrayContains: o.uid)],
    ),
  ];
}

// Beğeniden sonra: karşı taraf da beğendiyse sunucu eşleşmeyi kabul eder, beğenmediyse
// reddeder. Ret normaldir ve kişiye "karşı taraf beğenmemiş" diye gösterilmez.
Future<void> _eslesmeyiDene(Kullanici ben, String hedefEposta) async {
  await Esitleyici.simdiYaz(); // kendi beğenim önce kaydedilmiş olmalı
  List<String> kisiler = _siraliKimlikler(ben.eposta, hedefEposta);
  try {
    await FirebaseFirestore.instance.collection('eslesmeler').doc(kisiler.join('_')).set({
      'no': kayitNo(0),
      'kisiler': kisiler,
      'zaman': Timestamp.now(),
      'aktif': true,
      'bitis': null,
    });
  } on FirebaseException catch (h) {
    if (h.code != 'permission-denied') debugPrint('eslesmeler yazılamadı: $h');
    return;
  }
  if (Esitleyici.oturum?.uid != ben.kimlik) return;
  Kullanici? hedef = kullanicilar.where((k) => k.eposta == hedefEposta).firstOrNull;
  if (hedef == null) return;
  for ((Kullanici, Kullanici) c in [(ben, hedef), (hedef, ben)]) {
    bildirimGonder(
      alici: c.$1.eposta,
      olay: olayEslesme,
      baslik: 'Yeni eşleşme',
      aciklama: '${c.$2.adSoyad} ile eşleştin. Merhaba demek için profiline bakabilirsin.',
      ikon: Icons.favorite_border,
      tur: 'genel',
      kaynak: 'eslesme:${kisiler.join(':')}:${DateTime.now().millisecondsSinceEpoch}',
    );
  }
  arkaPlanHatasiGoster('${hedef.adSoyad} ile eşleştin!');
}
