import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart' show Icons;

import '../modul_c_katilim/bildirim_servisi.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_k_kisiler/engel_listesi.dart';
import '../modul_l_gruplar/grup_esitlemesi.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'anonim_sahipler.dart';
import 'gonderi_verileri.dart';

// GÖNDERİLERİN VERİTABANI BAĞLANTISI (Modül J)
//
//   gonderiler/{g<no>}        yazar uid; anonim gönderide BOŞ, yalnızca takma ad vardır
//   gonderiYorumlari/{y<no>}  gönderinin görünürlüğünü de taşır (sorgu ve kurallar için)
//   anonimSahipler/{icerikId} { sahip }  yalnızca sahibi ve üniversite yönetimi okur
//   anonimYasaklar/{uid}      { bitis }  yönetim yazar, kişi kendininkini okur
//   anonimEngeller/{uid_no}   yalnızca engelleyen okur
//   kaydedilenler/{uid}       yalnızca sahibi okur
//
// Anonim yazarı başkasının cihazı bilemez. Bu yüzden (a) beğeni ve yorum bildirimini anonim
// yazarın kendi uygulaması oluşturur, (b) anonim engel yalnızca o gönderiyi ve yorumlarını
// gizler: aynı yazarın öteki gönderilerini gizlemek, gönderilerin aynı kişiye ait olduğunu
// ele verirdi.

class _Kaydedilen {
  final String eposta;
  final List<String> gonderiler;
  _Kaydedilen(this.eposta, this.gonderiler);
}

class _Sahip {
  final String icerikId;
  final String eposta;
  _Sahip(this.icerikId, this.eposta);
}

class _Yasak {
  final String eposta;
  final DateTime bitis;
  _Yasak(this.eposta, this.bitis);
}

AnonimKimlik? _kimlikOku(Belge v) {
  String takmaAd = yaziOku(v, 'takmaAd');
  return takmaAd.isEmpty ? null : AnonimKimlik(takmaAd: takmaAd, avatar: yaziOku(v, 'avatar'));
}

Belge gonderiBelgesi(Gonderi g) => {
      'no': g.no,
      'yazar': kimligeCevir(g.yazarEposta),
      'takmaAd': g.anonimKimlik?.takmaAd ?? '',
      'avatar': g.anonimKimlik?.avatar ?? '',
      'universiteId': g.universiteId,
      'metin': g.metin,
      'medya': List.of(g.medya),
      'kategori': g.kategori,
      'gorunurluk': g.gorunurluk,
      'olusturma': zamanYaz(g.olusturma),
      'guncelleme': zamanYaz(g.guncelleme),
      'durum': g.durum,
      'begenenler': kimlikler(g.begenenler)..sort(),
      'grupNo': g.grupNo ?? 0,
      'grupDuyurusu': g.grupDuyurusu,
    };

Gonderi gonderiOku(String id, Belge v, Gonderi? eski) {
  int grupNo = sayiOku(v, 'grupNo');
  Gonderi g = eski ??
      Gonderi(
        no: sayiOku(v, 'no'),
        yazarEposta: '',
        anonimKimlik: _kimlikOku(v),
        universiteId: yaziOku(v, 'universiteId'),
        metin: '',
        olusturma: zamanOku(v, 'olusturma'),
        grupNo: grupNo == 0 ? null : grupNo,
        grupDuyurusu: evetMi(v, 'grupDuyurusu'),
      );
  return g
    ..yazarEposta = epostayaCevir(yaziOku(v, 'yazar'))
    ..metin = yaziOku(v, 'metin')
    ..medya = yaziListesi(v, 'medya')
    ..kategori = yaziOku(v, 'kategori')
    ..gorunurluk = yaziOku(v, 'gorunurluk')
    ..guncelleme = zamanVarsa(v, 'guncelleme')
    ..durum = yaziOku(v, 'durum')
    ..begenenler.clear()
    ..begenenler.addAll(epostalar(v, 'begenenler'));
}

Belge yorumBelgesi(GonderiYorumu y) {
  Gonderi? g = gonderiBul(y.gonderiId);
  return {
    'no': y.no,
    'gonderiId': y.gonderiId,
    'yazar': kimligeCevir(y.yazarEposta),
    'takmaAd': y.anonimKimlik?.takmaAd ?? '',
    'avatar': y.anonimKimlik?.avatar ?? '',
    'metin': y.metin,
    'zaman': zamanYaz(y.zaman),
    'ustYorumId': y.ustYorumId,
    'durum': y.durum,
    'universiteId': g?.universiteId ?? '',
    'gorunurluk': g?.gorunurluk ?? '',
    'grupNo': g?.grupNo ?? 0,
  };
}

