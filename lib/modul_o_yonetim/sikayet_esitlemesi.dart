import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/sikayet_verileri.dart';
import '../modul_m_pazar/pazar_verileri.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';

// ŞİKÂYETLERİN VE YÖNETİM KAYITLARININ VERİTABANI BAĞLANTISI (Modül J ve O)
//
//   sikayetler/{tur_hedef_uid}     yalnızca şikâyet eden ve üniversite yönetimi okur
//   sikayetSayilari/{tur_hedef}    { kisiler }  yalnızca yönetim okur; kişi yalnızca kendini,
//                                  yalnızca gerçekten şikâyet ettiyse ekler
//   yonetimKayitlari/{id}          kulüp dışındaki işlem kayıtları; yalnızca yönetim okur
//
// Kaç kişinin şikâyet ettiğini öğrenciler bilemez. Şikâyetten sonra uygulama içeriği
// incelemeye almayı dener; sunucu ancak yeterli kişi şikâyet ettiyse kabul eder.

String _hedefKimligi(String tur, String id) => tur == hedefKullanici ? kimligeCevir(id) : id;

String _sayac(String tur, String hedefId) => '${tur}_${_hedefKimligi(tur, hedefId)}';

List<Esitleme<Object>> sikayetEsitlemeleri() {
  sikayetSonrasi = _sikayetiSay;
  sikayetSonuclaninca = _sayaciSifirla;
  bool kulupKaydi(IslemKaydi k) => kulupler.any((x) => x.ad == k.kulupAdi);
  return [
    Esitleme<Sikayet>(
      ad: 'Şikâyet',
      koleksiyon: 'sikayetler',
      liste: () => sikayetler,
      silinebilir: false,
      kimlikUret: (s) => '${_sayac(s.hedefTuru, s.hedefId)}_${kimligeCevir(s.bildirenEposta)}',
      yaz: (s) => {
        'no': s.no,
        'hedefTuru': s.hedefTuru,
        'hedefId': _hedefKimligi(s.hedefTuru, s.hedefId),
        'hedefKisi': kimligeCevir(s.hedefKisi ?? ''),
        'bildiren': kimligeCevir(s.bildirenEposta),
        'neden': s.neden,
        'aciklama': s.aciklama,
        'zaman': zamanYaz(s.zaman),
        'kanit': List.of(s.kanit),
        'durum': s.durum,
      },
      oku: (id, v, eski) {
        String tur = yaziOku(v, 'hedefTuru');
        String hedef = yaziOku(v, 'hedefId');
        String kisi = epostayaCevir(yaziOku(v, 'hedefKisi'));
        return (eski ??
            Sikayet(
              no: sayiOku(v, 'no'),
              hedefTuru: tur,
              hedefId: tur == hedefKullanici ? epostayaCevir(hedef) : hedef,
              hedefKisi: kisi.isEmpty ? null : kisi,
              bildirenEposta: epostayaCevir(yaziOku(v, 'bildiren')),
              neden: yaziOku(v, 'neden'),
              aciklama: yaziOku(v, 'aciklama'),
              zaman: zamanOku(v, 'zaman'),
              kanit: yaziListesi(v, 'kanit'),
            ))
          ..durum = yaziOku(v, 'durum');
      },
      sorgular: (k, o) => [o.admin ? k : k.where('bildiren', isEqualTo: o.uid)],
      sirala: (a, b) => a.zaman.compareTo(b.zaman),
    ),
    Esitleme<IslemKaydi>(
      ad: 'Yönetim kaydı',
      koleksiyon: 'yonetimKayitlari',
      liste: () => [
        for (IslemKaydi k in islemGecmisi)
          if (!kulupKaydi(k)) k,
      ],
      silinebilir: false,
      sessiz: true,
      yaz: (k) => {
        'alan': k.kulupAdi,
        'yapan': k.yapanEposta == '-' ? '' : kimligeCevir(k.yapanEposta),
        'yapanAd': k.yapanAd,
        'islem': k.islem,
        'ayrinti': k.ayrinti,
        'tarih': zamanYaz(k.tarih),
      },
      oku: (id, v, eski) =>
          eski ??
          IslemKaydi(
            kulupAdi: yaziOku(v, 'alan'),
            yapanEposta: yaziOku(v, 'yapan').isEmpty ? '-' : epostayaCevir(yaziOku(v, 'yapan')),
            yapanAd: yaziOku(v, 'yapanAd'),
            islem: yaziOku(v, 'islem'),
            ayrinti: yaziOku(v, 'ayrinti'),
            tarih: zamanOku(v, 'tarih'),
          ),
      ekle: (k) => islemGecmisi
        ..add(k)
        ..sort((a, b) => b.tarih.compareTo(a.tarih)),
      cikar: (k) => islemGecmisi.remove(k),
      sorgular: (k, o) => [if (o.admin) k],
    ),
  ];
}

Future<void> _sikayetiSay(Sikayet s) async {
  String? uid = Esitleyici.oturum?.uid;
  if (uid == null) return;
  await Esitleyici.simdiYaz(); // sunucu, sayaca yalnızca kayıtlı şikâyetin sahibini ekler
  FirebaseFirestore db = FirebaseFirestore.instance;
  try {
    await db.collection('sikayetSayilari').doc(_sayac(s.hedefTuru, s.hedefId)).set({
      'kisiler': FieldValue.arrayUnion([uid]),
    }, SetOptions(merge: true));
    if (s.hedefTuru == hedefGonderi) {
      await db.collection('gonderiler').doc(s.hedefId).update({'durum': gonderiGizli});
      gonderiGizlenmesiniKaydet(s.hedefId);
    } else if (s.hedefTuru == hedefIlan) {
      PazarIlani? ilan = ilanBul(s.hedefId);
      if (ilan == null) return;
      await db.collection('pazarIlanlari').doc(s.hedefId).update({
        'durum': ilanIncelemede,
        'incelemeOncesiDurum': ilan.durum,
      });
    }
  } on FirebaseException catch (h) {
    // Ret normaldir: henüz yeterli kişi şikâyet etmemiştir
    if (h.code != 'permission-denied') debugPrint('sikayetSayilari yazılamadı: $h');
  }
}

// İnceleme bitti: içerik yeniden ancak yeni şikâyetlerle gizlenebilsin
Future<void> _sayaciSifirla(String tur, String hedefId) async {
  try {
    await FirebaseFirestore.instance
        .collection('sikayetSayilari')
        .doc(_sayac(tur, hedefId))
        .delete();
  } catch (h) {
    debugPrint('sikayetSayilari silinemedi, yazılamadı: $h');
  }
}
