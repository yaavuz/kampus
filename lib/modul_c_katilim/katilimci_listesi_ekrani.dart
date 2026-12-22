import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_yonetimi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'katilim_verileri.dart';

// EKRAN 7c — KATILIMCILAR (Modül C, etkinliği düzenleyen kulübün yöneticileri)
// Doluluk, onay bekleyen katılım başvuruları (kabul / ret), katılımcılar ve
// yedek listesi. "Yoklama al" ile öğrencinin katılım kodu girilir ve giriş
// işaretlenir (QR okutma yerine; QR'ın içinde de aynı kod olur).
class KatilimciListesiEkrani extends StatefulWidget {
  final Etkinlik etkinlik;

  const KatilimciListesiEkrani({super.key, required this.etkinlik});

  @override
  State<KatilimciListesiEkrani> createState() => _KatilimciListesiEkraniState();
}

class _KatilimciListesiEkraniState extends State<KatilimciListesiEkrani> {
  Etkinlik get _etkinlik => widget.etkinlik;

  void _karar(Katilim katilim, bool kabul) {
    islemYap(
      context,
      () => setState(() => katilimKarariVer(katilim, kabul)),
      basariMesaji: '${katilim.adSoyad}: ${kabul ? 'kabul edildi' : 'reddedildi'}',
    );
  }

