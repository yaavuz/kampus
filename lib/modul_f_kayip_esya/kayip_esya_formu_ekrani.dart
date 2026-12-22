import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'kayip_esya_verileri.dart';

// EKRAN 10c — KAYIP EŞYA DUYURUSU VER / DÜZENLE (Modül F)
// esya null ise yeni duyuru, değilse var olan duyuru düzenlenir.
class KayipEsyaFormuEkrani extends StatefulWidget {
  final KayipEsya? esya;

  const KayipEsyaFormuEkrani({super.key, this.esya});

  @override
  State<KayipEsyaFormuEkrani> createState() => _KayipEsyaFormuEkraniState();
}

class _KayipEsyaFormuEkraniState extends State<KayipEsyaFormuEkrani> {
  // Gün seçenekleri: değer → kaç gün önce
  static const Map<String, int> gunler = {
    'Bugün': 0,
    'Dün': 1,
    '2 gün önce': 2,
    '3 gün önce': 3,
    'Daha önce': 7,
  };

  final _formAnahtari = GlobalKey<FormState>();
  late final _baslikKontrolcu = TextEditingController(text: widget.esya?.baslik ?? '');
  late final _aciklamaKontrolcu = TextEditingController(text: widget.esya?.aciklama ?? '');
  late final _konumKontrolcu = TextEditingController(text: widget.esya?.konum ?? '');
  late String _tur = widget.esya?.tur ?? turKayip;
  late String _kategori = widget.esya?.kategori ?? esyaKategorileri.first.ad;
  late String _gun = _gunBul(widget.esya?.tarih);
  late String? _fotograf = widget.esya?.fotograf;

  bool get _duzenleme => widget.esya != null;

  @override
  void dispose() {
    _baslikKontrolcu.dispose();
    _aciklamaKontrolcu.dispose();
    _konumKontrolcu.dispose();
    super.dispose();
  }

  // Düzenlemede kayıtlı tarihe en yakın gün seçeneği
  String _gunBul(DateTime? tarih) {
    if (tarih == null) return 'Bugün';
    int fark = bugun.difference(tarih).inDays;
    for (MapEntry<String, int> gun in gunler.entries) {
      if (gun.value == fark) return gun.key;
    }
    return 'Daha önce';
  }

  String? _aciklamaDogrula(String? deger) {
    if ((deger ?? '').trim().length < 10) return 'Eşyayı biraz daha anlat (en az 10 karakter)';
    return null;
  }

  Future<void> _fotografSec() async {
    String? secim = await fotografSec(context);
    if (secim != null && mounted) setState(() => _fotograf = secim);
  }

