import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/veri/esitleme.dart';
import '../ortak/yardimcilar.dart';
import 'universite_dogrulama.dart';
import 'universite_talepleri.dart';
import 'universite_verileri.dart';

// EKRAN 13 — ÜNİVERSİTE DOĞRULAMASI (Modül I)
// Profil → Üniversite doğrulaması. Üç durum:
//   1. E-posta: öğrenci üniversite e-postasını yazar, kod ister
//   2. Kod: e-postaya gelen 6 haneli kodu girer
//   3. Onaylı: üniversite bilgisi ve rozet
// Giriş e-postası ve şifre bu işlemden etkilenmez.
class UniversiteDogrulamaEkrani extends StatefulWidget {
  const UniversiteDogrulamaEkrani({super.key});

  @override
  State<UniversiteDogrulamaEkrani> createState() => _UniversiteDogrulamaEkraniState();
}

class _UniversiteDogrulamaEkraniState extends State<UniversiteDogrulamaEkrani> {
  final _epostaKontrolcu = TextEditingController();
  final _kodKontrolcu = TextEditingController();

  @override
  void dispose() {
    _epostaKontrolcu.dispose();
    _kodKontrolcu.dispose();
    super.dispose();
  }

  void _kodGonder(String eposta) {
    if (islemYap(
      context,
      () => dogrulamaKoduGonder(eposta),
      basariMesaji: 'Doğrulama kodu gönderildi',
    )) {
      _kodKontrolcu.clear();
    }
    setState(() {});
  }

  void _dogrula() {
    if (_kodKontrolcu.text.trim().isEmpty) {
      mesajGoster(context, 'E-postana gelen 6 haneli kodu yaz');
      return;
    }
    islemYap(
      context,
      () => dogrulamaKodunuOnayla(_kodKontrolcu.text),
      basariMesaji: 'Üniversiten doğrulandı',
    );
    _kodKontrolcu.clear();
    setState(() {}); // hata olsa da durum değişmiş olabilir (ör. kod iptal edildi)
  }

  void _epostayiDegistir() {
    setState(() => dogrulamayiIptalEt());
  }

