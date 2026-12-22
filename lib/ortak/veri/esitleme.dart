import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../firebase_baglantisi.dart';
import '../kimlik_servisi.dart' show koleksiyonKullanicilar;
import '../kullanici.dart';
import 'belge_araclari.dart';
import 'veri_durumu.dart';

// EŞİTLEME — bellekteki listeler ile Firestore koleksiyonları arasındaki köprü
//
// Modüllerin kuralları ve ekranları bellekteki listelerle çalışmaya devam eder. Bu katman:
//   • girişte ilgili belgeleri okur, sonra canlı dinler: başkasının değişikliği ekrana düşer;
//   • kısa aralıklarla listelere bakar, kişinin yaptığı değişikliği bulup yalnızca farkı yazar;
//   • sunucu bir yazmayı reddederse kişiye söyler ve sunucudaki hâle geri döner.
// Güvenliği bu dosya sağlamaz: her yazma firestore.rules'ta yeniden denetlenir.

class Oturum {
  final String uid;
  final Kullanici ben;
  const Oturum(this.uid, this.ben);
  bool get admin => ben.rol == rolAdmin;
}

typedef Belge = Map<String, dynamic>;

class Esitleme<T extends Object> {
  final String ad; // uyarılarda görünen ad, ör. "Etkinlik"
  final String koleksiyon;
  final List<T> Function() liste;
  final Belge Function(T nesne) yaz;
  // Belgeden nesne; [eski] varsa güncelleyip onu döndürebilir. null: şu an uygulanamıyor
  // (bağlı olduğu kayıt henüz gelmedi), sonra yeniden denenir.
  final T? Function(String kimlik, Belge veri, T? eski) oku;
  final List<Query<Belge>> Function(CollectionReference<Belge> kolon, Oturum oturum) sorgular;
  final String Function(T nesne)? kimlikUret; // verilmezse Firestore üretir
  final void Function(T nesne)? ekle;
  final void Function(T nesne)? cikar;
  final bool Function(T nesne, Oturum oturum)? yazilirMi;
  final Set<String> kumeler;
  final Set<String> haritalar;
  final Comparator<T>? sirala;
  // true: koleksiyon ilk kez kurulurken yönetim hesabı uygulamadaki örnek kayıtları yükler
  final bool ornekleriYukle;
  final List<T> Function()? ornekler; // verilmezse listenin uygulama açılırkenki hâli
  final bool silinebilir;
  final bool sessiz; // yazılamazsa kişiye uyarı gösterilmez
  // Sorguların bağlı olduğu durum (ör. okuyabildiğim gruplar). Değişince sorgular yeniden kurulur.
  final String Function(Oturum oturum)? sorguDurumu;
  // Dinlemeye başlamadan önce bir kez çalışır (ör. eksik alanları tamamlamak için)
  final Future<void> Function(CollectionReference<Belge> kolon, Oturum oturum)? hazirla;

  Esitleme({
    required this.ad,
    required this.koleksiyon,
    required this.liste,
    required this.yaz,
    required this.oku,
    required this.sorgular,
    this.kimlikUret,
    this.ekle,
    this.cikar,
    this.yazilirMi,
    this.kumeler = const {},
    this.haritalar = const {},
    this.sirala,
    this.ornekleriYukle = false,
    this.ornekler,
    this.silinebilir = true,
    this.sessiz = false,
    this.sorguDurumu,
    this.hazirla,
  }) : _ornekler = ornekleriYukle ? List.of(liste()) : const [] {
    // Örnek listeler ilk okunduklarında kurulur ve birbirlerine bakabilir (ör. bildirimler
    // ilk etkinliğin tarihine). Sunucudan boş liste gelmeden önce hepsi kurulmuş olmalı.
    liste();
  }

