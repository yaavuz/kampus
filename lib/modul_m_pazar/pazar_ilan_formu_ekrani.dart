import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'pazar_verileri.dart';

// MODÜL M — İLAN VER / DÜZENLE
// ilan null ise yeni ilan. Kurallar pazar_verileri.dart'ta; form yalnızca ön kontrol yapar.
class PazarIlanFormuEkrani extends StatefulWidget {
  final PazarIlani? ilan;

  const PazarIlanFormuEkrani({super.key, this.ilan});

  @override
  State<PazarIlanFormuEkrani> createState() => _PazarIlanFormuEkraniState();
}

class _PazarIlanFormuEkraniState extends State<PazarIlanFormuEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  late final _baslik = TextEditingController(text: widget.ilan?.baslik ?? '');
  late final _aciklama = TextEditingController(text: widget.ilan?.aciklama ?? '');
  late final _fiyat = TextEditingController(
      text: widget.ilan == null || widget.ilan!.ucretsiz ? '' : '${widget.ilan!.fiyat}');
  late final _yer = TextEditingController(text: widget.ilan?.teslimYeri ?? '');
  late String _kategori = widget.ilan?.kategori ?? pazarKitap;
  late String? _fotograf = widget.ilan?.fotograf;

  bool get _duzenleme => widget.ilan != null;
  bool get _ucretsiz => _kategori == pazarUcretsiz;

  @override
  void dispose() {
    _baslik.dispose();
    _aciklama.dispose();
    _fiyat.dispose();
    _yer.dispose();
    super.dispose();
  }

  String? _fiyatDogrula(String? deger) {
    if (_ucretsiz) return null;
    String yazi = (deger ?? '').trim();
    if (yazi.isEmpty) return 'Fiyat yaz (ücretsizse "Ücretsiz paylaşım" seç)';
    int? fiyat = int.tryParse(yazi);
    if (fiyat == null || fiyat <= 0 || fiyat > enFazlaIlanFiyati) {
      return '1 ile $enFazlaIlanFiyati ₺ arasında bir tutar yaz';
    }
    return null;
  }

  void _kaydet() {
    if (!_formAnahtari.currentState!.validate()) return;
    IlanBilgisi bilgi = IlanBilgisi(
      baslik: _baslik.text,
      aciklama: _aciklama.text,
      kategori: _kategori,
      fiyat: _ucretsiz ? 0 : int.parse(_fiyat.text.trim()),
      teslimYeri: _yer.text,
      fotograf: _fotograf,
    );
    bool tamam = islemYap(
      context,
      () => _duzenleme ? ilaniDuzenle(widget.ilan!, bilgi) : ilanOlustur(bilgi),
      basariMesaji: _duzenleme ? 'İlan güncellendi' : 'İlanın yayımlandı',
    );
    if (tamam) Navigator.pop(context);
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
                FormUstBasligi(
                  baslik: _duzenleme ? 'İlanı düzenle' : 'İlan ver',
                  aciklama: 'İlanın yalnızca kendi üniversitendeki doğrulanmış öğrencilere '
                      'görünür. Telefon ya da adres yazma; alıcılar sana uygulamadan mesaj atar.',
                ),
                const SizedBox(height: Olculer.boslukXl),
                Text('Kategori', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: pazarKategorileri,
                  secili: _kategori,
                  degisti: (yeni) => setState(() => _kategori = yeni),
                ),
                if (_kategori == pazarNotlar) ...[
                  const SizedBox(height: Olculer.boslukM),
                  const BilgiKutusu(
                    ikon: Icons.info_outline,
                    baslik: 'Yalnızca kendi notların',
                    aciklama: 'Kitap taraması ya da hocanın sunumları gibi başkasına ait '
                        'materyalleri paylaşma.',
                  ),
                ],
                const BolumBasligi(yazi: 'İlan bilgileri'),
                GirisAlani(
                  etiket: 'Başlık',
                  ipucu: 'Örn. Fizik 1 kitabı, temiz',
                  ikon: Icons.title,
                  kontrolcu: _baslik,
                  klavyeEylemi: TextInputAction.next,
                  dogrulayici: (d) => (d ?? '').trim().length < enAzIlanBasligi
                      ? 'Başlık en az $enAzIlanBasligi karakter olmalı'
                      : null,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Açıklama',
                  ipucu: 'Durumu, baskısı, eksikleri',
                  ikon: Icons.notes,
                  kontrolcu: _aciklama,
                  klavyeTipi: TextInputType.multiline,
                  satirSayisi: 4,
                  dogrulayici: (d) => (d ?? '').trim().length < enAzIlanAciklamasi
                      ? 'Biraz daha anlat (en az $enAzIlanAciklamasi karakter)'
                      : null,
                ),
                if (!_ucretsiz) ...[
                  const SizedBox(height: Olculer.boslukL),
                  GirisAlani(
                    etiket: 'Fiyat (₺)',
                    ipucu: 'Örn. 150',
                    ikon: Icons.sell_outlined,
                    kontrolcu: _fiyat,
                    klavyeTipi: TextInputType.number,
                    dogrulayici: _fiyatDogrula,
                  ),
                ],
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Teslim yeri (isteğe bağlı)',
                  ipucu: 'Örn. Merkez Kütüphane girişi',
                  ikon: Icons.place_outlined,
                  kontrolcu: _yer,
                  dogrulayici: (d) =>
                      (d ?? '').trim().length > 100 ? 'En fazla 100 karakter' : null,
                ),
                const SizedBox(height: Olculer.boslukL),
                IkincilButon(
                  yazi: _fotograf == null ? 'Fotoğraf ekle' : 'Fotoğrafı değiştir',
                  ikon: _fotograf == null ? Icons.add_a_photo_outlined : Icons.check_circle,
                  tiklandi: () async {
                    String? secim = await fotografSec(context);
                    if (secim != null && mounted) setState(() => _fotograf = secim);
                  },
                ),
                FotografOnizleme(yol: _fotograf),
                const SizedBox(height: Olculer.boslukXl),
                AnaButon(
                  yazi: _duzenleme ? 'Değişiklikleri kaydet' : 'İlanı yayımla',
                  tiklandi: _kaydet,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
