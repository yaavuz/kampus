import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/gonderi_islemleri.dart';
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../modul_j_gonderiler/sikayet_verileri.dart';
import '../modul_l_gruplar/grup_detay_ekrani.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'ders_ilani_formu_ekrani.dart';
import 'ders_verileri.dart';

// MODÜL N — DERS ARKADAŞI İLANI DETAYI
// Ziyaretçi: katılma isteği gönderir / geri çeker, şikâyet eder.
// Katılımcı: grubu açar, ilandan ayrılır. Sahip: istekleri yanıtlar, çalışma grubu kurar,
// düzenler, kapatır. Akademik bilgi ve katılımcı adları gizlilik kurallarına göre gösterilir.
class DersIlaniDetayEkrani extends StatefulWidget {
  final DersIlani ilan;

  const DersIlaniDetayEkrani({super.key, required this.ilan});

  @override
  State<DersIlaniDetayEkrani> createState() => _DersIlaniDetayEkraniState();
}

class _DersIlaniDetayEkraniState extends State<DersIlaniDetayEkrani> {
  DersIlani get _ilan => widget.ilan;

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  void _islem(void Function() islem, String mesaj) {
    setState(() => islemYap(context, islem, basariMesaji: mesaj));
  }

  Future<void> _istekGonder() async {
    String? mesaj = await metinSor(
      context,
      baslik: 'Katılma isteği',
      aciklama: 'İstersen ilan sahibine kısa bir not ekle.',
      etiket: 'Not (isteğe bağlı)',
      ipucu: 'Örn. Ben de vizeye hazırlanıyorum',
      onayYazisi: 'İsteği gönder',
    );
    if (mesaj == null || !mounted) return;
    _islem(() => katilmaIstegiGonder(_ilan, mesaj: mesaj), 'İsteğin ilan sahibine iletildi');
  }