  final List<T> _ornekler;
  final Expando<String> _kimlikler = Expando();
  final Map<String, T> _nesneler = {};
  final Map<String, Belge> _temel = {}; // nesnenin en son eşitlenmiş hâli
  final Map<String, Belge> _ham = {}; // sunucudan gelen belgenin uygulanmış hâli
  final Map<String, int> _yolda = {}; // yazması sürenler: bitene kadar üstüne yazılmaz
  final Map<String, int> _redler = {}; // art arda reddedilen yazma sayısı
  List<Map<String, Belge>> _gelen = [];
  List<StreamSubscription<Object?>> _abonelikler = [];
  String? _kurulanDurum;
  bool _yenilemeGerek = false; // sunucu dinlemeyi kesti: okuma izni değişmiş olabilir
  int _yenilemeDenemesi = 0;
  bool _hazir = false;
  Oturum? _oturum;

  String? kimlik(T nesne) => _kimlikler[nesne];
  T? bul(String kimlik) => _nesneler[kimlik];

  CollectionReference<Belge> get _kolon => FirebaseFirestore.instance.collection(koleksiyon);

  Future<void> baslat(Oturum oturum) async {
    _oturum = oturum;
    for (T nesne in List.of(liste())) {
      _listedenCikar(nesne); // önceki oturumdan ya da örneklerden kalan görünmesin
    }
    await hazirla?.call(_kolon, oturum);
    if (!identical(_oturum, oturum)) return; // bu sırada çıkış yapıldı
    _kurulanDurum = sorguDurumu?.call(oturum);
    try {
      await _dinle(oturum, _gelen, _abonelikler);
    } finally {
      _hazir = true;
      uygula();
    }
  }

  // Girişte ve "Tekrar dene"de: baştan okur
  Future<void> bastanOku(Oturum oturum) async {
    if (!identical(Esitleyici.oturum, oturum)) return;
    durdur();
    await baslat(oturum);
    if (!identical(Esitleyici.oturum, oturum) && identical(_oturum, oturum)) durdur();
  }

  bool get bosMu => _nesneler.isEmpty;

  // Sorguları dinlemeye başlar; hepsinin ilk yanıtı gelince tamamlanır
  Future<void> _dinle(Oturum oturum, List<Map<String, Belge>> gelen,
      List<StreamSubscription<Object?>> abonelikler) async {
    List<Query<Belge>> sorgu = sorgular(_kolon, oturum);
    List<Future<void>> ilkler = [];
    for (int i = 0; i < sorgu.length; i++) {
      gelen.add({});
      Completer<void> ilk = Completer();
      ilkler.add(ilk.future);
      abonelikler.add(sorgu[i].snapshots().listen((anlik) {
        gelen[i] = {for (QueryDocumentSnapshot<Belge> b in anlik.docs) b.id: b.data()};
        if (!ilk.isCompleted) ilk.complete();
        if (_hazir) Esitleyici.geldi();
      }, onError: (Object hata) {
        debugPrint('$koleksiyon dinlenemiyor: $hata');
        if (ilk.isCompleted && _hazir && sorguDurumu != null && identical(gelen, _gelen)) {
          // Okuyabildiklerim değişti (ör. biri engellendi): sorgular yeni duruma göre yeniden
          // kurulur. Kayıtlar o ana kadar kalır, yoksa silinmiş sanılırdı.
          _yenilemeGerek = true;
          Esitleyici.geldi();
          return;
        }
        if (ilk.isCompleted && _hazir && !izinHatasiMi(hata)) {
          VeriDurumu.ornek.okunamadi(koleksiyon); // kota gibi: ekrandakiler kalır, kişiye söylenir
          return;
        }
        gelen[i] = {}; // okuma izni kalktıysa kayıtlar da ekrandan kalkar
        if (!ilk.isCompleted) {
          ilk.completeError(hata);
        } else if (_hazir) {
          Esitleyici.geldi();
        }
      }));
    }
    // İnternetin olmadığı biliniyorsa her bölüm için ayrı ayrı uzun beklenmez
    await Future.wait(ilkler).timeout(Duration(seconds: VeriDurumu.ornek.cevrimdisi ? 3 : 20));
  }

