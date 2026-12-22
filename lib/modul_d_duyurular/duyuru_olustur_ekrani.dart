import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/ay_takvimi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'duyuru_verileri.dart';
import 'icerik_yonetimi.dart';

// EKRAN 8c — DUYURU YAYIMLA / DÜZENLE (Modül D)
//  • Admin: resmî, kulüp ya da uygulama duyurusu yayımlar (birim elle yazılır).
//  • Kulüp yöneticisi: "Duyuru yayımlama" yetkisi olduğu kulüp adına duyuru yayımlar,
//    isterse ankete dönüştürür. `duzenlenecek` verilirse kulüp duyurusu düzenlenir
//    ("Gönderi yönetme" yetkisi gerekir). Kurallar icerik_yonetimi.dart'ta.
class DuyuruOlusturEkrani extends StatefulWidget {
  final Kulup? kulup; // panelden açılınca kulüp hazır seçili gelir
  final Duyuru? duzenlenecek;

  const DuyuruOlusturEkrani({super.key, this.kulup, this.duzenlenecek});

  @override
  State<DuyuruOlusturEkrani> createState() => _DuyuruOlusturEkraniState();
}

class _DuyuruOlusturEkraniState extends State<DuyuruOlusturEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  late final _baslikKontrolcu = TextEditingController(text: widget.duzenlenecek?.baslik ?? '');
  late final _ozetKontrolcu = TextEditingController(text: widget.duzenlenecek?.ozet ?? '');
  late final _metinKontrolcu = TextEditingController(text: widget.duzenlenecek?.metin ?? '');
  final _birimKontrolcu = TextEditingController();
  final _soruKontrolcu = TextEditingController();
  final List<TextEditingController> _secenekKontrolculeri = [
    TextEditingController(),
    TextEditingController(),
  ];

  // Admin modunda seçili tür: 'RESMİ', 'KULÜP DUYURUSU' veya 'UYGULAMA DUYURUSU'
  String _tur = 'RESMİ';
  bool _anketEkle = false;
  late DateTime? _bitis = widget.duzenlenecek?.bitis; // son geçerlilik günü (null: süresiz)
  String? _hata;

  // Kulüp adına yayımlanabilecek kulüpler
  final List<Kulup> _kulupler = yonetilenKulupler(yetki: yetkiDuyuruYayimla);
  late Kulup? _kulup = _ilkKulup();

  bool get _duzenleme => widget.duzenlenecek != null;

  // Admin, kulüp yönetmiyorsa ya da panelden gelmediyse üniversite adına yayımlar
  bool get _adminModu => !_duzenleme && widget.kulup == null && adminMi() && _kulupler.isEmpty;

  Kulup? _ilkKulup() {
    if (_duzenleme) {
      Kulup? kulup = duyurununKulubu(widget.duzenlenecek!);
      return kulup != null && kulupYetkisiVarMi(kulup, yetkiGonderiYonet) ? kulup : null;
    }
    if (widget.kulup != null) return _kulupler.contains(widget.kulup) ? widget.kulup : null;
    return _kulupler.isEmpty ? null : _kulupler.first;
  }

  @override
  void dispose() {
    for (TextEditingController kontrolcu in [
      _baslikKontrolcu,
      _ozetKontrolcu,
      _metinKontrolcu,
      _birimKontrolcu,
      _soruKontrolcu,
      ..._secenekKontrolculeri,
    ]) {
      kontrolcu.dispose();
    }
    super.dispose();
  }

  // Duyuru metni en az 20 karakter olmalı
  String? _metinKontrol(String? deger) {
    if (deger == null || deger.trim().length < 20) {
      return 'Duyuru metni en az 20 karakter olmalı';
    }
    return null;
  }

  // Admin: üniversite adına duyuru (önceki davranış korunur)
  void _adminYayimla() {
    duyurular.insert(
      0,
      Duyuru(
        baslik: _baslikKontrolcu.text.trim(),
        ozet: _ozetKontrolcu.text.trim(),
        metin: _metinKontrolcu.text.trim(),
        birim: _birimKontrolcu.text.trim(),
        tarih: '${bugun.day} ${aylar[bugun.month - 1]}',
        resmi: _tur == 'RESMİ',
        uygulama: _tur == 'UYGULAMA DUYURUSU',
        ikon: Icons.campaign,
        renk: const Color(0xFFFFF1C1),
        ikonRengi: const Color(0xFFD32F2F),
        bitis: _bitis,
      ),
    );
    // Öğrencilere uygulama içi bildirim (Modül C)
    bildirimler.insert(
      0,
      Bildirim(
        baslik: 'Yeni duyuru yayımlandı',
        aciklama: '${_birimKontrolcu.text.trim()}: ${_baslikKontrolcu.text.trim()}',
        zaman: 'şimdi',
        ikon: Icons.campaign,
        tur: 'genel',
        olay: olayUniversiteDuyurusu,
      ),
    );
  }

  Future<void> _bitisSec() async {
    DateTime? gun = await altPencere<DateTime>(
      context,
      baslik: 'Son geçerlilik günü',
      aciklama: 'Duyuru bu günün sonunda akıştan kalkar.',
      icerik: (pencere, yenile) => AyTakvimi(
        bugun: bugun,
        secili: _bitis,
        enErken: bugun,
        secildi: (gun) => Navigator.pop(pencere, gun),
      ),
    );
    if (gun != null && mounted) setState(() => _bitis = gununSonu(gun));
  }

  void _yayimlaTiklandi() {
    if (!_formAnahtari.currentState!.validate()) return;
    if (_adminModu) {
      _adminYayimla();
      mesajGoster(context, 'Duyuru yayımlandı');
      Navigator.pop(context);
      return;
    }
    DuyuruBilgisi bilgi = DuyuruBilgisi(
      baslik: _baslikKontrolcu.text,
      ozet: _ozetKontrolcu.text,
      metin: _metinKontrolcu.text,
      gorsel: _duzenleme ? widget.duzenlenecek!.gorsel : _kulup!.kapak,
      anketSorusu: _anketEkle ? _soruKontrolcu.text : null,
      anketSecenekleri: [for (TextEditingController k in _secenekKontrolculeri) k.text],
      bitis: _bitis,
    );
    // Yetki ve kurallar icerik_yonetimi.dart'ta tekrar kontrol edilir
    try {
      if (_duzenleme) {
        kulupDuyurusunuDuzenle(widget.duzenlenecek!, bilgi);
      } else {
        kulupDuyurusuYayimla(_kulup!, bilgi);
      }
    } on YetkiHatasi catch (hata) {
      setState(() => _hata = hata.mesaj);
      return;
    }
    mesajGoster(context, _duzenleme ? 'Duyuru güncellendi' : 'Duyuru yayımlandı');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!_adminModu && _kulup == null) {
      return YetkisizEkran(
        baslik: _duzenleme ? 'Bu duyuruyu düzenleme yetkin yok' : 'Duyuru yayımlama yetkin yok',
        aciklama: 'Kulüp duyurularını yalnızca kulüp başkanı ve yetkili yöneticiler yönetebilir.',
      );
    }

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
                baslik: _duzenleme ? 'Duyuruyu düzenle' : 'Duyuru yayımla',
                aciklama: _adminModu ? 'Üniversite adına' : '${_kulup!.ad} adına',
              ),
              if (_adminModu) ...[
                const SizedBox(height: Olculer.boslukL),
                Text('Tür', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: const ['RESMİ', 'KULÜP DUYURUSU', 'UYGULAMA DUYURUSU'],
                  etiketler: const {
                    'RESMİ': 'Resmî',
                    'KULÜP DUYURUSU': 'Kulüp',
                    'UYGULAMA DUYURUSU': 'Uygulama',
                  },
                  secili: _tur,
                  degisti: (tur) => setState(() => _tur = tur),
                ),
              ],
              // Birden fazla kulüp adına yayımlayabiliyorsa kulüp seçilir
              if (!_adminModu && !_duzenleme && widget.kulup == null && _kulupler.length > 1) ...[
                const SizedBox(height: Olculer.boslukL),
                Text('Kulüp', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: [for (Kulup kulup in _kulupler) kulup.ad],
                  secili: _kulup!.ad,
                  degisti: (ad) => setState(() => _kulup = kulupBul(ad)),
                ),
              ],
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Başlık',
                ipucu: 'Örn. Kulüp Tanıtım Günleri',
                ikon: Icons.title,
                kontrolcu: _baslikKontrolcu,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Kısa açıklama',
                ipucu: 'Örn. 2-4 Aralık, Merkez Kütüphane',
                ikon: Icons.short_text,
                kontrolcu: _ozetKontrolcu,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Duyuru metni',
                ipucu: 'En az 20 karakter',
                ikon: Icons.notes_outlined,
                kontrolcu: _metinKontrolcu,
                satirSayisi: 5,
                klavyeTipi: TextInputType.multiline,
                dogrulayici: _metinKontrol,
              ),
              const SizedBox(height: Olculer.boslukL),
              ProfilSatiri(
                ikon: Icons.event_busy_outlined,
                baslik: 'Son geçerlilik günü',
                aciklama: _bitis == null
                    ? 'İsteğe bağlı · seçmezsen duyuru süresiz kalır'
                    : tarihYazisi(_bitis!),
                tiklandi: _bitisSec,
              ),
              if (_bitis != null)
                IkincilButon(
                  yazi: 'Süresiz yap',
                  tiklandi: () => setState(() => _bitis = null),
                ),
              if (_adminModu) ...[
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Yayımlayan birim',
                  ipucu: 'Örn. Öğrenci İşleri',
                  ikon: Icons.account_balance_outlined,
                  kontrolcu: _birimKontrolcu,
                  dogrulayici: bosOlamaz,
                ),
              ],
              // Anket yalnızca yeni kulüp duyurusuna eklenir (oy verildikten sonra değişmez)
              if (!_adminModu && !_duzenleme) ...[
                const SizedBox(height: Olculer.boslukM),
                AyarAnahtari(
                  ikon: Icons.poll_outlined,
                  baslik: 'Anket ekle',
                  aciklama: 'Üyeler duyurunun altında oy verir',
                  deger: _anketEkle,
                  degisti: (acik) => setState(() => _anketEkle = acik),
                ),
                if (_anketEkle) ..._anketAlanlari(),
              ],
              if (_duzenleme && widget.duzenlenecek!.anket != null) ...[
                const SizedBox(height: Olculer.boslukM),
                const BilgiKutusu(
                  ikon: Icons.poll_outlined,
                  baslik: 'Anket değiştirilemez',
                  aciklama: 'Oylar bozulmasın diye anket sorusu ve seçenekleri düzenlenmez.',
                ),
              ],
              if (_hata != null) ...[
                const SizedBox(height: Olculer.boslukM),
                UyariKutusu(baslik: 'Kaydedilemedi', aciklama: _hata!),
              ],
              const SizedBox(height: Olculer.boslukXl),
              AnaButon(
                yazi: _duzenleme ? 'Değişiklikleri kaydet' : 'Yayımla',
                tiklandi: _yayimlaTiklandi,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Anket sorusu ve 2-4 seçenek
  List<Widget> _anketAlanlari() {
    return [
      const SizedBox(height: Olculer.boslukM),
      GirisAlani(
        etiket: 'Anket sorusu',
        ipucu: 'Örn. Bir sonraki atölye ne olsun?',
        ikon: Icons.help_outline,
        kontrolcu: _soruKontrolcu,
        dogrulayici: bosOlamaz,
      ),
      for (int i = 0; i < _secenekKontrolculeri.length; i++) ...[
        const SizedBox(height: Olculer.boslukM),
        GirisAlani(
          etiket: '${i + 1}. seçenek',
          ipucu: i < 2 ? 'Zorunlu' : 'İsteğe bağlı',
          ikon: Icons.radio_button_unchecked,
          kontrolcu: _secenekKontrolculeri[i],
          dogrulayici: i < 2 ? bosOlamaz : null,
        ),
      ],
      if (_secenekKontrolculeri.length < 4) ...[
        const SizedBox(height: Olculer.boslukS),
        IkincilButon(
          yazi: 'Seçenek ekle',
          ikon: Icons.add,
          tiklandi: () => setState(() => _secenekKontrolculeri.add(TextEditingController())),
        ),
      ],
    ];
  }
}
