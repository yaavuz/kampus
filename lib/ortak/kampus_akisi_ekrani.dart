import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_d_duyurular/duyuru_detay_ekrani.dart';
import '../modul_d_duyurular/duyuru_verileri.dart';
import '../modul_c_katilim/bildirimler_ekrani.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_e_profil/eposta_dogrulama_penceresi.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_f_kayip_esya/kayip_esya_ekrani.dart';
import '../modul_f_kayip_esya/kayip_esya_verileri.dart';
import '../modul_g_indirimler/indirim_verileri.dart';
import '../modul_g_indirimler/indirimler_ekrani.dart';
import '../modul_j_gonderiler/gonderi_akisi.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart' show akisSanaOzel;
import '../modul_p_hikayeler/hikaye_seridi.dart';
import '../modul_q_su_an/su_an_ekrani.dart';
import 'gorsel_kartlar.dart';
import 'kampus_programi.dart';
import 'kesfet_ekrani.dart';
import 'kullanici.dart';
import 'ortak_widgetlar.dart';
import 'tema.dart';
import 'yardimcilar.dart';

// EKRAN 2 — KAMPÜS AKIŞI / ANA SAYFA (Ortak Çekirdek)
// Fotoğraflı etkinlik kartlarını, resmî duyuruyu ve kulüp paylaşımlarını tek akışta gösterir.
class KampusAkisiEkrani extends StatefulWidget {
  // "Tümü" yazısına basınca Keşfet'in ilgili bölümünü açmak için ana ekrandan gelen fonksiyon
  final void Function(String) kesfeteGit;
  // Bildirimler okununca ana ekrana haber verir
  final void Function() degisti;

  const KampusAkisiEkrani({super.key, required this.kesfeteGit, required this.degisti});

  @override
  State<KampusAkisiEkrani> createState() => _KampusAkisiEkraniState();
}

// Akıştaki bir bölüm: başlık, isteğe bağlı "Tümü" bağlantısı ve içerik.
// Yeni bir içerik türü (ör. kampüs haberleri) eklemek için build() içindeki
// `bolumler` listesine bir _AkisBolumu daha eklemek yeterli; boş bölüm gizlenir.
// `tamGenislik`: yatay kart dizileri sayfa kenarına kadar uzanır.
class _AkisBolumu {
  final String baslik;
  final String? tumuBolumu; // "Tümü"ne basınca açılacak Keşfet bölümü
  final bool bos;
  final bool tamGenislik;
  final Widget icerik;

  const _AkisBolumu({
    required this.baslik,
    this.tumuBolumu,
    required this.bos,
    this.tamGenislik = false,
    required this.icerik,
  });
}

// Akış'ın iki görünümü: öğrenci gönderileri ve kampüsün resmî akışı (etkinlik, duyuru, servisler)
const String gorunumGonderiler = 'Gönderiler';
const String gorunumKampus = 'Kampüs';

class _KampusAkisiEkraniState extends State<KampusAkisiEkrani> {
  String _aramaMetni = ''; // arama kutusuna yazılan metin
  String _gorunum = gorunumGonderiler; // Akış'ta hangi görünüm açık
  String _akisSekmesi = akisSanaOzel; // gönderilerin süzgeci (başlığın altındaki menü)

