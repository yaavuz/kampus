import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ana_ekran.dart';
import 'kesfet_ekrani.dart';
import 'form_bilesenleri.dart';
import 'giris_arka_plani.dart';
import 'kampus360_logo.dart';
import 'kimlik_servisi.dart';
import 'kayit_ekrani.dart';
import 'kullanici.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';

// EKRAN 1a — GİRİŞ YAP (Ortak Çekirdek)
// Kullanıcı e-posta ve şifresiyle giriş yapar, rolüne göre ilgili sekmeye yönlenir.
class GirisEkrani extends StatefulWidget {
  const GirisEkrani({super.key});

  @override
  State<GirisEkrani> createState() => _GirisEkraniState();
}

class _GirisEkraniState extends State<GirisEkrani> {
  // Formdaki bütün alanları birlikte kontrol (validate) etmek için anahtar
  final _formAnahtari = GlobalKey<FormState>();
  // Alanlara yazılan metinleri okumak için kontrolcüler
  final _epostaKontrolcu = TextEditingController();
  final _sifreKontrolcu = TextEditingController();
  // E-postada "İleri"ye basılınca imleç şifre alanına geçsin
  final _sifreOdak = FocusNode();

  bool _yukleniyor = false; // giriş sürerken true: buton döner, alanlar kilitlenir
  String? _girisHatasi; // başarısız girişte formun üstünde gösterilen mesaj
  String _girisHatasiAciklama = ''; // uyarı kutusundaki ikinci satır
  // İlk denemeden önce hata gösterme; ilk denemeden sonra yazarken anında kontrol et
  AutovalidateMode _dogrulamaModu = AutovalidateMode.disabled;

  // Ekran kapanınca kontrolcüleri bellekten temizle
  @override
  void dispose() {
    _epostaKontrolcu.dispose();
    _sifreKontrolcu.dispose();
    _sifreOdak.dispose();
    super.dispose();
  }

