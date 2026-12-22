import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import '../modul_b_etkinlikler/etkinlik_olustur_ekrani.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_d_duyurular/duyuru_detay_ekrani.dart';
import '../modul_d_duyurular/duyuru_olustur_ekrani.dart';
import '../modul_d_duyurular/duyuru_verileri.dart';
import '../modul_d_duyurular/icerik_yonetimi.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'basvuru_degerlendirme_ekrani.dart';
import 'ekip_duzenleme.dart';
import 'kulup_istatistik_ekrani.dart';
import 'kulup_profili_ekrani.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';
import 'uye_yonetimi_ekrani.dart';
import 'yonetim_bilesenleri.dart';

// EKRAN 4c — KULÜBÜ YÖNET (Modül A)
// Kulüp başkanı ve yönetim ekibinin paneli. Her bölüm kişinin BU kulüpteki
// yetkisine göre görünür; yetkisi olmayan bölüm hiç gösterilmez.
class KulupYonetimEkrani extends StatefulWidget {
  final Kulup kulup;

  const KulupYonetimEkrani({super.key, required this.kulup});

  @override
  State<KulupYonetimEkrani> createState() => _KulupYonetimEkraniState();
}

class _KulupYonetimEkraniState extends State<KulupYonetimEkrani> {
  Kulup get _kulup => widget.kulup;

  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    setState(() {}); // dönünce sayılar ve işlem geçmişi güncellensin
  }

  // Kulübün yaklaşan etkinlikleri (onay bekleyenler dahil) ve en fazla 3 geçmiş etkinlik
  List<Etkinlik> get _kulubunEtkinlikleri {
    List<Etkinlik> liste = etkinlikler
        .where((e) => !e.kisiEtkinligi && e.duzenleyen == _kulup.ad)
        .toList()
      ..sort((a, b) => b.tarih.compareTo(a.tarih));
    List<Etkinlik> yaklasan = liste.where((e) => yaklasanMi(e, bugun)).toList().reversed.toList();
    return [...yaklasan, ...liste.where((e) => !yaklasanMi(e, bugun)).take(3)];
  }

  // Kulübün askıda olmayan üyelerine toplu bildirim (günlük sınır icerik_yonetimi.dart'ta)
  Future<void> _topluBildirim() async {
    String? mesaj = await metinSor(
      context,
      baslik: 'Üyelere bildirim gönder',
      aciklama: '${_kulup.ad} üyelerine uygulama içi bildirim olarak gider.',
      etiket: 'Mesaj',
      ipucu: 'Örn. Bu haftaki toplantı Amfi 3\'te',
      onayYazisi: 'Gönder',
      enAz: 10,
      satir: 3,
    );
    if (mesaj == null || !mounted) return;
    int sayi = 0;
    if (islemYap(context, () => sayi = topluBildirimGonder(_kulup, mesaj))) {
      mesajGoster(context, 'Bildirim $sayi üyeye gönderildi');
      setState(() {});
    }
  }

  Widget _duyuruSatiri(Duyuru duyuru) {
    return GrupSatiri(
      ikon: duyuru.anket != null ? Icons.poll_outlined : Icons.article_outlined,
      baslik: duyuru.baslik,
      aciklama:
          '${duyuruGecerliMi(duyuru) ? '' : 'Süresi doldu · '}${duyuru.tarih} · ${duyuru.gorunurYorumlar.length} yorum'
          '${duyuru.anket != null ? ' · ${duyuru.anket!.toplamOy} oy' : ''}',
      tiklandi: () => _ekranAc(DuyuruDetayEkrani(duyuru: duyuru)),
    );
  }

  int get _bekleyenBasvuru => basvurular
      .where((basvuru) => basvuru.kulupAdi == _kulup.ad && basvuru.durum == durumBeklemede)
      .length;

  Future<void> _ekipDuzenle({KulupYonetici? mevcut}) async {
    bool degisti = await ekipUyesiDuzenle(context, _kulup, mevcut: mevcut);
    if (degisti && mounted) setState(() {});
  }

  // Başkanlık devri: başkan yeni başkanı önerir, karar üniversite yönetimindedir
  Future<void> _baskanlikDevri() async {
    List<Kullanici> adaylar = [
      for (Kullanici kisi in kayitliUyeler(_kulup))
        if (kisi.rol != rolAdmin &&
            !kulupBaskaniMi(_kulup, kisi) &&
            !uyeBilgisi(_kulup, kisi.adSoyad).askida)
          kisi,
    ];
    String? secili;
    TextEditingController gerekce = TextEditingController();
    String? hata;
    await altPencere<void>(
      context,
      baslik: 'Başkanlık devri talebi',
      aciklama: 'Başkanlık doğrudan devredilemez. Talebin üniversite yönetimine gider; '
          'onaylanana kadar başkan sensin.',
      icerik: (pencere, yenile) {
        Future<void> gonder() async {
          if (secili == null) {
            yenile(() => hata = 'Yeni başkanı seç');
            return;
          }
          Kullanici aday = kullaniciBul(secili!)!;
          bool onay = await onayPenceresiGoster(
            pencere,
            baslik: 'Talep gönderilsin mi?',
            aciklama: '${aday.adSoyad} yeni başkan olarak önerilecek. Onaylanırsa bütün '
                'yönetim yetkilerin ona geçer ve sen üye olarak kalırsın.',
            onayYazisi: 'Talebi gönder',
          );
          if (!onay || !pencere.mounted) return;
          try {
            baskanlikDevriTalebi(_kulup, aday.eposta, gerekce.text);
          } on YetkiHatasi catch (h) {
            yenile(() => hata = h.mesaj);
            return;
          }
          Navigator.pop(pencere);
          if (mounted) mesajGoster(context, 'Talep üniversite onayına gönderildi');
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Yeni başkan', style: YaziStilleri.etiket),
            const SizedBox(height: Olculer.boslukS),
            if (adaylar.isEmpty)
              const BilgiKutusu(
                ikon: Icons.person_search_outlined,
                baslik: 'Uygun üye yok',
                aciklama: 'Yeni başkan, kulübün hesabı olan ve askıda olmayan bir üyesi olmalı.',
              ),
            for (Kullanici aday in adaylar)
              Kart(
                disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
                icBosluk: const EdgeInsets.symmetric(horizontal: Olculer.boslukM, vertical: 10),
                tiklandi: () => yenile(() => secili = aday.eposta),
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
                    Icon(
                      secili == aday.eposta ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: Renkler.petrolYazi,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: Olculer.boslukL),
            GirisAlani(
              etiket: 'Gerekçe',
              ipucu: 'Örn. Mezun oluyorum, kulübü Elif devralacak',
              ikon: Icons.edit_note,
              kontrolcu: gerekce,
              satirSayisi: 3,
              klavyeTipi: TextInputType.multiline,
            ),
            if (hata != null) ...[
              const SizedBox(height: Olculer.boslukM),
              UyariKutusu(baslik: 'Gönderilemedi', aciklama: hata!),
            ],
            const SizedBox(height: Olculer.boslukXl),
            AnaButon(yazi: 'Devam et', tiklandi: gonder),
          ],
        );
      },
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Yönetici değilse panel açılmaz (bağlantıyla doğrudan açılsa bile)
    if (!kulupYoneticisiMi(_kulup)) {
      return const YetkisizEkran(
        baslik: 'Bu kulübü yönetme yetkin yok',
        aciklama: 'Kulüp paneli yalnızca başkana ve yönetim ekibine açıktır.',
      );
    }

    Set<String> yetkilerim = kulupYetkileri(_kulup);
    bool baskan = kulupBaskaniMi(_kulup);
    bool ekibiYonetir = yetkilerim.contains(yetkiEkipYonet);
    BaskanlikTalebi? talep = bekleyenBaskanlikTalebi(_kulup);

    bool basvuruYetkisi = yetkilerim.contains(yetkiUyeBasvuruOnayla);
    List<Widget> icerik = [
      if (yetkilerim.contains(yetkiDuyuruYayimla))
        GrupSatiri(
          ikon: Icons.campaign_outlined,
          baslik: 'Duyuru yayımla',
          aciklama: 'İsteğe bağlı anketle',
          tiklandi: () => _ekranAc(DuyuruOlusturEkrani(kulup: _kulup)),
        ),
      if (yetkilerim.contains(yetkiBildirimGonder))
        GrupSatiri(
          ikon: Icons.notifications_active_outlined,
          baslik: 'Üyelere bildirim gönder',
          aciklama: 'Bugün ${bugunkuTopluBildirimSayisi(_kulup)}/'
              '$gunlukTopluBildirimSiniri gönderildi',
          tiklandi: _topluBildirim,
        ),
      if (yetkilerim.contains(yetkiDuyuruYayimla) ||
          yetkilerim.contains(yetkiGonderiYonet) ||
          yetkilerim.contains(yetkiYorumDenetle) ||
          yetkilerim.contains(yetkiBildirimGonder))
        for (Duyuru duyuru in kulubunDuyurulari(_kulup).take(3)) _duyuruSatiri(duyuru),
    ];
    List<Widget> etkinlikSatirlari = [
      if (etkinligiYonetebilirMi(_kulup.ad)) ...[
        if (yetkilerim.contains(yetkiEtkinlikYonet))
          GrupSatiri(
            ikon: Icons.add_circle_outline,
            baslik: 'Yeni etkinlik talebi',
            aciklama: 'Üniversite onayından sonra yayımlanır',
            tiklandi: () => _ekranAc(EtkinlikOlusturEkrani(kulup: _kulup)),
          ),
        for (Etkinlik etkinlik in _kulubunEtkinlikleri) _etkinlikSatiri(etkinlik),
      ],
      if (yetkilerim.contains(yetkiIstatistikGor))
        GrupSatiri(
          ikon: Icons.insights_outlined,
          baslik: 'Kulüp istatistikleri',
          aciklama: 'Üyelik, etkinlik ve içerik özetleri',
          tiklandi: () => _ekranAc(KulupIstatistikEkrani(kulup: _kulup)),
        ),
    ];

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
            FormUstBasligi(baslik: 'Kulübü yönet', aciklama: _kulup.ad),
            const SizedBox(height: Olculer.boslukL),
            _gorevKarti(baskan, yetkilerim),
            Row(
              children: [
                if (basvuruYetkisi) ...[
                  Expanded(child: _sayiKutusu(_bekleyenBasvuru, 'bekleyen başvuru')),
                  const SizedBox(width: Olculer.boslukM),
                ],
                Expanded(child: _sayiKutusu(_kulup.uyeSayisi, 'üye')),
              ],
            ),
            const BolumBasligi(yazi: 'Üyelik'),
            SatirGrubu(
              satirlar: [
                GrupSatiri(
                  ikon: Icons.people_outline,
                  baslik: 'Üyeler',
                  aciklama: '${_kulup.uyeler.length} kayıtlı üye',
                  tiklandi: () => _ekranAc(UyeYonetimiEkrani(kulup: _kulup)),
                ),
                if (basvuruYetkisi)
                  GrupSatiri(
                    ikon: Icons.how_to_reg_outlined,
                    baslik: 'Üyelik başvuruları',
                    aciklama: _bekleyenBasvuru == 0
                        ? 'Bekleyen başvuru yok'
                        : '$_bekleyenBasvuru başvuru seni bekliyor',
                    tiklandi: () => _ekranAc(BasvuruDegerlendirmeEkrani(kulup: _kulup)),
                  ),
                if (yetkilerim.contains(yetkiKulupProfiliYonet))
                  GrupSatiri(
                    ikon: Icons.storefront_outlined,
                    baslik: 'Kulüp profili',
                    aciklama: _kulup.uyelikAcik
                        ? (_kulup.otomatikOnay
                            ? 'Alım açık · otomatik onay'
                            : 'Alım açık · elle onay')
                        : 'Üye alımı kapalı',
                    tiklandi: () => _ekranAc(KulupProfiliEkrani(kulup: _kulup)),
                  ),
              ],
            ),
            if (icerik.isNotEmpty) ...[
              const BolumBasligi(yazi: 'İçerik ve duyurular'),
              SatirGrubu(satirlar: icerik),
            ],
            if (etkinlikSatirlari.isNotEmpty) ...[
              const BolumBasligi(yazi: 'Etkinlikler ve istatistik'),
              SatirGrubu(satirlar: etkinlikSatirlari),
            ],
            const BolumBasligi(yazi: 'Yönetim ekibi'),
            SatirGrubu(
              satirlar: [
                _ekipSatiri(_kulup.baskanEposta, 'Kulüp başkanı', tumYetkiler.length),
                for (KulupYonetici yonetici in _kulup.yonetimEkibi)
                  _ekipSatiri(
                    yonetici.eposta,
                    yonetici.gorev,
                    yonetici.yetkiler.length,
                    tiklandi: ekibiYonetir ? () => _ekipDuzenle(mevcut: yonetici) : null,
                  ),
              ],
            ),
            if (ekibiYonetir) ...[
              const SizedBox(height: Olculer.boslukXs),
              IkincilButon(
                yazi: 'Yönetici ekle',
                ikon: Icons.person_add_alt_1_outlined,
                tiklandi: () => _ekipDuzenle(),
              ),
            ],
            if (baskan) ...[
              const BolumBasligi(yazi: 'Başkanlık'),
              if (talep != null)
                BilgiKutusu(
                  ikon: Icons.hourglass_top_outlined,
                  baslik: 'Devir talebi onay bekliyor',
                  aciklama: '${kullaniciBul(talep.yeniBaskanEposta)?.adSoyad ?? ''} önerildi. '
                      'Üniversite yönetimi karar verince bildirim alacaksın.',
                )
              else
                ProfilSatiri(
                  ikon: Icons.swap_horiz,
                  baslik: 'Başkanlık devri talebi',
                  aciklama: 'Üniversite onayıyla yapılır',
                  tiklandi: _baskanlikDevri,
                ),
            ],
            if (islemGecmisiniGorebilirMi(_kulup)) ...[
              const BolumBasligi(yazi: 'İşlem geçmişi'),
              ..._islemGecmisi(),
            ],
          ],
        ),
      ),
    );
  }

  // Kişinin görevi ve sahip olduğu yetkiler
  Widget _gorevKarti(bool baskan, Set<String> yetkilerim) {
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  kulupGorevi(_kulup) ?? '',
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 16),
                ),
              ),
              TurEtiketi(
                yazi: baskan ? 'Tam yetki' : '${yetkilerim.length} yetki',
                ikon: Icons.verified_user_outlined,
                zemin: Renkler.petrol,
                yaziRengi: Colors.white,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            baskan
                ? 'Kulübünde bütün yönetim yetkilerine sahipsin. Başkanlık devredilemez; '
                    'değişiklik üniversite onayıyla yapılır.'
                : 'Yalnızca başkanın sana verdiği yetkilerle işlem yapabilirsin.',
            style: YaziStilleri.bilgi,
          ),
          if (!baskan) ...[
            const SizedBox(height: Olculer.boslukM),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (String yetki in tumYetkiler)
                  if (yetkilerim.contains(yetki))
                    TurEtiketi(yazi: yetkiAdlari[yetki]!, ikon: Icons.check),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // Ekip listesindeki bir kişi: baş harf + ad + görev + yetki sayısı
  // Dokunulabiliyorsa (başkan) görev ve yetkiler düzenlenir
  Widget _ekipSatiri(
    String? eposta,
    String gorev,
    int yetkiSayisi, {
    void Function()? tiklandi,
  }) {
    Kullanici? kisi = eposta == null ? null : kullaniciBul(eposta);
    String ad = kisi?.adSoyad ?? 'Atanmamış';
    bool ben = eposta != null && eposta == aktifKullanici?.eposta;
    return GrupSatiri(
      sol: KisiAvatari(ad: ad, boyut: 38),
      baslik: ben ? '$ad (sen)' : ad,
      aciklama: gorev,
      sag: TurEtiketi(yazi: '$yetkiSayisi yetki'),
      tiklandi: tiklandi,
    );
  }

  Widget _sayiKutusu(int sayi, String etiket) {
    return Semantics(
      label: '$sayi $etiket',
      excludeSemantics: true,
      child: Kart(
        disBosluk: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$sayi', style: YaziStilleri.sayfaBasligi),
            Text(etiket, style: YaziStilleri.yardimci),
          ],
        ),
      ),
    );
  }

  // Son 20 işlem: kim, ne yaptı, ne zaman; yetkisiz denemeler kırmızı
  List<Widget> _islemGecmisi() {
    List<IslemKaydi> kayitlar = kulupIslemGecmisi(_kulup);
    if (kayitlar.isEmpty) {
      return const [
        BosDurum(
          ikon: Icons.history,
          baslik: 'Henüz kayıtlı işlem yok',
          aciklama: 'Başvuru kararları, ekip ve yetki değişiklikleri burada listelenir.',
          veri: ['kulupler'],
        ),
      ];
    }
    return [
      for (IslemKaydi kayit in kayitlar.take(20))
        Kart(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                kayit.yetkisiz ? Icons.gpp_bad_outlined : Icons.history,
                size: 20,
                color: kayit.yetkisiz ? Renkler.kirmiziYazi : Renkler.siyah,
              ),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kayit.islem,
                      style: YaziStilleri.kartBasligi.copyWith(
                        fontSize: 14,
                        color: kayit.yetkisiz ? Renkler.kirmiziYazi : Renkler.siyah,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(kayit.ayrinti, style: YaziStilleri.yardimci),
                    const SizedBox(height: 4),
                    Text(
                      '${kayit.yapanAd} · ${tarihYazisi(kayit.tarih)} ${saatYazisi(kayit.tarih)}',
                      style: YaziStilleri.bilgi,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  // Panelde kulübün bir etkinliği: ad, tarih ve durum; dokununca detay açılır
  Widget _etkinlikSatiri(Etkinlik etkinlik) {
    String? durum = etkinlikDurumYazisi(etkinlik);
    if (durum == null && etkinlik.bekleyenDegisiklik != null) durum = 'Değişiklik onayda';
    if (durum == null && !yaklasanMi(etkinlik, bugun)) durum = 'Tamamlandı';
    bool olumsuz = etkinlik.iptalEdildi || etkinlik.onayDurumu == etkinlikReddedildi;
    return GrupSatiri(
      ikon: etkinlik.ikon,
      baslik: etkinlik.ad,
      aciklama: '${tarihYazisi(etkinlik.tarih)} · ${etkinlik.katilimciSayisi}/'
          '${etkinlik.kontenjan} kişi',
      sag: durum == null
          ? null
          : TurEtiketi(
              yazi: durum,
              zemin: olumsuz ? DurumRenkleri.hataZemini : Renkler.zemin,
              yaziRengi: olumsuz ? DurumRenkleri.hataYazisi : Renkler.siyah,
            ),
      tiklandi: () => _ekranAc(EtkinlikDetayEkrani(etkinlik: etkinlik)),
    );
  }
}
