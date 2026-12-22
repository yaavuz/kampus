import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_yonetimi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';

// EKRAN 8g — ETKİNLİK ONAYLARI (Modül D, üniversite admini)
// Kulüplerin yeni etkinlik talepleri ve yayındaki etkinliklerde istedikleri
// değişiklikler burada onaylanır ya da nedeniyle reddedilir.
class EtkinlikOnayEkrani extends StatefulWidget {
  const EtkinlikOnayEkrani({super.key});

  @override
  State<EtkinlikOnayEkrani> createState() => _EtkinlikOnayEkraniState();
}

class _EtkinlikOnayEkraniState extends State<EtkinlikOnayEkrani> {
  String _zaman(DateTime tarih) => '${tarihYazisi(tarih)} · ${saatYazisi(tarih)}';

  Future<void> _onayla(Etkinlik etkinlik) async {
    bool degisiklik = etkinlik.bekleyenDegisiklik != null;
    bool emin = await onayPenceresiGoster(
      context,
      baslik: degisiklik ? 'Değişiklik onaylansın mı?' : 'Etkinlik yayımlansın mı?',
      aciklama: degisiklik
          ? 'Yeni bilgiler hemen geçerli olur ve katılımcılara bildirilir.'
          : '${etkinlik.ad} bütün öğrencilere görünecek.',
      onayYazisi: 'Onayla',
    );
    if (!emin || !mounted) return;
    islemYap(
      context,
      () => setState(() => etkinlikTalebiniSonuclandir(etkinlik, true)),
      basariMesaji: degisiklik ? 'Değişiklik onaylandı' : 'Etkinlik yayımlandı',
    );
  }

  Future<void> _reddet(Etkinlik etkinlik) async {
    String? neden = await metinSor(
      context,
      baslik: 'Talep reddedilsin mi?',
      aciklama: 'Neden kulüp yönetimine bildirilir; düzeltip yeniden gönderebilirler.',
      etiket: 'Ret nedeni',
      ipucu: 'Örn. Salon o tarihte dolu',
      onayYazisi: 'Reddet',
      satir: 2,
      enAz: 5,
      tehlikeli: true,
    );
    if (neden == null || !mounted) return;
    islemYap(
      context,
      () => setState(() => etkinlikTalebiniSonuclandir(etkinlik, false, neden: neden)),
      basariMesaji: 'Talep reddedildi',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!adminMi()) {
      return const YetkisizEkran(
        baslik: 'Bu sayfa üniversite yönetimine açık',
        aciklama: 'Kulüp etkinlikleri yalnızca yetkili birimce onaylanır.',
      );
    }
    List<Etkinlik> bekleyenler = onayBekleyenEtkinlikler();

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
            const FormUstBasligi(
              baslik: 'Etkinlik onayları',
              aciklama: 'Kulüp etkinlikleri ve değişiklikleri onayınla yayımlanır.',
            ),
            BolumBasligi(yazi: 'Bekleyen talepler · ${bekleyenler.length}'),
            if (bekleyenler.isEmpty)
              const BosDurum(
                ikon: Icons.event_available_outlined,
                baslik: 'Bekleyen talep yok',
                aciklama: 'Kulüpler etkinlik talebi gönderdiğinde burada görünür.',
                veri: ['etkinlikler'],
              ),
            for (Etkinlik etkinlik in bekleyenler) _talepKarti(etkinlik),
          ],
        ),
      ),
    );
  }

  Widget _talepKarti(Etkinlik etkinlik) {
    EtkinlikBilgisi? yeni = etkinlik.bekleyenDegisiklik;
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  etkinlik.duzenleyen,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
              ),
              const SizedBox(width: Olculer.boslukS),
              TurEtiketi(
                yazi: yeni == null ? 'Yeni ${etkinlik.tur.toLowerCase()}' : 'Değişiklik',
                ikon: yeni == null ? Icons.add : Icons.edit_outlined,
              ),
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          Text(etkinlik.ad, style: YaziStilleri.kartBasligi.copyWith(fontSize: 16)),
          const SizedBox(height: Olculer.boslukS),
          if (yeni == null) ...[
            _satir(Icons.calendar_today_outlined, _zaman(etkinlik.tarih)),
            _satir(Icons.place_outlined, etkinlik.yer),
            _satir(Icons.groups_outlined, '${etkinlik.kontenjan} kişi'),
            if (etkinlik.katilimOnayli)
              _satir(Icons.how_to_reg_outlined, 'Katılımları kulüp onaylayacak'),
            const SizedBox(height: Olculer.boslukS),
            Text(etkinlik.aciklama, style: YaziStilleri.yardimci.copyWith(height: 1.4)),
          ] else
            ..._degisiklikler(etkinlik, yeni),
          const SizedBox(height: Olculer.boslukM),
          Row(
            children: [
              Expanded(child: AnaButon(yazi: 'Onayla', tiklandi: () => _onayla(etkinlik))),
              const SizedBox(width: Olculer.boslukS),
              Expanded(child: IkincilButon(yazi: 'Reddet', tiklandi: () => _reddet(etkinlik))),
            ],
          ),
        ],
      ),
    );
  }

  // Değişiklik talebinde yalnızca değişen alanlar "eski → yeni" gösterilir
  List<Widget> _degisiklikler(Etkinlik eski, EtkinlikBilgisi yeni) {
    List<Widget> satirlar = [
      if (eski.ad != yeni.ad) _satir(Icons.title, '${eski.ad} → ${yeni.ad}'),
      if (eski.tur != yeni.tur) _satir(Icons.category_outlined, '${eski.tur} → ${yeni.tur}'),
      if (eski.tarih != yeni.tarih)
        _satir(Icons.calendar_today_outlined, '${_zaman(eski.tarih)} → ${_zaman(yeni.tarih)}'),
      if (eski.yer != yeni.yer) _satir(Icons.place_outlined, '${eski.yer} → ${yeni.yer}'),
      if (eski.kontenjan != yeni.kontenjan)
        _satir(Icons.groups_outlined, '${eski.kontenjan} → ${yeni.kontenjan} kişi'),
      if (eski.aciklama != yeni.aciklama) _satir(Icons.notes_outlined, 'Açıklama değişti'),
      if (eski.katilimOnayli != yeni.katilimOnayli)
        _satir(
          Icons.how_to_reg_outlined,
          yeni.katilimOnayli ? 'Katılımlar onaylı olacak' : 'Katılım onayı kalkacak',
        ),
      if (eski.afisKaynagi != yeni.afisKaynagi) ...[
        _satir(Icons.image_outlined, 'Yeni afiş'),
        FotografOnizleme(yol: yeni.afisKaynagi),
      ],
    ];
    return satirlar.isEmpty ? [_satir(Icons.info_outline, 'Bilgiler aynı kaldı')] : satirlar;
  }

  Widget _satir(IconData ikon, String yazi) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 16, color: Renkler.yaziGrisi),
          const SizedBox(width: Olculer.boslukS),
          Expanded(child: Text(yazi, style: YaziStilleri.yardimci)),
        ],
      ),
    );
  }
}
