import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_j_gonderiler/gonderi_detay_ekrani.dart';
import '../modul_j_gonderiler/gonderi_karti.dart';
import '../modul_j_gonderiler/gonderi_olustur_ekrani.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'grup_form_ekrani.dart';
import 'grup_islemleri.dart';
import 'grup_verileri.dart';
import 'grup_yonetim_ekrani.dart';
import 'gruplar_ekrani.dart' show grupTuruIkonu;

// EKRAN 16b — GRUP SAYFASI (Modül L)
// Grup bilgisi, katılma/ayrılma işlemleri, gönderiler (sabitler üstte), duyurular ve üyeler.
// Görünürlük kararları grup_verileri.dart'tan gelir; ekran yalnızca sonucu gösterir.
const String grupSekmeGonderiler = 'Gönderiler';
const String grupSekmeDuyurular = 'Duyurular';
const String grupSekmeUyeler = 'Üyeler';
const int _sayfaBoyutu = 20;

class GrupDetayEkrani extends StatefulWidget {
  final Grup grup;

  const GrupDetayEkrani({super.key, required this.grup});

  @override
  State<GrupDetayEkrani> createState() => _GrupDetayEkraniState();
}

class _GrupDetayEkraniState extends State<GrupDetayEkrani> {
  String _sekme = grupSekmeGonderiler;
  int _gosterilen = _sayfaBoyutu;

  Grup get _grup => widget.grup;

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  void _katil() {
    KatilmaSonucu? sonuc;
    bool tamam = islemYap(context, () => sonuc = grubaKatil(_grup));
    if (tamam && mounted) {
      mesajGoster(
        context,
        sonuc == KatilmaSonucu.katildi ? 'Gruba katıldın' : 'Başvurun grup yöneticilerine iletildi',
      );
    }
    setState(() {});
  }

