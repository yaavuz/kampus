import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_d_duyurular/duyuru_verileri.dart';
import '../ortak/kullanici.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';

// KULÜP İSTATİSTİKLERİ (Aşama 5)
// Yalnızca "İstatistikleri görme" yetkisi olan kulüp yöneticisi, yalnızca KENDİ kulübünün
// istatistiklerini görür. Sayılar mevcut verilerden hesaplanır (ayrı bir kayıt tutulmaz).

const String islemIstatistikGoruntuleme = 'İstatistik görüntüleme';

// Bir etkinliğin doluluk bilgisi (en çok katılım alan etkinlikler listesi için)
class EtkinlikDolulugu {
  final Etkinlik etkinlik;
  final int katilimci;
  final int kontenjan;

  const EtkinlikDolulugu(this.etkinlik, this.katilimci, this.kontenjan);

  double get oran => kontenjan == 0 ? 0 : (katilimci / kontenjan).clamp(0, 1).toDouble();
}

class KulupIstatistikleri {
  // Üyelik
  final int toplamUye; // kulübün bildirdiği üye sayısı
  final int listelenenUye; // uygulamadaki üye listesi
  final int askidaUye;
  final int ekipSayisi; // başkan dahil yönetim ekibi
  final int bekleyenBasvuru;
  final int kabulBasvuru;
  final int retBasvuru;

  // Etkinlikler
  final int yayindakiEtkinlik;
  final int yaklasanEtkinlik;
  final int tamamlananEtkinlik;
  final int onayBekleyenEtkinlik;
  final int iptalEtkinlik;
  final int toplamKatilimci; // yayındaki, iptal edilmemiş etkinliklerde
  final double? ortalamaDoluluk; // 0-1; etkinlik yoksa null
  final int yoklamaKaydi; // yoklama alınan etkinliklerdeki katılımcı kaydı
  final int gelenKisi; // yoklamada girişi yapılan
  final List<EtkinlikDolulugu> enCokKatilan; // en fazla 3

  // İçerik
  final int duyuruSayisi;
  final int yorumSayisi;
  final int kaldirilanYorum;
  final int anketSayisi;
  final int toplamOy;

  // Yönetim
  final int yonetimIslemi;
  final int yetkisizDeneme;

  const KulupIstatistikleri({
    required this.toplamUye,
    required this.listelenenUye,
    required this.askidaUye,
    required this.ekipSayisi,
    required this.bekleyenBasvuru,
    required this.kabulBasvuru,
    required this.retBasvuru,
    required this.yayindakiEtkinlik,
    required this.yaklasanEtkinlik,
    required this.tamamlananEtkinlik,
    required this.onayBekleyenEtkinlik,
    required this.iptalEtkinlik,
    required this.toplamKatilimci,
    required this.ortalamaDoluluk,
    required this.yoklamaKaydi,
    required this.gelenKisi,
    required this.enCokKatilan,
    required this.duyuruSayisi,
    required this.yorumSayisi,
    required this.kaldirilanYorum,
    required this.anketSayisi,
    required this.toplamOy,
    required this.yonetimIslemi,
    required this.yetkisizDeneme,
  });

  int get sonuclananBasvuru => kabulBasvuru + retBasvuru;

  // Sonuçlanan başvuruların kabul oranı (0-1); hiç sonuçlanmadıysa null
  double? get kabulOrani => sonuclananBasvuru == 0 ? null : kabulBasvuru / sonuclananBasvuru;

  // Yoklama alınan etkinliklerde gelme oranı (0-1); yoklama alınmadıysa null
  double? get gelmeOrani => yoklamaKaydi == 0 ? null : gelenKisi / yoklamaKaydi;
}

// Oranı yüzde yazısına çevirir: 0.666 → "%67", null → "—"
String yuzdeYazisi(double? oran) => oran == null ? '—' : '%${(oran * 100).round()}';

