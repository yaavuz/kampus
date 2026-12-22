import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_h_mesajlar/sohbet_ekrani.dart';
import '../modul_j_gonderiler/gonderi_islemleri.dart';
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../modul_j_gonderiler/sikayet_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'pazar_ekrani.dart';
import 'pazar_ilan_formu_ekrani.dart';
import 'pazar_verileri.dart';

// MODÜL M — İLAN DETAYI
// Herkes: bilgiler, satıcının profili (gizlilik izin veriyorsa), mesaj ve şikâyet.
// Sahibi: düzenle, durum (satışta / rezerve / satıldı), kaldır. Yönetim: kaldır, incelemeyi bitir.
class PazarIlanDetayEkrani extends StatefulWidget {
  final PazarIlani ilan;

  const PazarIlanDetayEkrani({super.key, required this.ilan});

  @override
  State<PazarIlanDetayEkrani> createState() => _PazarIlanDetayEkraniState();
}

class _PazarIlanDetayEkraniState extends State<PazarIlanDetayEkrani> {
  PazarIlani get _ilan => widget.ilan;

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  void _mesajGonder(Kullanici satici) {
    Sohbet? sohbet;
    if (islemYap(context, () => sohbet = sohbetBaslat(satici)) && sohbet != null) {
      _ac(SohbetEkrani(sohbet: sohbet!));
    }
  }

  Future<void> _kaldir({bool admin = false}) async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'İlan kaldırılsın mı?',
      aciklama: admin
          ? 'İlan pazardan kalkar ve işlem yönetim kayıtlarına geçer.'
          : 'İlan pazardan kalkar ve geri alınamaz.',
      onayYazisi: 'İlanı kaldır',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    if (islemYap(context, () => ilaniKaldir(_ilan), basariMesaji: 'İlan kaldırıldı')) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    bool sahip = ilanSahibiMi(_ilan);
    bool admin = ben?.rol == rolAdmin;
    Kullanici? satici = ilanSaticisi(_ilan);
    bool profilAcik = saticiProfiliAcilirMi(_ilan);
    bool degistirilebilir = _ilan.durum != ilanKaldirildi && _ilan.durum != ilanIncelemede;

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
            const Align(alignment: Alignment.centerLeft, child: GeriButonu()),
            const SizedBox(height: Olculer.boslukL),
            Container(
              height: gorselGosterilirMi(_ilan.fotograf) ? 240 : 140,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Renkler.acikGri,
                borderRadius: BorderRadius.circular(Olculer.kartKose),
              ),
              child: gorselGosterilirMi(_ilan.fotograf)
                  ? GestureDetector(
                      onTap: () => fotografiBuyut(context, _ilan.fotograf!),
                      child: Fotograf(yol: _ilan.fotograf!),
                    )
                  : Center(child: Icon(pazarKategoriIkonu(_ilan.kategori), size: 48)),
            ),
            const SizedBox(height: Olculer.boslukL),
            Text(_ilan.baslik, style: YaziStilleri.sayfaBasligi),
            const SizedBox(height: Olculer.boslukS),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(fiyatYazisi(_ilan), style: YaziStilleri.altBaslik),
                DurumRozeti(yazi: _ilan.durum, renk: ilanDurumRengi(_ilan.durum)),
              ],
            ),
            if (_ilan.durum == ilanIncelemede) ...[
              const SizedBox(height: Olculer.boslukM),
              const BilgiKutusu(
                ikon: Icons.flag_outlined,
                baslik: 'İlan inceleniyor',
                aciklama: 'Şikâyetler nedeniyle ilan yönetim inceleyene kadar pazarda görünmüyor.',
                uyari: true,
              ),
            ],
            const BolumBasligi(yazi: 'Açıklama'),
            Text(_ilan.aciklama, style: YaziStilleri.metin),
            const SizedBox(height: Olculer.boslukM),
            BilgiSatiri(ikon: pazarKategoriIkonu(_ilan.kategori), yazi: _ilan.kategori),
            BilgiSatiri(
              ikon: Icons.place_outlined,
              yazi: _ilan.teslimYeri.isEmpty ? 'Kampüste elden teslim' : _ilan.teslimYeri,
            ),
            const BolumBasligi(yazi: 'Satıcı'),
            if (satici != null)
              Kart(
                tiklandi: profilAcik && !sahip
                    ? () => _ac(KisiProfiliEkrani(eposta: satici.eposta))
                    : null,
                child: Row(
                  children: [
                    YuvarlakFotograf(
                      yol: satici.fotograf,
                      boyut: 40,
                      yedek: CircleAvatar(
                        backgroundColor: Renkler.avatarTonu(satici.adSoyad),
                        foregroundColor: Colors.white,
                        child: Text(basHarfler(satici.adSoyad)),
                      ),
                    ),
                    const SizedBox(width: Olculer.boslukM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(sahip ? '${satici.adSoyad} (sen)' : satici.adSoyad,
                              style: YaziStilleri.kartBasligi),
                          Text(
                            sahip
                                ? 'Senin ilanın'
                                : profilAcik
                                    ? 'Profili görmek için dokun'
                                    : 'Satıcının profili gizli',
                            style: YaziStilleri.bilgi,
                          ),
                        ],
                      ),
                    ),
                    if (profilAcik && !sahip) const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            const SizedBox(height: Olculer.boslukXl),
            if (sahip && degistirilebilir) ...[
              Text('İlan durumu', style: YaziStilleri.etiket),
              const SizedBox(height: Olculer.boslukS),
              KompaktSegment(
                secenekler: ilanSahipDurumlari,
                secili: _ilan.durum,
                degisti: (yeni) => setState(() {
                  islemYap(context, () => ilanDurumunuDegistir(_ilan, yeni),
                      basariMesaji: 'İlan "$yeni" olarak işaretlendi');
                }),
              ),
              const SizedBox(height: Olculer.boslukL),
              AnaButon(
                yazi: 'İlanı düzenle',
                tiklandi: () => _ac(PazarIlanFormuEkrani(ilan: _ilan)),
              ),
              const SizedBox(height: Olculer.boslukM),
              IkincilButon(yazi: 'İlanı kaldır', ikon: Icons.delete_outline, tiklandi: _kaldir),
            ],
            if (!sahip && !admin && satici != null) ...[
              if (_ilan.acik && mesajGonderilebilirMi(ben!, satici))
                AnaButon(yazi: 'Satıcıya mesaj gönder', tiklandi: () => _mesajGonder(satici)),
              const SizedBox(height: Olculer.boslukM),
              IkincilButon(
                yazi: sikayetEttiMi(hedefIlan, _ilan.id) ? 'Şikâyet edildi' : 'İlanı şikâyet et',
                ikon: Icons.flag_outlined,
                tiklandi: () async {
                  await sikayetPenceresiGoster(
                    context,
                    hedefTuru: hedefIlan,
                    hedefId: _ilan.id,
                    baslik: 'İlanı şikâyet et',
                  );
                  if (mounted) setState(() {});
                },
              ),
            ],
            if (admin && _ilan.durum != ilanKaldirildi) ...[
              if (_ilan.durum == ilanIncelemede) ...[
                AnaButon(
                  yazi: 'Yeniden yayına al',
                  tiklandi: () => setState(() {
                    islemYap(context, () => ilaniIncelemedenCikar(_ilan),
                        basariMesaji: 'İlan yeniden yayında');
                  }),
                ),
                const SizedBox(height: Olculer.boslukM),
              ],
              IkincilButon(
                yazi: 'İlanı kaldır (yönetim)',
                ikon: Icons.delete_outline,
                tiklandi: () => _kaldir(admin: true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