  @override
  Widget build(BuildContext context) {
    Kullanici kullanici = aktifKullanici!;
    Universite? onayli = kullaniciUniversitesi(kullanici);
    String? bekleyen = bekleyenDogrulamaEpostasi(kullanici);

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
              baslik: 'Üniversite doğrulaması',
              aciklama: 'Üniversite e-postanla öğrenci olduğunu doğrula. '
                  'Giriş e-postan ve şifren değişmez.',
            ),
            const SizedBox(height: Olculer.boslukL),
            if (onayli != null)
              ..._onayliGorunum(kullanici, onayli)
            else if (gercekUniversiteDogrulamasi)
              ..._talepGorunumu(kullanici)
            else if (bekleyen != null)
              ..._kodGorunumu(bekleyen)
            else
              ..._epostaGorunumu(),
          ],
        ),
      ),
    );
  }

  // Veritabanı bağlıyken: giriş e-postasıyla doğrulama ya da yönetime talep
  List<Widget> _talepGorunumu(Kullanici kullanici) {
    Universite? dogrudan = girisEpostasiUniversitesi(kullanici);
    DogrulamaTalebi? talep = dogrulamaTalebim(kullanici);
    if (talep != null && talep.durum == dogrulamaBekliyor) {
      return [
        BilgiKutusu(
          ikon: Icons.hourglass_top,
          baslik: 'Talebin inceleniyor',
          aciklama: '${talep.universiteEpostasi} adresi için talebin üniversite yönetimine '
              'ulaştı. Sonuç bu sayfada görünür.',
        ),
        const SizedBox(height: Olculer.boslukM),
        _baglanti('Talebi geri çek', () {
          islemYap(context, () => dogrulamaTalebiniGeriCek(), basariMesaji: 'Talep geri çekildi');
          setState(() {});
        }),
      ];
    }
    if (dogrudan != null) {
      return [
        BilgiKutusu(
          ikon: Icons.school_outlined,
          baslik: dogrudan.ad,
          aciklama: 'Giriş e-postan bu üniversiteye ait. '
              '${kullanici.epostaDogrulandi ? 'Tek dokunuşla doğrulayabilirsin.' : 'Önce Profil → E-postanı doğrula adımını tamamla.'}',
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(
          yazi: 'Üniversitemi doğrula',
          tiklandi: () {
            if (islemYap(context, () => girisEpostasiylaDogrula(),
                basariMesaji: 'Üniversiten doğrulandı')) {
              Esitleyici.yenidenBaslat();
            }
            setState(() {});
          },
        ),
      ];
    }
    return [
      if (talep != null) ...[
        BilgiKutusu(
          ikon: Icons.cancel_outlined,
          uyari: true,
          baslik: 'Talebin reddedildi',
          aciklama: '${talep.neden}\nBilgini düzeltip yeniden gönderebilirsin.',
        ),
        const SizedBox(height: Olculer.boslukL),
      ],
      GirisAlani(
        etiket: 'Üniversite e-postası',
        kontrolcu: _epostaKontrolcu,
        ipucu: 'ad.soyad@ogr.kampus360.edu.tr',
        ikon: Icons.school_outlined,
        klavyeTipi: TextInputType.emailAddress,
      ),
      const SizedBox(height: Olculer.boslukL),
      AnaButon(
        yazi: 'Doğrulama talebi gönder',
        tiklandi: () {
          islemYap(context, () => dogrulamaTalebiGonder(_epostaKontrolcu.text),
              basariMesaji: 'Talebin üniversite yönetimine gönderildi');
          setState(() {});
        },
      ),
      const SizedBox(height: Olculer.boslukL),
      const BilgiKutusu(
        ikon: Icons.info_outline,
        baslik: 'Nasıl çalışır?',
        aciklama: 'Giriş e-postan üniversitene ait olmadığı için talebini üniversite yönetimi '
            'inceler. Üniversite e-postanı yalnızca sen ve yönetim görür.',
      ),
    ];
  }

  // 1. adım: üniversite e-postası
  List<Widget> _epostaGorunumu() {
    String yazilan = _epostaKontrolcu.text.trim();
    Universite? taninan = yazilan.contains('@') ? epostaUniversitesi(yazilan) : null;
    return [
      GirisAlani(
        etiket: 'Üniversite e-postası',
        kontrolcu: _epostaKontrolcu,
        ipucu: 'ad.soyad@ogr.kampus360.edu.tr',
        ikon: Icons.school_outlined,
        klavyeTipi: TextInputType.emailAddress,
        klavyeEylemi: TextInputAction.send,
        degisti: (_) => setState(() {}),
        gonderildi: (_) => _kodGonder(_epostaKontrolcu.text),
      ),
      // Alan adı yazılınca hangi üniversiteye ait olduğu görünür
      if (yazilan.contains('@') && alanAdi(yazilan).contains('.'))
        Padding(
          padding: const EdgeInsets.only(top: Olculer.boslukS),
          child: Row(
            children: [
              Icon(
                taninan == null ? Icons.help_outline : Icons.check_circle,
                size: 16,
                color: taninan == null ? Renkler.yaziGrisi : Renkler.yesilYazi,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  taninan == null ? 'Bu alan adı kayıtlı bir üniversiteye ait değil' : taninan.ad,
                  style: YaziStilleri.bilgi,
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: Olculer.boslukL),
      AnaButon(yazi: 'Kod gönder', tiklandi: () => _kodGonder(_epostaKontrolcu.text)),
      const SizedBox(height: Olculer.boslukL),
      BilgiKutusu(
        ikon: Icons.info_outline,
        baslik: 'Nasıl çalışır?',
        aciklama: 'Üniversitenin öğrencilere verdiği e-postaya 6 haneli bir kod göndeririz. '
            'Kod ${kodGecerlilikSuresi.inMinutes} dakika geçerlidir ve bir kez kullanılır. '
            'Doğrulayınca profilinde "Doğrulanmış öğrenci" rozeti görünür.',
      ),
    ];
  }

  // 2. adım: kod
  List<Widget> _kodGorunumu(String eposta) {
    Universite? universite = bekleyenDogrulamaUniversitesi();
    DemoEposta? gelen = sonEposta(eposta);
    int kalan = yenidenGondermeyeKalanSaniye();
    return [
      Text('Kodu şu adrese gönderdik:', style: YaziStilleri.yardimci),
      const SizedBox(height: 2),
      Text(eposta, style: YaziStilleri.kartBasligi.copyWith(fontSize: 15)),
      if (universite != null) Text(universite.ad, style: YaziStilleri.bilgi),
      const SizedBox(height: Olculer.boslukL),
      // E-posta servisi yokken kod burada görünür (yalnızca demo)
      if (gelen != null) ...[
        BilgiKutusu(
          ikon: Icons.mark_email_unread_outlined,
          baslik: 'Demo e-posta kutusu',
          aciklama: 'E-posta servisi bağlanana kadar gelen e-posta burada görünür.\n\n'
              '${gelen.konu}\n${gelen.metin}',
        ),
        const SizedBox(height: Olculer.boslukL),
      ],
      GirisAlani(
        etiket: 'Doğrulama kodu',
        kontrolcu: _kodKontrolcu,
        ipucu: '6 haneli kod',
        ikon: Icons.pin_outlined,
        klavyeTipi: TextInputType.number,
        klavyeEylemi: TextInputAction.done,
        gonderildi: (_) => _dogrula(),
      ),
      const SizedBox(height: Olculer.boslukS),
      Text(
        'Kod ${kodGecerlilikSuresi.inMinutes} dakika geçerli · '
        '$enFazlaYanlisDeneme yanlış denemede iptal olur',
        style: YaziStilleri.bilgi,
      ),
      const SizedBox(height: Olculer.boslukL),
      AnaButon(yazi: 'Doğrula', tiklandi: _dogrula),
      const SizedBox(height: Olculer.boslukS),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        children: [
          _baglanti(
            kalan > 0 ? 'Kodu yeniden gönder ($kalan sn)' : 'Kodu yeniden gönder',
            () => _kodGonder(eposta),
          ),
          _baglanti('E-postayı değiştir', _epostayiDegistir),
        ],
      ),
    ];
  }

  // 3. durum: doğrulanmış
  List<Widget> _onayliGorunum(Kullanici kullanici, Universite universite) {
    DateTime? tarih = kullanici.dogrulamaTarihi;
    return [
      Kart(
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: Renkler.zemin, shape: BoxShape.circle),
              child: Icon(Icons.verified, color: Renkler.petrolYazi),
            ),
            const SizedBox(width: Olculer.boslukM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(universite.ad, style: YaziStilleri.kartBasligi.copyWith(fontSize: 15)),
                  if (universite.sehir.isNotEmpty)
                    Text(universite.sehir, style: YaziStilleri.bilgi),
                  const SizedBox(height: Olculer.boslukS),
                  Text(kullanici.universiteEpostasi ?? '', style: YaziStilleri.yardimci),
                  if (tarih != null)
                    Text('Doğrulama: ${tarihYazisi(tarih)}', style: YaziStilleri.bilgi),
                ],
              ),
            ),
          ],
        ),
      ),
      const BilgiKutusu(
        ikon: Icons.lock_outline,
        baslik: 'Doğrulanmış öğrencisin',
        aciklama: 'Profilinde "Doğrulanmış öğrenci" rozeti görünür. Üniversite e-postan '
            'başkalarına gösterilmez. Üniversiten değiştiyse Öğrenci İşleri doğrulamayı '
            'kaldırabilir.',
      ),
    ];
  }

  Widget _baglanti(String yazi, void Function() tiklandi) {
    return TextButton(
      onPressed: tiklandi,
      style: TextButton.styleFrom(
        foregroundColor: Renkler.petrolYazi,
        minimumSize: const Size(0, 44), // parmakla rahat dokunulsun
        padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukS),
      ),
      child: Text(yazi, style: YaziStilleri.etiket),
    );
  }
}