  // Okunabilecek kayıtlar değiştiyse (ör. bir gruba katıldım) sorguları yeniden kurar.
  // Yeni sorgular yanıtlayana kadar eskileri ekranda kalır.
  Future<void> sorgulariYenile() async {
    Oturum? oturum = _oturum;
    if (!_hazir || oturum == null || sorguDurumu == null) return;
    String durum = sorguDurumu!(oturum);
    if (durum == _kurulanDurum && !_yenilemeGerek) return;
    _kurulanDurum = durum;
    _yenilemeGerek = false;
    Object? okumaHatasi;
    List<Map<String, Belge>> gelen = [];
    List<StreamSubscription<Object?>> abonelikler = [];
    try {
      await _dinle(oturum, gelen, abonelikler);
    } catch (hata) {
      okumaHatasi = hata;
    }
    // Bu sırada çıkış yapıldıysa ya da durum yine değiştiyse bu sorgulara gerek kalmadı
    bool gecerli = identical(_oturum, oturum) && _kurulanDurum == durum;
    // Sunucu yeni durumu henüz görmemiş olabilir: eskiler kalır, kısa süre sonra yine denenir
    bool tekrar = gecerli && okumaHatasi != null && _yenilemeDenemesi < 3;
    if (okumaHatasi != null) {
      String sonuc = !gecerli
          ? 'gerek kalmadı'
          : tekrar
              ? 'yeniden denenecek'
              : 'okunamadı';
      debugPrint('$koleksiyon yenilenemedi, $sonuc: $okumaHatasi');
    }
    // İzinle ilgisi olmayan hatada (kota, bağlantı) ekrandaki kayıtlar korunur
    bool eskilerKalir = okumaHatasi != null && !izinHatasiMi(okumaHatasi);
    bool degistir = gecerli && !tekrar && !eskilerKalir;
    for (StreamSubscription<Object?> a in degistir ? _abonelikler : abonelikler) {
      unawaited(a.cancel());
    }
    if (tekrar) {
      _yenilemeDenemesi++;
      _yenilemeGerek = true;
      Timer(const Duration(seconds: 1), Esitleyici.geldi);
    }
    if (!gecerli || tekrar) return;
    if (okumaHatasi != null) VeriDurumu.ornek.okunamadi(koleksiyon);
    _yenilemeDenemesi = 0;
    _yenilemeGerek = false;
    if (!degistir) return;
    _abonelikler = abonelikler;
    _gelen = gelen;
    Esitleyici.geldi();
  }

  // Yalnızca bir kez yapılır; sonradan her şey silinse bile örnekler geri gelmez
  Future<void> ilkKurulum() async {
    if (!ornekleriYukle) return;
    DocumentReference<Belge> isaret =
        FirebaseFirestore.instance.collection('kurulum').doc(koleksiyon);
    if ((await isaret.get()).exists) return;
    WriteBatch toplu = FirebaseFirestore.instance.batch();
    for (T nesne in ornekler?.call() ?? _ornekler) {
      DocumentReference<Belge> ref = _kolon.doc(kimlikUret?.call(nesne));
      _kimlikler[nesne] = ref.id;
      toplu.set(ref, yaz(nesne));
    }
    toplu.set(isaret, {'tarih': FieldValue.serverTimestamp()});
    await toplu.commit();
  }