// Yetki yoksa YetkiHatasi fırlatır ve denemeyi kulübün işlem geçmişine yazar
KulupIstatistikleri kulupIstatistikleri(Kulup kulup, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiIstatistikGor, islemIstatistikGoruntuleme, yapan: yapan);

  // Üyelik
  List<Basvuru> kulupBasvurulari = basvurular.where((b) => b.kulupAdi == kulup.ad).toList();
  int askida = kulup.uyeler.where((ad) => kulup.uyeBilgileri[ad]?.askida ?? false).length;
  int ekip = kulup.yonetimEkibi.length + (kulup.baskanEposta == null ? 0 : 1);

  // Etkinlikler
  List<Etkinlik> kulupEtkinlikleri =
      etkinlikler.where((e) => !e.kisiEtkinligi && e.duzenleyen == kulup.ad).toList();
  List<Etkinlik> gecerli = kulupEtkinlikleri.where((e) => e.yayinda && !e.iptalEdildi).toList();
  List<EtkinlikDolulugu> doluluklar = [
    for (Etkinlik e in gecerli) EtkinlikDolulugu(e, e.katilimciSayisi, e.kontenjan),
  ]..sort((a, b) => b.katilimci.compareTo(a.katilimci));
  double? ortalama = doluluklar.isEmpty
      ? null
      : doluluklar.map((d) => d.oran).reduce((a, b) => a + b) / doluluklar.length;

  // Yoklama: en az bir girişin yapıldığı etkinliklerdeki kesin katılımcılar
  Set<Etkinlik> yoklamaliEtkinlikler = {
    for (Katilim k in katilimlar)
      if (k.geldi && k.etkinlik.duzenleyen == kulup.ad) k.etkinlik,
  };
  List<Katilim> yoklamaKayitlari = katilimlar
      .where((k) => yoklamaliEtkinlikler.contains(k.etkinlik) && k.durum == durumKatiliyor)
      .toList();

  // İçerik
  List<Duyuru> kulupDuyurulari =
      duyurular.where((d) => d.kulupDuyurusu && d.birim == kulup.ad).toList();
  List<Yorum> yorumlar = [for (Duyuru d in kulupDuyurulari) ...d.yorumlar];
  List<Anket> anketler = [
    for (Duyuru d in kulupDuyurulari)
      if (d.anket != null) d.anket!,
  ];

  // Yönetim
  List<IslemKaydi> gecmis = kulupIslemGecmisi(kulup);

  return KulupIstatistikleri(
    toplamUye: kulup.uyeSayisi,
    listelenenUye: kulup.uyeler.length,
    askidaUye: askida,
    ekipSayisi: ekip,
    bekleyenBasvuru: kulupBasvurulari.where((b) => b.durum == durumBeklemede).length,
    kabulBasvuru: kulupBasvurulari.where((b) => b.durum == durumKabul).length,
    retBasvuru: kulupBasvurulari.where((b) => b.durum == durumRet).length,
    yayindakiEtkinlik: gecerli.length,
    yaklasanEtkinlik: gecerli.where((e) => yaklasanMi(e, bugun)).length,
    tamamlananEtkinlik: gecerli.where((e) => !yaklasanMi(e, bugun)).length,
    onayBekleyenEtkinlik: kulupEtkinlikleri
        .where((e) => e.onayDurumu == etkinlikOnayBekliyor || e.bekleyenDegisiklik != null)
        .length,
    iptalEtkinlik: kulupEtkinlikleri.where((e) => e.iptalEdildi).length,
    toplamKatilimci: gecerli.fold(0, (toplam, e) => toplam + e.katilimciSayisi),
    ortalamaDoluluk: ortalama,
    yoklamaKaydi: yoklamaKayitlari.length,
    gelenKisi: yoklamaKayitlari.where((k) => k.geldi).length,
    enCokKatilan: doluluklar.take(3).toList(),
    duyuruSayisi: kulupDuyurulari.length,
    yorumSayisi: yorumlar.where((y) => !y.kaldirildi).length,
    kaldirilanYorum: yorumlar.where((y) => y.kaldirildi).length,
    anketSayisi: anketler.length,
    toplamOy: anketler.fold(0, (toplam, a) => toplam + a.toplamOy),
    yonetimIslemi: gecmis.where((k) => !k.yetkisiz).length,
    yetkisizDeneme: gecmis.where((k) => k.yetkisiz).length,
  );
}
