import '../modul_i_universite/universite_verileri.dart';
import '../modul_k_kisiler/engel_listesi.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'pazar_verileri.dart';

// ÖĞRENCİ PAZARININ VERİTABANI BAĞLANTISI (Modül M)
//
//   pazarIlanlari/{ilan-no}  yayındaki ilanı aynı üniversitenin öğrencileri okur; kaldırılan ve
//                            incelenen ilanı yalnızca sahibi ve üniversite yönetimi görür

Esitleme<Object> pazarEsitlemesi() => Esitleme<PazarIlani>(
      ad: 'Pazar ilanı',
      koleksiyon: 'pazarIlanlari',
      liste: () => pazarIlanlari,
      ornekleriYukle: true,
      silinebilir: false, // kaldırılan ilanın durumu değişir
      kimlikUret: (i) => i.id,
      yaz: (i) => {
        'no': i.no,
        'baslik': i.baslik,
        'aciklama': i.aciklama,
        'kategori': i.kategori,
        'fiyat': i.fiyat,
        'teslimYeri': i.teslimYeri,
        'fotograf': i.fotograf,
        'durum': i.durum,
        'satici': kimligeCevir(i.saticiEposta),
        'universiteId': i.universiteId,
        'olusturma': zamanYaz(i.olusturma),
        'guncelleme': zamanYaz(i.guncelleme),
        'incelemeOncesiDurum': i.incelemeOncesiDurum,
      },
      oku: (id, v, eski) => (eski ??
          PazarIlani(
            no: sayiOku(v, 'no'),
            baslik: '',
            aciklama: '',
            kategori: '',
            fiyat: 0,
            teslimYeri: '',
            saticiEposta: epostayaCevir(yaziOku(v, 'satici')),
            universiteId: yaziOku(v, 'universiteId'),
            olusturma: zamanOku(v, 'olusturma'),
          ))
        ..baslik = yaziOku(v, 'baslik')
        ..aciklama = yaziOku(v, 'aciklama')
        ..kategori = yaziOku(v, 'kategori')
        ..fiyat = sayiOku(v, 'fiyat')
        ..teslimYeri = yaziOku(v, 'teslimYeri')
        ..fotograf = yaziVarsa(v, 'fotograf')
        ..durum = yaziOku(v, 'durum')
        ..guncelleme = zamanOku(v, 'guncelleme')
        ..incelemeOncesiDurum = yaziVarsa(v, 'incelemeOncesiDurum'),
      sorgular: (k, o) {
        if (o.admin) return [k];
        String? universite = kullaniciUniversitesi(o.ben)?.id;
        return [
          k.where('satici', isEqualTo: o.uid),
          // Her durum ayrı sorgulanır: Firestore "şunlardan biri" ile "şunlar hariç" süzgecini
          // aynı sorguda kabul etmez
          if (universite != null)
            for (String durum in ilanSahipDurumlari)
              ...engelsizSorgular(
                  k.where('universiteId', isEqualTo: universite).where('durum', isEqualTo: durum),
                  'satici',
                  o),
        ];
      },
      sorguDurumu: engelDurumu,
      sirala: (a, b) => b.olusturma.compareTo(a.olusturma),
    );