  // Sunucudan gelenleri listeye uygular
  bool uygula() {
    if (!_hazir) return false;
    bool degisti = false;
    Map<String, Belge> sunucu = {for (Map<String, Belge> g in _gelen) ...g};
    sunucu.forEach((id, veri) {
      if (_yolda.containsKey(id) || belgelerAyni(veri, _ham[id])) return;
      T? eski = _nesneler[id];
      T? yeni = oku(id, veri, eski);
      if (yeni == null) return;
      if (!identical(yeni, eski)) {
        if (eski != null) {
          int sira = liste().indexWhere((x) => identical(x, eski));
          if (sira >= 0 && ekle == null) {
            liste()[sira] = yeni;
          } else {
            _listedenCikar(eski);
            _listeyeEkle(yeni);
          }
        } else {
          _listeyeEkle(yeni);
        }
      }
      _kimlikler[yeni] = id;
      _nesneler[id] = yeni;
      _temel[id] = yaz(yeni);
      _ham[id] = veri;
      degisti = true;
    });
    for (String id in _nesneler.keys.toList()) {
      if (sunucu.containsKey(id) || _yolda.containsKey(id)) continue;
      _listedenCikar(_nesneler[id] as T);
      _unut(id);
      degisti = true;
    }
    if (degisti && sirala != null) {
      List<T> l = liste();
      List<T> sirali = List.of(l)..sort(sirala);
      l
        ..clear()
        ..addAll(sirali);
    }
    return degisti;
  }

  void _listeyeEkle(T nesne) {
    if (ekle != null) {
      ekle!(nesne);
    } else {
      liste().add(nesne);
    }
  }

  void _listedenCikar(T nesne) {
    if (cikar != null) {
      cikar!(nesne);
    } else {
      liste().removeWhere((x) => identical(x, nesne));
    }
  }

  void _unut(String id) {
    _nesneler.remove(id);
    _temel.remove(id);
    _ham.remove(id);
  }

  // Kişinin yaptığı değişiklikleri bulup yazar
  void farklariYaz() {
    Oturum? oturum = _oturum;
    if (!_hazir || oturum == null) return;
    Set<String> gorulen = {};
    for (T nesne in List.of(liste())) {
      // Değiştirilmeyip yenisiyle değiştirilen kayıtlar (ör. Takip) aynı kimlikle eşleşir
      String? id = _kimlikler[nesne] ?? kimlikUret?.call(nesne);
      if (id != null && _nesneler.containsKey(id)) {
        gorulen.add(id);
        _kimlikler[nesne] = id;
        if (yazilirMi != null && !yazilirMi!(nesne, oturum)) continue;
        Belge yeni = yaz(nesne);
        Belge eski = _temel[id] ?? {};
        if (belgelerAyni(yeni, eski)) continue;
        Map<FieldPath, Object?> fark =
            belgeFarki(eski, yeni, kumeler: kumeler, haritalar: haritalar);
        _temel[id] = yeni;
        _nesneler[id] = nesne;
        if (fark.isNotEmpty) _gonder(id, () => _kolon.doc(id).update(fark), '$fark');
      } else {
        if (yazilirMi != null && !yazilirMi!(nesne, oturum)) continue;
        DocumentReference<Belge> ref = _kolon.doc(kimlikUret?.call(nesne));
        Belge yeni = yaz(nesne);
        _kimlikler[nesne] = ref.id;
        _nesneler[ref.id] = nesne;
        _temel[ref.id] = yeni;
        gorulen.add(ref.id);
        _gonder(ref.id, () => ref.set(yeni), 'yeni $yeni');
      }
    }
    for (String id in _nesneler.keys.toList()) {
      if (gorulen.contains(id)) continue;
      T nesne = _nesneler[id] as T;
      if (!silinebilir || (yazilirMi != null && !yazilirMi!(nesne, oturum))) continue;
      _unut(id);
      _gonder(id, () => _kolon.doc(id).delete());
    }
  }

