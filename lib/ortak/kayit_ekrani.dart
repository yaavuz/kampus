import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'eposta_bekleniyor_ekrani.dart';
import 'firebase_baglantisi.dart';
import 'form_bilesenleri.dart';
import 'kimlik_servisi.dart';
import 'kullanici.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';
import 'yardimcilar.dart';

// EKRAN 1b — KAYIT OL (Ortak Çekirdek)
// Ad, öğrenci no, üniversite adı, e-posta ve şifreyle yeni öğrenci hesabı oluşturulur.
// Giriş ekranıyla aynı tasarım sistemini (form_bilesenleri.dart) kullanır.
class KayitEkrani extends StatefulWidget {
  const KayitEkrani({super.key});

  @override
  State<KayitEkrani> createState() => _KayitEkraniState();
}

class _KayitEkraniState extends State<KayitEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  final _adSoyadKontrolcu = TextEditingController();
  final _ogrenciNoKontrolcu = TextEditingController();
  final _universiteKontrolcu = TextEditingController();
  final _epostaKontrolcu = TextEditingController();
  final _sifreKontrolcu = TextEditingController();
  final _sifreTekrarKontrolcu = TextEditingController();

  // Klavyedeki "İleri" tuşuyla bir sonraki alana geçmek için
  final _ogrenciNoOdak = FocusNode();
  final _universiteOdak = FocusNode();
  final _epostaOdak = FocusNode();
  final _sifreOdak = FocusNode();
  final _sifreTekrarOdak = FocusNode();

  // Yeni hesaplar her zaman öğrenci olarak açılır (yönetici rolü seçilemez)
  static const String _rol = rolOgrenci;

  String? _kayitHatasi; // ör. e-posta zaten kayıtlıysa formun üstünde gösterilir
  String _kayitHatasiAciklama = '';
  bool _yukleniyor = false; // hesap açılırken buton döner, ikinci tıklama yok sayılır
  // İlk denemeden önce hata gösterme; sonra yazarken anında kontrol et
  AutovalidateMode _dogrulamaModu = AutovalidateMode.disabled;

  @override
  void dispose() {
    _adSoyadKontrolcu.dispose();
    _ogrenciNoKontrolcu.dispose();
    _universiteKontrolcu.dispose();
    _epostaKontrolcu.dispose();
    _sifreKontrolcu.dispose();
    _sifreTekrarKontrolcu.dispose();
    _ogrenciNoOdak.dispose();
    _universiteOdak.dispose();
    _epostaOdak.dispose();
    _sifreOdak.dispose();
    _sifreTekrarOdak.dispose();
    super.dispose();
  }

  // Şifre tekrar alanı, ilk şifreyle aynı olmalı
  String? _sifreTekrarKontrol(String? deger) {
    if (deger != _sifreKontrolcu.text) {
      return 'Şifreler aynı değil';
    }
    return null;
  }

  // Kullanıcı yazmaya başlayınca eski uyarıyı kaldır
  void _alanDegisti(String _) {
    if (_kayitHatasi != null) setState(() => _kayitHatasi = null);
  }

  Future<void> _kayitOlTiklandi() async {
    if (_yukleniyor) return;
    // 1. Bütün alanları kontrol et
    if (!_formAnahtari.currentState!.validate()) {
      setState(() => _dogrulamaModu = AutovalidateMode.onUserInteraction);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _yukleniyor = true;
      _kayitHatasi = null;
    });

    // 2. Hesabı aç: Firebase Auth + profil belgesi (bağlı değilse örnek liste).
    // Aynı e-postayla kayıtlı hesap varsa servis hata döndürür.
    String eposta = _epostaKontrolcu.text.trim();
    KimlikSonucu sonuc = await kayitOl(
      Kullanici(
        adSoyad: _adSoyadKontrolcu.text.trim(),
        ogrenciNo: _ogrenciNoKontrolcu.text.trim(),
        universiteAdi: _universiteKontrolcu.text.trim(),
        eposta: eposta,
        sifre: firebaseHazir ? '' : _sifreKontrolcu.text, // Firebase'de şifre uygulamada tutulmaz
        rol: _rol,
      ),
      _sifreKontrolcu.text,
    );
    if (!mounted) return;
    if (!sonuc.basariliMi) {
      setState(() {
        _yukleniyor = false;
        _kayitHatasi = sonuc.hata;
        // E-posta kullanımdaysa açıklama yok: yönlendirici metin göster
        _kayitHatasiAciklama =
            sonuc.aciklama.isEmpty ? 'Farklı bir e-posta dene ya da giriş yap.' : sonuc.aciklama;
      });
      return;
    }

    // 3. Bilgi ver; kişi oradan giriş ekranına döner
    if (firebaseHazir) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => EpostaBekleniyorEkrani(
            eposta: eposta,
            gonderildi: sonuc.epostaDogrulamasiGonderildi,
          ),
        ),
      );
      return;
    }
    mesajGoster(context, 'Kayıt başarılı! Şimdi giriş yapabilirsin.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(
            horizontal: Olculer.boslukXl,
            vertical: Olculer.boslukL,
          ),
          child: Center(
            child: ConstrainedBox(
              // Tablet ve masaüstünde form çok genişlemesin
              constraints: const BoxConstraints(maxWidth: Olculer.formMaksGenislik),
              child: AutofillGroup(child: _form()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return Form(
      key: _formAnahtari,
      autovalidateMode: _dogrulamaModu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Geri dön (giriş ekranına)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              tooltip: 'Geri',
              style: IconButton.styleFrom(
                backgroundColor: Renkler.acikGri,
                foregroundColor: Renkler.petrolYazi,
              ),
              icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            ),
          ),
          const SizedBox(height: Olculer.boslukXl),

          // ---- Başlık ----
          Text('Kayıt ol', style: YaziStilleri.anaBaslik),
          const SizedBox(height: Olculer.boslukXs),
          Text(
            'Kampüs360 hesabını birkaç adımda oluştur',
            style: YaziStilleri.yardimci,
          ),
          const SizedBox(height: Olculer.boslukXl),

          // ---- Rol ----
          // Herkes öğrenci olarak kayıt olur. Kulüp yöneticiliği kendi kendine
          // seçilemez: başkanı üniversite admini atar, ekibi kulüp başkanı kurar.
          const BilgiKutusu(
            ikon: Icons.verified_user_outlined,
            baslik: 'Öğrenci hesabı oluşturuyorsun',
            aciklama: 'Kulüp yöneticiliği kulüp başkanı ya da üniversite tarafından verilir.',
          ),
          const SizedBox(height: Olculer.boslukXl),

          // ---- Hata uyarısı (ör. e-posta zaten kayıtlı) ----
          if (_kayitHatasi != null) ...[
            UyariKutusu(
              baslik: _kayitHatasi!,
              aciklama: _kayitHatasiAciklama,
            ),
            const SizedBox(height: Olculer.boslukL),
          ],

          // ---- Alanlar ----
          GirisAlani(
            etiket: 'Ad Soyad',
            ipucu: 'Adın ve soyadın',
            ikon: Icons.person_outline,
            kontrolcu: _adSoyadKontrolcu,
            klavyeEylemi: TextInputAction.next,
            otomatikDoldurma: const [AutofillHints.name],
            dogrulayici: bosOlamaz,
            degisti: _alanDegisti,
            gonderildi: (_) => _ogrenciNoOdak.requestFocus(),
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'Öğrenci No',
            ipucu: '9 haneli numaran',
            ikon: Icons.badge_outlined,
            kontrolcu: _ogrenciNoKontrolcu,
            odak: _ogrenciNoOdak,
            klavyeTipi: TextInputType.number,
            girisSinirlari: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(9),
            ],
            klavyeEylemi: TextInputAction.next,
            dogrulayici: ogrenciNoKontrol,
            degisti: _alanDegisti,
            gonderildi: (_) => _universiteOdak.requestFocus(),
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'Üniversite Adı',
            ipucu: 'Üniversitenin adını yaz',
            ikon: Icons.school_outlined,
            kontrolcu: _universiteKontrolcu,
            odak: _universiteOdak,
            girisSinirlari: [LengthLimitingTextInputFormatter(100)],
            klavyeEylemi: TextInputAction.next,
            dogrulayici: bosOlamaz,
            degisti: _alanDegisti,
            gonderildi: (_) => _epostaOdak.requestFocus(),
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'E-posta',
            ipucu: 'ad@ornek.com',
            ikon: Icons.mail_outline,
            kontrolcu: _epostaKontrolcu,
            odak: _epostaOdak,
            klavyeTipi: TextInputType.emailAddress,
            klavyeEylemi: TextInputAction.next,
            otomatikDoldurma: const [AutofillHints.email, AutofillHints.newUsername],
            dogrulayici: epostaKontrol,
            degisti: _alanDegisti,
            gonderildi: (_) => _sifreOdak.requestFocus(),
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'Şifre',
            ipucu: 'En az $enAzYeniSifre karakter',
            ikon: Icons.lock_outline,
            kontrolcu: _sifreKontrolcu,
            odak: _sifreOdak,
            gizli: true,
            klavyeEylemi: TextInputAction.next,
            otomatikDoldurma: const [AutofillHints.newPassword],
            dogrulayici: yeniSifreKontrol,
            degisti: _alanDegisti,
            gonderildi: (_) => _sifreTekrarOdak.requestFocus(),
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'Şifre (tekrar)',
            ipucu: 'Şifreni tekrar yaz',
            ikon: Icons.lock_outline,
            kontrolcu: _sifreTekrarKontrolcu,
            odak: _sifreTekrarOdak,
            gizli: true,
            klavyeEylemi: TextInputAction.done,
            otomatikDoldurma: const [AutofillHints.newPassword],
            dogrulayici: _sifreTekrarKontrol,
            degisti: _alanDegisti,
            gonderildi: (_) => _kayitOlTiklandi(),
          ),
          const SizedBox(height: Olculer.boslukL),

          // ---- Ana buton ----
          AnaButon(yazi: 'Kayıt Ol', yukleniyor: _yukleniyor, tiklandi: _kayitOlTiklandi),
          const GirisYukleniyorYazisi(),
          const SizedBox(height: Olculer.boslukL),

          // Hesabı olan kullanıcı giriş ekranına döner
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Zaten hesabın var mı?', style: YaziStilleri.yardimci),
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(foregroundColor: Renkler.petrolYazi),
                child: const Text(
                  'Giriş yap',
                  style: TextStyle(fontSize: 13, fontWeight: YaziAgirligi.vurgu),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
