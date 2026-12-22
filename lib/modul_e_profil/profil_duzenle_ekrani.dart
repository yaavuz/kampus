import 'package:flutter/material.dart';

import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_j_gonderiler/kisi_profili.dart';
import '../ortak/firebase_baglantisi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'profil_bilesenleri.dart';

// EKRAN 9b — PROFİLİ DÜZENLE (Modül E)
// Fotoğraf, kişisel bilgiler, iletişim, biyografi ve ilgi alanları.
// "Kaydet" yalnızca bir değişiklik yapılınca etkinleşir; kaydetmeden çıkılmak
// istenirse onay penceresi açılır.
class ProfilDuzenleEkrani extends StatefulWidget {
  const ProfilDuzenleEkrani({super.key});

  @override
  State<ProfilDuzenleEkrani> createState() => _ProfilDuzenleEkraniState();
}

class _ProfilDuzenleEkraniState extends State<ProfilDuzenleEkrani> {
  static const int biyografiSiniri = 160;
  static const int ilgiAlaniSiniri = 5;

  final _formAnahtari = GlobalKey<FormState>();
  final Kullanici _kullanici = aktifKullanici!;

  late final _adSoyadKontrolcu = TextEditingController(text: _kullanici.adSoyad);
  late final _ogrenciNoKontrolcu = TextEditingController(text: _kullanici.ogrenciNo);
  late final _fakulteKontrolcu = TextEditingController(text: _kullanici.fakulte);
  late final _bolumKontrolcu = TextEditingController(text: _kullanici.bolum);
  late final _epostaKontrolcu = TextEditingController(text: _kullanici.eposta);
  late final _telefonKontrolcu = TextEditingController(text: _kullanici.telefon);
  late final _biyografiKontrolcu = TextEditingController(text: _kullanici.biyografi);
  late String _sinif = _kullanici.sinif;
  late final List<String> _ilgiAlanlari = List.of(_kullanici.ilgiAlanlari);
  late String? _fotograf = _kullanici.fotograf;
  bool _kaydediliyor = false;

  @override
  void initState() {
    super.initState();
    // Her yazışta "değişiklik var mı?" yeniden hesaplansın (Kaydet butonu için)
    for (TextEditingController kontrolcu in _yaziKontrolculeri) {
      kontrolcu.addListener(_yenile);
    }
  }

  List<TextEditingController> get _yaziKontrolculeri => [
        _adSoyadKontrolcu,
        _fakulteKontrolcu,
        _bolumKontrolcu,
        _epostaKontrolcu,
        _telefonKontrolcu,
        _biyografiKontrolcu,
      ];

  void _yenile() => setState(() {});

  @override
  void dispose() {
    for (TextEditingController kontrolcu in _yaziKontrolculeri) {
      kontrolcu.dispose();
    }
    _ogrenciNoKontrolcu.dispose();
    super.dispose();
  }

  // Yeni mesaj eskilerinin yerine geçer: art arda denemelerde mesajlar sıraya
  // girip "Profilin kaydedildi" gecikmesin
  void _mesaj(String yazi) {
    ScaffoldMessenger.of(context).clearSnackBars();
    mesajGoster(context, yazi);
  }

  // Kayıtlı bilgilerle formdaki bilgiler farklı mı?
  bool get _degisiklikVar {
    return _adSoyadKontrolcu.text.trim() != _kullanici.adSoyad ||
        _fakulteKontrolcu.text.trim() != _kullanici.fakulte ||
        _bolumKontrolcu.text.trim() != _kullanici.bolum ||
        _epostaKontrolcu.text.trim() != _kullanici.eposta ||
        _telefonKontrolcu.text.replaceAll(' ', '') != _kullanici.telefon ||
        _biyografiKontrolcu.text.trim() != _kullanici.biyografi ||
        _sinif != _kullanici.sinif ||
        _fotograf != _kullanici.fotograf ||
        !_ayniListe(_ilgiAlanlari, _kullanici.ilgiAlanlari);
  }

