import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'indirim_verileri.dart';

// KAYDEDİLEN KAMPANYALARIN VERİTABANI BAĞLANTISI (Modül G)
//
//   kampanyaKayitlari/{uid}  { kisi, kampanyalar }  yalnızca sahibi okur
//
// Kampanyaların kendisi uygulamayla birlikte gelen sabit listedir.

class _Kayit {
  final String eposta;
  final List<String> kampanyalar;
  _Kayit(this.eposta, this.kampanyalar);
}

String _anahtar(Kampanya k) => '${k.isletme}|${k.baslik}';

Esitleme<Object> kampanyaKaydiEsitlemesi() => Esitleme<_Kayit>(
      ad: 'Kaydedilen kampanya',
      koleksiyon: 'kampanyaKayitlari',
      liste: () => [
        for (String e in {for (Kampanya k in kampanyalar) ...k.kaydedenler})
          _Kayit(e, [
            for (Kampanya k in kampanyalar)
              if (k.kaydedenler.contains(e)) _anahtar(k),
          ]),
      ],
      kimlikUret: (k) => kimligeCevir(k.eposta),
      yaz: (k) => {'kisi': kimligeCevir(k.eposta), 'kampanyalar': k.kampanyalar},
      oku: (id, v, _) => _Kayit(epostayaCevir(id), yaziListesi(v, 'kampanyalar')),
      ekle: (kayit) {
        for (Kampanya k in kampanyalar) {
          if (kayit.kampanyalar.contains(_anahtar(k))) k.kaydedenler.add(kayit.eposta);
        }
      },
      cikar: (kayit) {
        for (Kampanya k in kampanyalar) {
          k.kaydedenler.remove(kayit.eposta);
        }
      },
      sorgular: (k, o) => [k.where('kisi', isEqualTo: o.uid)],
    );
