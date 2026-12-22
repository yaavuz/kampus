import 'package:flutter/material.dart';

import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';
import 'yonetim_bilesenleri.dart';

// EKRAN 4c — ÜYELER (Modül A, kulüp yönetimi)
// Kulübün yönetim ekibi üyeleri arar ve profillerini görür. Yetkisine göre
// üyeye görev verir, askıya alır, kulüpten çıkarır ya da yeni üye davet eder.
// Her işlem kulup_yetkileri.dart'tan geçer (yetki kontrolü + işlem geçmişi).
class UyeYonetimiEkrani extends StatefulWidget {
  final Kulup kulup;

  const UyeYonetimiEkrani({super.key, required this.kulup});

  @override
  State<UyeYonetimiEkrani> createState() => _UyeYonetimiEkraniState();
}

// Üye penceresinden seçilen işlem
enum _UyeIslemi { gorev, askiya, askiKaldir, cikar }

class _UyeYonetimiEkraniState extends State<UyeYonetimiEkrani> {
  static const String tumu = 'Tümü';
  static const String gorevliler = 'Görevli';
  static const String askidakiler = 'Askıda';

  String _arama = '';
  String _filtre = tumu;

  Kulup get _kulup => widget.kulup;

  bool _yetki(String yetki) => kulupYetkisiVarMi(_kulup, yetki);

  // Kulüpteki görevi: başkan / yönetim ekibi görevi / üye görevi
  String _gorev(String ad) {
    Kullanici? kisi = _hesap(ad);
    String? yonetimGorevi = kisi == null ? null : kulupGorevi(_kulup, kisi);
    return yonetimGorevi ?? uyeBilgisi(_kulup, ad).gorev;
  }

  bool _yonetici(String ad) {
    Kullanici? kisi = _hesap(ad);
    return kisi != null && kulupGorevi(_kulup, kisi) != null;
  }

  Kullanici? _hesap(String ad) {
    for (Kullanici kullanici in kullanicilar) {
      if (kullanici.adSoyad == ad) return kullanici;
    }
    return null;
  }

  Future<void> _davetEt() async {
    String? eposta = await metinSor(
      context,
      baslik: 'Üye davet et',
      aciklama: 'Kampüs360 hesabı olan öğrenciye davet gider; kabul ederse kulübe katılır.',
      etiket: 'Öğrencinin e-postası',
      ipucu: 'ornek@kampus360.edu.tr',
      onayYazisi: 'Davet gönder',
      enAz: 1,
    );
    if (eposta == null || !mounted) return;
    islemYap(
      context,
      () => setState(() => uyeDavetEt(_kulup, eposta)),
      basariMesaji: 'Davet gönderildi',
    );
  }

  Future<void> _uyeAc(String ad) async {
    _UyeIslemi? islem = await altPencere<_UyeIslemi>(
      context,
      baslik: ad,
      aciklama: _gorev(ad),
      icerik: (context, yenile) => _uyeDetayi(context, ad),
    );
    if (islem == null || !mounted) return;
    switch (islem) {
      case _UyeIslemi.gorev:
        await _gorevVer(ad);
      case _UyeIslemi.askiya:
        await _askiyaAl(ad);
      case _UyeIslemi.askiKaldir:
        islemYap(
          context,
          () => setState(() => askiyiKaldir(_kulup, ad)),
          basariMesaji: '$ad yeniden aktif',
        );
      case _UyeIslemi.cikar:
        await _cikar(ad);
    }
  }

  Future<void> _gorevVer(String ad) async {
    String? gorev = await metinSor(
      context,
      baslik: 'Görev belirle',
      aciklama: '$ad için kulüp içi görev. Görev yönetim yetkisi vermez.',
      etiket: 'Görev',
      ipucu: 'Örn. Sosyal medya sorumlusu',
      onayYazisi: 'Görevi kaydet',
      baslangic: uyeBilgisi(_kulup, ad).gorev,
      hizliSecenekler: const [gorevUye, 'Sosyal medya sorumlusu', 'Etkinlik sorumlusu', 'Sayman'],
    );
    if (gorev == null || !mounted) return;
    islemYap(
      context,
      () => setState(() => uyeGoreviBelirle(_kulup, ad, gorev)),
      basariMesaji: 'Görev güncellendi',
    );
  }