  Future<void> _kapat() async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'İlan kapatılsın mı?',
      aciklama:
          'İlan listeden kalkar, bekleyen istekler düşer. Katılımcılar ilanı görmeye devam eder.',
      onayYazisi: 'İlanı kapat',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    _islem(() => dersIlaniniKapat(_ilan), 'İlan kapatıldı');
  }

  void _grupKur() {
    _islem(() => calismaGrubuOlustur(_ilan), 'Çalışma grubu kuruldu, katılımcılar davet edildi');
  }

  Widget _istekSatiri(DersIstegi istek) {
    Kullanici? kisi = kullanicilar.where((k) => k.eposta == istek.eposta).firstOrNull;
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kisi?.adSoyad ?? 'Bir öğrenci', style: YaziStilleri.kartBasligi),
          if (istek.mesaj.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(istek.mesaj, style: YaziStilleri.bilgi),
          ],
          const SizedBox(height: Olculer.boslukS),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => _islem(
                  () => katilmaIsteginiSonuclandir(_ilan, istek.eposta, true),
                  'İstek kabul edildi',
                ),
                child: const Text('Kabul et'),
              ),
              TextButton(
                onPressed: () => _islem(
                  () => katilmaIsteginiSonuclandir(_ilan, istek.eposta, false),
                  'İstek reddedildi',
                ),
                style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                child: const Text('Reddet'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    bool sahip = dersIlaniSahibiMi(_ilan);
    bool katilimci = !sahip && dersIlanindaMi(_ilan);
    bool admin = ben?.rol == rolAdmin;
    bool akademik = dersAkademikBilgisiGorunurMu(_ilan);
    List<String>? adlar = dersKatilimciAdlari(_ilan);
    Kullanici? sahibi = dersIlaniSahibi(_ilan);
    bool profilAcik = dersSahibiProfiliAcilirMi(_ilan);
    Grup? grup = _ilan.grupNo == null ? null : grupBul(_ilan.grupNo!);
    bool grupGorunur = grup != null && grup.aktif && (sahip || katilimci || admin);
    String universite =
        universiteler.where((u) => u.id == _ilan.universiteId).firstOrNull?.ad ?? 'Üniversite';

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
            Text(_ilan.dersKodu, style: YaziStilleri.bilgi),
            Text(_ilan.dersAdi, style: YaziStilleri.sayfaBasligi),
            if (!_ilan.aktif) ...[
              const SizedBox(height: Olculer.boslukS),
              DurumRozeti(yazi: 'Kapandı', renk: Renkler.yaziGrisi),
            ],
            const SizedBox(height: Olculer.boslukM),
            BilgiSatiri(ikon: Icons.account_balance_outlined, yazi: universite),
            if (akademik) ...[
              BilgiSatiri(ikon: Icons.apartment_outlined, yazi: _ilan.fakulte),
              BilgiSatiri(ikon: Icons.school_outlined, yazi: '${_ilan.bolum} · ${_ilan.sinif}'),
            ] else
              const BilgiSatiri(
                ikon: Icons.lock_outline,
                yazi: 'İlan sahibi fakülte, bölüm ve sınıf bilgisini gizliyor',
              ),
            BilgiSatiri(
              ikon: _ilan.calismaTercihi == tercihCevrimIci
                  ? Icons.videocam_outlined
                  : Icons.groups_outlined,
              yazi: 'Çalışma tercihi: ${_ilan.calismaTercihi}',
            ),
            BilgiSatiri(
              ikon: Icons.people_outline,
              yazi: '${_ilan.kisiSayisi}/${_ilan.kontenjan} kişi${_ilan.dolu ? ' (dolu)' : ''}',
            ),
            if (_ilan.aciklama.isNotEmpty) ...[
              const BolumBasligi(yazi: 'Açıklama'),
              Text(_ilan.aciklama, style: YaziStilleri.metin),
            ],
            const BolumBasligi(yazi: 'İlan sahibi'),
            if (sahibi != null)
              Kart(
                tiklandi: profilAcik && !sahip
                    ? () => _ac(KisiProfiliEkrani(eposta: sahibi.eposta))
                    : null,
                child: Row(
                  children: [
                    YuvarlakFotograf(
                      yol: sahibi.fotograf,
                      boyut: 40,
                      yedek: CircleAvatar(
                        backgroundColor: Renkler.avatarTonu(sahibi.adSoyad),
                        foregroundColor: Colors.white,
                        child: Text(basHarfler(sahibi.adSoyad)),
                      ),
                    ),
                    const SizedBox(width: Olculer.boslukM),
                    Expanded(
                      child: Text(sahip ? '${sahibi.adSoyad} (sen)' : sahibi.adSoyad,
                          style: YaziStilleri.kartBasligi),
                    ),
                    if (profilAcik && !sahip) const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            if (adlar != null) ...[
              const BolumBasligi(yazi: 'Katılımcılar'),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [for (String ad in adlar) Chip(label: Text(ad))],
              ),
            ],
            if (sahip && _ilan.istekler.isNotEmpty) ...[
              BolumBasligi(yazi: 'Katılma istekleri (${_ilan.istekler.length})'),
              for (DersIstegi istek in List.of(_ilan.istekler)) _istekSatiri(istek),
            ],
            const SizedBox(height: Olculer.boslukXl),
            if (grupGorunur) ...[
              AnaButon(
                  yazi: 'Çalışma grubunu aç', tiklandi: () => _ac(GrupDetayEkrani(grup: grup))),
              const SizedBox(height: Olculer.boslukM),
            ],
            if (sahip && _ilan.aktif) ...[
              if (!grupGorunur) ...[
                AnaButon(yazi: 'Çalışma grubu oluştur', tiklandi: _grupKur),
                const SizedBox(height: Olculer.boslukM),
              ],
              IkincilButon(
                yazi: 'İlanı düzenle',
                ikon: Icons.edit_outlined,
                tiklandi: () => _ac(DersIlaniFormuEkrani(ilan: _ilan)),
              ),
              const SizedBox(height: Olculer.boslukM),
              IkincilButon(yazi: 'İlanı kapat', ikon: Icons.close, tiklandi: _kapat),
            ],
            if (katilimci)
              IkincilButon(
                yazi: 'İlandan ayrıl',
                ikon: Icons.logout,
                tiklandi: () => _islem(() => dersIlanindanAyril(_ilan), 'İlandan ayrıldın'),
              ),
            if (!sahip && !katilimci && !admin) ...[
              if (bekleyenDersIstegi(_ilan) != null)
                IkincilButon(
                  yazi: 'İsteği geri çek',
                  ikon: Icons.undo,
                  tiklandi: () =>
                      _islem(() => katilmaIsteginiGeriCek(_ilan), 'İsteğin geri çekildi'),
                )
              else if (_ilan.aktif && !_ilan.dolu)
                AnaButon(yazi: 'Katılma isteği gönder', tiklandi: _istekGonder),
              const SizedBox(height: Olculer.boslukM),
              IkincilButon(
                yazi:
                    sikayetEttiMi(hedefDersIlani, _ilan.id) ? 'Şikâyet edildi' : 'İlanı şikâyet et',
                ikon: Icons.flag_outlined,
                tiklandi: () async {
                  await sikayetPenceresiGoster(
                    context,
                    hedefTuru: hedefDersIlani,
                    hedefId: _ilan.id,
                    baslik: 'İlanı şikâyet et',
                  );
                  if (mounted) setState(() {});
                },
              ),
            ],
            if (admin && _ilan.aktif)
              IkincilButon(yazi: 'İlanı kapat (yönetim)', ikon: Icons.close, tiklandi: _kapat),
          ],
        ),
      ),
    );
  }
}