GonderiYorumu? yorumOku(String id, Belge v, GonderiYorumu? eski) {
  if (gonderiBul(yaziOku(v, 'gonderiId')) == null) return null; // gönderisi henüz gelmedi
  GonderiYorumu y = eski ??
      GonderiYorumu(
        no: sayiOku(v, 'no'),
        gonderiId: yaziOku(v, 'gonderiId'),
        yazarEposta: '',
        anonimKimlik: _kimlikOku(v),
        metin: '',
        zaman: zamanOku(v, 'zaman'),
        ustYorumId: yaziVarsa(v, 'ustYorumId'),
      );
  return y
    ..yazarEposta = epostayaCevir(yaziOku(v, 'yazar'))
    ..metin = yaziOku(v, 'metin')
    ..durum = yaziOku(v, 'durum');
}

// Gönderi ve yorumların ortak sorguları: kurallar yalnızca okunabilecek olanı isteyen
// sorguya izin verir.
List<Query<Belge>> _icerikSorgulari(CollectionReference<Belge> k, Oturum o) {
  if (o.admin) return [k];
  Query<Belge> yayinda = k.where('durum', isEqualTo: gonderiAktif);
  String? universite = kullaniciUniversitesi(o.ben)?.id;
  return [
    k.where('yazar', isEqualTo: o.uid),
    for (Query<Belge> q in [
      yayinda.where('grupNo', isEqualTo: 0).where('gorunurluk', isEqualTo: gorunurlukHerkes),
      if (universite != null)
        yayinda.where('grupNo', isEqualTo: 0).where('universiteId', isEqualTo: universite),
      for (int no in okunanGruplar(o)) yayinda.where('grupNo', isEqualTo: no),
    ])
      ...engelsizSorgular(q, 'yazar', o),
  ];
}

String _okumaDurumu(Oturum o) => o.admin ? '' : '${okunanGruplar(o).join(',')}|${engelDurumu(o)}';

List<Esitleme<Object>> gonderiEsitlemeleri() {
  Esitleyici.uygulaninca.add(anonimBildirimleriTamamla);
  return [
    // Sahiplik kaydı içerikten ÖNCE yazılır: kurallar anonim içeriği ancak öyle kabul eder
    Esitleme<_Sahip>(
      ad: 'Anonim içerik',
      koleksiyon: 'anonimSahipler',
      liste: () => [
        for (MapEntry<String, String> e in anonimSahipKayitlari.entries) _Sahip(e.key, e.value),
      ],
      ornekleriYukle: true,
      silinebilir: false,
      kimlikUret: (s) => s.icerikId,
      yaz: (s) => {'sahip': kimligeCevir(s.eposta)},
      oku: (id, v, _) => _Sahip(id, epostayaCevir(yaziOku(v, 'sahip'))),
      ekle: (s) => anonimSahipKayitlari[s.icerikId] = s.eposta,
      cikar: (s) => anonimSahipKayitlari.remove(s.icerikId),
      sorgular: (k, o) => [o.admin ? k : k.where('sahip', isEqualTo: o.uid)],
    ),
    Esitleme<_Yasak>(
      ad: 'Anonim paylaşım yasağı',
      koleksiyon: 'anonimYasaklar',
      liste: () => [
        for (MapEntry<String, DateTime> e in anonimYasakKayitlari.entries) _Yasak(e.key, e.value),
      ],
      yazilirMi: (_, o) => o.admin,
      kimlikUret: (y) => kimligeCevir(y.eposta),
      yaz: (y) => {'kisi': kimligeCevir(y.eposta), 'bitis': zamanYaz(y.bitis)},
      oku: (id, v, _) => _Yasak(epostayaCevir(id), zamanOku(v, 'bitis')),
      ekle: (y) => anonimYasakKayitlari[y.eposta] = y.bitis,
      cikar: (y) => anonimYasakKayitlari.remove(y.eposta),
      sorgular: (k, o) => [o.admin ? k : k.where('kisi', isEqualTo: o.uid)],
    ),
    Esitleme<AnonimEngelKaydi>(
      ad: 'Anonim engel',
      koleksiyon: 'anonimEngeller',
      liste: () => anonimEngelKayitlari,
      kimlikUret: (e) => '${kimligeCevir(e.engelleyen)}_${e.no}',
      yaz: (e) => {
        'no': e.no,
        'engelleyen': kimligeCevir(e.engelleyen),
        'hedef': e.sahip,
        'takmaAd': e.kimlik.takmaAd,
        'avatar': e.kimlik.avatar,
        'zaman': zamanYaz(e.zaman),
      },
      oku: (id, v, _) => AnonimEngelKaydi(
        sayiOku(v, 'no'),
        epostayaCevir(yaziOku(v, 'engelleyen')),
        yaziOku(v, 'hedef'),
        AnonimKimlik(takmaAd: yaziOku(v, 'takmaAd'), avatar: yaziOku(v, 'avatar')),
        zamanOku(v, 'zaman'),
      ),
      sorgular: (k, o) => [k.where('engelleyen', isEqualTo: o.uid)],
    ),
    Esitleme<Gonderi>(
      ad: 'Gönderi',
      koleksiyon: 'gonderiler',
      liste: () => gonderiler,
      ornekleriYukle: true,
      silinebilir: false, // silinen gönderinin durumu değişir
      kimlikUret: (g) => g.id,
      yaz: gonderiBelgesi,
      oku: gonderiOku,
      kumeler: const {'begenenler'},
      sorgular: _icerikSorgulari,
      sorguDurumu: _okumaDurumu,
      sirala: (a, b) => b.olusturma.compareTo(a.olusturma),
    ),
    Esitleme<GonderiYorumu>(
      ad: 'Yorum',
      koleksiyon: 'gonderiYorumlari',
      liste: () => gonderiYorumlari,
      ornekleriYukle: true,
      silinebilir: false,
      kimlikUret: (y) => y.id,
      yazilirMi: (y, _) => gonderiBul(y.gonderiId) != null,
      yaz: yorumBelgesi,
      oku: yorumOku,
      sorgular: _icerikSorgulari,
      sorguDurumu: _okumaDurumu,
      sirala: (a, b) => a.zaman.compareTo(b.zaman),
    ),
    Esitleme<_Kaydedilen>(
      ad: 'Kaydedilen gönderi',
      koleksiyon: 'kaydedilenler',
      liste: () => [
        for (MapEntry<String, List<String>> e in kaydedilenler.entries)
          _Kaydedilen(e.key, List.of(e.value)),
      ],
      ornekleriYukle: true,
      kimlikUret: (k) => kimligeCevir(k.eposta),
      yaz: (k) => {'kisi': kimligeCevir(k.eposta), 'gonderiler': k.gonderiler},
      oku: (id, v, _) => _Kaydedilen(epostayaCevir(id), yaziListesi(v, 'gonderiler')),
      ekle: (k) => kaydedilenler[k.eposta] = List.of(k.gonderiler),
      cikar: (k) => kaydedilenler.remove(k.eposta),
      sorgular: (k, o) => [k.where('kisi', isEqualTo: o.uid)],
    ),
  ];
}

