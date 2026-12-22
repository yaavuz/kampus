import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/belge_araclari.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'katilim_verileri.dart';

// BİLDİRİMLERİN VERİTABANI BAĞLANTISI (Modül C)
//
//   bildirimler/{id}  alicilar [uid] (boş: herkese), gonderen, okuyanlar [uid], an ...
//
// Kişi kendine gelenleri, herkese gidenleri ve kendi gönderdiklerini okur (aynı olay ikinci kez
// bildirim üretmesin, geri alınan beğeninin okunmamış bildirimi kalksın diye).
// Herkese bildirimi yalnızca üniversite yönetimi ve kulüp yöneticileri gönderebilir.

const String koleksiyonBildirimler = 'bildirimler';

String _yonettigimKulup(Kullanici ben) {
  for (Kulup k in kulupler) {
    if (k.belgeKimligi != null && kulupYoneticisiMi(k, ben)) return k.belgeKimligi!;
  }
  return '';
}

// Kaynakta kişi e-postası geçebilir ("takip:a@b:c@d"). Veritabanına e-posta yazılmaz; yerine
// "@" işaretiyle kişinin kimliği konur ve okurken geri çevrilir.
String _kaynakYaz(String kaynak) => kaynak.split(':').map((parca) {
      if (parca.indexOf('@') < 1) return parca;
      String kimlik = kimligeCevir(parca);
      return kimlik.startsWith(ornekKisiOneki) ? parca : '@$kimlik';
    }).join(':');
String _kaynakOku(String kaynak) => kaynak
    .split(':')
    .map((parca) => parca.startsWith('@') ? epostayaCevir(parca.substring(1)) : parca)
    .join(':');

Belge bildirimBelgesi(Bildirim b) {
  Oturum? oturum = Esitleyici.oturum;
  b
    ..an ??= DateTime.now()
    ..gonderen ??= oturum?.uid ?? ''
    ..kulupKimligi ??= oturum == null ? '' : _yonettigimKulup(oturum.ben);
  Set<String> okuyanlar = Set.of(b.okuyanlar);
  String? ben = oturum?.ben.eposta;
  if (ben != null && (b.alicilar?.contains(ben) ?? false)) {
    b.okundu ? okuyanlar.add(ben) : okuyanlar.remove(ben);
  }
  return {
    'baslik': b.baslik,
    'aciklama': b.aciklama,
    'an': zamanYaz(b.an),
    'ikon': ikonAdi(b.ikon),
    'tur': b.tur,
    'olay': b.olay ?? '',
    'kaynak': _kaynakYaz(b.kaynak ?? ''),
    'herkese': b.alicilar == null,
    'alicilar': kimlikler(b.alicilar ?? const {})..sort(),
    'gonderen': b.gonderen,
    'kulupId': b.kulupKimligi,
    'okuyanlar': kimlikler(okuyanlar)..sort(),
  };
}

Bildirim bildirimOku(String id, Belge v, Bildirim? eski) {
  Set<String> alicilar = epostalar(v, 'alicilar');
  Set<String> okuyanlar = epostalar(v, 'okuyanlar');
  bool herkese = evetMi(v, 'herkese');
  Bildirim b = eski ??
      Bildirim(
        baslik: '',
        aciklama: '',
        zaman: '',
        ikon: ikonBul(yaziOku(v, 'ikon')),
        tur: yaziOku(v, 'tur'),
        alicilar: herkese ? null : alicilar,
        kaynak: yaziOku(v, 'kaynak').isEmpty ? null : _kaynakOku(yaziOku(v, 'kaynak')),
        olay: yaziOku(v, 'olay').isEmpty ? null : yaziOku(v, 'olay'),
      );
  String? ben = Esitleyici.oturum?.ben.eposta;
  return b
    ..baslik = yaziOku(v, 'baslik')
    ..aciklama = yaziOku(v, 'aciklama')
    ..an = zamanOku(v, 'an')
    ..gonderen = yaziOku(v, 'gonderen')
    ..kulupKimligi = yaziOku(v, 'kulupId')
    ..okuyanlar.clear()
    ..okuyanlar.addAll(okuyanlar)
    ..okundu = !herkese &&
        (alicilar.contains(ben) ? okuyanlar.contains(ben) : okuyanlar.containsAll(alicilar));
}

List<Esitleme<Object>> bildirimEsitlemeleri() => [
      Esitleme<Bildirim>(
        ad: 'Bildirim',
        koleksiyon: koleksiyonBildirimler,
        liste: () => bildirimler,
        sessiz: true, // bildirim gidemezse asıl işlem yine de tamamdır
        yaz: bildirimBelgesi,
        oku: bildirimOku,
        kumeler: const {'okuyanlar'},
        // Herkese bildirimi yönetenler oluşturur; var olanı (gonderen dolu) herkes okundu işaretler
        yazilirMi: (b, o) =>
            b.alicilar != null ||
            b.gonderen != null ||
            o.admin ||
            kulupler.any((k) => kulupYoneticisiMi(k, o.ben)),
        sorgular: (k, o) => [
          k.where('alicilar', arrayContains: o.uid),
          k.where('herkese', isEqualTo: true),
          k.where('gonderen', isEqualTo: o.uid),
        ],
        sirala: (a, b) => (b.an ?? DateTime.now()).compareTo(a.an ?? DateTime.now()),
      ),
    ];
