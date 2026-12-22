import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'indirim_verileri.dart';
import 'kampanya_karti.dart';

// EKRAN 11b — KAMPANYA DETAYI (Modül G)
// Kampanya bilgileri ve koşulları. Kullanım yöntemine göre:
// "Kod" → kod açılır ve kopyalanır; "Öğrenci kartı" → dijital öğrenci kartı gösterilir.
class IndirimDetayEkrani extends StatefulWidget {
  final Kampanya kampanya;

  const IndirimDetayEkrani({super.key, required this.kampanya});

  @override
  State<IndirimDetayEkrani> createState() => _IndirimDetayEkraniState();
}

class _IndirimDetayEkraniState extends State<IndirimDetayEkrani> {
  bool _kodAcik = false;

  Kampanya get _kampanya => widget.kampanya;

  void _kaydet() {
    setState(_kampanya.kaydetDegistir);
    ScaffoldMessenger.of(context).clearSnackBars();
    mesajGoster(
      context,
      _kampanya.kaydedildi ? 'Kampanya kaydedildi' : 'Kaydedilenlerden çıkarıldı',
    );
  }

  Future<void> _kodKopyala() async {
    await Clipboard.setData(ClipboardData(text: _kampanya.kod!));
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    mesajGoster(context, 'Kod kopyalandı');
  }

  // Dijital öğrenci kartı: kasada gösterilmek üzere alttan açılır
  void _ogrenciKartiGoster() {
    Kullanici? kullanici = aktifKullanici;
    if (kullanici == null) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Renkler.zemin,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukM,
            Olculer.sayfaKenari,
            Olculer.boslukL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Renkler.gri,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: Olculer.boslukXl),
              Text('Öğrenci kartın', style: YaziStilleri.altBaslik),
              const SizedBox(height: 4),
              Text('Kasada bu ekranı göster.', style: YaziStilleri.yardimci),
              const SizedBox(height: Olculer.boslukL),
              _OgrenciKarti(kullanici: kullanici),
              const SizedBox(height: Olculer.boslukL),
              IkincilButon(yazi: 'Kapat', tiklandi: () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool kodlu = _kampanya.yontem == yontemKod;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetayBasligi(
              ikon: indirimKategorileri[_kampanya.kategori] ?? Icons.local_offer_outlined,
              arkaPlanRengi: _kampanya.renk,
              ikonRengi: _kampanya.yaziRengi,
              baslik: _kampanya.baslik,
              etiket: _kampanya.kategori,
              etiketIkonu: Icons.local_offer_outlined,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Olculer.sayfaKenari,
                Olculer.boslukXl,
                Olculer.sayfaKenari,
                Olculer.boslukXxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // İşletme satırı: logo + ad + kaydet
                  Row(
                    children: [
                      IsletmeLogosu(kampanya: _kampanya, boyut: 44),
                      const SizedBox(width: Olculer.boslukM),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _kampanya.isletme,
                              style: YaziStilleri.kartBasligi.copyWith(fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            kalanSureEtiketi(_kampanya),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: _kaydet,
                        tooltip: _kampanya.kaydedildi ? 'Kaydedilenlerden çıkar' : 'Kaydet',
                        icon: Icon(
                          _kampanya.kaydedildi ? Icons.bookmark : Icons.bookmark_border,
                          color: Renkler.siyah,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: Olculer.boslukL),
                  DetayBilgiKarti(
                    bilgiler: [
                      DetayBilgi(Icons.local_offer_outlined, 'İndirim', _kampanya.oran),
                      DetayBilgi(
                        Icons.event_available_outlined,
                        'Son geçerlilik',
                        tarihYazisi(_kampanya.sonTarih),
                      ),
                      DetayBilgi(Icons.place_outlined, 'Nerede', _kampanya.konum),
                      DetayBilgi(
                        kodlu ? Icons.confirmation_number_outlined : Icons.badge_outlined,
                        'Nasıl kullanılır',
                        kodlu ? 'İndirim kodu ile' : 'Öğrenci kartını göstererek',
                      ),
                    ],
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  Text(_kampanya.aciklama, style: YaziStilleri.metin.copyWith(height: 1.55)),
                  const SizedBox(height: Olculer.boslukL),
                  Text('Koşullar', style: YaziStilleri.etiket),
                  const SizedBox(height: Olculer.boslukS),
                  for (String kosul in _kampanya.kosullar)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(Icons.check, size: 16, color: Renkler.yaziGrisi),
                          ),
                          const SizedBox(width: Olculer.boslukS),
                          Expanded(child: Text(kosul, style: YaziStilleri.yardimci)),
                        ],
                      ),
                    ),
                  const SizedBox(height: Olculer.boslukXl),
                  if (_kampanya.sonaErdi)
                    const BilgiKutusu(
                      ikon: Icons.event_busy_outlined,
                      baslik: 'Bu kampanya sona erdi',
                      aciklama: 'Benzer kampanyalar için İndirimler listesine göz at.',
                    )
                  else if (kodlu) ...[
                    // Kod önce gizli; "Kodu göster" ile açılır, dokununca kopyalanır
                    AnimatedSwitcher(
                      duration: Sureler.normal,
                      child: _kodAcik
                          ? _kodKutusu()
                          : AnaButon(
                              key: const ValueKey('kodu-goster'),
                              yazi: 'Kodu göster',
                              tiklandi: () => setState(() => _kodAcik = true),
                            ),
                    ),
                  ] else
                    AnaButon(yazi: 'Öğrenci kartımı göster', tiklandi: _ogrenciKartiGoster),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kodKutusu() {
    return Semantics(
      key: const ValueKey('kod-kutusu'),
      button: true,
      label: 'İndirim kodu ${_kampanya.kod}, kopyalamak için dokun',
      excludeSemantics: true,
      child: Kart(
        tiklandi: _kodKopyala,
        disBosluk: EdgeInsets.zero,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('İndirim kodun', style: YaziStilleri.bilgi),
                  const SizedBox(height: 4),
                  Text(
                    _kampanya.kod!,
                    style: TextStyle(
                      fontFamily: YaziTipi.baslik,
                      fontSize: 22,
                      letterSpacing: 2,
                      fontWeight: YaziAgirligi.anaBaslik,
                      color: Renkler.siyah,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.copy_rounded, size: 20, color: Renkler.petrolYazi),
            const SizedBox(width: 6),
            Text('Kopyala', style: YaziStilleri.baglanti),
          ],
        ),
      ),
    );
  }
}

// Dijital öğrenci kartı: petrol kart üzerinde ad, numara ve bölüm
class _OgrenciKarti extends StatelessWidget {
  final Kullanici kullanici;

