import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import '../modul_b_etkinlikler/etkinlik_sosyal.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'bildirim_servisi.dart';
import 'katilim_karti.dart';
import 'katilim_verileri.dart';

// Sosyal ağ olayları (Sosyal süzgecinde toplanır)
const Set<String> sosyalOlaylar = {
  olayTakip,
  olayBegeni,
  olayYorum,
  olayYanit,
  olayMesaj,
  olayEslesme,
  olayGrupDaveti,
  olayGrupKatilimi,
  olayGrupDuyurusu,
  olayDersIstegi,
};

// EKRAN 7 — BİLDİRİMLER / KATILIM VE BİLDİRİMLER (Modül C)
// Öğrencinin katılım durumu (katılıyor / yedek) ve uygulama içi bildirimler.
class BildirimlerEkrani extends StatefulWidget {
  // Bildirim okununca alt menüdeki sayı rozetini güncellemek için ana ekrana haber verir
  final void Function() bildirimDegisti;

  const BildirimlerEkrani({super.key, required this.bildirimDegisti});

  @override
  State<BildirimlerEkrani> createState() => _BildirimlerEkraniState();
}

class _BildirimlerEkraniState extends State<BildirimlerEkrani> {
  String _seciliFiltre = 'TÜMÜ'; // TÜMÜ, SOSYAL, KATILIMLARIM, BAŞVURULAR veya UYGULAMA

  @override
  void initState() {
    super.initState();
    // Sunucudaki hatırlatma zamanlayıcısının (Cloud Scheduler) yerine: ekran açılınca bir tur
    // çalışır. Tekrar çalışması çift bildirim üretmez.
    etkinlikHatirlatmalariniGonder();
  }

  // "Tümünü okundu say" yazısına basılınca
  void _tumunuOkunduSay() {
    setState(() {
      tumBildirimleriOkunduYap();
    });
    widget.bildirimDegisti();
  }

  // Tek bir bildirime dokununca okundu olarak işaretle
  void _bildirimeTiklandi(Bildirim bildirim) {
    setState(() => bildirimiOkunduYap(bildirim));
    widget.bildirimDegisti();
  }

  // Uzun basınca okundu ↔ okunmadı
  void _okunduDurumunuDegistir(Bildirim bildirim) {
    bool okundu = bildirimOkunduMu(bildirim);
    if (okundu && bildirim.alicilar == null && bildirim.okuyanlar.isEmpty) return;
    setState(() => okundu ? bildirimiOkunmadiYap(bildirim) : bildirimiOkunduYap(bildirim));
    widget.bildirimDegisti();
    mesajGoster(context, okundu ? 'Okunmadı olarak işaretlendi' : 'Okundu olarak işaretlendi');
  }

  bool _suzgecteMi(Bildirim b) {
    bool sosyal = sosyalOlaylar.contains(b.olay);
    return switch (_seciliFiltre) {
      'SOSYAL' => sosyal,
      'KATILIMLARIM' => b.tur == 'katilim',
      'BAŞVURULAR' => b.tur == 'basvuru',
      'UYGULAMA' => b.tur == 'genel' && !sosyal,
      _ => true,
    };
  }

  // "Bugün" / "Daha önce" bölümü. Okundu bağlantısı en üstteki bölümün başlığında durur.
  List<Widget> _bildirimler(String baslik, List<Bildirim> liste, {required bool tumu}) {
    if (liste.isEmpty) return const [];
    bool goster = tumu && okunmamisBildirimSayisi() > 0;
    return [
      BolumBasligi(
        yazi: baslik,
        sagYazi: goster ? 'Tümünü okundu say' : null,
        sagaTiklandi: goster ? _tumunuOkunduSay : null,
      ),
      for (Bildirim bildirim in liste) _bildirimSatiri(bildirim),
    ];
  }

  List<Widget> _katilimlarim(List<Katilim> liste) => [
        const BolumBasligi(yazi: 'Katılımlarım'),
        if (liste.isEmpty)
          const BosDurum(
            ikon: Icons.event_available_outlined,
            baslik: 'Henüz katılımın yok',
            aciklama: 'Bir etkinliğe katılım bildirdiğinde burada görünür.',
            veri: ['katilimlar'],
          ),
        for (Katilim katilim in liste) _katilimKarti(katilim),
      ];