  Future<void> _askiyaAl(String ad) async {
    int gun = 7;
    TextEditingController neden = TextEditingController();
    bool? onay = await altPencere<bool>(
      context,
      baslik: '$ad askıya alınsın mı?',
      aciklama: 'Askıdaki üye süre bitene kadar kulüp etkinliklerine katılamaz.',
      icerik: (context, yenile) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Süre', style: YaziStilleri.etiket),
          const SizedBox(height: Olculer.boslukS),
          KompaktSegment(
            secenekler: const ['7', '14', '30'],
            etiketler: const {'7': '7 gün', '14': '14 gün', '30': '30 gün'},
            secili: '$gun',
            degisti: (yeni) => yenile(() => gun = int.parse(yeni)),
          ),
          const SizedBox(height: Olculer.boslukL),
          GirisAlani(
            etiket: 'Neden (isteğe bağlı)',
            ipucu: 'Örn. Kurallara uymadı',
            ikon: Icons.edit_note,
            kontrolcu: neden,
          ),
          const SizedBox(height: Olculer.boslukXl),
          AnaButon(yazi: 'Askıya al', tiklandi: () => Navigator.pop(context, true)),
          const SizedBox(height: Olculer.boslukS),
          IkincilButon(yazi: 'Vazgeç', tiklandi: () => Navigator.pop(context)),
        ],
      ),
    );
    if (onay != true || !mounted) return;
    islemYap(
      context,
      () => setState(() => uyeyiAskiyaAl(_kulup, ad, gun, neden.text)),
      basariMesaji: '$ad $gun gün askıya alındı',
    );
  }

  Future<void> _cikar(String ad) async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: '$ad kulüpten çıkarılsın mı?',
      aciklama: 'Üyelik sona erer. Tekrar katılmak için yeniden başvurması gerekir.',
      onayYazisi: 'Kulüpten çıkar',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    islemYap(
      context,
      () => setState(() => uyeyiCikar(_kulup, ad)),
      basariMesaji: '$ad kulüpten çıkarıldı',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Üye listesini yalnızca bu kulübün yönetim ekibi görür
    if (!kulupYoneticisiMi(_kulup)) {
      return const YetkisizEkran(
        baslik: 'Bu kulübün üyelerini yönetme yetkin yok',
        aciklama: 'Üye listesini kulübün başkanı ve yönetim ekibi görür.',
      );
    }

    String aranan = turkceKucukHarf(_arama.trim());
    List<String> liste = _kulup.uyeler.where((ad) {
      bool aramaUygun = aranan.isEmpty ||
          turkceKucukHarf(ad).contains(aranan) ||
          turkceKucukHarf(_gorev(ad)).contains(aranan);
      bool filtreUygun = switch (_filtre) {
        gorevliler => _gorev(ad) != gorevUye,
        askidakiler => uyeBilgisi(_kulup, ad).askida,
        _ => true,
      };
      return aramaUygun && filtreUygun;
    }).toList();
    int bekleyenDavet =
        kulupDavetleri.where((d) => d.kulupAdi == _kulup.ad && d.durum == davetBekliyor).length;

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
            FormUstBasligi(
              baslik: 'Üyeler',
              aciklama: '${_kulup.ad} · ${_kulup.uyeler.length} kayıtlı üye',
            ),
            const SizedBox(height: Olculer.boslukL),
            if (_yetki(yetkiUyeYonet)) ...[
              IkincilButon(
                yazi: 'Üye davet et',
                ikon: Icons.person_add_alt_1_outlined,
                tiklandi: _davetEt,
              ),
              if (bekleyenDavet > 0)
                Padding(
                  padding: const EdgeInsets.only(top: Olculer.boslukS),
                  child: Text('$bekleyenDavet davet yanıt bekliyor', style: YaziStilleri.bilgi),
                ),
              const SizedBox(height: Olculer.boslukL),
            ],
            AramaKutusu(
              ipucu: 'Üye veya görev ara',
              aramaDegisti: (yazi) => setState(() => _arama = yazi),
            ),
            const SizedBox(height: Olculer.boslukM),
            KompaktSegment(
              secenekler: const [tumu, gorevliler, askidakiler],
              secili: _filtre,
              degisti: (yeni) => setState(() => _filtre = yeni),
            ),
            const SizedBox(height: Olculer.boslukL),
            if (liste.isEmpty)
              const BosDurum(
                ikon: Icons.person_search_outlined,
                baslik: 'Üye bulunamadı',
                aciklama: 'Aramayı ya da filtreyi değiştirip yeniden dene.',
                veri: ['kulupler'],
              ),
            for (String ad in liste) _uyeSatiri(ad),
          ],
        ),
      ),
    );
  }

  Widget _uyeSatiri(String ad) {
    UyeBilgisi bilgi = uyeBilgisi(_kulup, ad);
    String gorev = _gorev(ad);
    bool ben = aktifKullanici?.adSoyad == ad;
    return Kart(
      disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
      icBosluk: const EdgeInsets.symmetric(horizontal: Olculer.boslukM, vertical: 12),
      tiklandi: () => _uyeAc(ad),
      child: Row(
        children: [
          KisiAvatari(ad: ad),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ben ? '$ad (sen)' : ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  gorev,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
              ],
            ),
          ),
          if (bilgi.askida) ...[
            const SizedBox(width: Olculer.boslukS),
            TurEtiketi(
              yazi: 'Askıda',
              ikon: Icons.pause_circle_outline,
              zemin: DurumRenkleri.hataZemini,
              yaziRengi: Renkler.kirmiziYazi,
            ),
          ],
          const SizedBox(width: Olculer.boslukXs),
          Icon(Icons.chevron_right, color: Renkler.yaziGrisi),
        ],
      ),
    );
  }

  // Üye penceresi: profil özeti + yetkiye göre işlemler
  Widget _uyeDetayi(BuildContext context, String ad) {
    Kullanici? hesap = _hesap(ad);
    UyeBilgisi bilgi = uyeBilgisi(_kulup, ad);
    bool ben = aktifKullanici?.adSoyad == ad;
    bool yonetici = _yonetici(ad);
    List<Widget> islemler = [
      if (_yetki(yetkiUyeYonet) && !yonetici)
        ProfilSatiri(
          ikon: Icons.badge_outlined,
          baslik: 'Görev belirle',
          aciklama: bilgi.gorev,
          tiklandi: () => Navigator.pop(context, _UyeIslemi.gorev),
        ),
      if (_yetki(yetkiUyeAskiya) && !yonetici && !ben)
        bilgi.askida
            ? ProfilSatiri(
                ikon: Icons.play_circle_outline,
                baslik: 'Askıyı kaldır',
                aciklama: 'Üye hemen aktif olur',
                tiklandi: () => Navigator.pop(context, _UyeIslemi.askiKaldir),
              )
            : ProfilSatiri(
                ikon: Icons.pause_circle_outline,
                baslik: 'Askıya al',
                aciklama: 'Belirli bir süre için',
                tiklandi: () => Navigator.pop(context, _UyeIslemi.askiya),
              ),
      if (_yetki(yetkiUyeCikar) && !yonetici && !ben)
        ProfilSatiri(
          ikon: Icons.person_remove_outlined,
          baslik: 'Kulüpten çıkar',
          aciklama: 'Onay istenir',
          tiklandi: () => Navigator.pop(context, _UyeIslemi.cikar),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Kart(
          disBosluk: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hesap != null) ...[
                _bilgiSatiri(Icons.school_outlined, '${hesap.bolum} · ${hesap.sinif}'),
                if (hesap.biyografi.isNotEmpty)
                  _bilgiSatiri(Icons.format_quote_outlined, hesap.biyografi),
              ] else
                _bilgiSatiri(Icons.person_off_outlined, 'Kampüs360 hesabı bağlı değil'),
              if (bilgi.askida)
                _bilgiSatiri(
                  Icons.pause_circle_outline,
                  '${tarihYazisi(bilgi.askiBitis!)} tarihine kadar askıda'
                  '${bilgi.askiNedeni.isEmpty ? '' : ' · ${bilgi.askiNedeni}'}',
                  renk: Renkler.kirmiziYazi,
                ),
            ],
          ),
        ),
        const SizedBox(height: Olculer.boslukL),
        if (yonetici)
          const BilgiKutusu(
            ikon: Icons.shield_outlined,
            baslik: 'Yönetim ekibinde',
            aciklama: 'Yöneticilerin görev ve yetkileri "Yönetim ekibi" bölümünden değişir.',
          )
        else if (islemler.isEmpty)
          const BilgiKutusu(
            ikon: Icons.lock_outline,
            baslik: 'İşlem yetkin yok',
            aciklama: 'Üyeler üzerinde işlem yapma yetkisini kulüp başkanı verir.',
          )
        else
          ...islemler,
      ],
    );
  }

  Widget _bilgiSatiri(IconData ikon, String yazi, {Color? renk}) {
    renk ??= Renkler.yaziGrisi;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 18, color: renk),
          const SizedBox(width: Olculer.boslukS),
          Expanded(
            child: Text(yazi, style: YaziStilleri.yardimci.copyWith(color: renk, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
