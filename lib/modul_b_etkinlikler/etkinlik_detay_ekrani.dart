import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_c_katilim/katilim_formu_ekrani.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_c_katilim/katilimci_listesi_ekrani.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/kampus_motifi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'etkinlik_olustur_ekrani.dart';
import 'etkinlik_sosyal.dart';
import 'etkinlik_verileri.dart';
import 'etkinlik_yonetimi.dart';

// EKRAN 6b — ETKİNLİK DETAYI (Modül B)
// Kapak fotoğrafı, bilgi kartı (tarih-saat, yer, düzenleyen, kontenjan),
// açıklama ve altta sabit duran "Katılacağım" butonu gösterilir. Katılan öğrenci girişte
// göstereceği katılım kodunu burada görür. Etkinliği düzenleyen kulübün
// yöneticileri yetkilerine göre "Etkinlik yönetimi" bölümünü görür.
class EtkinlikDetayEkrani extends StatefulWidget {
  final Etkinlik etkinlik; // hangi etkinliğin detayı gösterilecek
  final Object? heroEtiketi; // karttan gelirken fotoğraf kayarak büyür

  const EtkinlikDetayEkrani({super.key, required this.etkinlik, this.heroEtiketi});

  @override
  State<EtkinlikDetayEkrani> createState() => _EtkinlikDetayEkraniState();
}

class _EtkinlikDetayEkraniState extends State<EtkinlikDetayEkrani> {
  Etkinlik get _etkinlik => widget.etkinlik;

  // "Katılıyorum" butonu: Modül C'nin katılım formunu açar
  Future<void> _katiliyorumTiklandi() async {
    // Aynı etkinliğe ikinci kez katılım bildirilmesin
    if (katilimVarMi(_etkinlik, aktifKullanici!.eposta)) {
      mesajGoster(context, 'Bu etkinliğe zaten katılım bildirdin. Durumun Bildirimler sekmesinde.');
      return;
    }
    // Öğrenci etkinliğinde form yok: tek dokunuşla katılım (bilgiler profilden alınır)
    if (_etkinlik.kisiEtkinligi) {
      islemYap(
        context,
        () => setState(() => etkinligeKatil(_etkinlik)),
        basariMesaji:
            kontenjanDoluMu(_etkinlik) ? 'Yedek listeye yazıldın' : 'Katılımın kaydedildi',
      );
      return;
    }
    await _ac(KatilimFormuEkrani(etkinlik: _etkinlik));
  }

  Future<void> _vazgec() async {
    bool yedek = katilimBul(_etkinlik, aktifKullanici!.eposta)?.durum == durumYedek;
    bool emin = await onayPenceresiGoster(
      context,
      baslik: yedek ? 'Yedek listeden ayrılınsın mı?' : 'Katılımdan vazgeçilsin mi?',
      aciklama: yedek
          ? 'Sıranı kaybedersin; yeniden katılırsan listenin sonuna eklenirsin.'
          : 'Yerin boşalır; yedek listedeki ilk kişi katılımcı olur.',
      onayYazisi: yedek ? 'Listeden ayrıl' : 'Katılımı bırak',
      tehlikeli: true,
    );
    if (!emin || !mounted) return;
    islemYap(
      context,
      () => setState(() => katilimdanVazgec(_etkinlik)),
      basariMesaji: yedek ? 'Yedek listeden ayrıldın' : 'Katılımdan vazgeçtin',
    );
  }

