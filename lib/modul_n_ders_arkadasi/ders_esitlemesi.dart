import '../modul_i_universite/universite_verileri.dart';
import '../modul_k_kisiler/engel_listesi.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'ders_verileri.dart';

// DERS ARKADAŞI İLANLARININ VERİTABANI BAĞLANTISI (Modül N)
//
//   dersIlanlari/{ders-no}      ilan ve katilimcilar [uid]
//   dersIstekleri/{no_uid}      { dersNo, sahip, kisi, mesaj, zaman }  yalnızca isteyen, ilan
//                               sahibi ve üniversite yönetimi okur
//
// İlan sahibi yalnızca istek göndermiş kişiyi katılımcı yapabilir. Bu yüzden ilan, isteğin
// silinmesinden önce yazılır (listedeki sıra).

List<Esitleme<Object>> dersEsitlemeleri() {
  Expando<DersIlani> ilani = Expando(); // istek → ilanı
  return [
    Esitleme<DersIlani>(
      ad: 'Ders arkadaşı ilanı',
      koleksiyon: 'dersIlanlari',
      liste: () => dersIlanlari,
      ornekleriYukle: true,
      silinebilir: false,
      kimlikUret: (i) => i.id,
      yaz: (i) => {
        'no': i.no,
        'sahip': kimligeCevir(i.sahipEposta),
        'universiteId': i.universiteId,
        'fakulte': i.fakulte,
        'bolum': i.bolum,
        'dersAdi': i.dersAdi,
        'dersKodu': i.dersKodu,
        'sinif': i.sinif,
        'calismaTercihi': i.calismaTercihi,
        'aciklama': i.aciklama,
        'kontenjan': i.kontenjan,
        'katilimcilar': kimlikler(i.katilimcilar)..sort(),
        'grupNo': i.grupNo,
        'aktif': i.aktif,
        'olusturma': zamanYaz(i.olusturma),
      },
      oku: (id, v, eski) => (eski ??
          DersIlani(
            no: sayiOku(v, 'no'),
            sahipEposta: epostayaCevir(yaziOku(v, 'sahip')),
            universiteId: yaziOku(v, 'universiteId'),
            fakulte: '',
            bolum: '',
            dersAdi: '',
            dersKodu: '',
            sinif: '',
            calismaTercihi: '',
            olusturma: zamanOku(v, 'olusturma'),
          ))
        ..fakulte = yaziOku(v, 'fakulte')
        ..bolum = yaziOku(v, 'bolum')
        ..dersAdi = yaziOku(v, 'dersAdi')
        ..dersKodu = yaziOku(v, 'dersKodu')
        ..sinif = yaziOku(v, 'sinif')
        ..calismaTercihi = yaziOku(v, 'calismaTercihi')
        ..aciklama = yaziOku(v, 'aciklama')
        ..kontenjan = sayiOku(v, 'kontenjan')
        ..grupNo = v['grupNo'] is num ? sayiOku(v, 'grupNo') : null
        ..aktif = evetMi(v, 'aktif')
        ..katilimcilar.clear()
        ..katilimcilar.addAll(epostalar(v, 'katilimcilar')),
      kumeler: const {'katilimcilar'},
      sorgular: (k, o) {
        if (o.admin) return [k];
        String? universite = kullaniciUniversitesi(o.ben)?.id;
        return [
          k.where('sahip', isEqualTo: o.uid),
          k.where('katilimcilar', arrayContains: o.uid),
          if (universite != null)
            ...engelsizSorgular(
                k.where('universiteId', isEqualTo: universite).where('aktif', isEqualTo: true),
                'sahip',
                o),
        ];
      },
      sorguDurumu: engelDurumu,
      sirala: (a, b) => b.olusturma.compareTo(a.olusturma),
    ),
    Esitleme<DersIstegi>(
      ad: 'Katılma isteği',
      koleksiyon: 'dersIstekleri',
      liste: () {
        List<DersIstegi> hepsi = [];
        for (DersIlani i in dersIlanlari) {
          for (DersIstegi s in i.istekler) {
            ilani[s] = i;
            hepsi.add(s);
          }
        }
        return hepsi;
      },
      kimlikUret: (s) => '${ilani[s]!.no}_${kimligeCevir(s.eposta)}',
      yaz: (s) => {
        'dersNo': ilani[s]!.no,
        'sahip': kimligeCevir(ilani[s]!.sahipEposta),
        'kisi': kimligeCevir(s.eposta),
        'mesaj': s.mesaj,
        'zaman': zamanYaz(s.zaman),
      },
      oku: (id, v, eski) {
        if (eski != null) return eski;
        DersIlani? i = dersIlaniBul('ders-${sayiOku(v, 'dersNo')}');
        if (i == null || !i.aktif) return null;
        DersIstegi s = DersIstegi(
            eposta: epostayaCevir(yaziOku(v, 'kisi')),
            mesaj: yaziOku(v, 'mesaj'),
            zaman: zamanOku(v, 'zaman'));
        ilani[s] = i;
        return s;
      },
      ekle: (s) => ilani[s]!.istekler
        ..add(s)
        ..sort((a, b) => a.zaman.compareTo(b.zaman)),
      cikar: (s) => ilani[s]?.istekler.remove(s),
      sorgular: (k, o) =>
          o.admin ? [k] : [k.where('kisi', isEqualTo: o.uid), k.where('sahip', isEqualTo: o.uid)],
    ),
  ];
}
