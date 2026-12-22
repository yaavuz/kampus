import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'etkinlik_verileri.dart';
import 'etkinlik_yonetimi.dart';

// EKRAN 5a — ETKİNLİK / GEZİ TALEBİ VE DÜZENLEME (Modül B)
// Kulüp yöneticisi etkinlik bilgilerini girer ve ÜNİVERSİTE ONAYINA gönderir;
// etkinlik admin onaylayınca yayımlanır. `duzenlenecek` verilirse aynı form
// düzenleme için açılır (yayındaki etkinlikte değişiklik de onaya gider).
class EtkinlikOlusturEkrani extends StatefulWidget {
  final Etkinlik? duzenlenecek;
  final Kulup? kulup; // panelden açılınca kulüp hazır seçili gelir

  const EtkinlikOlusturEkrani({super.key, this.duzenlenecek, this.kulup});

  @override
  State<EtkinlikOlusturEkrani> createState() => _EtkinlikOlusturEkraniState();
}

class _EtkinlikOlusturEkraniState extends State<EtkinlikOlusturEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  late final EtkinlikBilgisi? _ilk = widget.duzenlenecek == null
      ? null
      : (widget.duzenlenecek!.bekleyenDegisiklik ??
          EtkinlikBilgisi.etkinliktenAl(widget.duzenlenecek!));
  late final _adKontrolcu = TextEditingController(text: _ilk?.ad ?? '');
  late final _tarihKontrolcu = TextEditingController(
    text: _ilk == null ? '' : _ikiHane(_ilk.tarih.day, _ilk.tarih.month, _ilk.tarih.year),
  );
  late final _saatKontrolcu = TextEditingController(
    text: _ilk == null ? '' : saatYazisi(_ilk.tarih),
  );
  late final _yerKontrolcu = TextEditingController(text: _ilk?.yer ?? '');
  late final _kontenjanKontrolcu = TextEditingController(text: _ilk?.kontenjan.toString() ?? '');
  late final _aciklamaKontrolcu = TextEditingController(text: _ilk?.aciklama ?? '');

  late String _tur = _ilk?.tur ?? 'Etkinlik';
  late String? _afisKaynagi = _ilk?.afisKaynagi; // afişin adresi (ortak/fotograf.dart)
  late bool _katilimOnayli = _ilk?.katilimOnayli ?? false;
  late String _kategori = _ilk?.kategori ?? (_kisisel ? kategoriSosyal : kategoriKulup);
  String? _hata;

  // Etkinliği düzenleyen kulüp: yalnızca "Etkinlik yönetme" yetkisi olan kulüpler
  final List<Kulup> _kulupler = yonetilenKulupler(yetki: yetkiEtkinlikYonet);
  late Kulup? _kulup = _ilkKulup();
  // Doğrulanmış öğrenci kendi adına da etkinlik açabilir (kulüp yetkisi gerekmez)
  final bool _kisiselYapabilir = aktifKullanici != null &&
      aktifKullanici!.rol != rolAdmin &&
      universiteDogrulandiMi(aktifKullanici);
  late bool _kisisel =
      _duzenleme ? widget.duzenlenecek!.kisiEtkinligi : (_kulup == null && _kisiselYapabilir);

  bool get _duzenleme => widget.duzenlenecek != null;

  Kulup? _ilkKulup() {
    if (_duzenleme) {
      Kulup? kulup = kulupBul(widget.duzenlenecek!.duzenleyen);
      return kulup != null && _kulupler.contains(kulup) ? kulup : null;
    }
    if (widget.kulup != null) return _kulupler.contains(widget.kulup) ? widget.kulup : null;
    return _kulupler.isEmpty ? null : _kulupler.first;
  }

  List<String> get _kategoriler => _kisisel ? ogrenciKategorileri : etkinlikKategorileri;

  // Seçili bilgilerle açılacak öğrenci etkinliği admin onayı ister mi?
  bool get _onayGerekir {
    int kontenjan = int.tryParse(_kontenjanKontrolcu.text.trim()) ?? 1;
    return !onaysizKategoriler.contains(_kategori) || kontenjan > enFazlaOnaysizKontenjan;
  }

  static String _ikiHane(int gun, int ay, int yil) =>
      '${gun.toString().padLeft(2, '0')}.${ay.toString().padLeft(2, '0')}.$yil';

  @override
  void dispose() {
    for (TextEditingController kontrolcu in [
      _adKontrolcu,
      _tarihKontrolcu,
      _saatKontrolcu,
      _yerKontrolcu,
      _kontenjanKontrolcu,
      _aciklamaKontrolcu,
    ]) {
      kontrolcu.dispose();
    }
    super.dispose();
  }

  // "Afiş" satırına dokununca alttan seçim penceresi açılır
  Future<void> _afisEkleTiklandi() async {
    String? secim = await fotografSec(context, baslik: 'Afiş');
    if (secim != null && mounted) setState(() => _afisKaynagi = secim);
  }

  void _gonderTiklandi() {
    if (!_formAnahtari.currentState!.validate()) return;
    // Doğrulamadan geçtiği için tarih kesinlikle çevrilebilir (! işareti)
    EtkinlikBilgisi bilgi = EtkinlikBilgisi(
      ad: _adKontrolcu.text.trim(),
      tur: _kisisel ? 'Etkinlik' : _tur,
      kategori: _kategori,
      tarih: tarihVeSaatiCevir(_tarihKontrolcu.text, _saatKontrolcu.text)!,
      yer: _yerKontrolcu.text.trim(),
      kontenjan: int.parse(_kontenjanKontrolcu.text.trim()),
      aciklama: _aciklamaKontrolcu.text.trim(),
      katilimOnayli: !_kisisel && _katilimOnayli,
      afisKaynagi: _afisKaynagi,
    );
    // Kurallar ve yetki etkinlik_yonetimi.dart'ta tekrar kontrol edilir
    String? ozelMesaj;
    try {
      if (_duzenleme) {
        bool onayaGitti = etkinligiDuzenle(widget.duzenlenecek!, bilgi);
        if (_kisisel) {
          ozelMesaj =
              onayaGitti ? 'Değişiklik üniversite onayına gönderildi' : 'Değişiklikler kaydedildi';
        }
      } else if (_kisisel) {
        Etkinlik yeni = ogrenciEtkinligiOlustur(bilgi);
        ozelMesaj = yeni.yayinda
            ? '"${bilgi.ad}" yayımlandı'
            : '"${bilgi.ad}" üniversite onayına gönderildi';
      } else {
        etkinlikTalebiOlustur(_kulup!, bilgi);
      }
    } on YetkiHatasi catch (hata) {
      setState(() => _hata = hata.mesaj);
      return;
    }
    if (ozelMesaj != null) {
      mesajGoster(context, ozelMesaj);
      Navigator.pop(context);
      return;
    }
    mesajGoster(
      context,
      _duzenleme && widget.duzenlenecek!.yayinda
          ? 'Değişiklik üniversite onayına gönderildi'
          : '"${bilgi.ad}" üniversite onayına gönderildi',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Etkinlik yönetme yetkisi olan bir kulübü yoksa form açılmaz
    if (_kulup == null && !_kisisel) {
      return const YetkisizEkran(
        baslik: 'Etkinlik oluşturma yetkin yok',
        aciklama:
            'Etkinlikleri kulüp yöneticileri ve üniversitesini doğrulayan öğrenciler oluşturabilir.',
      );
    }
    bool yayinda = _duzenleme && widget.duzenlenecek!.yayinda;

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formAnahtari,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Olculer.sayfaKenari,
              Olculer.boslukL,
              Olculer.sayfaKenari,
              Olculer.boslukXl,
            ),
            children: [
              FormUstBasligi(
                baslik: _duzenleme
                    ? 'Etkinliği düzenle'
                    : (_kisisel ? 'Yeni etkinlik' : 'Etkinlik talebi'),
                aciklama: _kisisel ? 'Kendi adına' : '${_kulup!.ad} adına',
              ),
              const SizedBox(height: Olculer.boslukL),
              if (_kisisel)
                BilgiKutusu(
                  ikon: Icons.verified_outlined,
                  baslik: _onayGerekir ? 'Üniversite onayı gerekir' : 'Onay gerekmez',
                  aciklama: _onayGerekir
                      ? 'Bu etkinlik üniversite yönetimi onayladıktan sonra yayımlanır.'
                      : 'Sosyal buluşma ve spor etkinlikleri (en fazla $enFazlaOnaysizKontenjan kişi) hemen yayımlanır. Yalnızca üniversitendeki doğrulanmış öğrenciler görür.',
                )
              else
                BilgiKutusu(
                  ikon: Icons.verified_outlined,
                  baslik: 'Üniversite onayı gerekir',
                  aciklama: yayinda
                      ? 'Değişiklik onaylanana kadar öğrenciler etkinliğin şu anki bilgilerini görür.'
                      : 'Etkinlik, üniversite yönetimi onayladıktan sonra yayımlanır.',
                ),
              // Etkinlik hangi kulüp adına? (birden fazla kulüp yönetiliyorsa seçilir)
              if (!_duzenleme &&
                  widget.kulup == null &&
                  _kulupler.length + (_kisiselYapabilir ? 1 : 0) > 1) ...[
                const SizedBox(height: Olculer.boslukL),
                Text('Düzenleyen', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: [
                    for (Kulup kulup in _kulupler) kulup.ad,
                    if (_kisiselYapabilir) 'Kendi adıma'
                  ],
                  secili: _kisisel ? 'Kendi adıma' : _kulup!.ad,
                  degisti: (ad) => setState(() {
                    _kisisel = ad == 'Kendi adıma';
                    _kulup = _kisisel ? null : kulupBul(ad);
                    if (!_kategoriler.contains(_kategori)) {
                      _kategori = _kisisel ? kategoriSosyal : kategoriKulup;
                    }
                  }),
                ),
              ],
              const SizedBox(height: Olculer.boslukL),
              Text('Kategori', style: YaziStilleri.etiket),
              const SizedBox(height: Olculer.boslukS),
              KompaktSegment(
                secenekler: _kategoriler,
                secili: _kategori,
                degisti: (yeni) => setState(() => _kategori = yeni),
              ),
              if (!_kisisel) ...[
                const SizedBox(height: Olculer.boslukL),
                Text('Tür', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: const ['Etkinlik', 'Gezi'],
                  secili: _tur,
                  degisti: (yeni) => setState(() => _tur = yeni),
                ),
              ],
              const SizedBox(height: Olculer.boslukM),
              ProfilSatiri(
                ikon: _afisKaynagi == null ? Icons.image_outlined : Icons.check_circle_outline,
                baslik: 'Afiş',
                aciklama: _afisKaynagi == null
                    ? 'Kameradan ya da galeriden ekle'
                    : 'Değiştirmek için dokun',
                tiklandi: _afisEkleTiklandi,
              ),
              FotografOnizleme(yol: _afisKaynagi),
              const SizedBox(height: Olculer.boslukS),
              GirisAlani(
                etiket: 'Etkinlik adı',
                ipucu: 'Örn. Flutter Atölyesi',
                ikon: Icons.event_outlined,
                kontrolcu: _adKontrolcu,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukL),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: GirisAlani(
                      etiket: 'Tarih',
                      ipucu: 'gg.aa.yyyy',
                      ikon: Icons.calendar_today_outlined,
                      kontrolcu: _tarihKontrolcu,
                      klavyeTipi: TextInputType.datetime,
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: tarihKontrol,
                    ),
                  ),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: GirisAlani(
                      etiket: 'Saat',
                      ipucu: 'ss:dd',
                      ikon: Icons.schedule,
                      kontrolcu: _saatKontrolcu,
                      klavyeTipi: TextInputType.datetime,
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: saatKontrol,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Yer',
                ipucu: 'Örn. Amfi 2',
                ikon: Icons.place_outlined,
                kontrolcu: _yerKontrolcu,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Kontenjan',
                ipucu: 'Örn. 40',
                ikon: Icons.groups_outlined,
                kontrolcu: _kontenjanKontrolcu,
                degisti: (_) => setState(() {}),
                klavyeTipi: TextInputType.number,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: kontenjanKontrol,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Açıklama',
                ipucu: 'Katılımcılar neyi bilmeli?',
                ikon: Icons.notes_outlined,
                kontrolcu: _aciklamaKontrolcu,
                satirSayisi: 3,
                klavyeTipi: TextInputType.multiline,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukM),
              if (!_kisisel)
                AyarAnahtari(
                  ikon: Icons.how_to_reg_outlined,
                  baslik: 'Katılımları onayla',
                  aciklama: 'Açıksa katılım bildirimleri yönetici onayından sonra kesinleşir',
                  deger: _katilimOnayli,
                  degisti: (acik) => setState(() => _katilimOnayli = acik),
                ),
              if (_hata != null) ...[
                const SizedBox(height: Olculer.boslukM),
                UyariKutusu(baslik: 'Gönderilemedi', aciklama: _hata!),
              ],
              const SizedBox(height: Olculer.boslukXl),
              AnaButon(
                yazi: _kisisel
                    ? (_onayGerekir
                        ? 'Onaya gönder'
                        : (_duzenleme ? 'Kaydet' : 'Etkinliği yayımla'))
                    : (yayinda ? 'Değişikliği onaya gönder' : 'Onaya gönder'),
                tiklandi: _gonderTiklandi,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
