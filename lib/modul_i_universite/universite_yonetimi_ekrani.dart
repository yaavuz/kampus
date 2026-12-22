import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'universite_dogrulama.dart';
import 'universite_talepleri.dart';
import 'universite_verileri.dart';

// EKRAN 13a — ÜNİVERSİTELER (Modül I, admin)
// Duyurular → Yönetim → Üniversiteler. Doğrulamada kabul edilen üniversiteler ve
// alan adları, doğrulanmış öğrenciler ve yapılan işlemlerin kaydı.
// Yetki ekranda değil iş kurallarında (universite_dogrulama.dart) denetlenir.
class UniversiteYonetimiEkrani extends StatefulWidget {
  const UniversiteYonetimiEkrani({super.key});

  @override
  State<UniversiteYonetimiEkrani> createState() => _UniversiteYonetimiEkraniState();
}

class _UniversiteYonetimiEkraniState extends State<UniversiteYonetimiEkrani> {
  Future<void> _formAc([Universite? universite]) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => UniversiteFormuEkrani(universite: universite)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _dogrulamayiGeriAl(Kullanici ogrenci) async {
    String? gerekce = await metinSor(
      context,
      baslik: 'Doğrulama geri alınsın mı?',
      aciklama: '${ogrenci.adSoyad} "Doğrulanmış öğrenci" rozetini kaybeder ve tekrar '
          'doğrulama yapması gerekir.',
      etiket: 'Gerekçe',
      ipucu: 'Ör. mezun oldu, yanlış üniversite',
      onayYazisi: 'Geri al',
      enAz: 5,
      tehlikeli: true,
    );
    if (gerekce == null || !mounted) return;
    islemYap(
      context,
      () => dogrulamayiGeriAl(ogrenci, gerekce),
      basariMesaji: '${ogrenci.adSoyad} için doğrulama geri alındı',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!adminMi()) {
      return const YetkisizEkran(
        baslik: 'Bu bölüme erişimin yok',
        aciklama: 'Üniversiteleri yalnızca üniversite yönetimi düzenleyebilir.',
      );
    }
    List<Kullanici> dogrulananlar = [
      for (Universite universite in universiteler) ...dogrulanmisOgrenciler(universite),
    ];
    List<IslemKaydi> kayitlar = alanIslemGecmisi(alanUniversiteYonetimi).take(8).toList();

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
              baslik: 'Üniversiteler',
              aciklama: 'Doğrulamada yalnızca buradaki aktif alan adları kabul edilir.',
            ),
            const SizedBox(height: Olculer.boslukL),
            AnaButon(yazi: 'Üniversite ekle', tiklandi: () => _formAc()),
            if (bekleyenDogrulamaTalepleri().isNotEmpty) ...[
              BolumBasligi(
                  yazi: 'Doğrulama talepleri', sagYazi: '${bekleyenDogrulamaTalepleri().length}'),
              for (DogrulamaTalebi talep in bekleyenDogrulamaTalepleri()) _talepKarti(talep),
            ],
            BolumBasligi(yazi: 'Kayıtlı üniversiteler', sagYazi: '${universiteler.length}'),
            for (Universite universite in universiteler) _universiteKarti(universite),
            BolumBasligi(yazi: 'Doğrulanmış öğrenciler', sagYazi: '${dogrulananlar.length}'),
            if (dogrulananlar.isEmpty)
              BosYazi('Henüz doğrulanmış öğrenci yok',
                  veri: const ['dogrulamalar'], stil: YaziStilleri.bilgi),
            for (Kullanici ogrenci in dogrulananlar) _ogrenciSatiri(ogrenci),
            const BolumBasligi(yazi: 'Son işlemler'),
            if (kayitlar.isEmpty)
              BosYazi('Henüz kayıt yok',
                  veri: const ['yonetimKayitlari'], stil: YaziStilleri.bilgi),
            for (IslemKaydi kayit in kayitlar) _kayitSatiri(kayit),
          ],
        ),
      ),
    );
  }

  Future<void> _talebiReddet(DogrulamaTalebi talep) async {
    String? neden = await metinSor(
      context,
      baslik: 'Talep reddedilsin mi?',
      aciklama: 'Gerekçe ${talep.adSoyad} adlı kişiye gösterilir.',
      etiket: 'Gerekçe',
      ipucu: 'Ör. bu adres sana ait görünmüyor',
      onayYazisi: 'Reddet',
      enAz: 5,
      tehlikeli: true,
    );
    if (neden == null || !mounted) return;
    islemYap(context, () => dogrulamaTalebiniSonuclandir(talep, false, neden: neden),
        basariMesaji: 'Talep reddedildi');
    setState(() {});
  }

  Widget _talepKarti(DogrulamaTalebi talep) {
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(talep.adSoyad, style: YaziStilleri.kartBasligi.copyWith(fontSize: 15)),
          Text(universiteBul(talep.universiteId)?.ad ?? '-', style: YaziStilleri.bilgi),
          Text(talep.universiteEpostasi, style: YaziStilleri.bilgi),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _talebiReddet(talep),
                style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                child: const Text('Reddet'),
              ),
              TextButton(
                onPressed: () {
                  islemYap(context, () => dogrulamaTalebiniSonuclandir(talep, true),
                      basariMesaji: '${talep.adSoyad} doğrulandı');
                  setState(() {});
                },
                child: const Text('Onayla'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _universiteKarti(Universite universite) {
    int ogrenciSayisi = dogrulanmisOgrenciler(universite).length;
    return Kart(
      tiklandi: () => _formAc(universite),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  universite.ad,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                ),
              ),
              const SizedBox(width: Olculer.boslukS),
              TurEtiketi(
                yazi: universite.aktif ? 'Aktif' : 'Pasif',
                ikon: universite.aktif ? Icons.check_circle_outline : Icons.pause_circle_outline,
                zemin: Renkler.zemin,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            [
              if (universite.sehir.isNotEmpty) universite.sehir,
              '$ogrenciSayisi doğrulanmış öğrenci',
            ].join(' · '),
            style: YaziStilleri.bilgi,
          ),
          const SizedBox(height: Olculer.boslukS),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (String alan in universite.alanAdlari)
                TurEtiketi(yazi: '@$alan', zemin: Renkler.zemin),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ogrenciSatiri(Kullanici ogrenci) {
    return Kart(
      child: Row(
        children: [
          KisiAvatari(ad: ogrenci.adSoyad, boyut: 36),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ogrenci.adSoyad, style: YaziStilleri.kartBasligi.copyWith(fontSize: 14)),
                Text(
                  ogrenci.universiteEpostasi ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
                Text(
                  universiteBul(ogrenci.universiteId)?.ad ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Doğrulamayı geri al',
            icon: Icon(Icons.remove_moderator_outlined, color: Renkler.kirmiziYazi),
            onPressed: () => _dogrulamayiGeriAl(ogrenci),
          ),
        ],
      ),
    );
  }

  Widget _kayitSatiri(IslemKaydi kayit) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Olculer.boslukM),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            kayit.yetkisiz ? Icons.gpp_maybe_outlined : Icons.history,
            size: 18,
            color: kayit.yetkisiz ? Renkler.kirmiziYazi : Renkler.yaziGrisi,
          ),
          const SizedBox(width: Olculer.boslukS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kayit.islem, style: YaziStilleri.etiket),
                Text(kayit.ayrinti, style: YaziStilleri.bilgi),
                Text(
                  '${kayit.yapanAd} · ${tarihYazisi(kayit.tarih)} ${saatYazisi(kayit.tarih)}',
                  style: YaziStilleri.bilgi,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// EKRAN 13b — ÜNİVERSİTE EKLE / DÜZENLE (Modül I, admin)
class UniversiteFormuEkrani extends StatefulWidget {
  final Universite? universite; // null ise yeni üniversite

  const UniversiteFormuEkrani({super.key, this.universite});

  @override
  State<UniversiteFormuEkrani> createState() => _UniversiteFormuEkraniState();
}

class _UniversiteFormuEkraniState extends State<UniversiteFormuEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  late final _adKontrolcu = TextEditingController(text: widget.universite?.ad ?? '');
  late final _sehirKontrolcu = TextEditingController(text: widget.universite?.sehir ?? '');
  late final _alanKontrolcu =
      TextEditingController(text: widget.universite?.alanAdlari.join(', ') ?? '');
  late bool _aktif = widget.universite?.aktif ?? true;

  @override
  void dispose() {
    _adKontrolcu.dispose();
    _sehirKontrolcu.dispose();
    _alanKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _kaydet() async {
    if (!_formAnahtari.currentState!.validate()) return;
    Universite? universite = widget.universite;
    UniversiteBilgisi bilgi = UniversiteBilgisi(
      ad: _adKontrolcu.text,
      sehir: _sehirKontrolcu.text,
      alanAdlari: _alanKontrolcu.text,
    );

    // Pasife almak yeni doğrulamaları durdurur: önce onay
    if (universite != null && universite.aktif && !_aktif) {
      bool onay = await onayPenceresiGoster(
        context,
        baslik: 'Doğrulama durdurulsun mu?',
        aciklama: '${universite.ad} öğrencileri yeni doğrulama yapamaz. '
            'Daha önce doğrulananların rozeti kalır.',
        onayYazisi: 'Pasife al',
        tehlikeli: true,
      );
      if (!onay || !mounted) return;
    }
    if (!mounted) return;

    bool basarili = islemYap(context, () {
      if (universite == null) {
        universiteEkle(bilgi);
      } else {
        universiteyiDuzenle(universite, bilgi);
        universiteDurumunuDegistir(universite, _aktif);
      }
    }, basariMesaji: universite == null ? 'Üniversite eklendi' : 'Değişiklikler kaydedildi');
    if (basarili) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    bool yeni = widget.universite == null;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _formAnahtari,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Olculer.sayfaKenari,
              Olculer.boslukL,
              Olculer.sayfaKenari,
              Olculer.boslukXl,
            ),
            children: [
              FormUstBasligi(
                baslik: yeni ? 'Üniversite ekle' : 'Üniversiteyi düzenle',
                aciklama: 'Öğrenciler yalnızca bu alan adlarındaki e-postalarla doğrulanır.',
              ),
              const SizedBox(height: Olculer.boslukL),
              GirisAlani(
                etiket: 'Üniversite adı',
                kontrolcu: _adKontrolcu,
                ipucu: 'Ör. Kampüs360 Üniversitesi',
                ikon: Icons.account_balance_outlined,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukM),
              GirisAlani(
                etiket: 'Şehir',
                kontrolcu: _sehirKontrolcu,
                ipucu: 'Ör. Karabük',
                ikon: Icons.location_on_outlined,
              ),
              const SizedBox(height: Olculer.boslukM),
              GirisAlani(
                etiket: 'E-posta alan adları',
                kontrolcu: _alanKontrolcu,
                ipucu: 'ogr.universite.edu.tr, universite.edu.tr',
                ikon: Icons.alternate_email,
                klavyeTipi: TextInputType.url,
                satirSayisi: 2,
                dogrulayici: bosOlamaz,
              ),
              const SizedBox(height: Olculer.boslukS),
              Text(
                'Virgülle ayır. Alt alan adları otomatik kabul edilmez; '
                'örneğin "ogr." ile başlayanı ayrıca yaz. Gmail gibi genel servisler eklenemez.',
                style: YaziStilleri.bilgi,
              ),
              if (!yeni) ...[
                const SizedBox(height: Olculer.boslukL),
                AyarAnahtari(
                  ikon: Icons.verified_outlined,
                  baslik: 'Doğrulama kabul ediyor',
                  aciklama: _aktif ? 'Öğrenciler doğrulama yapabilir' : 'Yeni doğrulama durduruldu',
                  deger: _aktif,
                  degisti: (deger) => setState(() => _aktif = deger),
                ),
              ],
              const SizedBox(height: Olculer.boslukXl),
              AnaButon(yazi: yeni ? 'Ekle' : 'Kaydet', tiklandi: _kaydet),
            ],
          ),
        ),
      ),
    );
  }
}