  Future<void> _ayril() async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: '${_grup.ad} grubundan ayrılacaksın',
      aciklama: _grup.tur == grupAcik
          ? 'İstediğin zaman yeniden katılabilirsin.'
          : 'Yeniden katılmak için başvurman ya da davet edilmen gerekebilir.',
      onayYazisi: 'Ayrıl',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    bool tamam = islemYap(context, () => gruptanAyril(_grup), basariMesaji: 'Gruptan ayrıldın');
    if (tamam && mounted && !grupGorunurMu(_grup)) Navigator.pop(context);
    if (mounted) setState(() {});
  }

  Future<void> _paylas({bool duyuru = false}) async {
    await _ac(GonderiOlusturEkrani(grup: _grup, duyuru: duyuru));
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    if (ben == null || !grupGorunurMu(_grup, ben)) {
      return const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(Olculer.sayfaKenari),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GeriButonu(),
                SizedBox(height: Olculer.boslukXl),
                BosDurum(
                  ikon: Icons.lock_outline,
                  baslik: 'Bu gruba ulaşamıyorsun',
                  aciklama: 'Grup kapatılmış ya da erişimin olmayabilir.',
                  veri: ['gruplar'],
                ),
              ],
            ),
          ),
        ),
      );
    }

    bool uye = grupUyesiMi(_grup, ben);
    bool yonetici = grupYoneticisiMi(_grup, ben);
    bool yonetim = ben.rol == rolAdmin;
    bool icerikAcik = grupIcerigiGorunurMu(_grup.no, ben);
    List<String> sekmeler = [
      grupSekmeGonderiler,
      grupSekmeDuyurular,
      if (uye || yonetim) grupSekmeUyeler,
    ];
    if (!sekmeler.contains(_sekme)) _sekme = grupSekmeGonderiler;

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
            Row(
              children: [
                const GeriButonu(),
                const Spacer(),
                if (yonetici)
                  IconButton(
                    tooltip: 'Grubu yönet',
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => _ac(GrupYonetimEkrani(grup: _grup)),
                  ),
              ],
            ),
            const SizedBox(height: Olculer.boslukM),
            _baslik(),
            const SizedBox(height: Olculer.boslukL),
            ..._eylemler(ben, uye),
            const SizedBox(height: Olculer.boslukL),
            if (!icerikAcik)
              const BilgiKutusu(
                ikon: Icons.lock_outline,
                baslik: 'İçerik yalnızca üyelere açık',
                aciklama: 'Gönderileri ve üyeleri görmek için gruba katılmalısın.',
              )
            else ...[
              if (!uye && !yonetim) ...[
                const BilgiKutusu(
                  ikon: Icons.visibility_outlined,
                  baslik: 'Gönderileri okuyabilirsin',
                  aciklama: 'Paylaşmak, yorum yapmak ve beğenmek için gruba katıl.',
                ),
                const SizedBox(height: Olculer.boslukM),
              ],
              KompaktSegment(
                secenekler: sekmeler,
                secili: _sekme,
                degisti: (sekme) => setState(() {
                  _sekme = sekme;
                  _gosterilen = _sayfaBoyutu;
                }),
              ),
              const SizedBox(height: Olculer.boslukM),
              ...switch (_sekme) {
                grupSekmeDuyurular => _duyurular(ben, yonetici),
                grupSekmeUyeler => _uyeler(ben),
                _ => _gonderiler(ben, uye),
              },
            ],
          ],
        ),
      ),
    );
  }

  Widget _baslik() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Renkler.acikGri,
                borderRadius: BorderRadius.circular(Olculer.kartKose),
                border: Border.all(color: Renkler.gri),
              ),
              child: Icon(grupTuruIkonu(_grup.tur), size: 28),
            ),
            const SizedBox(width: Olculer.boslukM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_grup.ad, style: YaziStilleri.sayfaBasligi),
                  Text('${_grup.kategori} · ${_grup.uyeSayisi} üye', style: YaziStilleri.bilgi),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: Olculer.boslukM),
        Wrap(
          spacing: Olculer.boslukS,
          runSpacing: Olculer.boslukXs,
          children: [
            TurEtiketi(yazi: grupTuruAdi(_grup.tur), ikon: grupTuruIkonu(_grup.tur)),
            if (aktifKullanici != null && grupUyeligi(_grup, aktifKullanici!.eposta) != null)
              TurEtiketi(yazi: grupRolAdi(grupUyeligi(_grup, aktifKullanici!.eposta)!.rol)),
          ],
        ),
        if (_grup.aciklama.isNotEmpty) ...[
          const SizedBox(height: Olculer.boslukM),
          Text(_grup.aciklama, style: YaziStilleri.metin),
        ],
      ],
    );
  }

  // Kişinin durumuna göre katıl / başvur / davet / ayrıl düğmeleri
  List<Widget> _eylemler(Kullanici ben, bool uye) {
    if (ben.rol == rolAdmin) return const [];
    if (uye) {
      bool sahip = grupSahibiMi(_grup, ben);
      return [
        if (sahip)
          IkincilButon(
            yazi: 'Grubu düzenle',
            ikon: Icons.edit_outlined,
            tiklandi: () => _ac(GrupFormEkrani(grup: _grup)),
          )
        else
          IkincilButon(yazi: 'Gruptan ayrıl', ikon: Icons.logout, tiklandi: _ayril),
      ];
    }
    if (bekleyenGrupDaveti(_grup, ben) != null) {
      return [
        const BilgiKutusu(
          ikon: Icons.mail_outline,
          baslik: 'Bu gruba davet edildin',
          aciklama: 'Daveti kabul edersen doğrudan üye olursun.',
        ),
        const SizedBox(height: Olculer.boslukS),
        AnaButon(yazi: 'Daveti kabul et', tiklandi: _katil),
        const SizedBox(height: Olculer.boslukS),
        IkincilButon(
          yazi: 'Daveti reddet',
          tiklandi: () {
            if (islemYap(context, () => grupDavetiniReddet(_grup),
                basariMesaji: 'Davet reddedildi')) {
              Navigator.pop(context);
            } else {
              setState(() {});
            }
          },
        ),
      ];
    }
    if (bekleyenGrupIstegi(_grup, ben) != null) {
      return [
        const BilgiKutusu(
          ikon: Icons.hourglass_empty,
          baslik: 'Başvurun inceleniyor',
          aciklama: 'Grup yöneticileri başvurunu değerlendirince bildirim alırsın.',
        ),
        const SizedBox(height: Olculer.boslukS),
        IkincilButon(
          yazi: 'Başvuruyu geri çek',
          tiklandi: () {
            islemYap(context, () => grupBasvurusunuGeriCek(_grup),
                basariMesaji: 'Başvuru geri çekildi');
            setState(() {});
          },
        ),
      ];
    }
    return [
      AnaButon(
        yazi: _grup.tur == grupOnayli ? 'Katılma başvurusu gönder' : 'Gruba katıl',
        tiklandi: _katil,
      ),
    ];
  }

  // ---- Gönderiler ----

  List<Widget> _gonderiler(Kullanici ben, bool uye) {
    List<Gonderi> hepsi = grupGonderileri(_grup);
    List<Gonderi> sabitler = grupSabitGonderileri(_grup);
    Set<String> sabitIdleri = {for (Gonderi g in sabitler) g.id};
    List<Gonderi> digerleri = [
      for (Gonderi g in hepsi)
        if (!g.grupDuyurusu && !sabitIdleri.contains(g.id)) g,
    ];
    List<Gonderi> gorunen = digerleri.take(_gosterilen).toList();

    return [
      if (uye)
        Kart(
          disBosluk: const EdgeInsets.only(bottom: Olculer.kartArasi),
          tiklandi: () => _paylas(),
          child: Row(
            children: [
              ProfilFotografi(adSoyad: ben.adSoyad, fotograf: ben.fotograf, boyut: 36),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Text('Gruba bir şey paylaş', style: YaziStilleri.yardimci),
              ),
              Icon(Icons.add_photo_alternate_outlined, color: Renkler.petrolYazi),
            ],
          ),
        ),
      if (sabitler.isNotEmpty) ...[
        const BolumBasligi(yazi: 'Sabit gönderiler'),
        for (Gonderi g in sabitler) _kart(g),
      ],
      if (sabitler.isNotEmpty && gorunen.isNotEmpty) const BolumBasligi(yazi: 'Gönderiler'),
      if (sabitler.isEmpty && gorunen.isEmpty)
        const BosDurum(
          ikon: Icons.forum_outlined,
          baslik: 'Henüz gönderi yok',
          aciklama: 'İlk gönderiyi paylaşan sen ol.',
          veri: ['gonderiler'],
        )
      else
        for (Gonderi g in gorunen) _kart(g),
      if (digerleri.length > gorunen.length)
        IkincilButon(
          yazi: 'Daha fazla göster',
          ikon: Icons.expand_more,
          tiklandi: () => setState(() => _gosterilen += _sayfaBoyutu),
        ),
    ];
  }

  Widget _kart(Gonderi g) => GonderiKarti(
        key: ValueKey('${_sekme}_${g.id}'),
        gonderi: g,
        degisti: () => setState(() {}),
        tiklandi: () => _ac(GonderiDetayEkrani(gonderi: g)),
      );

  // ---- Duyurular ----

  List<Widget> _duyurular(Kullanici ben, bool yonetici) {
    List<Gonderi> liste = [
      for (Gonderi g in grupGonderileri(_grup))
        if (g.grupDuyurusu) g,
    ];
    return [
      if (yonetici) ...[
        AnaButon(yazi: 'Duyuru yayımla', tiklandi: () => _paylas(duyuru: true)),
        const SizedBox(height: Olculer.boslukM),
      ],
      if (liste.isEmpty)
        const BosDurum(
          ikon: Icons.campaign_outlined,
          baslik: 'Duyuru yok',
          aciklama: 'Grup yöneticilerinin duyuruları burada görünür.',
          veri: ['gonderiler'],
        )
      else
        for (Gonderi g in liste) _kart(g),
    ];
  }

  // ---- Üyeler ----

  List<Widget> _uyeler(Kullanici ben) {
    List<GrupUyesi> liste = grupUyeleri(_grup);
    return [
      for (GrupUyesi u in liste) _UyeSatiri(uye: u, tiklandi: () => _profilAc(u.eposta)),
    ];
  }

  Future<void> _profilAc(String eposta) async {
    Kullanici? kisi = kullanicilar.where((k) => k.eposta == eposta).firstOrNull;
    if (kisi == null || kisi.rol == rolAdmin) return;
    await _ac(KisiProfiliEkrani(eposta: eposta));
  }
}

// Üye listesinde tek satır: fotoğraf, ad, rol
class _UyeSatiri extends StatelessWidget {
  final GrupUyesi uye;
  final void Function() tiklandi;

  const _UyeSatiri({required this.uye, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    Kullanici? kisi = kullanicilar.where((k) => k.eposta == uye.eposta).firstOrNull;
    return Kart(
      tiklandi: tiklandi,
      child: Row(
        children: [
          ProfilFotografi(adSoyad: kisi?.adSoyad ?? '?', fotograf: kisi?.fotograf, boyut: 40),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Text(
              kisi?.adSoyad ?? 'Silinmiş hesap',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
            ),
          ),
          if (uye.rol != grupRolUye) TurEtiketi(yazi: grupRolAdi(uye.rol)),
        ],
      ),
    );
  }
}