  bool _ayniListe(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (String eleman in a) {
      if (!b.contains(eleman)) return false;
    }
    return true;
  }

  // --- Doğrulama kuralları ---
  String? _epostaDogrula(String? deger) {
    String? hata = epostaKontrol(deger);
    if (hata != null) return hata;
    String yeni = deger!.trim();
    if (yeni != _kullanici.eposta && epostaKayitliMi(yeni)) {
      return 'Bu e-posta başka bir hesapta kayıtlı';
    }
    return null;
  }

  // Telefon isteğe bağlı: boşsa sorun yok, doluysa 05 ile başlayan 11 hane
  String? _telefonDogrula(String? deger) {
    if (deger == null || deger.trim().isEmpty) return null;
    return telefonKontrol(deger);
  }

  String? _fakulteDogrula(String? deger) {
    if ((deger ?? '').trim().length > enFazlaFakulteUzunlugu) {
      return 'Fakülte adı en fazla $enFazlaFakulteUzunlugu karakter olabilir';
    }
    return null;
  }

  String? _biyografiDogrula(String? deger) {
    if ((deger ?? '').trim().length > biyografiSiniri) {
      return 'Biyografi en fazla $biyografiSiniri karakter olabilir';
    }
    return null;
  }

  void _ilgiAlaniDegisti(String alan) {
    setState(() {
      if (_ilgiAlanlari.contains(alan)) {
        _ilgiAlanlari.remove(alan);
      } else if (_ilgiAlanlari.length >= ilgiAlaniSiniri) {
        _mesaj('En fazla $ilgiAlaniSiniri ilgi alanı seçebilirsin');
      } else {
        _ilgiAlanlari.add(alan);
      }
    });
  }

  Future<void> _fotografSec() async {
    String? secim = await fotografSec(
      context,
      baslik: 'Profil fotoğrafı',
      kaldirilabilir: _fotograf != null,
    );
    if (secim == null || !mounted) return;
    setState(() => _fotograf = secim == fotografKaldirildi ? null : secim);
  }

  Future<void> _kaydet() async {
    if (_kaydediliyor) return;
    if (!_formAnahtari.currentState!.validate()) {
      _mesaj('Kırmızı işaretli alanları düzelt');
      return;
    }
    String yeniAd = _adSoyadKontrolcu.text.trim();
    String yeniEposta = _epostaKontrolcu.text.trim();
    String yeniTelefon = _telefonKontrolcu.text.replaceAll(' ', '');

    // 1. Önce veritabanına yaz (Firebase bağlı değilse hemen başarılı döner)
    setState(() => _kaydediliyor = true);
    KimlikSonucu sonuc = await profiliKaydet(
      _kullanici,
      {
        'adSoyad': yeniAd,
        'fakulte': _fakulteKontrolcu.text.trim(),
        'bolum': _bolumKontrolcu.text.trim(),
        'sinif': _sinif,
        'telefon': yeniTelefon,
        'biyografi': _biyografiKontrolcu.text.trim(),
        'ilgiAlanlari': List.of(_ilgiAlanlari),
        'fotograf': _fotograf,
      },
      yeniEposta: yeniEposta,
    );
    if (!mounted) return;
    setState(() => _kaydediliyor = false);
    if (!sonuc.basariliMi) {
      _mesaj('${sonuc.hata}. ${sonuc.aciklama}'.trim()); // ekran açık kalır, bilgiler durur
      return;
    }
    // Firebase'de e-posta, yeni adres doğrulanınca değişir (bir sonraki girişte taşınır)
    bool dogrulamaBekliyor = sonuc.epostaDogrulamasiGonderildi;
    if (firebaseHazir) yeniEposta = _kullanici.eposta;

    // 2. Başarılı: uygulamadaki bilgileri güncelle

    // Katılımlar, başvurular ve kulüp üyelikleri yeni bilgilere taşınır
    profilBaglantilariniGuncelle(
      eskiEposta: _kullanici.eposta,
      yeniEposta: yeniEposta,
      eskiAd: _kullanici.adSoyad,
      yeniAd: yeniAd,
    );
    if (_fotograf != _kullanici.fotograf) fotografSil(_kullanici.fotograf);
    _kullanici
      ..adSoyad = yeniAd
      ..eposta = yeniEposta
      ..fakulte = _fakulteKontrolcu.text.trim()
      ..bolum = _bolumKontrolcu.text.trim()
      ..sinif = _sinif
      ..telefon = yeniTelefon
      ..biyografi = _biyografiKontrolcu.text.trim()
      ..ilgiAlanlari = List.of(_ilgiAlanlari)
      ..fotograf = _fotograf;

    _mesaj(
      dogrulamaBekliyor
          ? 'Profilin kaydedildi. Yeni e-postana doğrulama bağlantısı gönderdik; '
              'onayladıktan sonra tekrar giriş yapınca e-postan değişir.'
          : 'Profilin kaydedildi',
    );
    Navigator.pop(context);
  }

