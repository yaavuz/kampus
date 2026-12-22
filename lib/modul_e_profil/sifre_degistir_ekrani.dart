import 'package:flutter/material.dart';

import '../ortak/firebase_baglantisi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';

// EKRAN 9c — ŞİFRE DEĞİŞTİR (Modül E)
// Mevcut şifre doğru olmalı; yeni şifre en az 8 karakter, eskisinden farklı
// ve tekrarıyla aynı olmalı.
class SifreDegistirEkrani extends StatefulWidget {
  const SifreDegistirEkrani({super.key});

  @override
  State<SifreDegistirEkrani> createState() => _SifreDegistirEkraniState();
}

class _SifreDegistirEkraniState extends State<SifreDegistirEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  final _mevcutKontrolcu = TextEditingController();
  final _yeniKontrolcu = TextEditingController();
  final _tekrarKontrolcu = TextEditingController();
  bool _kaydediliyor = false;
  String? _mevcutHatasi; // sunucunun bildirdiği hata (Firebase: mevcut şifre yanlış)

  @override
  void dispose() {
    _mevcutKontrolcu.dispose();
    _yeniKontrolcu.dispose();
    _tekrarKontrolcu.dispose();
    super.dispose();
  }

  String? _mevcutDogrula(String? deger) {
    if (deger == null || deger.isEmpty) return 'Mevcut şifreni yaz';
    // Örnek veri modunda hemen kontrol edilir; Firebase'de şifre sunucuda doğrulanır
    if (!firebaseHazir && deger != aktifKullanici!.sifre) return 'Mevcut şifre yanlış';
    return _mevcutHatasi;
  }

  String? _yeniDogrula(String? deger) {
    String? hata = yeniSifreKontrol(deger);
    if (hata != null) return hata;
    if (deger == _mevcutKontrolcu.text) return 'Yeni şifre eskisinden farklı olmalı';
    return null;
  }

  String? _tekrarDogrula(String? deger) {
    if (deger != _yeniKontrolcu.text) return 'Şifreler aynı değil';
    return null;
  }

  Future<void> _kaydet() async {
    if (_kaydediliyor) return;
    _mevcutHatasi = null;
    if (!_formAnahtari.currentState!.validate()) return;
    setState(() => _kaydediliyor = true);
    KimlikSonucu sonuc = await sifreDegistir(_mevcutKontrolcu.text, _yeniKontrolcu.text);
    if (!mounted) return;
    setState(() => _kaydediliyor = false);
    if (!sonuc.basariliMi) {
      _mevcutHatasi = sonuc.hata; // mevcut şifre alanının altında görünür
      _formAnahtari.currentState!.validate();
      return;
    }
    mesajGoster(context, 'Şifren değiştirildi');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  baslik: 'Şifre değiştir',
                  aciklama: 'Güvenliğin için önce mevcut şifreni yaz.',
                ),
                const SizedBox(height: Olculer.boslukXl),
                GirisAlani(
                  etiket: 'Mevcut şifre',
                  ipucu: 'Şu anki şifren',
                  ikon: Icons.lock_outline,
                  kontrolcu: _mevcutKontrolcu,
                  gizli: true,
                  klavyeEylemi: TextInputAction.next,
                  otomatikDoldurma: const [AutofillHints.password],
                  dogrulayici: _mevcutDogrula,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Yeni şifre',
                  ipucu: 'En az $enAzYeniSifre karakter',
                  ikon: Icons.lock_reset,
                  kontrolcu: _yeniKontrolcu,
                  gizli: true,
                  klavyeEylemi: TextInputAction.next,
                  otomatikDoldurma: const [AutofillHints.newPassword],
                  dogrulayici: _yeniDogrula,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Yeni şifre (tekrar)',
                  ipucu: 'Yeni şifreni tekrar yaz',
                  ikon: Icons.lock_reset,
                  kontrolcu: _tekrarKontrolcu,
                  gizli: true,
                  klavyeEylemi: TextInputAction.done,
                  otomatikDoldurma: const [AutofillHints.newPassword],
                  dogrulayici: _tekrarDogrula,
                  gonderildi: (_) => _kaydet(),
                ),
                const SizedBox(height: Olculer.boslukL),
                const BilgiKutusu(
                  ikon: Icons.shield_outlined,
                  baslik: 'Güçlü bir şifre seç',
                  aciklama: 'Harf ve rakamı birlikte kullan; başka sitelerdeki şifreni kullanma.',
                ),
                const SizedBox(height: Olculer.boslukXl),
                AnaButon(yazi: 'Şifreyi değiştir', yukleniyor: _kaydediliyor, tiklandi: _kaydet),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
