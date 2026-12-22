import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'kayip_esya_verileri.dart';

// KAYIP EŞYA DUYURULARININ VERİTABANI BAĞLANTISI (Modül F)
//
//   kayipEsyalar/{id}  tur, kategori, baslik, aciklama, konum, tarih, fotograf, durum, paylasan

Esitleme<Object> kayipEsyaEsitlemesi() => Esitleme<KayipEsya>(
      ad: 'Kayıp eşya duyurusu',
      koleksiyon: 'kayipEsyalar',
      liste: () => kayipEsyalar,
      ornekleriYukle: true,
      yaz: (e) => {
        'tur': e.tur,
        'kategori': e.kategori,
        'baslik': e.baslik,
        'aciklama': e.aciklama,
        'konum': e.konum,
        'tarih': zamanYaz(e.tarih),
        'fotograf': e.fotograf,
        'durum': e.durum,
        'paylasan': kimligeCevir(e.paylasanEposta),
      },
      oku: (id, v, eski) => (eski ??
          KayipEsya(
            tur: '',
            kategori: '',
            baslik: '',
            aciklama: '',
            konum: '',
            tarih: zamanOku(v, 'tarih'),
            paylasanEposta: epostayaCevir(yaziOku(v, 'paylasan')),
          ))
        ..tur = yaziOku(v, 'tur')
        ..kategori = yaziOku(v, 'kategori')
        ..baslik = yaziOku(v, 'baslik')
        ..aciklama = yaziOku(v, 'aciklama')
        ..konum = yaziOku(v, 'konum')
        ..tarih = zamanOku(v, 'tarih')
        ..fotograf = yaziVarsa(v, 'fotograf')
        ..durum = yaziOku(v, 'durum'),
      sorgular: (k, _) => [k],
      sirala: (a, b) => b.tarih.compareTo(a.tarih),
    );