  const _OgrenciKarti({required this.kullanici});

  @override
  Widget build(BuildContext context) {
    TextStyle soluk = YaziStilleri.bilgi.copyWith(color: Colors.white70);
    return Container(
      padding: const EdgeInsets.all(Olculer.boslukL),
      decoration: BoxDecoration(
        color: Renkler.petrolKoyu,
        borderRadius: BorderRadius.circular(Olculer.kartKose),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_outlined, color: Colors.white, size: 20),
              const SizedBox(width: Olculer.boslukS),
              const Expanded(
                child: Text(
                  'Kampüs360 Öğrenci Kartı',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: YaziAgirligi.altBaslik,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Renkler.yesil,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Geçerli',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: YaziAgirligi.altBaslik,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Olculer.boslukXl),
          Text(
            kullanici.adSoyad,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: YaziAgirligi.anaBaslik,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            kullanici.bolum.isEmpty ? 'Bölüm belirtilmedi' : kullanici.bolum,
            style: soluk,
          ),
          const SizedBox(height: Olculer.boslukL),
          Text('Öğrenci No', style: soluk),
          const SizedBox(height: 2),
          Text(
            kullanici.ogrenciNo,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              letterSpacing: 1.5,
              fontWeight: YaziAgirligi.altBaslik,
            ),
          ),
        ],
      ),
    );
  }
}
