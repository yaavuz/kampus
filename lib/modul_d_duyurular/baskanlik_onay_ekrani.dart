import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';

// EKRAN 8f — KULÜP BAŞKANLIĞI (Modül D, üniversite admini)
// Başkanların gönderdiği devir talepleri burada onaylanır ya da reddedilir.
// Başkanı olmayan kulübe admin, kulübün üyelerinden birini başkan atar.
// Başkanlık başka hiçbir yoldan değişmez (kurallar kulup_yetkileri.dart'ta).
class BaskanlikOnayEkrani extends StatefulWidget {
  const BaskanlikOnayEkrani({super.key});

  @override
  State<BaskanlikOnayEkrani> createState() => _BaskanlikOnayEkraniState();
}

class _BaskanlikOnayEkraniState extends State<BaskanlikOnayEkrani> {
  String _ad(String eposta) => kullaniciBul(eposta)?.adSoyad ?? eposta;

  Future<void> _sonuclandir(BaskanlikTalebi talep, bool onay) async {
    bool emin = await onayPenceresiGoster(
      context,
      baslik: onay ? 'Başkanlık devri onaylansın mı?' : 'Talep reddedilsin mi?',
      aciklama: onay
          ? '${talep.kulupAdi} kulübünün başkanı ${_ad(talep.yeniBaskanEposta)} olacak. '
              '${_ad(talep.mevcutBaskanEposta)} üye olarak kalır.'
          : 'Başkanlık ${_ad(talep.mevcutBaskanEposta)} kişisinde kalır.',
      onayYazisi: onay ? 'Onayla' : 'Reddet',
      tehlikeli: !onay,
    );
    if (!emin || !mounted) return;
    islemYap(
      context,
      () => setState(() => baskanlikTalebiniSonuclandir(talep, onay)),
      basariMesaji: onay ? 'Yeni başkan atandı' : 'Talep reddedildi',
    );
  }

  Future<void> _baskanAta(Kulup kulup) async {
    List<Kullanici> adaylar = [
      for (Kullanici kisi in kayitliUyeler(kulup))
        if (kisi.rol != rolAdmin) kisi,
    ];
    String? secim = await altPencere<String>(
      context,
      baslik: '${kulup.ad} başkanı',
      aciklama: 'Başkan, kulübün hesabı olan üyelerinden seçilir.',
      icerik: (pencere, yenile) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (adaylar.isEmpty)
            const BilgiKutusu(
              ikon: Icons.person_search_outlined,
              baslik: 'Uygun üye yok',
              aciklama: 'Kulübün Kampüs360 hesabı olan bir üyesi yok.',
            ),
          for (Kullanici aday in adaylar)
            Kart(
              disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
              icBosluk: const EdgeInsets.symmetric(horizontal: Olculer.boslukM, vertical: 10),
              tiklandi: () => Navigator.pop(pencere, aday.eposta),
              child: Row(
                children: [
                  KisiAvatari(ad: aday.adSoyad, boyut: 34),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: Text(
                      aday.adSoyad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: Renkler.yaziGrisi),
                ],
              ),
            ),
        ],
      ),
    );
    if (secim == null || !mounted) return;
    bool emin = await onayPenceresiGoster(
      context,
      baslik: '${_ad(secim)} başkan olsun mu?',
      aciklama: '${kulup.ad} kulübünde bütün yönetim yetkileri ona verilecek.',
      onayYazisi: 'Başkan ata',
    );
    if (!emin || !mounted) return;
    islemYap(
      context,
      () => setState(() => baskanAta(kulup, secim)),
      basariMesaji: 'Başkan atandı',
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!adminMi()) {
      return const YetkisizEkran(
        baslik: 'Bu sayfa üniversite yönetimine açık',
        aciklama: 'Kulüp başkanlığı değişiklikleri yalnızca yetkili birimce onaylanır.',
      );
    }
    List<BaskanlikTalebi> bekleyenler =
        baskanlikTalepleri.where((t) => t.durum == talepBekliyor).toList();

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
              baslik: 'Kulüp başkanlığı',
              aciklama: 'Devir taleplerini onayla, başkanı olmayan kulübe başkan ata.',
            ),
            BolumBasligi(yazi: 'Bekleyen talepler · ${bekleyenler.length}'),
            if (bekleyenler.isEmpty)
              const BosDurum(
                ikon: Icons.inbox_outlined,
                baslik: 'Bekleyen talep yok',
                aciklama: 'Kulüp başkanları devir talebi gönderdiğinde burada görünür.',
                veri: ['kulupler'],
              ),
            for (BaskanlikTalebi talep in bekleyenler) _talepKarti(talep),
            const BolumBasligi(yazi: 'Kulüpler'),
            for (Kulup kulup in kulupler) _kulupSatiri(kulup),
          ],
        ),
      ),
    );
  }

  Widget _talepKarti(BaskanlikTalebi talep) {
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(talep.kulupAdi, style: YaziStilleri.kartBasligi.copyWith(fontSize: 15)),
          const SizedBox(height: 4),
          Text(
            '${_ad(talep.mevcutBaskanEposta)} → ${_ad(talep.yeniBaskanEposta)}',
            style: YaziStilleri.metin,
          ),
          const SizedBox(height: Olculer.boslukS),
          Text('"${talep.gerekce}"', style: YaziStilleri.yardimci.copyWith(height: 1.4)),
          const SizedBox(height: 4),
          Text(
            '${tarihYazisi(talep.tarih)} ${saatYazisi(talep.tarih)}',
            style: YaziStilleri.bilgi,
          ),
          const SizedBox(height: Olculer.boslukM),
          Row(
            children: [
              Expanded(child: AnaButon(yazi: 'Onayla', tiklandi: () => _sonuclandir(talep, true))),
              const SizedBox(width: Olculer.boslukS),
              Expanded(
                child: IkincilButon(yazi: 'Reddet', tiklandi: () => _sonuclandir(talep, false)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kulupSatiri(Kulup kulup) {
    String? baskan = kulup.baskanEposta;
    return Kart(
      disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
      tiklandi: baskan == null ? () => _baskanAta(kulup) : null,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kulup.ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  baskan == null ? 'Başkan atanmamış' : 'Başkan: ${_ad(baskan)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
              ],
            ),
          ),
          if (baskan == null) ...[
            const SizedBox(width: Olculer.boslukS),
            const TurEtiketi(yazi: 'Başkan ata', ikon: Icons.add),
          ],
        ],
      ),
    );
  }
}
