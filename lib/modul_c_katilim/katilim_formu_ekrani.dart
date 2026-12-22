import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_b_etkinlikler/etkinlik_sosyal.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'katilim_verileri.dart';

// EKRAN 7b — KATILIM BİLDİRİM FORMU (Modül C)
// Etkinlik detayındaki "KATILIYORUM" butonu bu ekranı açar.
// Kontenjan kuralına göre öğrenci katılımcı ya da yedek olur.
class KatilimFormuEkrani extends StatefulWidget {
  final Etkinlik etkinlik;

  const KatilimFormuEkrani({super.key, required this.etkinlik});

  @override
  State<KatilimFormuEkrani> createState() => _KatilimFormuEkraniState();
}

class _KatilimFormuEkraniState extends State<KatilimFormuEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  final _adSoyadKontrolcu = TextEditingController();
  final _ogrenciNoKontrolcu = TextEditingController();
  final _telefonKontrolcu = TextEditingController();

  bool _kurallarOnaylandi = false; // onay kutusu işaretli mi?
  bool _kuralHatasiGoster = false; // işaretlenmeden gönderilirse kırmızı uyarı

  @override
  void dispose() {
    _adSoyadKontrolcu.dispose();
    _ogrenciNoKontrolcu.dispose();
    _telefonKontrolcu.dispose();
    super.dispose();
  }

  void _bildirTiklandi() {
    bool formGecerli = _formAnahtari.currentState!.validate();
    setState(() {
      _kuralHatasiGoster = !_kurallarOnaylandi;
    });
    if (!formGecerli || !_kurallarOnaylandi) return;
    // Görünürlük, katılıma açıklık, tekrar ve kontenjan kuralları etkinlik_sosyal.dart'ta
    Katilim yeniKatilim;
    try {
      yeniKatilim = etkinligeKatil(
        widget.etkinlik,
        adSoyad: _adSoyadKontrolcu.text,
        ogrenciNo: _ogrenciNoKontrolcu.text,
        telefon: _telefonKontrolcu.text,
      );
    } on YetkiHatasi catch (hata) {
      mesajGoster(context, hata.mesaj);
      return;
    }
    String mesaj = switch (yeniKatilim.durum) {
      durumKatilimOnayBekliyor =>
        'Katılım başvurun alındı, kulüp yönetimi onaylayınca bildirim alacaksın',
      durumKatiliyor => 'Katılımın onaylandı',
      _ => 'Kontenjan dolu, yedek listeye alındın (sıran: ${yeniKatilim.yedekSirasi})',
    };

    mesajGoster(context, mesaj);
    Navigator.pop(context); // etkinlik detayına geri dön
  }

  @override
  Widget build(BuildContext context) {
    Etkinlik etkinlik = widget.etkinlik;
    bool dolu = kontenjanDoluMu(etkinlik);
    int bosYer = etkinlik.kontenjan - etkinlik.katilimciSayisi;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FormUstBasligi(
                baslik: 'Katılım bildirimi',
                aciklama: dolu
                    ? 'Kontenjan dolu; bilgilerini bırak, yedek listeye yazılırsın.'
                    : 'Yerini ayırmak için bilgilerini gir.',
              ),
              const SizedBox(height: Olculer.boslukL),
              // Etkinliğin fotoğraflı özeti: tarih, saat, yer ve doluluk
              EtkinlikOzetKarti(etkinlik: etkinlik),
              const SizedBox(height: Olculer.boslukM),
              // Kontenjan durumu: doluysa sarı uyarı, değilse kalan yer
              BilgiKutusu(
                ikon: dolu ? Icons.hourglass_top_rounded : Icons.event_seat_outlined,
                uyari: dolu,
                baslik: dolu ? 'Kontenjan dolu' : '$bosYer kişilik yer kaldı',
                aciklama: dolu
                    ? 'Yedek listeye sırayla yazılırsın; yer açılırsa haber verilir.'
                    : 'Katılımın hemen onaylanır.',
              ),
              const BolumBasligi(yazi: 'Bilgilerin'),
              Form(
                key: _formAnahtari,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GirisAlani(
                      etiket: 'Ad Soyad',
                      ipucu: 'Adın ve soyadın',
                      ikon: Icons.person_outline,
                      kontrolcu: _adSoyadKontrolcu,
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: bosOlamaz,
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    GirisAlani(
                      etiket: 'Öğrenci No',
                      ipucu: '9 haneli numaran',
                      ikon: Icons.badge_outlined,
                      kontrolcu: _ogrenciNoKontrolcu,
                      klavyeTipi: TextInputType.number,
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: ogrenciNoKontrol,
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    GirisAlani(
                      etiket: 'Telefon',
                      ipucu: '05xx xxx xx xx',
                      ikon: Icons.phone_outlined,
                      kontrolcu: _telefonKontrolcu,
                      klavyeTipi: TextInputType.phone,
                      klavyeEylemi: TextInputAction.done,
                      dogrulayici: telefonKontrol,
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    OnayKutusu(
                      secili: _kurallarOnaylandi,
                      yazi: 'Katılamazsam yerimi bırakacağımı kabul ediyorum.',
                      hata: _kuralHatasiGoster ? 'Devam etmek için kutuyu işaretlemelisin' : null,
                      degisti: (secili) {
                        setState(() {
                          _kurallarOnaylandi = secili;
                          if (_kurallarOnaylandi) _kuralHatasiGoster = false;
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Olculer.boslukXl),
              AnaButon(
                yazi: dolu ? 'Yedek listeye katıl' : 'Katılımı bildir',
                tiklandi: _bildirTiklandi,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