  void _gonder(String id, Future<void> Function() islem, [String ne = '']) {
    // Sunucu aynı kaydı sürekli reddediyorsa bu oturumda ısrar etme
    if ((_redler[id] ?? 0) >= 5) {
      _ham.remove(id);
      return;
    }
    _yolda[id] = (_yolda[id] ?? 0) + 1;
    Future<void> yazma = islem().then((_) {
      _redler.remove(id);
    }).catchError((Object hata) {
      debugPrint('$koleksiyon/$id yazılamadı: $hata [${_oturum?.uid}] $ne');
      _redler[id] = (_redler[id] ?? 0) + 1;
      _ham.remove(id); // sunucudaki hâl yeniden uygulansın
      if (sessiz) return;
      arkaPlanHatasiGoster('$ad kaydedilemedi, değişiklik geri alındı. Tekrar dene.');
    }).whenComplete(() {
      int kalan = (_yolda[id] ?? 1) - 1;
      if (kalan <= 0) {
        _yolda.remove(id);
      } else {
        _yolda[id] = kalan;
      }
      Esitleyici.geldi();
    });
    Esitleyici.yazmayiBekle(yazma);
  }

  void durdur() {
    for (StreamSubscription<Object?> a in _abonelikler) {
      a.cancel();
    }
    _abonelikler = [];
    _gelen = [];
    _kurulanDurum = null;
    _yenilemeGerek = false;
    _yenilemeDenemesi = 0;
    for (T nesne in _nesneler.values.toList()) {
      _listedenCikar(nesne); // sonra giren kişi başkasının verisini görmesin
    }
    _nesneler.clear();
    _temel.clear();
    _ham.clear();
    _yolda.clear();
    _redler.clear();
    _hazir = false;
    _oturum = null;
  }
}

bool izinHatasiMi(Object hata) => hata is FirebaseException && hata.code == 'permission-denied';

// Bütün eşitlemeleri birlikte yürütür (main.dart kurar)
class Esitleyici {
  Esitleyici._();
  static final List<Esitleme<Object>> hepsi = [];
  static final Set<Future<void>> _yazmalar = {};
  static Timer? _zamanlayici;
  static StreamSubscription<Object?>? _baglanti;
  static Timer? _kopma;
  static bool _uygulamaBekliyor = false;
  static Oturum? oturum;
  // Sunucudan gelenler uygulandıktan sonra çalışır (ör. anonim içeriğin bildirimleri)
  static final List<void Function()> uygulaninca = [];
  // Bekleyen yazma kalmayınca çalışır (ör. engel listesinin düzeltilmesi)
  static final List<void Function()> durulunca = [];

  // Kişinin görebilecekleri değişti (ör. üniversitesi doğrulandı): sorgular yeniden kurulur
  static Future<void> yenidenBaslat() async {
    Oturum? eski = oturum;
    if (eski == null) return;
    farklariYaz();
    try {
      await Future.wait(List.of(_yazmalar)).timeout(const Duration(seconds: 8));
    } catch (_) {}
    await baslat(eski);
    _ekranlariYenile();
  }

  // Sıra önemlidir: sonrakiler öncekilere bağlı olabilir. Biri okunamazsa ötekiler sürer.
  static Future<void> baslat(Oturum yeni) async {
    durdur();
    oturum = yeni;
    VeriDurumu durum = VeriDurumu.ornek;
    for (Esitleme<Object> e in hepsi) {
      durum.bekliyor(e.koleksiyon, e.ad);
    }
    durum.denemeBitince = _denemeBitti;
    _baglantiyiIzle(yeni.uid);
    // Önce bütün örnekler yazılır (birbirlerinin kimliğine bağlıdırlar), sonra okunur
    if (yeni.admin) {
      for (Esitleme<Object> e in hepsi) {
        try {
          await e.ilkKurulum();
        } catch (hata) {
          debugPrint('${e.koleksiyon} kurulamadı, okunamadı: $hata');
          arkaPlanHatasiGoster('Veritabanından okunamadı: ${e.ad}');
          break;
        }
      }
    }
    for (Esitleme<Object> e in hepsi) {
      if (!identical(oturum, yeni)) return; // bu sırada çıkış yapıldı
      await durum.oku(e.koleksiyon, e.ad, () => e.bastanOku(yeni), bosMu: () => e.bosMu);
    }
    if (!identical(oturum, yeni)) return;
    _tekrarUygula();
    _uygulandi();
    _zamanlayici = Timer.periodic(const Duration(milliseconds: 400), (_) => farklariYaz());
    geldi();
  }