// Örnek içeriklerin numaraları küçüktür; onlar için sonradan bildirim üretilmez
bool _gercekKayit(int no) => no > 1000000;

// Anonim gönderime gelen beğeni ve yorumlar ile yorumuma anonim yazardan gelen yanıtlar:
// gönderen kişi alıcıyı (ya da alıcı göndereni) bilmediği için bildirimi alıcı kendi oluşturur.
void anonimBildirimleriTamamla() {
  Kullanici? ben = Esitleyici.oturum?.ben;
  if (ben == null || ben.rol == rolAdmin) return;
  String adi(String eposta) => gonderiYazari(eposta)?.adSoyad ?? 'Bir öğrenci';
  for (Gonderi g in gonderiler) {
    if (!g.anonim || !_gercekKayit(g.no) || g.durum != gonderiAktif || !gonderiSahibiMi(g, ben)) {
      continue;
    }
    String on = 'begeni:${g.id}:';
    bildirimler.removeWhere((b) =>
        !b.okundu &&
        (b.kaynak?.startsWith(on) ?? false) &&
        !g.begenenler.contains(b.kaynak!.substring(on.length)));
    for (String kisi in g.begenenler) {
      bildirimGonder(
        alici: ben.eposta,
        olay: olayBegeni,
        baslik: 'Gönderin beğenildi',
        aciklama: '${adi(kisi)} anonim gönderini beğendi',
        ikon: Icons.favorite_border,
        kaynak: '$on$kisi',
        yapan: kisi,
      );
    }
  }
  for (GonderiYorumu y in gonderiYorumlari) {
    if (!_gercekKayit(y.no) || y.durum != gonderiAktif || yorumSahibiMi(y, ben)) continue;
    Gonderi? g = gonderiBul(y.gonderiId);
    if (g == null || !g.anonim) continue;
    GonderiYorumu? ust = y.ustYorumId == null ? null : yorumBul(y.ustYorumId!);
    bool banaYanit = ust != null && yorumSahibiMi(ust, ben);
    String ad = y.anonim ? 'Gönderinin yazarı' : adi(y.yazarEposta);
    if (banaYanit && (y.anonim || ust.anonim)) {
      bildirimGonder(
        alici: ben.eposta,
        olay: olayYanit,
        baslik: 'Yorumuna yanıt',
        aciklama: '$ad yorumuna yanıt verdi',
        ikon: Icons.reply,
        kaynak: 'yanit:${y.id}:${ben.eposta}',
        yapan: y.anonim ? null : y.yazarEposta,
      );
    } else if (!banaYanit && gonderiSahibiMi(g, ben)) {
      bildirimGonder(
        alici: ben.eposta,
        olay: olayYorum,
        baslik: 'Yeni yorum',
        aciklama: '$ad gönderine yorum yaptı',
        ikon: Icons.chat_bubble_outline,
        kaynak: 'yorum:${y.id}:${ben.eposta}',
        yapan: y.yazarEposta,
      );
    }
  }
}