  // Kaydedilmemiş değişiklik varken geri çıkılırsa sorulur
  Future<void> _cikmayiSor() async {
    bool cik = await onayPenceresiGoster(
      context,
      baslik: 'Değişiklikler kaydedilmedi',
      aciklama: 'Şimdi çıkarsan profilde yaptığın değişiklikler silinir.',
      onayYazisi: 'Değişiklikleri sil',
      vazgecYazisi: 'Düzenlemeye devam et',
      tehlikeli: true,
    );
    if (cik && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    bool degisiklikVar = _degisiklikVar;
    int biyografiUzunlugu = _biyografiKontrolcu.text.trim().length;

    return PopScope(
      canPop: !degisiklikVar,
      onPopInvokedWithResult: (cikildi, sonuc) {
        if (!cikildi) _cikmayiSor();
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Olculer.sayfaKenari,
              Olculer.boslukL,
              Olculer.sayfaKenari,
              Olculer.boslukXl,
            ),
            child: Form(
              key: _formAnahtari,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormUstBasligi(
                    baslik: 'Profili düzenle',
                    aciklama:
                        'Bilgilerin kulüp yöneticileri ve etkinlik düzenleyicileriyle paylaşılır.',
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  // Fotoğraf: değiştir / kaldır
                  Center(
                    child: Column(
                      children: [
                        ProfilFotografi(
                          adSoyad: _adSoyadKontrolcu.text.trim().isEmpty
                              ? _kullanici.adSoyad
                              : _adSoyadKontrolcu.text,
                          fotograf: _fotograf,
                          duzenlenebilir: true,
                          tiklandi: _fotografSec,
                        ),
                        TextButton(
                          onPressed: _fotografSec,
                          style: TextButton.styleFrom(
                            foregroundColor: Renkler.petrolYazi,
                            textStyle: YaziStilleri.etiket,
                          ),
                          child: Text(_fotograf == null ? 'Fotoğraf ekle' : 'Fotoğrafı değiştir'),
                        ),
                      ],
                    ),
                  ),
                  const BolumBasligi(yazi: 'Kişisel bilgiler'),
                  GirisAlani(
                    etiket: 'Ad Soyad',
                    ipucu: 'Adın ve soyadın',
                    ikon: Icons.person_outline,
                    kontrolcu: _adSoyadKontrolcu,
                    klavyeEylemi: TextInputAction.next,
                    dogrulayici: bosOlamaz,
                  ),
                  const SizedBox(height: Olculer.boslukL),
                  // Öğrenci numarası okulca verilir: salt okunur
                  GirisAlani(
                    etiket: 'Öğrenci No',
                    ikon: Icons.lock_outline,
                    kontrolcu: _ogrenciNoKontrolcu,
                    etkin: false,
                  ),
                  const SizedBox(height: 6),
                  Text('Öğrenci numarası değiştirilemez.', style: YaziStilleri.bilgi),
                  const SizedBox(height: Olculer.boslukL),
                  GirisAlani(
                    etiket: 'Fakülte (isteğe bağlı)',
                    ipucu: 'Örn. Mühendislik Fakültesi',
                    ikon: Icons.account_balance_outlined,
                    kontrolcu: _fakulteKontrolcu,
                    klavyeEylemi: TextInputAction.next,
                    dogrulayici: _fakulteDogrula,
                  ),
                  const SizedBox(height: Olculer.boslukL),
                  GirisAlani(
                    etiket: 'Bölüm',
                    ipucu: 'Örn. Bilgisayar Mühendisliği',
                    ikon: Icons.school_outlined,
                    kontrolcu: _bolumKontrolcu,
                    klavyeEylemi: TextInputAction.next,
                    dogrulayici: bosOlamaz,
                  ),
                  const SizedBox(height: Olculer.boslukL),
                  Text('Sınıf', style: YaziStilleri.etiket),
                  const SizedBox(height: Olculer.boslukS),
                  KompaktSegment(
                    secenekler: siniflar,
                    secili: _sinif,
                    degisti: (yeni) => setState(() => _sinif = yeni),
                  ),
                  const BolumBasligi(yazi: 'İletişim'),
                  GirisAlani(
                    etiket: 'E-posta',
                    ipucu: 'ad@kampus360.edu.tr',
                    ikon: Icons.mail_outline,
                    kontrolcu: _epostaKontrolcu,
                    klavyeTipi: TextInputType.emailAddress,
                    klavyeEylemi: TextInputAction.next,
                    dogrulayici: _epostaDogrula,
                  ),
                  const SizedBox(height: Olculer.boslukL),
                  GirisAlani(
                    etiket: 'Telefon (isteğe bağlı)',
                    ipucu: '05xx xxx xx xx',
                    ikon: Icons.phone_outlined,
                    kontrolcu: _telefonKontrolcu,
                    klavyeTipi: TextInputType.phone,
                    dogrulayici: _telefonDogrula,
                  ),
                  const BolumBasligi(yazi: 'Hakkında'),
                  GirisAlani(
                    etiket: 'Kısa biyografi',
                    ipucu: 'Kendini birkaç cümleyle anlat',
                    ikon: Icons.edit_note,
                    kontrolcu: _biyografiKontrolcu,
                    klavyeTipi: TextInputType.multiline,
                    satirSayisi: 3,
                    dogrulayici: _biyografiDogrula,
                  ),
                  const SizedBox(height: 6),
                  // Karakter sayacı: sınır aşılınca kırmızı
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      '$biyografiUzunlugu/$biyografiSiniri',
                      style: YaziStilleri.bilgi.copyWith(
                        color: biyografiUzunlugu > biyografiSiniri
                            ? Renkler.kirmiziYazi
                            : Renkler.yaziGrisi,
                      ),
                    ),
                  ),
                  const SizedBox(height: Olculer.boslukS),
                  Row(
                    children: [
                      Expanded(child: Text('İlgi alanları', style: YaziStilleri.etiket)),
                      Text(
                        '${_ilgiAlanlari.length}/$ilgiAlaniSiniri seçildi',
                        style: YaziStilleri.bilgi,
                      ),
                    ],
                  ),
                  const SizedBox(height: Olculer.boslukS),
                  CokluSecim(
                    secenekler: ilgiAlaniSecenekleri,
                    secililer: _ilgiAlanlari,
                    degisti: _ilgiAlaniDegisti,
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  if (degisiklikVar) ...[
                    const BilgiKutusu(
                      ikon: Icons.edit_outlined,
                      uyari: true,
                      baslik: 'Kaydedilmemiş değişiklikler var',
                      aciklama: 'Kaydetmeden çıkarsan değişiklikler silinir.',
                    ),
                    const SizedBox(height: Olculer.boslukM),
                  ],
                  AnaButon(
                    yazi: 'Kaydet',
                    yukleniyor: _kaydediliyor,
                    tiklandi: degisiklikVar ? _kaydet : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