  @override
  Widget build(BuildContext context) {
    String eposta = aktifKullanici!.eposta;

    // Giriş yapan kullanıcının katılımları
    List<Katilim> katilimlarim = [];
    for (Katilim katilim in katilimlar) {
      if (katilim.eposta == eposta) katilimlarim.add(katilim);
    }

    // Giriş yapan kullanıcının başvuruları (Modül A'nın verisi)
    List<Basvuru> basvurularim = [];
    for (Basvuru basvuru in basvurular) {
      if (basvuru.basvuranEposta == eposta) basvurularim.add(basvuru);
    }

    // Seçili süzgece uyan bildirimler, en yeniden eskiye; bugün gelenler ayrı başlıkta
    List<Bildirim> bugunkuler = [];
    List<Bildirim> oncekiler = [];
    for (Bildirim bildirim in bildirimlerim) {
      if (_suzgecteMi(bildirim)) {
        (bildirimBugunMu(bildirim) ? bugunkuler : oncekiler).add(bildirim);
      }
    }

    int okunmamis = okunmamisBildirimSayisi();

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: [
        AnaSayfaBasligi(
          baslik: 'Bildirimler',
          altBaslik: okunmamis > 0 ? '$okunmamis okunmamış bildirim' : 'Hepsini okudun',
        ),
        const SizedBox(height: Olculer.boslukL),
        KompaktSegment(
          secenekler: const ['TÜMÜ', 'SOSYAL', 'KATILIMLARIM', 'BAŞVURULAR', 'UYGULAMA'],
          etiketler: const {
            'TÜMÜ': 'Tümü',
            'SOSYAL': 'Sosyal',
            'KATILIMLARIM': 'Katılımlarım',
            'BAŞVURULAR': 'Başvurular',
            'UYGULAMA': 'Uygulama',
          },
          secili: _seciliFiltre,
          degisti: (filtre) => setState(() => _seciliFiltre = filtre),
        ),
        // Filtre değişince içerik kısa bir solma ile geçer
        AnimatedSwitcher(
          duration: Sureler.normal,
          child: Column(
            key: ValueKey(_seciliFiltre),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // KATILIMLARIM bölümü (yalnızca Katılımlarım süzgecinde; Tümü'nde en altta)
              if (_seciliFiltre == 'KATILIMLARIM') ..._katilimlarim(katilimlarim),
              // BAŞVURULARIM bölümü (sadece Başvurular filtresinde)
              if (_seciliFiltre == 'BAŞVURULAR') ...[
                const BolumBasligi(yazi: 'Başvurularım'),
                if (basvurularim.isEmpty)
                  const BosDurum(
                    ikon: Icons.assignment_outlined,
                    baslik: 'Henüz başvurun yok',
                    aciklama: 'Bir kulübe üyelik başvurusu yaptığında burada görünür.',
                    veri: ['kulupler'],
                  ),
                for (Basvuru basvuru in basvurularim) _basvuruKarti(basvuru),
              ],
              ..._bildirimler('Bugün', bugunkuler, tumu: true),
              ..._bildirimler('Daha önce', oncekiler, tumu: bugunkuler.isEmpty),
              if (bugunkuler.isEmpty && oncekiler.isEmpty) ...[
                const SizedBox(height: Olculer.boslukL),
                _seciliFiltre == 'SOSYAL'
                    ? const BosDurum(
                        ikon: Icons.people_outline,
                        baslik: 'Sosyal bildirim yok',
                        aciklama:
                            'Biri seni takip ettiğinde, beğendiğinde ya da yazdığında burada görünür.',
                        veri: ['bildirimler'],
                      )
                    : const BosDurum(
                        ikon: Icons.notifications_none,
                        baslik: 'Bildirim yok',
                        veri: ['bildirimler'],
                      ),
              ],
              if (_seciliFiltre == 'TÜMÜ') ..._katilimlarim(katilimlarim),
            ],
          ),
        ),
      ],
    );
  }

  Widget _katilimKarti(Katilim katilim) {
    Object hero = etkinlikHeroEtiketi(katilim.etkinlik, 'bildirim');
    return KatilimKarti(
      katilim: katilim,
      heroEtiketi: hero,
      // Karta dokununca etkinliğin detay sayfası açılır (Modül B)
      tiklandi: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                EtkinlikDetayEkrani(etkinlik: katilim.etkinlik, heroEtiketi: hero),
          ),
        );
        if (mounted) setState(() {}); // katılım ya da yedek sırası değişmiş olabilir
      },
    );
  }

  // Başvurularım kartı: kulüp adı, başvuru tarihi ve durum
  Widget _basvuruKarti(Basvuru basvuru) {
    return Kart(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  basvuru.kulupAdi,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                BilgiEtiketi(ikon: Icons.calendar_today_outlined, yazi: basvuru.tarih),
              ],
            ),
          ),
          const SizedBox(width: Olculer.boslukS),
          DurumEtiketi(_ilkHarfBuyuk(basvuru.durum), durumRengi(basvuru.durum), null),
        ],
      ),
    );
  }

  // Bildirim satırı: okunmamışsa açık petrol zemin, koyu ikon, kalın başlık ve nokta
  Widget _bildirimSatiri(Bildirim bildirim) {
    bool okunmamis = !bildirimOkunduMu(bildirim);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: okunmamis ? Renkler.petrolAcik : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _bildirimeTiklandi(bildirim),
          onLongPress: () => _okunduDurumunuDegistir(bildirim),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Renkler.basili,
          child: Padding(
            padding: const EdgeInsets.all(Olculer.boslukM),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Türe özel ikon (bildirim verisindeki ikon)
                AnimatedContainer(
                  duration: Sureler.normal,
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: okunmamis ? Renkler.petrol : Renkler.acikGri,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    bildirim.ikon,
                    size: 19,
                    color: okunmamis ? Colors.white : Renkler.siyah,
                  ),
                ),
                const SizedBox(width: Olculer.boslukM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bildirim.baslik,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.3,
                          // Okunmamış bildirim kalın yazılır
                          fontWeight: okunmamis ? YaziAgirligi.altBaslik : YaziAgirligi.vurgu,
                          color: Renkler.siyah,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bildirim.aciklama,
                        style: TextStyle(fontSize: 13, height: 1.35, color: Renkler.yaziGrisi),
                      ),
                      const SizedBox(height: 4),
                      Text(_zamanYazisi(bildirim.zaman), style: YaziStilleri.bilgi),
                    ],
                  ),
                ),
                // Okunmamışsa küçük petrol nokta
                if (okunmamis)
                  Container(
                    margin: const EdgeInsets.only(top: 6, left: Olculer.boslukS),
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Renkler.petrolYazi,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // "KABUL EDİLDİ" → "Kabul edildi"
  String _ilkHarfBuyuk(String yazi) {
    String kucuk = turkceKucukHarf(yazi);
    if (kucuk.isEmpty) return kucuk;
    return turkceBuyukHarf(kucuk.substring(0, 1)) + kucuk.substring(1);
  }

  // Zaman yazısını okunur yap: "2 sa" → "2 sa önce", "dün" → "Dün"
  String _zamanYazisi(String zaman) {
    if (zaman == 'dün') return 'Dün';
    if (RegExp(r'\d').hasMatch(zaman)) return '$zaman önce';
    return zaman;
  }
}

// Akış'taki bildirim zilinden açılan sayfa: aynı bildirimler ekranı, üstte geri butonu
class BildirimlerSayfasi extends StatelessWidget {
  const BildirimlerSayfasi({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(Olculer.sayfaKenari, Olculer.boslukL, 0, 0),
              child: GeriButonu(),
            ),
            Expanded(child: BildirimlerEkrani(bildirimDegisti: () {})),
          ],
        ),
      ),
    );
  }
}