  // Sağ üstteki zil: bildirimleri açar; okunmamış bildirim sayısı rozet olarak görünür
  Widget _bildirimZili() {
    int okunmamis = okunmamisBildirimSayisi();
    return IconButton(
      tooltip: okunmamis > 0 ? 'Bildirimler, $okunmamis okunmamış' : 'Bildirimler',
      onPressed: () async {
        await _ekranAc(const BildirimlerSayfasi());
        widget.degisti();
      },
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(Icons.notifications_none, size: 28, color: Renkler.siyah),
          if (okunmamis > 0) Positioned(top: -4, right: -6, child: SayiRozeti(sayi: okunmamis)),
        ],
      ),
    );
  }

  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    setState(() {}); // dönünce kontenjan sayıları güncellensin
  }

  // Etkinlik detayını açar. Hero etiketi kartın akıştaki yerini de içerir: aynı
  // etkinlik iki bölümde birden görünebilir, etiketler birbirine karışmasın.
  void _etkinlikAc(Etkinlik etkinlik, String yer) => _ekranAc(
        EtkinlikDetayEkrani(etkinlik: etkinlik, heroEtiketi: etkinlikHeroEtiketi(etkinlik, yer)),
      );

  // Sayfa kenarı boşluğu (tam genişlikteki kart dizileri hariç her öğeye uygulanır)
  Widget _kenar(Widget child) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari),
        child: child,
      );

  // Üst başlık: iki görünümde de aynı
  Widget _baslik() {
    String? ad = aktifKullanici?.adSoyad.split(' ').first;
    return _kenar(
      AnaSayfaBasligi(
        baslik: 'Kampüs akışı',
        altBaslik: ad == null ? null : 'Merhaba $ad, bugün kampüste neler var?',
        sag: _bildirimZili(),
      ),
    );
  }

  Widget _gorunumSecici() => _kenar(
        KompaktSegment(
          secenekler: const [gorunumGonderiler, gorunumKampus],
          secili: _gorunum,
          degisti: (gorunum) => setState(() => _gorunum = gorunum),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_gorunum == gorunumGonderiler) {
      return ListView(
        padding: const EdgeInsets.only(top: Olculer.boslukL, bottom: Olculer.boslukXl),
        children: [
          _baslik(),
          const SizedBox(height: Olculer.boslukS),
          _kenar(
            AkisMenusu(
              secili: _akisSekmesi,
              degisti: (sekme) => setState(() => _akisSekmesi = sekme),
            ),
          ),
          const SizedBox(height: Olculer.boslukM),
          // E-postasını doğrulamamış hesap uygulamayı kullanır; kulüp ve üniversite
          // işlemleri için ne yapması gerektiği burada hatırlatılır
          if (aktifKullanici?.epostaDogrulandi == false) ...[
            _kenar(
              ProfilSatiri(
                ikon: Icons.mark_email_unread_outlined,
                baslik: 'E-postanı doğrula',
                aciklama: 'Kulüp ve üniversite işlemleri için gerekli',
                tiklandi: () async {
                  await epostaDogrulamaPenceresiAc(context);
                  if (mounted) setState(() {});
                },
              ),
            ),
            const SizedBox(height: Olculer.boslukM),
          ],
          // Kampüs hikâyeleri ve "Kampüste şu an" (ön yüz prototipi, örnek verilerle)
          const HikayeSeridi(),
          const SizedBox(height: Olculer.boslukM),
          _gorunumSecici(),
          const SizedBox(height: Olculer.boslukL),
          const SuAnBolumu(),
          const SizedBox(height: Olculer.boslukM),
          GonderiAkisi(sekme: _akisSekmesi),
        ],
      );
    }

    // Akışta gösterilecek resmî duyuru: listedeki ilk resmî duyuru (hiç yoksa bölüm görünmez)
    Duyuru? resmiDuyuru = gecerliDuyurular.where((duyuru) => duyuru.resmi).firstOrNull;

    // Yaklaşan ve aramaya uyan etkinlikler, tarihe göre sıralı
    List<Etkinlik> yaklasanlar = [];
    for (Etkinlik etkinlik in etkinlikler) {
      // Yalnızca yayında, iptal edilmemiş ve yaklaşan etkinlikler
      if (katilimaAcikMi(etkinlik) && aramayaUyuyorMu(etkinlik.ad, _aramaMetni)) {
        yaklasanlar.add(etkinlik);
      }
    }
    yaklasanlar.sort((a, b) => a.tarih.compareTo(b.tarih));

    // En çok ilgi görenler: gerçek doluluk oranına göre ilk 3. Uydurma bir
    // "öne çıkan" işareti yerine verideki katılım bilgisi kullanılır.
    List<Etkinlik> ilgiGorenler = List.of(yaklasanlar)
      ..sort(
          (a, b) => (b.katilimciSayisi / b.kontenjan).compareTo(a.katilimciSayisi / a.kontenjan));
    if (ilgiGorenler.length > 3) ilgiGorenler = ilgiGorenler.sublist(0, 3);

    // Kulüplerinden: kullanıcının üye olduğu kulüplerin yaklaşan etkinlikleri.
    // Üyelik, kulübün üye listesinden okunur; hiçbirine üye değilse bölüm görünmez.
    String? adSoyad = aktifKullanici?.adSoyad;
    Set<String> uyeOlunanKulupler = {
      for (Kulup kulup in kulupler)
        if (adSoyad != null && kulup.uyeler.contains(adSoyad)) kulup.ad,
    };
    List<Etkinlik> kulupEtkinlikleri = [
      for (Etkinlik etkinlik in yaklasanlar)
        if (uyeOlunanKulupler.contains(etkinlik.duzenleyen)) etkinlik,
    ];

    // Kulüp paylaşımları: kulüplerin duyuruları (resmî ve uygulama duyuruları hariç)
    List<Duyuru> kulupPaylasimlari = [];
    for (Duyuru duyuru in gecerliDuyurular) {
      if (!duyuru.resmi && !duyuru.uygulama && aramayaUyuyorMu(duyuru.baslik, _aramaMetni)) {
        kulupPaylasimlari.add(duyuru);
      }
    }
    if (kulupPaylasimlari.length > 4) {
      kulupPaylasimlari = kulupPaylasimlari.sublist(0, 4);
    }

    List<_AkisBolumu> bolumler = [
      // Resmî duyuru akışın en üstünde durur
      if (resmiDuyuru != null)
        _AkisBolumu(
          baslik: 'Resmî duyuru',
          bos: _aramaMetni.isNotEmpty && !aramayaUyuyorMu(resmiDuyuru.baslik, _aramaMetni),
          icerik: _resmiDuyuruKarti(resmiDuyuru),
        ),
      _AkisBolumu(
        baslik: 'En çok ilgi görenler',
        bos: ilgiGorenler.isEmpty,
        tamGenislik: true,
        icerik: YatayKartDizisi(
          sayfali: true,
          adet: ilgiGorenler.length,
          yukseklik: FotoKartOlculeri.oneCikanYukseklik,
          kartOlustur: (context, sira) => OneCikanEtkinlikKarti(
            etkinlik: ilgiGorenler[sira],
            heroEtiketi: etkinlikHeroEtiketi(ilgiGorenler[sira], 'akis-one'),
            tiklandi: () => _etkinlikAc(ilgiGorenler[sira], 'akis-one'),
          ),
        ),
      ),
      // Kampüs servisleri: kayıp eşya ve indirimler için kısayol kartları
      // (dar ekranda da sığsın diye alt alta)
      _AkisBolumu(
        baslik: 'Kampüs servisleri',
        bos: _aramaMetni.isNotEmpty,
        icerik: Column(
          children: [
            _servisKarti(
              ikon: Icons.travel_explore_outlined,
              baslik: 'Kayıp eşya',
              aciklama: '${aktifKayipEsyaSayisi()} aktif duyuru',
              tiklandi: () => _ekranAc(const KayipEsyaEkrani()),
            ),
            const SizedBox(height: Olculer.kartArasi),
            _servisKarti(
              ikon: Icons.local_offer_outlined,
              baslik: 'İndirimler',
              aciklama: '${gecerliKampanyaSayisi()} öğrenci kampanyası',
              tiklandi: () => _ekranAc(const IndirimlerEkrani()),
            ),
          ],
        ),
      ),
      _AkisBolumu(
        baslik: 'Yaklaşan etkinlikler',
        tumuBolumu: kesfetEtkinlikler,
        // Aramada yalnızca bulunan etkinlikler varsa görünür
        bos: yaklasanlar.isEmpty && _aramaMetni.isNotEmpty,
        icerik: KampusProgrami(yaklasanlar: yaklasanlar, etkinlikAc: _etkinlikAc),
      ),
      _AkisBolumu(
        baslik: 'Kulüplerinden',
        bos: kulupEtkinlikleri.isEmpty,
        tamGenislik: true,
        icerik: _kucukKartDizisi(kulupEtkinlikleri, 'akis-kulup'),
      ),
      _AkisBolumu(
        baslik: 'Kulüp paylaşımları',
        tumuBolumu: kesfetDuyurular,
        bos: kulupPaylasimlari.isEmpty,
        tamGenislik: true,
        icerik: _paylasimDizisi(kulupPaylasimlari),
      ),
    ];

    bool aramaSonucuYok = bolumler.every((bolum) => bolum.bos);
    // ListView: içerik ekrana sığmazsa aşağı kaydırılabilir. Yatay kart dizileri
    // sayfa kenarına kadar uzansın diye kenar boşluğu her öğeye ayrı verilir.
    return ListView(
      padding: const EdgeInsets.only(top: Olculer.boslukL, bottom: Olculer.boslukXl),
      children: [
        _baslik(),
        const SizedBox(height: Olculer.boslukL),
        _gorunumSecici(),
        const SizedBox(height: Olculer.boslukM),
        _kenar(
          AramaKutusu(
            ipucu: 'Etkinlik, kulüp, duyuru ara',
            aramaDegisti: (yeniMetin) {
              setState(() {
                _aramaMetni = yeniMetin; // ekran yeni metne göre yeniden çizilir
              });
            },
          ),
        ),
        if (aramaSonucuYok)
          _kenar(
            const BosDurum(
              ikon: Icons.search_off,
              baslik: 'Sonuç bulunamadı',
              aciklama: 'Farklı bir kelimeyle aramayı dene.',
            ),
          ),
        for (_AkisBolumu bolum in bolumler)
          if (!bolum.bos) ...[
            _kenar(
              BolumBasligi(
                yazi: bolum.baslik,
                sagYazi: bolum.tumuBolumu == null ? null : 'Tümü',
                sagaTiklandi:
                    bolum.tumuBolumu == null ? null : () => widget.kesfeteGit(bolum.tumuBolumu!),
              ),
            ),
            bolum.tamGenislik ? bolum.icerik : _kenar(bolum.icerik),
          ],
      ],
    );
  }

  // Servis kısayolu: ikon + başlık + kısa durum bilgisi
  Widget _servisKarti({
    required IconData ikon,
    required String baslik,
    required String aciklama,
    required void Function() tiklandi,
  }) {
    return Kart(
      tiklandi: tiklandi,
      disBosluk: EdgeInsets.zero,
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
                Text(
                  baslik,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(aciklama,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: YaziStilleri.bilgi),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
        ],
      ),
    );
  }

  // Küçük kare etkinlik kartlarından yatay dizi
  Widget _kucukKartDizisi(List<Etkinlik> liste, String yer) {
    return YatayKartDizisi(
      adet: liste.length,
      yukseklik: FotoKartOlculeri.kucukBoyut,
      kartOlustur: (context, sira) => KucukEtkinlikKarti(
        etkinlik: liste[sira],
        heroEtiketi: etkinlikHeroEtiketi(liste[sira], yer),
        tiklandi: () => _etkinlikAc(liste[sira], yer),
      ),
    );
  }

  // Petrol zeminli resmî duyuru kartı (dokununca duyuru detayı açılır — Modül D)
  Widget _resmiDuyuruKarti(Duyuru duyuru) {
    return Kart(
      renk: Renkler.petrolKoyu,
      icBosluk: const EdgeInsets.all(Olculer.boslukL + 2),
      disBosluk: EdgeInsets.zero,
      tiklandi: () => _ekranAc(DuyuruDetayEkrani(duyuru: duyuru)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const TurEtiketi(
                yazi: 'Resmî',
                ikon: Icons.campaign_outlined,
                zemin: Color(0x26FFFFFF), // %15 beyaz
                yaziRengi: Colors.white,
              ),
              const SizedBox(width: Olculer.boslukS),
              // Dar ekranda tarih kısalır, satır taşmaz
              Expanded(
                child: Text(
                  duyuru.tarih,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi.copyWith(color: Colors.white70),
                ),
              ),
            ],
          ),
          const SizedBox(height: Olculer.boslukM),
          Text(
            duyuru.baslik,
            style: const TextStyle(
              fontFamily: YaziTipi.baslik,
              fontSize: 19,
              height: 1.25,
              fontWeight: YaziAgirligi.anaBaslik,
              letterSpacing: -0.3,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: Olculer.boslukXs),
          Text(
            duyuru.ozet,
            style: const TextStyle(fontSize: 13, height: 1.35, color: Colors.white70),
          ),
          const SizedBox(height: Olculer.boslukL),
          Row(
            children: [
              const Icon(Icons.account_balance_outlined, size: 14, color: Colors.white70),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  duyuru.birim,
                  style: YaziStilleri.bilgi.copyWith(color: Colors.white70),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Text(
                'Detaylar',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: YaziAgirligi.vurgu,
                  color: Colors.white,
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  // Kulüp paylaşımları: fotoğraflı duyuru kartlarından yatay dizi
  Widget _paylasimDizisi(List<Duyuru> liste) {
    return YatayKartDizisi(
      adet: liste.length,
      yukseklik: 160,
      kartOlustur: (context, sira) {
        Duyuru duyuru = liste[sira];
        Object hero = duyuruHeroEtiketi(duyuru, 'akis');
        return SizedBox(
          width: 260,
          child: DuyuruGorselKarti(
            duyuru: duyuru,
            heroEtiketi: hero,
            fotoYuksekligi: 160,
            altBosluk: false,
            tiklandi: () => _ekranAc(DuyuruDetayEkrani(duyuru: duyuru, heroEtiketi: hero)),
          ),
        );
      },
    );
  }
}
