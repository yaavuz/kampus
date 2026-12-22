import 'package:flutter/foundation.dart';

// VERİ DURUMU: ekranlardaki veriler gerçekten geldi mi?
//
// Boş bir liste üç ayrı anlama gelebilir: gerçekten kayıt yok, okunamadı ya da internet yok.
// Veritabanı bağlantısı (esitleme.dart, baglanti.dart) burayı günceller; ekranlardaki
// BosDurum, BosYazi ve üstteki BaglantiBandi buradan okur. Veritabanı bağlı değilse (testler,
// örnek verili açılış) hiçbir bölüm kayıtlı olmaz ve her şey "hazır" sayılır.
enum BolumDurumu { hazir, yukleniyor, hata, cevrimdisi }

class _Bolum {
  final String ad;
  Future<void> Function() oku;
  BolumDurumu durum = BolumDurumu.yukleniyor;
  bool Function()? bosMu; // bellekte bu bölümden hiç kayıt yok mu

  _Bolum(this.ad, this.oku, this.bosMu);
}

class VeriDurumu extends ChangeNotifier {
  VeriDurumu._();
  static final VeriDurumu ornek = VeriDurumu._();

  final Map<String, _Bolum> _bolumler = {};
  bool _cevrimdisi = false;
  bool _girisSuruyor = false;
  bool _deneniyor = false;

  // Yeniden okuma bitince çalışır (ör. gelenlerin ekrana uygulanması)
  void Function()? denemeBitince;

  bool get cevrimdisi => _cevrimdisi;
  bool get girisSuruyor => _girisSuruyor; // hesap açıldı, kampüs bilgileri okunuyor
  bool get deneniyor => _deneniyor;
  List<String> get okunamayanlar => [
        for (_Bolum b in _bolumler.values)
          if (b.durum == BolumDurumu.hata) b.ad,
      ];

  set cevrimdisi(bool deger) {
    if (deger == _cevrimdisi) return;
    _cevrimdisi = deger;
    notifyListeners();
    if (!deger && okunamayanlar.isNotEmpty) tekrarDene();
  }

  set girisSuruyor(bool deger) {
    if (deger == _girisSuruyor) return;
    _girisSuruyor = deger;
    notifyListeners();
  }

  // Bir ekranın beslendiği bölümlerin ortak durumu; en kötüsü geçerlidir
  BolumDurumu durum(List<String> bolumler) {
    BolumDurumu sonuc = BolumDurumu.hazir;
    for (String ad in bolumler) {
      _Bolum? b = _bolumler[ad];
      if (b == null) continue;
      if (b.durum == BolumDurumu.yukleniyor) return BolumDurumu.yukleniyor;
      bool okunamadi = b.durum == BolumDurumu.hata;
      if (_cevrimdisi && (okunamadi || (b.bosMu?.call() ?? false))) return BolumDurumu.cevrimdisi;
      if (okunamadi) sonuc = BolumDurumu.hata;
    }
    return sonuc;
  }

  // Sırası gelmeden önce de "yükleniyor" görünsün
  void bekliyor(String bolum, String ad) {
    _bolumler[bolum] = _Bolum(ad, () async {}, null);
  }

  // Bölümü okur ve sonucunu kaydeder. Hata yutulur: bir bölüm okunamazsa ötekiler sürer.
  Future<bool> oku(
    String bolum,
    String ad,
    Future<void> Function() islem, {
    bool Function()? bosMu,
  }) async {
    _Bolum b = _Bolum(ad, islem, bosMu);
    _bolumler[bolum] = b;
    notifyListeners();
    try {
      await islem();
      b.durum = BolumDurumu.hazir;
    } catch (hata) {
      debugPrint('$bolum okunamadı: $hata');
      b.durum = BolumDurumu.hata;
    }
    notifyListeners();
    return b.durum == BolumDurumu.hazir;
  }

  // Açıkken sunucu okumayı kesti (ör. günlük kota doldu)
  void okunamadi(String bolum) {
    _Bolum? b = _bolumler[bolum];
    if (b == null || b.durum == BolumDurumu.hata) return;
    b.durum = BolumDurumu.hata;
    notifyListeners();
  }

  // Yalnızca okunamayan bölümler, ilk sıralarıyla yeniden okunur
  Future<void> tekrarDene() async {
    if (_deneniyor) return;
    _deneniyor = true;
    List<MapEntry<String, _Bolum>> kalan = [
      for (MapEntry<String, _Bolum> b in _bolumler.entries)
        if (b.value.durum == BolumDurumu.hata) b,
    ];
    notifyListeners();
    try {
      for (MapEntry<String, _Bolum> b in kalan) {
        if (!identical(_bolumler[b.key], b.value)) continue; // bu sırada çıkış yapıldı
        await oku(b.key, b.value.ad, b.value.oku, bosMu: b.value.bosMu);
      }
    } finally {
      _deneniyor = false;
      denemeBitince?.call();
      notifyListeners();
    }
  }

  void temizle() {
    if (_bolumler.isEmpty && !_cevrimdisi && !_girisSuruyor) return;
    _bolumler.clear();
    _cevrimdisi = false;
    _girisSuruyor = false;
    notifyListeners();
  }
}