  void _gonder() {
    if (!_formAnahtari.currentState!.validate()) return;
    String baslik = _baslikKontrolcu.text.trim();
    String aciklama = _aciklamaKontrolcu.text.trim();
    String konum = _konumKontrolcu.text.trim();
    // "Daha önce" seçildiyse ve düzenlemedeyse eski tarih korunur
    DateTime tarih = _duzenleme && _gun == 'Daha önce' && _gunBul(widget.esya!.tarih) == _gun
        ? widget.esya!.tarih
        : bugun.subtract(Duration(days: gunler[_gun]!));

    if (_duzenleme) {
      widget.esya!
        ..tur = _tur
        ..kategori = _kategori
        ..baslik = baslik
        ..aciklama = aciklama
        ..konum = konum
        ..tarih = tarih
        ..fotograf = _fotograf;
      mesajGoster(context, 'Duyuru güncellendi');
    } else {
      kayipEsyalar.insert(
        0,
        KayipEsya(
          tur: _tur,
          kategori: _kategori,
          baslik: baslik,
          aciklama: aciklama,
          konum: konum,
          tarih: tarih,
          fotograf: _fotograf,
          paylasanEposta: aktifKullanici!.eposta,
        ),
      );
      mesajGoster(context, 'Duyurun yayımlandı');
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    bool kayip = _tur == turKayip;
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
                  baslik: _duzenleme ? 'Duyuruyu düzenle' : 'Kayıp eşya duyurusu',
                  aciklama: 'Eşyayı tanımlayıcı bilgiler yaz; kişisel bilgilerini '
                      'açıklamaya ekleme.',
                ),
                const SizedBox(height: Olculer.boslukXl),
                Text('Duyuru türü', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: const [turKayip, turBulundu],
                  etiketler: const {turKayip: 'Kaybettim', turBulundu: 'Buldum'},
                  secili: _tur,
                  degisti: (yeni) => setState(() => _tur = yeni),
                ),
                const SizedBox(height: Olculer.boslukL),
                Text('Kategori', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: [for (EsyaKategorisi k in esyaKategorileri) k.ad],
                  secili: _kategori,
                  degisti: (yeni) => setState(() => _kategori = yeni),
                ),
                const BolumBasligi(yazi: 'Eşya bilgileri'),
                GirisAlani(
                  etiket: 'Başlık',
                  ipucu: 'Örn. Mavi anahtarlıklı ev anahtarı',
                  ikon: Icons.title,
                  kontrolcu: _baslikKontrolcu,
                  klavyeEylemi: TextInputAction.next,
                  dogrulayici: bosOlamaz,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Açıklama',
                  ipucu: 'Rengi, markası, ayırt edici özellikleri',
                  ikon: Icons.notes,
                  kontrolcu: _aciklamaKontrolcu,
                  klavyeTipi: TextInputType.multiline,
                  satirSayisi: 4,
                  dogrulayici: _aciklamaDogrula,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: kayip ? 'Kaybettiğin yer' : 'Bulduğun yer',
                  ipucu: 'Örn. Merkez Kütüphane 2. kat',
                  ikon: Icons.place_outlined,
                  kontrolcu: _konumKontrolcu,
                  dogrulayici: bosOlamaz,
                  degisti: (_) => setState(() {}),
                ),
                const SizedBox(height: Olculer.boslukS),
                // Sık kullanılan yerler: dokununca alana yazılır
                KompaktSegment(
                  secenekler: kampusKonumlari,
                  secili: _konumKontrolcu.text.trim(),
                  degisti: (yer) => setState(() => _konumKontrolcu.text = yer),
                ),
                const SizedBox(height: Olculer.boslukL),
                Text(kayip ? 'Ne zaman kaybettin?' : 'Ne zaman buldun?',
                    style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: gunler.keys.toList(),
                  secili: _gun,
                  degisti: (yeni) => setState(() => _gun = yeni),
                ),
                const BolumBasligi(yazi: 'Fotoğraf (isteğe bağlı)'),
                Semantics(
                  button: true,
                  label: 'Fotoğraf ekle',
                  child: GestureDetector(
                    onTap: _fotografSec,
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 104),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Olculer.boslukL,
                        vertical: Olculer.boslukL,
                      ),
                      decoration: BoxDecoration(
                        color: Renkler.acikGri,
                        borderRadius: BorderRadius.circular(Olculer.kartKose),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _fotograf == null ? Icons.add_a_photo_outlined : Icons.check_circle,
                            size: 28,
                            color: _fotograf == null ? Renkler.siyah : Renkler.yesilYazi,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _fotograf == null ? 'Fotoğraf ekle' : 'Fotoğraf seçildi',
                            style: YaziStilleri.etiket,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _fotograf == null
                                ? 'Fotoğraflı duyurular daha hızlı sonuçlanır'
                                : 'Değiştirmek için dokun',
                            style: YaziStilleri.bilgi,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                FotografOnizleme(yol: _fotograf),
                if (_fotograf != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() => _fotograf = null),
                      style: TextButton.styleFrom(
                        foregroundColor: Renkler.kirmiziYazi,
                        textStyle: YaziStilleri.etiket,
                      ),
                      child: const Text('Fotoğrafı kaldır'),
                    ),
                  ),
                const SizedBox(height: Olculer.boslukXl),
                AnaButon(
                  yazi: _duzenleme ? 'Değişiklikleri kaydet' : 'Duyuruyu yayımla',
                  tiklandi: _gonder,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
