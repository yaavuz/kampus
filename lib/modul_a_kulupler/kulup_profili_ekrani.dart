import 'package:flutter/material.dart';

import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';
import 'yonetim_bilesenleri.dart';

// EKRAN 4d — KULÜP PROFİLİ (Modül A, "Kulüp profilini yönetme" yetkisi)
// Kulübün adı, kategorisi, açıklaması, görselleri, iletişim bilgileri ve
// üyelik ayarları (alım açık/kapalı, otomatik/elle onay) düzenlenir.
class KulupProfiliEkrani extends StatefulWidget {
  final Kulup kulup;

  const KulupProfiliEkrani({super.key, required this.kulup});

  @override
  State<KulupProfiliEkrani> createState() => _KulupProfiliEkraniState();
}

class _KulupProfiliEkraniState extends State<KulupProfiliEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  late final TextEditingController _ad = TextEditingController(text: _kulup.ad);
  late final TextEditingController _aciklama = TextEditingController(text: _kulup.aciklama);
  late final TextEditingController _toplanti = TextEditingController(text: _kulup.toplanti);
  late final TextEditingController _yer = TextEditingController(text: _kulup.yer);
  late final TextEditingController _eposta = TextEditingController(text: _kulup.eposta);
  late final TextEditingController _instagram = TextEditingController(text: _kulup.instagram);
  late String _kategori = _kulup.kategori;
  late bool _uyelikAcik = _kulup.uyelikAcik;
  late bool _otomatikOnay = _kulup.otomatikOnay;
  late String? _logo = _kulup.logoKaynagi;
  late String? _kapak = _kulup.kapakKaynagi;

  Kulup get _kulup => widget.kulup;

  @override
  void dispose() {
    for (TextEditingController kontrolcu in [
      _ad,
      _aciklama,
      _toplanti,
      _yer,
      _eposta,
      _instagram
    ]) {
      kontrolcu.dispose();
    }
    super.dispose();
  }

  String? _epostaKontrol(String? deger) {
    String yazi = (deger ?? '').trim();
    if (yazi.isEmpty) return null; // isteğe bağlı
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(yazi)) return 'Geçerli bir e-posta yaz';
    return null;
  }

  Future<void> _kaydet() async {
    if (!_formAnahtari.currentState!.validate()) return;
    String yeniAd = _ad.text.trim();
    // Ad değişikliği bütün kayıtlara yansır: onay istenir
    if (yeniAd != _kulup.ad) {
      bool onay = await onayPenceresiGoster(
        context,
        baslik: 'Kulübün adı değişsin mi?',
        aciklama: '"${_kulup.ad}" adı her yerde "$yeniAd" olarak görünecek. Başvurular ve '
            'etkinlikler yeni ada taşınır.',
        onayYazisi: 'Adı değiştir',
      );
      if (!onay || !mounted) return;
    }
    bool basarili = islemYap(
      context,
      () => kulupProfiliniGuncelle(
        _kulup,
        ad: yeniAd,
        kategori: _kategori,
        aciklama: _aciklama.text,
        toplanti: _toplanti.text,
        yer: _yer.text,
        eposta: _eposta.text,
        instagram: _instagram.text,
        uyelikAcik: _uyelikAcik,
        otomatikOnay: _otomatikOnay,
        logoKaynagi: _logo,
        kapakKaynagi: _kapak,
      ),
      basariMesaji: 'Kulüp profili kaydedildi',
    );
    if (basarili && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!kulupYetkisiVarMi(_kulup, yetkiKulupProfiliYonet)) {
      return const YetkisizEkran(
        baslik: 'Kulüp profilini düzenleme yetkin yok',
        aciklama: 'Kulüp profilini başkan ve bu yetkiyi verdiği yöneticiler düzenler.',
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
              FormUstBasligi(baslik: 'Kulüp profili', aciklama: _kulup.ad),
              const BolumBasligi(yazi: 'Görseller'),
              ProfilSatiri(
                ikon: Icons.account_circle_outlined,
                baslik: 'Logo',
                aciklama: _logo == null ? 'Varsayılan simge' : 'Değiştirmek için dokun',
                tiklandi: () async {
                  String? secim = await fotografSec(context, baslik: 'Kulüp logosu');
                  if (secim != null && mounted) setState(() => _logo = secim);
                },
              ),
              FotografOnizleme(yol: _logo),
              ProfilSatiri(
                ikon: Icons.panorama_outlined,
                baslik: 'Kapak fotoğrafı',
                aciklama: _kapak == null ? 'Mevcut kapak' : 'Değiştirmek için dokun',
                tiklandi: () async {
                  String? secim = await fotografSec(context, baslik: 'Kapak fotoğrafı');
                  if (secim != null && mounted) setState(() => _kapak = secim);
                },
              ),
              FotografOnizleme(yol: _kapak),
              const BolumBasligi(yazi: 'Bilgiler'),
              GirisAlani(
                etiket: 'Kulüp adı',
                ipucu: 'Kulübün adı',
                ikon: Icons.groups_outlined,
                kontrolcu: _ad,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: (deger) =>
                    (deger ?? '').trim().length < 3 ? 'En az 3 karakter yaz' : null,
              ),
              const SizedBox(height: Olculer.boslukL),
              Text('Kategori', style: YaziStilleri.etiket),
              const SizedBox(height: Olculer.boslukS),
              KompaktSegment(
                secenekler: kulupKategorileri,
                secili: _kategori,
                degisti: (yeni) => setState(() => _kategori = yeni),
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Açıklama',
                ipucu: 'Kulübünü birkaç cümleyle anlat',
                ikon: Icons.notes_outlined,
                kontrolcu: _aciklama,
                satirSayisi: 4,
                klavyeTipi: TextInputType.multiline,
                dogrulayici: (deger) =>
                    (deger ?? '').trim().length < 20 ? 'En az 20 karakter yaz' : null,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Toplantı günü',
                ipucu: 'Örn. Salı 18:00',
                ikon: Icons.event_repeat_outlined,
                kontrolcu: _toplanti,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Toplantı yeri',
                ipucu: 'Örn. Mühendislik B-201',
                ikon: Icons.place_outlined,
                kontrolcu: _yer,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: bosOlamaz,
              ),
              const BolumBasligi(yazi: 'İletişim ve sosyal medya'),
              GirisAlani(
                etiket: 'E-posta (isteğe bağlı)',
                ipucu: 'kulup@kampus360.edu.tr',
                ikon: Icons.mail_outline,
                kontrolcu: _eposta,
                klavyeTipi: TextInputType.emailAddress,
                klavyeEylemi: TextInputAction.next,
                dogrulayici: _epostaKontrol,
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Instagram (isteğe bağlı)',
                ipucu: '@kulubunadi',
                ikon: Icons.alternate_email,
                kontrolcu: _instagram,
              ),
              const BolumBasligi(yazi: 'Üyelik'),
              AyarAnahtari(
                ikon: Icons.how_to_reg_outlined,
                baslik: 'Üye alımı açık',
                aciklama: 'Kapalıyken öğrenciler başvuru yapamaz',
                deger: _uyelikAcik,
                degisti: (acik) => setState(() => _uyelikAcik = acik),
              ),
              if (_uyelikAcik)
                AyarAnahtari(
                  ikon: Icons.bolt_outlined,
                  baslik: 'Otomatik onay',
                  aciklama: 'Açıksa başvurular beklemeden kabul edilir',
                  deger: _otomatikOnay,
                  degisti: (acik) => setState(() => _otomatikOnay = acik),
                ),
              const SizedBox(height: Olculer.boslukXl),
              AnaButon(yazi: 'Kaydet', tiklandi: _kaydet),
            ],
          ),
        ),
      ),
    );
  }
}