  // Giriş ekranına özel, daha yol gösterici doğrulama mesajları
  String? _epostaDogrula(String? deger) {
    String eposta = (deger ?? '').trim();
    if (eposta.isEmpty) return 'E-posta boş bırakılamaz';
    // ad@alan.uzanti biçiminde mi?
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(eposta)) {
      return 'Geçerli bir e-posta adresi yaz (ör. ad@kampus360.edu.tr)';
    }
    return null;
  }

  String? _sifreDogrula(String? deger) {
    if (deger == null || deger.isEmpty) return 'Şifreni yaz';
    return null; // uzunluk kuralı yalnızca yeni şifrelerde: eski hesaplar kilitlenmesin
  }

  // Kullanıcı yazmaya başlayınca eski "hatalı giriş" uyarısını kaldır
  void _alanDegisti(String _) {
    if (_girisHatasi != null) setState(() => _girisHatasi = null);
  }

  // "GİRİŞ YAP" butonuna (veya klavyede Git'e) basılınca çalışır
  Future<void> _girisYapTiklandi() async {
    // Giriş zaten sürüyorsa ikinci tıklamayı yok say
    if (_yukleniyor) return;

    // 1. Form kurallarını kontrol et (boş alan, e-posta biçimi, şifre uzunluğu)
    if (!_formAnahtari.currentState!.validate()) {
      setState(() => _dogrulamaModu = AutovalidateMode.onUserInteraction);
      return; // hata varsa alanların altında kırmızı yazı çıkar, devam etme
    }

    FocusScope.of(context).unfocus(); // klavyeyi kapat
    setState(() {
      _yukleniyor = true;
      _girisHatasi = null;
    });

    // 2. Kimlik doğrulama: Firebase Auth (bağlı değilse örnek kullanıcı listesi)
    KimlikSonucu sonuc = await girisYap(_epostaKontrolcu.text.trim(), _sifreKontrolcu.text);
    if (!mounted) return; // istek sürerken ekran kapandıysa devam etme
    Kullanici? kullanici = sonuc.kullanici;
    if (kullanici == null) {
      setState(() {
        _yukleniyor = false;
        _girisHatasi = sonuc.hata;
        _girisHatasiAciklama = sonuc.aciklama;
      });
      return;
    }

    // Yönetimin askıya aldığı hesap giriş yapamaz
    if (kullanici.askiNedeni != null) {
      await cikisYap();
      if (!mounted) return;
      setState(() {
        _yukleniyor = false;
        _girisHatasi = 'Hesabın askıya alındı';
        _girisHatasiAciklama =
            'Gerekçe: ${kullanici.askiNedeni}. Öğrenci İşleri ile iletişime geç.';
      });
      return;
    }

    // 3. Giriş başarılı: giriş yapan kullanıcıyı kaydet
    aktifKullanici = kullanici;
    TextInput.finishAutofillContext(); // tarayıcıya "şifreyi kaydet" önerisi için

    // 4. Rol hesaptan gelir: ona göre hangi sekmenin açılacağını seç
    int baslangicSekmesi = sekmeAkis; // öğrenci → Akış
    String kesfetBolumu = kesfetEtkinlikler;
    if (kullanici.rol == rolKulupYoneticisi) {
      baslangicSekmesi = sekmeKesfet; // kulüp yöneticisi → Keşfet · Etkinlikler
    } else if (kullanici.rol == rolAdmin) {
      baslangicSekmesi = sekmeKesfet; // admin → Keşfet · Duyurular (yönetim alanı burada)
      kesfetBolumu = kesfetDuyurular;
    }

    // 5. Giriş ekranını kapatıp ana ekrana geç.
    // pushReplacement kullandık: geri tuşuna basınca tekrar girişe dönülmez.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AnaEkran(baslangicSekmesi: baslangicSekmesi, kesfetBolumu: kesfetBolumu),
      ),
    );
    mesajGoster(context, 'Hoş geldin ${kullanici.adSoyad} (${kullanici.rol})');
  }

  // "Şifremi unuttum" yazısına basılınca bilgi penceresi açılır
  // Formdaki e-posta pencereye hazır yazılır; bağlantı Firebase'den e-postayla gelir.
  void _sifremiUnuttumTiklandi() {
    showDialog(
      context: context,
      builder: (context) => _SifreSifirlamaPenceresi(eposta: _epostaKontrolcu.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Tam ekran video arka plan; form üstünde koyu buzlu cam kartta (giriş mantığı aynı)
    return Scaffold(
      backgroundColor: Renkler.koyu,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GirisArkaPlani(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, alan) {
                // SingleChildScrollView: klavye açılınca ekran kaydırılabilsin.
                // Kaydırınca klavye kapanır.
                return SingleChildScrollView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: Olculer.boslukL,
                    vertical: Olculer.boslukXl,
                  ),
                  child: ConstrainedBox(
                    // Büyük ekranda içerik dikeyde ortalansın.
                    // max(0, ...): pencere çok kısaysa (ör. tarayıcı ilk açılırken
                    // ya da klavye ekranı kaplarken) değer eksiye düşmesin.
                    constraints: BoxConstraints(
                      minHeight: math.max(0, alan.maxHeight - Olculer.boslukXl * 2),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        // Tablet ve masaüstünde form çok genişlemesin
                        constraints: const BoxConstraints(maxWidth: Olculer.formMaksGenislik),
                        child: _kart(AutofillGroup(child: _form())),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Formun kartı: koyu buzlu cam. Arkasındaki video bulanık görünür; %62 siyah
  // katman sayesinde en aydınlık sahnede bile beyaz yazı okunur kalır.
  Widget _kart(Widget icerik) {
    bool dar = MediaQuery.sizeOf(context).width < 360;
    BorderRadius kose = BorderRadius.circular(28);
    return ClipRRect(
      borderRadius: kose,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: EdgeInsets.all(dar ? Olculer.boslukL : Olculer.boslukXl),
          decoration: BoxDecoration(
            color: _camZemin,
            borderRadius: kose,
            border: Border.all(color: const Color(0x33FFFFFF)), // ince parlak kenar
          ),
          child: icerik,
        ),
      ),
    );
  }

  static const Color _camZemin = Color(0x9E121212);
  static const Color _camSoluk = Color(0xBFFFFFFF); // ikincil yazılar: %75 beyaz

  Widget _form() {
    return Form(
      key: _formAnahtari,
      autovalidateMode: _dogrulamaModu,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Marka: logo, isim, slogan ----
          // Logo vektör çizim: zeminsiz, koyu kartta beyaz
          const Center(child: Kampus360Logo(yukseklik: 84, renk: Colors.white)),
          const SizedBox(height: Olculer.boslukS),
          Text(
            'Kampüs360',
            textAlign: TextAlign.center,
            style: YaziStilleri.anaBaslik.copyWith(color: Colors.white),
          ),
          const SizedBox(height: Olculer.boslukXs),
          Text(
            'Kulüpler, etkinlikler ve duyurular tek yerde',
            textAlign: TextAlign.center,
            style: YaziStilleri.yardimci.copyWith(fontSize: 14, color: _camSoluk),
          ),
          const SizedBox(height: Olculer.boslukXxl),

          // ---- Form başlığı ----
          Text('Giriş yap', style: YaziStilleri.altBaslik.copyWith(color: Colors.white)),
          const SizedBox(height: Olculer.boslukXs),
          Text(
            'Kampüs hesabınla devam et',
            style: YaziStilleri.yardimci.copyWith(color: _camSoluk),
          ),
          const SizedBox(height: Olculer.boslukXl),

          // ---- Başarısız giriş uyarısı ----
          if (_girisHatasi != null) ...[
            UyariKutusu(
              baslik: _girisHatasi!,
              aciklama: _girisHatasiAciklama,
            ),
            const SizedBox(height: Olculer.boslukL),
          ],

          // ---- Alanlar ----
          GirisAlani(
            etiket: 'E-posta',
            ipucu: 'ad@kampus360.edu.tr',
            ikon: Icons.mail_outline,
            kontrolcu: _epostaKontrolcu,
            klavyeTipi: TextInputType.emailAddress,
            klavyeEylemi: TextInputAction.next,
            otomatikDoldurma: const [AutofillHints.email, AutofillHints.username],
            dogrulayici: _epostaDogrula,
            etkin: !_yukleniyor,
            degisti: _alanDegisti,
            gonderildi: (_) => _sifreOdak.requestFocus(),
            koyu: true,
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'Şifre',
            ipucu: 'Şifren',
            ikon: Icons.lock_outline,
            kontrolcu: _sifreKontrolcu,
            odak: _sifreOdak,
            gizli: true,
            klavyeEylemi: TextInputAction.done,
            otomatikDoldurma: const [AutofillHints.password],
            dogrulayici: _sifreDogrula,
            etkin: !_yukleniyor,
            degisti: _alanDegisti,
            gonderildi: (_) => _girisYapTiklandi(),
            koyu: true,
          ),

          // "Şifremi unuttum" sağa yaslı
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _yukleniyor ? null : _sifremiUnuttumTiklandi,
              // Yazı, alanların sağ kenarıyla aynı hizada dursun
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.only(left: Olculer.boslukS),
                minimumSize: const Size(0, 44), // parmakla rahat dokunulsun
              ),
              child: const Text(
                'Şifremi unuttum',
                style: TextStyle(fontSize: 13, fontWeight: YaziAgirligi.vurgu),
              ),
            ),
          ),
          const SizedBox(height: Olculer.boslukS),

          // ---- Ana buton ----
          AnaButon(
            yazi: 'Giriş Yap',
            yukleniyor: _yukleniyor,
            tiklandi: _girisYapTiklandi,
            koyu: true,
          ),
          GirisYukleniyorYazisi(stil: YaziStilleri.yardimci.copyWith(color: _camSoluk)),
          const SizedBox(height: Olculer.boslukL),

          // Hesabı olmayan kullanıcı kayıt ekranına geçer.
          // Wrap: dar ekranda sığmazsa ikinci yazı alt satıra geçer
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Hesabın yok mu?', style: YaziStilleri.yardimci.copyWith(color: _camSoluk)),
              TextButton(
                onPressed: _yukleniyor
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const KayitEkrani()),
                        );
                      },
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                child: const Text(
                  'Kayıt ol',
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

// Şifre sıfırlama penceresi: e-posta yazılır, bağlantı gönderilir, sonuç pencerede görünür.
// Kendi State'i var: yazı kontrolcüsü pencere kapanırken güvenle temizlenir.
class _SifreSifirlamaPenceresi extends StatefulWidget {
  final String eposta;
  const _SifreSifirlamaPenceresi({required this.eposta});

  @override
  State<_SifreSifirlamaPenceresi> createState() => _SifreSifirlamaPenceresiState();
}

class _SifreSifirlamaPenceresiState extends State<_SifreSifirlamaPenceresi> {
  late final TextEditingController _eposta = TextEditingController(text: widget.eposta);
  bool _gonderiliyor = false;
  bool _gonderildi = false;
  String? _hata;

  @override
  void dispose() {
    _eposta.dispose();
    super.dispose();
  }

  Future<void> _gonder() async {
    String eposta = _eposta.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(eposta)) {
      setState(() => _hata = 'Geçerli bir e-posta adresi yaz');
      return;
    }
    setState(() {
      _gonderiliyor = true;
      _hata = null;
    });
    KimlikSonucu sonuc = await sifreSifirlamaGonder(eposta);
    if (!mounted) return;
    setState(() {
      _gonderiliyor = false;
      _gonderildi = sonuc.basariliMi;
      _hata = sonuc.basariliMi ? null : [sonuc.hata, sonuc.aciklama].join(' ').trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Renkler.zemin,
      title: Text(_gonderildi ? 'Bağlantı gönderildi' : 'Şifre sıfırlama'),
      icon: _gonderildi
          ? Icon(Icons.mark_email_read_outlined, size: 32, color: Renkler.petrolYazi)
          : null,
      content: _gonderildi
          ? Text(
              '${_eposta.text.trim()} adresine kayıtlı bir hesap varsa şifre sıfırlama '
              'bağlantısı birkaç dakika içinde gelir. Gereksiz klasörüne de bak.',
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hesabının e-posta adresini yaz, sıfırlama bağlantısı gönderelim.'),
                const SizedBox(height: Olculer.boslukL),
                TextField(
                  controller: _eposta,
                  enabled: !_gonderiliyor,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: InputDecoration(labelText: 'E-posta', errorText: _hata),
                  onSubmitted: (_) => _gonder(),
                ),
              ],
            ),
      actions: _gonderildi
          ? [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tamam')),
            ]
          : [
              TextButton(
                onPressed: _gonderiliyor ? null : () => Navigator.pop(context),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: _gonderiliyor ? null : _gonder,
                child: Text(_gonderiliyor ? 'Gönderiliyor…' : 'Bağlantı gönder'),
              ),
            ],
    );
  }
}
