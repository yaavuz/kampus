import '../modul_i_universite/universite_verileri.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'grup_verileri.dart';

// GRUPLARIN VERİTABANI BAĞLANTISI (Modül L)
//
//   gruplar/{no}  sahip uid, moderatorler [uid], uyeler {uid: katılma}, istekler {uid: zaman},
//                 davetler {uid: {davetEden, zaman}}, yasaklilar [uid], sabitGonderiler
// uyeKimlikleri ve davetliler, aynı haritaların sorgulanabilen listesidir (kurallar denetler).
// Özel grubu yalnızca üyeleri, davetlileri ve üniversite yönetimi okuyabilir.

const String koleksiyonGruplar = 'gruplar';

Belge grupBelgesi(Grup g) => {
      'no': g.no,
      'ad': g.ad,
      'aciklama': g.aciklama,
      'kategori': g.kategori,
      'tur': g.tur,
      'universiteId': g.universiteId,
      'olusturma': zamanYaz(g.olusturma),
      'durum': g.durum,
      'kapatmaNedeni': g.kapatmaNedeni,
      'sahip': kimligeCevir(g.sahipEposta),
      'moderatorler': kimlikler([
        for (GrupUyesi u in g.uyeler)
          if (u.rol == grupRolModerator) u.eposta,
      ])
        ..sort(),
      'uyeler': {for (GrupUyesi u in g.uyeler) kimligeCevir(u.eposta): zamanYaz(u.katilma)},
      'uyeKimlikleri': kimlikler(g.uyeler.map((u) => u.eposta))..sort(),
      'istekler': {for (GrupIstegi i in g.istekler) kimligeCevir(i.eposta): zamanYaz(i.zaman)},
      'davetler': {
        for (GrupDavet d in g.davetler)
          kimligeCevir(d.eposta): {
            'davetEden': kimligeCevir(d.davetEdenEposta),
            'zaman': zamanYaz(d.zaman),
          },
      },
      'davetliler': kimlikler(g.davetler.map((d) => d.eposta))..sort(),
      'yasaklilar': kimlikler(g.yasaklilar)..sort(),
      'sabitGonderiler': List.of(g.sabitGonderiler),
    };

Grup grupOku(String id, Belge v, Grup? eski) {
  Grup g = eski ??
      Grup(
        no: sayiOku(v, 'no'),
        ad: '',
        kategori: '',
        tur: grupAcik,
        universiteId: yaziOku(v, 'universiteId'),
        olusturma: zamanOku(v, 'olusturma'),
      );
  String sahip = yaziOku(v, 'sahip');
  List<String> moderatorler = yaziListesi(v, 'moderatorler');
  g
    ..ad = yaziOku(v, 'ad')
    ..aciklama = yaziOku(v, 'aciklama')
    ..kategori = yaziOku(v, 'kategori')
    ..tur = yaziOku(v, 'tur')
    ..durum = yaziOku(v, 'durum')
    ..kapatmaNedeni = yaziOku(v, 'kapatmaNedeni');
  Belge uyeler = haritaOku(v, 'uyeler');
  g.uyeler
    ..clear()
    ..addAll([
      for (String k in uyeler.keys)
        GrupUyesi(
          eposta: epostayaCevir(k),
          rol: k == sahip
              ? grupRolSahip
              : moderatorler.contains(k)
                  ? grupRolModerator
                  : grupRolUye,
          katilma: zamanOku(uyeler, k),
        ),
    ])
    ..sort((a, b) => a.katilma.compareTo(b.katilma));
  Belge istekler = haritaOku(v, 'istekler');
  g.istekler
    ..clear()
    ..addAll([
      for (String k in istekler.keys)
        GrupIstegi(eposta: epostayaCevir(k), zaman: zamanOku(istekler, k)),
    ])
    ..sort((a, b) => a.zaman.compareTo(b.zaman));
  Belge davetler = haritaOku(v, 'davetler');
  g.davetler
    ..clear()
    ..addAll([
      for (String k in davetler.keys)
        if (haritaOku(davetler, k) case Belge d)
          GrupDavet(
            eposta: epostayaCevir(k),
            davetEdenEposta: epostayaCevir(yaziOku(d, 'davetEden')),
            zaman: zamanOku(d, 'zaman'),
          ),
    ])
    ..sort((a, b) => a.zaman.compareTo(b.zaman));
  g.yasaklilar
    ..clear()
    ..addAll(epostalar(v, 'yasaklilar'));
  g.sabitGonderiler
    ..clear()
    ..addAll(yaziListesi(v, 'sabitGonderiler'));
  return g;
}

// Gönderilerini okuyabildiğim gruplar (gönderi ve yorum sorguları buna göre kurulur)
List<int> okunanGruplar(Oturum o) => [
      for (Grup g in gruplar)
        if (grupIcerigiGorunurMu(g.no, o.ben)) g.no,
    ]..sort();

List<Esitleme<Object>> grupEsitlemeleri() => [
      Esitleme<Grup>(
        ad: 'Grup',
        koleksiyon: koleksiyonGruplar,
        liste: () => gruplar,
        kimlikUret: (g) => '${g.no}',
        ornekleriYukle: true,
        silinebilir: false, // grup silinmez, kapatılır
        yaz: grupBelgesi,
        oku: grupOku,
        haritalar: const {'uyeler', 'istekler', 'davetler'},
        kumeler: const {'uyeKimlikleri', 'moderatorler', 'davetliler', 'yasaklilar'},
        sorgular: (k, o) {
          if (o.admin) return [k];
          String? universite = kullaniciUniversitesi(o.ben)?.id;
          return [
            k.where('uyeKimlikleri', arrayContains: o.uid),
            k.where('davetliler', arrayContains: o.uid),
            if (universite != null)
              for (String tur in const [grupAcik, grupOnayli])
                k.where('universiteId', isEqualTo: universite).where('tur', isEqualTo: tur),
          ];
        },
        sirala: (a, b) => b.olusturma.compareTo(a.olusturma),
      ),
    ];
