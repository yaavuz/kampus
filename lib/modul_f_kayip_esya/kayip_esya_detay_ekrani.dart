import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_h_mesajlar/sohbet_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/veri/numara.dart';
import '../ortak/yardimcilar.dart';
import 'kayip_esya_formu_ekrani.dart';
import 'kayip_esya_karti.dart';
import 'kayip_esya_verileri.dart';

// EKRAN 10b — KAYIP EŞYA DETAYI (Modül F)
// Duyuruyu veren kişi: düzenler, "sahibine ulaştı" diye işaretler ya da siler.
// Diğer öğrenciler: duyuru sahibiyle iletişime geçer.
class KayipEsyaDetayEkrani extends StatefulWidget {
  final KayipEsya esya;

  const KayipEsyaDetayEkrani({super.key, required this.esya});

  @override
  State<KayipEsyaDetayEkrani> createState() => _KayipEsyaDetayEkraniState();
}

class _KayipEsyaDetayEkraniState extends State<KayipEsyaDetayEkrani> {
  KayipEsya get _esya => widget.esya;

  bool get _benimDuyurum => aktifKullanici?.eposta == _esya.paylasanEposta;

  Future<void> _duzenle() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => KayipEsyaFormuEkrani(esya: _esya)),
    );
    setState(() {});
  }

  void _durumuDegistir() {
    setState(() => _esya.durum = _esya.cozuldu ? durumAktif : durumCozuldu);
    mesajGoster(
      context,
      _esya.cozuldu ? 'Duyuru "sahibine ulaştı" olarak işaretlendi' : 'Duyuru yeniden yayında',
    );
  }

  Future<void> _sil() async {
    bool sil = await onayPenceresiGoster(
      context,
      baslik: 'Duyuru silinsin mi?',
      aciklama: 'Silinen duyuru listeden kalkar ve geri alınamaz.',
      onayYazisi: 'Duyuruyu sil',
      tehlikeli: true,
    );
    if (!sil || !mounted) return;
    kayipEsyalar.remove(_esya);
    fotografSil(_esya.fotograf);
    mesajGoster(context, 'Duyuru silindi');
    Navigator.pop(context);
  }

  // İletişim seçenekleri alttan açılır (gerçek arama/e-posta sonraki adımda)
  Future<void> _iletisimeGec() async {
    String telefon = paylasanTelefonu(_esya);
    String? secim = await showModalBottomSheet<String>(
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Text(paylasanAdi(_esya), style: YaziStilleri.altBaslik),
              const SizedBox(height: 4),
              Text('Duyuruyu paylaşan öğrenci', style: YaziStilleri.yardimci),
              const SizedBox(height: Olculer.boslukL),
              // Veritabanında kimsenin e-postası başkasına açık değildir: uygulama içinden yazılır
              if (genelNumara)
                _iletisimSatiri(context, Icons.chat_bubble_outline, 'Mesaj gönder',
                    'Uygulama içinden yaz', 'mesaj')
              else
                _iletisimSatiri(
                    context, Icons.mail_outline, 'E-posta gönder', _esya.paylasanEposta, 'eposta'),
              if (telefon.isNotEmpty)
                _iletisimSatiri(context, Icons.phone_outlined, 'Ara', telefon, 'telefon'),
            ],
          ),
        ),
      ),
    );
    if (secim == null || !mounted) return;
    if (secim == 'mesaj') {
      Kullanici? sahip = kullanicilar.where((k) => k.eposta == _esya.paylasanEposta).firstOrNull;
      if (sahip == null) {
        mesajGoster(context, 'Duyuru sahibine şu an ulaşılamıyor');
        return;
      }
      Sohbet? sohbet;
      if (islemYap(context, () => sohbet = sohbetBaslat(sahip))) {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => SohbetEkrani(sohbet: sohbet!)),
        );
      }
      return;
    }
    mesajGoster(
      context,
      secim == 'eposta' ? 'E-posta uygulaması açılıyor…' : 'Arama başlatılıyor…',
    );
  }

  Widget _iletisimSatiri(
    BuildContext context,
    IconData ikon,
    String baslik,
    String aciklama,
    String deger,
  ) {
    return Kart(
      tiklandi: () => Navigator.pop(context, deger),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: Renkler.zemin, shape: BoxShape.circle),
            child: Icon(ikon, size: 20, color: Renkler.siyah),
          ),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(baslik, style: YaziStilleri.kartBasligi.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  aciklama,
                  style: YaziStilleri.bilgi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    EsyaKategorisi kategori = kategoriBilgisi(_esya.kategori);
    bool kayip = _esya.tur == turKayip;

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetayBasligi(
              gorsel: gorselGosterilirMi(_esya.fotograf) ? _esya.fotograf : null,
              ikon: _esya.fotograf != null ? Icons.image_outlined : kategori.ikon,
              arkaPlanRengi: _esya.fotograf != null ? Renkler.koyu : kategori.renk,
              ikonRengi: _esya.fotograf != null ? Colors.white : kategori.ikonRengi,
              baslik: _esya.baslik,
              etiket: kayip ? 'Kayıp eşya' : 'Bulunan eşya',
              etiketIkonu: kayip ? Icons.search : Icons.back_hand_outlined,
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
                  Align(alignment: Alignment.centerLeft, child: kayipEsyaTurEtiketi(_esya)),
                  const SizedBox(height: Olculer.boslukM),
                  DetayBilgiKarti(
                    bilgiler: [
                      DetayBilgi(kategori.ikon, 'Kategori', _esya.kategori),
                      DetayBilgi(
                        Icons.place_outlined,
                        kayip ? 'Kaybedildiği yer' : 'Bulunduğu yer',
                        _esya.konum,
                      ),
                      DetayBilgi(
                        Icons.calendar_today_outlined,
                        kayip ? 'Kaybedildiği gün' : 'Bulunduğu gün',
                        tarihYazisi(_esya.tarih),
                      ),
                      DetayBilgi(Icons.person_outline, 'Paylaşan', paylasanAdi(_esya)),
                    ],
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  Text('Açıklama', style: YaziStilleri.etiket),
                  const SizedBox(height: Olculer.boslukS),
                  Text(_esya.aciklama, style: YaziStilleri.metin.copyWith(height: 1.55)),
                  const SizedBox(height: Olculer.boslukXl),
                  if (_benimDuyurum) ...[
                    AnaButon(
                      yazi: _esya.cozuldu ? 'Yeniden yayına al' : 'Sahibine ulaştı',
                      tiklandi: _durumuDegistir,
                    ),
                    const SizedBox(height: Olculer.boslukM),
                    IkincilButon(
                      yazi: 'Duyuruyu düzenle',
                      ikon: Icons.edit_outlined,
                      tiklandi: _duzenle,
                    ),
                    const SizedBox(height: Olculer.boslukS),
                    TextButton.icon(
                      onPressed: _sil,
                      style: TextButton.styleFrom(
                        foregroundColor: Renkler.kirmiziYazi,
                        textStyle: YaziStilleri.etiket,
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Duyuruyu sil'),
                    ),
                  ] else if (_esya.cozuldu)
                    const BilgiKutusu(
                      ikon: Icons.check_circle_outline,
                      baslik: 'Bu eşya sahibine ulaştı',
                      aciklama: 'Duyuru kapatıldı; artık iletişim kurulamaz.',
                    )
                  else ...[
                    const BilgiKutusu(
                      ikon: Icons.shield_outlined,
                      uyari: true,
                      baslik: 'Güvenli teslim',
                      aciklama: 'Eşyayı kampüs içinde, kalabalık bir yerde ya da güvenlik '
                          'noktasında teslim alın.',
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    AnaButon(yazi: 'İletişime geç', tiklandi: _iletisimeGec),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