  static void _denemeBitti() {
    if (oturum == null) return;
    _tekrarUygula();
    _uygulandi();
    _ekranlariYenile();
    geldi();
  }

  // İnternet var mı? Kişinin kendi kaydı dinlenir: sunucuya ulaşılamayınca Firestore yanıtı
  // cihazdaki kopyadan verdiğini söyler. Kısa kopmalar ve ilk yanıt için 3 saniye beklenir.
  static void _baglantiyiIzle(String uid) {
    _baglanti = FirebaseFirestore.instance
        .collection(koleksiyonKullanicilar)
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .listen((anlik) {
      _kopma?.cancel();
      if (anlik.metadata.isFromCache) {
        _kopma = Timer(const Duration(seconds: 3), () => VeriDurumu.ornek.cevrimdisi = true);
      } else {
        VeriDurumu.ornek.cevrimdisi = false;
      }
    }, onError: (Object hata) => debugPrint('Bağlantı izlenemiyor: $hata'));
  }

  static void farklariYaz() {
    for (Esitleme<Object> e in hepsi) {
      e.farklariYaz();
    }
  }

  static bool _tekrarUygula() {
    bool degisti = false;
    for (int tur = 0; tur < 3; tur++) {
      bool buTur = false;
      for (Esitleme<Object> e in hepsi) {
        if (e.uygula()) buTur = true;
      }
      if (!buTur) break;
      degisti = true;
    }
    return degisti;
  }

  // Sunucudan bir şey geldi: önce kişinin bekleyen değişiklikleri yazılır, sonra gelen uygulanır
  static void geldi() {
    if (_uygulamaBekliyor || oturum == null) return;
    _uygulamaBekliyor = true;
    Timer(const Duration(milliseconds: 60), () {
      _uygulamaBekliyor = false;
      if (oturum == null || _zamanlayici == null) return;
      farklariYaz();
      if (_tekrarUygula()) {
        _uygulandi();
        _ekranlariYenile();
      }
      if (_yazmalar.isNotEmpty) return; // üyelik gibi yazmalar sunucuya ulaşınca yeniden bakılır
      for (void Function() islem in durulunca) {
        islem();
      }
      if (_yazmalar.isNotEmpty) return;
      for (Esitleme<Object> e in hepsi) {
        unawaited(e.sorgulariYenile());
      }
    });
  }

  static void _uygulandi() {
    for (void Function() islem in uygulaninca) {
      islem();
    }
  }

  // Bekleyen değişiklikleri hemen yazar ve sunucuya ulaşmasını bekler
  static Future<void> simdiYaz() async {
    farklariYaz();
    try {
      await Future.wait(List.of(_yazmalar)).timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  static void yazmayiBekle(Future<void> yazma) {
    _yazmalar.add(yazma);
    yazma.whenComplete(() => _yazmalar.remove(yazma));
  }

  // Çıkıştan önce: son değişiklikler gönderilir, sonra bellek temizlenir
  static Future<void> bitir() async {
    if (oturum == null) return;
    farklariYaz();
    try {
      await Future.wait(List.of(_yazmalar)).timeout(const Duration(seconds: 4));
    } catch (_) {} // çevrimdışıysa çıkışı bekletme
    durdur();
  }

  static void durdur() {
    _zamanlayici?.cancel();
    _zamanlayici = null;
    _baglanti?.cancel();
    _baglanti = null;
    _kopma?.cancel();
    oturum = null;
    for (Esitleme<Object> e in hepsi.reversed) {
      e.durdur();
    }
  }

  // Açık ekranlar listeleri doğrudan okur; gelen veri görünsün diye yeniden çizilirler
  static void _ekranlariYenile() {
    void yenile(Element e) {
      e.markNeedsBuild();
      e.visitChildren(yenile);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(yenile);
  }
}