  Future<void> _yoklamaAl() async {
    String? kod = await metinSor(
      context,
      baslik: 'Yoklama al',
      aciklama: 'Öğrencinin uygulamadaki 6 haneli katılım kodunu yaz.',
      etiket: 'Katılım kodu',
      ipucu: 'Örn. K7M2QX',
      onayYazisi: 'Girişi onayla',
      enAz: 6,
    );
    if (kod == null || !mounted) return;
    Katilim? gelen;
    islemYap(context, () => setState(() => gelen = yoklamaAl(_etkinlik, kod)));
    if (gelen != null) {
      ScaffoldMessenger.of(context).clearSnackBars();
      mesajGoster(context, '${gelen!.adSoyad} girişi yapıldı');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Liste kişisel bilgiler içerir: yalnızca etkinliği düzenleyen kulübün
    // yetkili yöneticileri görebilir
    if (!etkinligiYonetebilir(_etkinlik)) {
      return const YetkisizEkran(
        baslik: 'Katılımcı listesini görme yetkin yok',
        aciklama: 'Listeyi yalnızca etkinliği düzenleyen kulübün yöneticileri görür.',
      );
    }
    Kulup? kulup = _etkinlik.kisiEtkinligi ? null : kulupBul(_etkinlik.duzenleyen);
    bool karariVerebilir = kulup != null && kulupYetkisiVarMi(kulup, yetkiEtkinlikBasvuruOnayla);

    List<Katilim> bekleyenler = [];
    List<Katilim> katilanlar = [];
    List<Katilim> yedekler = [];
    List<Katilim> reddedilenler = [];
    for (Katilim katilim in katilimlar) {
      if (katilim.etkinlik != _etkinlik) continue; // başka etkinliğin kaydıysa atla
      switch (katilim.durum) {
        case durumKatilimOnayBekliyor:
          bekleyenler.add(katilim);
        case durumKatiliyor:
          katilanlar.add(katilim);
        case durumYedek:
          yedekler.add(katilim);
        default:
          reddedilenler.add(katilim);
      }
    }
    yedekler.sort((a, b) => a.yedekSirasi.compareTo(b.yedekSirasi));
    int gelenSayisi = katilanlar.where((k) => k.geldi).length;
    bool yoklamaAcik = _etkinlik.yayinda && !_etkinlik.iptalEdildi && !_etkinlik.kisiEtkinligi;
    double oran = _etkinlik.kontenjan == 0
        ? 0
        : (_etkinlik.katilimciSayisi / _etkinlik.kontenjan).clamp(0.0, 1.0);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          children: [
            FormUstBasligi(baslik: 'Katılımcılar', aciklama: _etkinlik.ad),
            const SizedBox(height: Olculer.boslukL),
            // Doluluk ve yoklama özeti
            Kart(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Doluluk', style: YaziStilleri.etiket)),
                      Text(
                        '${_etkinlik.katilimciSayisi}/${_etkinlik.kontenjan} kişi',
                        style: YaziStilleri.etiket,
                      ),
                    ],
                  ),
                  const SizedBox(height: Olculer.boslukS),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: oran,
                      minHeight: 6,
                      color: Renkler.petrolYazi,
                      backgroundColor: Renkler.zemin,
                    ),
                  ),
                  const SizedBox(height: Olculer.boslukS),
                  Text(
                    'Girişi yapılan: $gelenSayisi · Yedek: ${yedekler.length}',
                    style: YaziStilleri.bilgi,
                  ),
                ],
              ),
            ),
            if (yoklamaAcik)
              IkincilButon(yazi: 'Yoklama al', ikon: Icons.qr_code_2, tiklandi: _yoklamaAl),
            if (bekleyenler.isNotEmpty || _etkinlik.katilimOnayli) ...[
              BolumBasligi(yazi: 'Onay bekleyenler · ${bekleyenler.length}'),
              if (bekleyenler.isEmpty)
                const BosYazi('Bekleyen katılım başvurusu yok', veri: ['katilimlar']),
              for (Katilim katilim in bekleyenler)
                _kisiSatiri(
                  katilim,
                  alt: karariVerebilir
                      ? Row(
                          children: [
                            Expanded(
                              child: AnaButon(
                                yazi: 'Kabul et',
                                tiklandi: () => _karar(katilim, true),
                              ),
                            ),
                            const SizedBox(width: Olculer.boslukS),
                            Expanded(
                              child: IkincilButon(
                                yazi: 'Reddet',
                                tiklandi: () => _karar(katilim, false),
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
            ],
            BolumBasligi(yazi: 'Katılanlar · ${katilanlar.length}'),
            if (katilanlar.isEmpty)
              const BosYazi('Henüz katılım bildiren yok', veri: ['katilimlar']),
            for (Katilim katilim in katilanlar)
              _kisiSatiri(
                katilim,
                etiket: katilim.geldi
                    ? TurEtiketi(
                        yazi: 'Geldi',
                        ikon: Icons.check,
                        zemin: DurumRenkleri.basariZemini,
                        yaziRengi: Renkler.yesilYazi,
                      )
                    : null,
              ),
            BolumBasligi(yazi: 'Yedek listesi · ${yedekler.length}'),
            if (yedekler.isEmpty) const BosYazi('Yedek listesi boş', veri: ['katilimlar']),
            for (Katilim katilim in yedekler)
              _kisiSatiri(
                katilim,
                etiket: TurEtiketi(yazi: '${katilim.yedekSirasi}. yedek'),
              ),
            if (reddedilenler.isNotEmpty) ...[
              BolumBasligi(yazi: 'Reddedilenler · ${reddedilenler.length}'),
              for (Katilim katilim in reddedilenler) _kisiSatiri(katilim),
            ],
          ],
        ),
      ),
    );
  }

  // Kişi satırı: baş harf + ad + numara; sağda durum, altta isteğe bağlı butonlar
  Widget _kisiSatiri(Katilim katilim, {Widget? etiket, Widget? alt}) {
    return Kart(
      disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
      icBosluk: const EdgeInsets.symmetric(horizontal: Olculer.boslukM, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KisiAvatari(ad: katilim.adSoyad, boyut: 36),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      katilim.adSoyad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                    ),
                    if (!_etkinlik.kisiEtkinligi)
                      Text('No: ${katilim.ogrenciNo}', style: YaziStilleri.bilgi),
                  ],
                ),
              ),
              if (etiket != null) ...[const SizedBox(width: Olculer.boslukS), etiket],
            ],
          ),
          if (alt != null) ...[const SizedBox(height: Olculer.boslukM), alt],
        ],
      ),
    );
  }
}