  Future<void> _paylas() async {
    await altPencere<void>(
      context,
      baslik: 'Etkinliği paylaş',
      aciklama: 'Etkinliğin adı, zamanı ve yeri paylaşılır.',
      icerik: (pencere, yenile) => Column(
        children: [
          ProfilSatiri(
            ikon: Icons.dynamic_feed_outlined,
            baslik: 'Kampüs akışında paylaş',
            aciklama: 'Üniversitendekiler görür',
            tiklandi: () {
              Navigator.pop(pencere);
              islemYap(
                context,
                () => etkinligiAkistaPaylas(_etkinlik),
                basariMesaji: 'Etkinlik akışta paylaşıldı',
              );
            },
          ),
          ProfilSatiri(
            ikon: Icons.copy_outlined,
            baslik: 'Metni kopyala',
            aciklama: 'Başka bir yerde paylaşmak için',
            tiklandi: () async {
              await Clipboard.setData(ClipboardData(text: etkinlikPaylasimMetni(_etkinlik)));
              if (pencere.mounted) Navigator.pop(pencere);
              if (mounted) mesajGoster(context, 'Metin kopyalandı');
            },
          ),
        ],
      ),
    );
  }

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {}); // katılımcı sayısı / durum değişmiş olabilir
  }

  Future<void> _iptalEt() async {
    String? neden = await metinSor(
      context,
      baslik: 'Etkinlik iptal edilsin mi?',
      aciklama: 'Bu işlem geri alınamaz. Katılım bildirenlere neden ile birlikte bildirilir.',
      etiket: 'İptal nedeni',
      ipucu: 'Örn. Konuşmacı gelemiyor',
      onayYazisi: 'Etkinliği iptal et',
      satir: 2,
      enAz: 5,
      tehlikeli: true,
    );
    if (neden == null || !mounted) return;
    islemYap(
      context,
      () => setState(() => etkinligiIptalEt(_etkinlik, neden)),
      basariMesaji: 'Etkinlik iptal edildi',
    );
  }

  Future<void> _sonrasiPaylas() async {
    TextEditingController metin = TextEditingController(text: _etkinlik.sonrasiPaylasim ?? '');
    String? fotograf = _etkinlik.sonrasiFotograf;
    String? hata;
    await altPencere<void>(
      context,
      baslik: 'Etkinlik sonrası paylaşım',
      aciklama: 'Katılımcılar ve öğrenciler etkinlik sayfasında görür.',
      icerik: (pencere, yenile) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GirisAlani(
            etiket: 'Not',
            ipucu: 'Örn. Katılan herkese teşekkürler!',
            ikon: Icons.edit_note,
            kontrolcu: metin,
            satirSayisi: 3,
            klavyeTipi: TextInputType.multiline,
          ),
          const SizedBox(height: Olculer.boslukM),
          ProfilSatiri(
            ikon:
                fotograf == null ? Icons.add_photo_alternate_outlined : Icons.check_circle_outline,
            baslik: 'Fotoğraf',
            aciklama: fotograf == null ? 'İsteğe bağlı' : 'Değiştirmek için dokun',
            tiklandi: () async {
              String? secim = await fotografSec(pencere);
              if (secim != null && pencere.mounted) yenile(() => fotograf = secim);
            },
          ),
          FotografOnizleme(yol: fotograf),
          if (hata != null) ...[
            const SizedBox(height: Olculer.boslukM),
            UyariKutusu(baslik: 'Paylaşılamadı', aciklama: hata!),
          ],
          const SizedBox(height: Olculer.boslukXl),
          AnaButon(
            yazi: 'Paylaş',
            tiklandi: () {
              try {
                etkinlikSonrasiPaylas(_etkinlik, metin.text, fotograf: fotograf);
              } on YetkiHatasi catch (h) {
                yenile(() => hata = h.mesaj);
                return;
              }
              Navigator.pop(pencere);
              mesajGoster(context, 'Paylaşım yayımlandı');
            },
          ),
        ],
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Etkinlik etkinlik = _etkinlik; // kısa isimle kullanmak için
    bool gecmis = !yaklasanMi(etkinlik, bugun);
    Katilim? katilimim = katilimBul(etkinlik, aktifKullanici!.eposta);
    bool acik = katilimaAcikMi(etkinlik);

    // Ana butonun yazısı duruma göre değişir; katılım kapalıysa buton pasif
    String butonYazisi = 'Katılacağım';
    if (etkinlik.iptalEdildi) {
      butonYazisi = 'Etkinlik iptal edildi';
    } else if (!etkinlik.yayinda) {
      butonYazisi = 'Henüz yayımlanmadı';
    } else if (gecmis) {
      butonYazisi = 'Etkinlik sona erdi';
    } else if (katilimim?.durum == durumYedek) {
      butonYazisi = 'Yedek listedesin · ${katilimim!.yedekSirasi}. sıra';
    } else if (katilimim != null) {
      butonYazisi = 'Katılım bildirdin';
    } else if (kontenjanDoluMu(etkinlik) && !etkinlik.katilimOnayli) {
      butonYazisi = 'Yedek listeye katıl';
    }
    String? durum = etkinlikDurumYazisi(etkinlik);

    return Scaffold(
      // Katılım düğmesi kaydırmadan da görünür
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Renkler.zemin,
          border: Border(top: BorderSide(color: Renkler.gri)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Olculer.sayfaKenari,
              vertical: Olculer.boslukM,
            ),
            child: AnaButon(yazi: butonYazisi, tiklandi: acik ? _katiliyorumTiklandi : null),
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üstteki büyük fotoğraf alanı (ortak widget)
            DetayBasligi(
              ikon: etkinlik.ikon,
              arkaPlanRengi: etkinlik.renk,
              ikonRengi: etkinlik.ikonRengi,
              baslik: etkinlik.ad,
              etiket: durum != null
                  ? '${etkinlik.tur} · $durum'
                  : (gecmis ? '${etkinlik.tur} · Tamamlandı' : etkinlik.tur),
              etiketIkonu: etkinlikTurIkonu(etkinlik),
              gorsel: etkinlik.kapak,
              heroEtiketi: widget.heroEtiketi,
              sag: etkinlik.yayinda && !etkinlik.iptalEdildi
                  ? IconButton(
                      tooltip: 'Etkinliği paylaş',
                      onPressed: _paylas,
                      icon: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Renkler.petrol,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.ios_share, color: Colors.white, size: 18),
                      ),
                    )
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Olculer.sayfaKenari,
                Olculer.boslukXl,
                Olculer.sayfaKenari,
                Olculer.boslukXxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ..._durumKutusu(etkinlik),
                  DetayBilgiKarti(
                    bilgiler: [
                      DetayBilgi(
                        Icons.calendar_today_outlined,
                        'Tarih ve saat',
                        '${tarihYazisi(etkinlik.tarih)} · ${saatYazisi(etkinlik.tarih)}',
                      ),
                      DetayBilgi(Icons.place_outlined, 'Yer', etkinlik.yer),
                      DetayBilgi(Icons.groups_outlined, 'Düzenleyen', etkinlik.duzenleyen),
                    ],
                    alt: _kontenjan(etkinlik),
                  ),
                  const BolumBasligi(yazi: 'Hakkında'),
                  Text(
                    etkinlik.aciklama,
                    style: YaziStilleri.metin.copyWith(height: 1.5),
                  ),
                  if (etkinlik.sonrasiPaylasim != null) ..._sonrasiPaylasim(etkinlik),
                  ..._katilimcilar(etkinlik),
                  if (katilimim != null) ...[
                    const BolumBasligi(yazi: 'Katılımın'),
                    _katilimKarti(katilimim),
                    if (katilimim.durum != durumKatilimRet && acik && !katilimim.geldi)
                      IkincilButon(
                        yazi: katilimim.durum == durumYedek
                            ? 'Yedek listeden ayrıl'
                            : 'Katılımdan vazgeç',
                        tiklandi: _vazgec,
                      ),
                  ],
                  const BolumBasligi(yazi: 'Ayrıntılar'),
                  DetayBilgiKarti(
                    bilgiler: [
                      DetayBilgi(Icons.category_outlined, 'Kategori', etkinlik.kategori),
                      DetayBilgi(
                        Icons.school_outlined,
                        'Üniversite',
                        universiteBul(etkinlik.universiteId)?.ad ?? 'Kampüs360',
                      ),
                    ],
                  ),
                  // Yalnızca kulübün yetkili yöneticileri ya da öğrenci etkinliğini açan kişi görür
                  if (etkinligiYonetebilir(etkinlik)) ..._yonetim(etkinlik),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Onay / ret / iptal / bekleyen değişiklik bilgisi
  List<Widget> _durumKutusu(Etkinlik etkinlik) {
    BilgiKutusu? kutu;
    if (etkinlik.iptalEdildi) {
      kutu = BilgiKutusu(
        ikon: Icons.event_busy,
        baslik: 'Etkinlik iptal edildi',
        aciklama: etkinlik.iptalNedeni,
        uyari: true,
      );
    } else if (etkinlik.onayDurumu == etkinlikOnayBekliyor) {
      kutu = const BilgiKutusu(
        ikon: Icons.hourglass_top_outlined,
        baslik: 'Üniversite onayı bekleniyor',
        aciklama: 'Onaylanınca öğrencilere yayımlanır ve katılım açılır.',
      );
    } else if (etkinlik.onayDurumu == etkinlikReddedildi) {
      kutu = BilgiKutusu(
        ikon: Icons.cancel_outlined,
        baslik: 'Talep reddedildi',
        aciklama: '${etkinlik.redNedeni}\nDüzenleyip yeniden onaya gönderebilirsin.',
        uyari: true,
      );
    } else if (etkinlik.bekleyenDegisiklik != null && etkinligiYonetebilir(etkinlik)) {
      kutu = const BilgiKutusu(
        ikon: Icons.edit_calendar_outlined,
        baslik: 'Değişiklik onay bekliyor',
        aciklama: 'Onaylanana kadar öğrenciler şu anki bilgileri görür.',
      );
    }
    if (kutu == null) return const [];
    return [kutu, const SizedBox(height: Olculer.boslukL)];
  }

  // Öğrencinin kendi katılımı: durum ve girişte göstereceği kod
  Widget _katilimKarti(Katilim katilim) {
    String durum = switch (katilim.durum) {
      durumKatiliyor => katilim.geldi ? 'Girişin yapıldı' : 'Katılıyorsun',
      durumYedek => 'Yedek listede · ${katilim.yedekSirasi}. sıra',
      durumKatilimOnayBekliyor => 'Kulüp yönetiminin onayı bekleniyor',
      _ => 'Katılım başvurun reddedildi',
    };
    bool kodGoster = katilim.durum == durumKatiliyor && !_etkinlik.iptalEdildi;
    if (kodGoster) {
      return Padding(
        padding: const EdgeInsets.only(bottom: Olculer.kartArasi),
        child: EtkinlikBileti(
          durum: durum,
          baslik: _etkinlik.ad,
          zaman: '${tarihYazisi(_etkinlik.tarih)} · ${saatYazisi(_etkinlik.tarih)}',
          yer: _etkinlik.yer,
          kod: katilim.kod,
        ),
      );
    }
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(durum, style: YaziStilleri.kartBasligi),
          if (katilim.durum == durumYedek) ...[
            const SizedBox(height: Olculer.boslukXs),
            Text(
              'Sıra sana gelince katılımcı olursun ve bildirim alırsın.',
              style: YaziStilleri.yardimci,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _sonrasiPaylasim(Etkinlik etkinlik) {
    return [
      const BolumBasligi(yazi: 'Etkinlikten notlar'),
      Kart(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (etkinlik.sonrasiFotograf != null) ...[
              if (gorselGosterilirMi(etkinlik.sonrasiFotograf))
                FotografOnizleme(yol: etkinlik.sonrasiFotograf, yukseklik: 200)
              else
                const BilgiEtiketi(ikon: Icons.photo_outlined, yazi: 'Fotoğraf eklendi'),
              const SizedBox(height: Olculer.boslukS),
            ],
            Text(etkinlik.sonrasiPaylasim!, style: YaziStilleri.metin.copyWith(height: 1.5)),
            const SizedBox(height: Olculer.boslukS),
            Text(etkinlik.duzenleyen, style: YaziStilleri.bilgi),
          ],
        ),
      ),
    ];
  }

  // Etkinlik yönetimi: her satır kişinin bu kulüpteki yetkisine göre görünür
  List<Widget> _yonetim(Etkinlik etkinlik) {
    Kulup? kulup = etkinlik.kisiEtkinligi ? null : kulupBul(etkinlik.duzenleyen);
    // Öğrenci etkinliğinde açan kişi düzenleme ve iptal yetkisine sahiptir
    bool yetki(String ad) =>
        etkinlik.kisiEtkinligi || (kulup != null && kulupYetkisiVarMi(kulup, ad));
    bool gecmis = !yaklasanMi(etkinlik, bugun);
    bool aktif = !etkinlik.iptalEdildi && !gecmis;
    int bekleyen = katilimlar
        .where((k) => k.etkinlik == etkinlik && k.durum == durumKatilimOnayBekliyor)
        .length;
    return [
      const BolumBasligi(yazi: 'Etkinlik yönetimi'),
      ProfilSatiri(
        ikon: Icons.list_alt_outlined,
        baslik: 'Katılımcı listesi',
        aciklama: bekleyen > 0
            ? '$bekleyen katılım başvurusu bekliyor'
            : '${etkinlik.katilimciSayisi}/${etkinlik.kontenjan} kişi · yoklama',
        tiklandi: () => _ac(KatilimciListesiEkrani(etkinlik: etkinlik)),
      ),
      if (aktif && yetki(yetkiEtkinlikYonet))
        ProfilSatiri(
          ikon: Icons.edit_outlined,
          baslik: 'Etkinliği düzenle',
          aciklama: etkinlik.yayinda ? 'Değişiklik üniversite onayına gider' : 'Talebi güncelle',
          tiklandi: () => _ac(EtkinlikOlusturEkrani(duzenlenecek: etkinlik)),
        ),
      if (gecmis &&
          !etkinlik.kisiEtkinligi &&
          etkinlik.yayinda &&
          !etkinlik.iptalEdildi &&
          yetki(yetkiEtkinlikYonet))
        ProfilSatiri(
          ikon: Icons.photo_library_outlined,
          baslik: 'Etkinlik sonrası paylaşım',
          aciklama:
              etkinlik.sonrasiPaylasim == null ? 'Not ve fotoğraf paylaş' : 'Paylaşımı düzenle',
          tiklandi: _sonrasiPaylas,
        ),
      if (aktif && yetki(yetkiEtkinlikIptal))
        ProfilSatiri(
          ikon: Icons.event_busy_outlined,
          baslik: 'Etkinliği iptal et',
          aciklama: 'Onay ve neden istenir',
          tiklandi: _iptalEt,
        ),
    ];
  }

  // Katılımcılar: profil resimleri; dokununca adlar açılır (telefon ve numara görünmez).
  // "+N kişi" yalnızca gerçek katılım kayıtlarından hesaplanır.
  List<Widget> _katilimcilar(Etkinlik etkinlik) {
    EtkinlikKatilimcilari k;
    try {
      k = etkinlikKatilimcilari(etkinlik);
    } on YetkiHatasi {
      return const [];
    }
    if (k.adlar.isEmpty && k.digerSayisi == 0) return const [];
    return [
      const BolumBasligi(yazi: 'Katılımcılar'),
      _katilimciSatiri(k),
    ];
  }

  Widget _katilimciSatiri(EtkinlikKatilimcilari k) {
    const int enFazlaResim = 5;
    const double boyut = 38, adim = 28; // resimler üst üste biner
    List<String> resimler = k.adlar.take(enFazlaResim).toList();
    int kalan = k.adlar.length - resimler.length + k.digerSayisi;
    return Semantics(
      button: true,
      label: 'Katılımcıları göster, ${k.adlar.length + k.digerSayisi} kişi',
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('katilimcilar'),
        borderRadius: BorderRadius.circular(Olculer.kose),
        onTap: () => _katilimcilariAc(k),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Olculer.boslukXs),
          child: Row(
            children: [
              if (resimler.isNotEmpty)
                SizedBox(
                  width: boyut + adim * (resimler.length - 1) + 4,
                  height: boyut + 4,
                  child: Stack(
                    children: [
                      for (int i = 0; i < resimler.length; i++)
                        Positioned(
                          left: i * adim,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Renkler.zemin,
                              shape: BoxShape.circle,
                            ),
                            child: ProfilFotografi(
                              adSoyad: resimler[i].replaceAll(' (sen)', ''),
                              boyut: boyut,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              if (kalan > 0) ...[
                if (resimler.isNotEmpty) const SizedBox(width: Olculer.boslukS),
                Text(
                  resimler.isEmpty ? '$kalan kişi' : '+$kalan kişi',
                  style: YaziStilleri.yardimci,
                ),
              ],
              const Spacer(),
              Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
            ],
          ),
        ),
      ),
    );
  }

  void _katilimcilariAc(EtkinlikKatilimcilari k) {
    altPencere<void>(
      context,
      baslik: 'Katılımcılar',
      icerik: (pencere, yenile) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (String ad in k.adlar)
            Padding(
              padding: const EdgeInsets.only(bottom: Olculer.boslukM),
              child: Row(
                children: [
                  ProfilFotografi(adSoyad: ad.replaceAll(' (sen)', ''), boyut: 36),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(child: Text(ad, style: YaziStilleri.metin)),
                ],
              ),
            ),
          if (k.digerSayisi > 0)
            Text(
              k.adlar.isEmpty ? '${k.digerSayisi} kişi' : '+${k.digerSayisi} kişi daha',
              style: YaziStilleri.yardimci,
            ),
        ],
      ),
    );
  }

  // Kontenjan: doluluk çubuğu ve kalan yer bilgisi
  Widget _kontenjan(Etkinlik etkinlik) {
    bool dolu = kontenjanDoluMu(etkinlik);
    int kalan = etkinlik.kontenjan - etkinlik.katilimciSayisi;
    int yedek = yedekSayisi(etkinlik);
    double oran = etkinlik.kontenjan == 0
        ? 0
        : (etkinlik.katilimciSayisi / etkinlik.kontenjan).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Kontenjan', style: YaziStilleri.etiket)),
            Text(
              '${etkinlik.katilimciSayisi}/${etkinlik.kontenjan} kişi',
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
            color: dolu ? Renkler.kirmiziYazi : Renkler.petrolYazi,
            backgroundColor: Renkler.gri,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          !dolu
              ? '$kalan kişilik yer kaldı'
              : (yedek == 0
                  ? 'Kontenjan dolu · yedek listede kimse yok'
                  : 'Kontenjan dolu · yedek listede $yedek kişi var'),
          style: YaziStilleri.bilgi.copyWith(color: dolu ? Renkler.kirmiziYazi : Renkler.yaziGrisi),
        ),
      ],
    );
  }
}
