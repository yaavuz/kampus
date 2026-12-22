import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'grup_islemleri.dart';
import 'grup_verileri.dart';

// EKRAN 16c — GRUP YÖNETİMİ (Modül L)
// Yalnızca sahip ve moderatörler: başvurular, davetler, üye yönetimi, yasaklılar ve kapatma.
// Her işlem grup_islemleri.dart'ta yeniden denetlenir; bu ekranda gizlemek güvenlik değildir.
class GrupYonetimEkrani extends StatefulWidget {
  final Grup grup;

  const GrupYonetimEkrani({super.key, required this.grup});

  @override
  State<GrupYonetimEkrani> createState() => _GrupYonetimEkraniState();
}

class _GrupYonetimEkraniState extends State<GrupYonetimEkrani> {
  Grup get _grup => widget.grup;

  Kullanici? _kisi(String eposta) => kullanicilar.where((k) => k.eposta == eposta).firstOrNull;

  String _ad(String eposta) => _kisi(eposta)?.adSoyad ?? 'Silinmiş hesap';

  Future<void> _davetEt() async {
    String? secilen = await altPencere<String>(
      context,
      baslik: 'Üye davet et',
      aciklama: 'Yalnızca ${_grup.ad} grubunun üniversitesindeki öğrenciler listelenir.',
      icerik: (pencere, yenile) {
        String arama = '';
        return StatefulBuilder(
          builder: (context, aramaYenile) {
            List<Kullanici> adaylar = davetEdilebilirKisiler(_grup, arama: arama);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AramaKutusu(
                  ipucu: 'Kişi ara',
                  aramaDegisti: (metin) => aramaYenile(() => arama = metin),
                ),
                const SizedBox(height: Olculer.boslukM),
                if (adaylar.isEmpty)
                  const BosDurum(
                    ikon: Icons.person_search_outlined,
                    baslik: 'Davet edilecek kişi yok',
                    veri: ['kisiler'],
                  )
                else
                  for (Kullanici k in adaylar.take(8))
                    ProfilSatiri(
                      ikon: Icons.person_add_alt,
                      baslik: k.adSoyad,
                      aciklama: k.bolum.isEmpty ? null : k.bolum,
                      tiklandi: () => Navigator.pop(pencere, k.eposta),
                    ),
              ],
            );
          },
        );
      },
    );
    if (secilen == null || !mounted) return;
    islemYap(
      context,
      () => grupKisiyiDavetEt(_grup, secilen),
      basariMesaji: '${_ad(secilen)} davet edildi',
    );
    setState(() {});
  }

  Future<void> _uyeMenusu(GrupUyesi u) async {
    Kullanici ben = aktifKullanici!;
    bool sahip = grupSahibiMi(_grup, ben);
    bool moderatorMu = u.rol == grupRolModerator;
    String? secim = await altPencere<String>(
      context,
      baslik: _ad(u.eposta),
      aciklama: grupRolAdi(u.rol),
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (sahip)
            ProfilSatiri(
              ikon: moderatorMu ? Icons.person_outline : Icons.shield_outlined,
              baslik: moderatorMu ? 'Moderatörlüğü al' : 'Moderatör yap',
              tiklandi: () => Navigator.pop(pencere, 'rol'),
            ),
          if (sahip)
            ProfilSatiri(
              ikon: Icons.swap_horiz,
              baslik: 'Sahipliği devret',
              aciklama: 'Sen moderatör olursun',
              tiklandi: () => Navigator.pop(pencere, 'devret'),
            ),
          ProfilSatiri(
            ikon: Icons.person_remove_outlined,
            baslik: 'Gruptan çıkar',
            aciklama: 'İstersen yeniden katılabilir',
            tiklandi: () => Navigator.pop(pencere, 'cikar'),
          ),
          ProfilSatiri(
            ikon: Icons.block,
            baslik: 'Yasakla',
            aciklama: 'Yeniden katılamaz',
            tiklandi: () => Navigator.pop(pencere, 'yasakla'),
          ),
        ],
      ),
    );
    if (secim == null || !mounted) return;
    String ad = _ad(u.eposta);

    switch (secim) {
      case 'rol':
        islemYap(
          context,
          () => grupRoluDegistir(_grup, u.eposta, moderatorMu ? grupRolUye : grupRolModerator),
          basariMesaji: moderatorMu ? '$ad artık üye' : '$ad moderatör yapıldı',
        );
      case 'devret':
        bool onay = await onayPenceresiGoster(
          context,
          baslik: 'Sahiplik $ad kişisine devredilsin mi?',
          aciklama: 'Grubun sahibi $ad olur, sen moderatör kalırsın. Bunu yalnızca yeni sahip '
              'geri alabilir.',
          onayYazisi: 'Devret',
          tehlikeli: true,
        );
        if (!onay || !mounted) return;
        bool tamam = islemYap(
          context,
          () => grupSahipliginiDevret(_grup, u.eposta),
          basariMesaji: 'Sahiplik devredildi',
        );
        if (tamam && mounted) Navigator.pop(context);
        return;
      case 'cikar':
      case 'yasakla':
        bool yasak = secim == 'yasakla';
        bool onay = await onayPenceresiGoster(
          context,
          baslik: yasak ? '$ad yasaklansın mı?' : '$ad gruptan çıkarılsın mı?',
          aciklama: yasak
              ? 'Gruptan çıkarılır ve yeniden katılamaz. Yasağı sonradan kaldırabilirsin.'
              : 'Gruptan çıkarılır. Açık gruba yeniden katılabilir.',
          onayYazisi: yasak ? 'Yasakla' : 'Çıkar',
          tehlikeli: true,
        );
        if (!onay || !mounted) return;
        islemYap(
          context,
          () => grupUyesiniCikar(_grup, u.eposta, yasakla: yasak),
          basariMesaji: yasak ? '$ad yasaklandı' : '$ad gruptan çıkarıldı',
        );
    }
    if (mounted) setState(() {});
  }

  Future<void> _kapat() async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: '${_grup.ad} kapatılsın mı?',
      aciklama: 'Grup ve gönderileri kimseye gösterilmez. Bu işlem geri alınamaz.',
      onayYazisi: 'Grubu kapat',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    bool tamam = islemYap(context, () => grubuKapat(_grup), basariMesaji: 'Grup kapatıldı');
    if (tamam && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    if (ben == null || !grupYoneticisiMi(_grup, ben) || !_grup.aktif) {
      return const YetkisizEkran(
        baslik: 'Grubu yönetemezsin',
        aciklama: 'Bu bölüm yalnızca grubun sahibi ve moderatörleri içindir.',
      );
    }
    bool sahip = grupSahibiMi(_grup, ben);
    List<GrupUyesi> uyeler = grupUyeleri(_grup);
    List<Kullanici> yasaklilar = grupYasaklilari(_grup);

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
            FormUstBasligi(baslik: 'Grubu yönet', aciklama: _grup.ad),
            const SizedBox(height: Olculer.boslukL),
            AnaButon(yazi: 'Üye davet et', tiklandi: _davetEt),
            if (_grup.istekler.isNotEmpty) ...[
              BolumBasligi(yazi: 'Katılma başvuruları', sagYazi: '${_grup.istekler.length}'),
              for (GrupIstegi i in List.of(_grup.istekler)) _basvuruKarti(i),
            ],
            if (_grup.davetler.isNotEmpty) ...[
              BolumBasligi(yazi: 'Bekleyen davetler', sagYazi: '${_grup.davetler.length}'),
              for (GrupDavet d in List.of(_grup.davetler))
                Kart(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _ad(d.eposta),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          islemYap(context, () => grupDavetiniGeriAl(_grup, d.eposta));
                          setState(() {});
                        },
                        child: const Text('Geri al'),
                      ),
                    ],
                  ),
                ),
            ],
            BolumBasligi(yazi: 'Üyeler', sagYazi: '${uyeler.length}'),
            for (GrupUyesi u in uyeler) _uyeKarti(u, ben),
            if (yasaklilar.isNotEmpty) ...[
              const BolumBasligi(yazi: 'Yasaklılar'),
              for (Kullanici k in yasaklilar)
                Kart(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          k.adSoyad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          islemYap(
                            context,
                            () => grupYasaginiKaldir(_grup, k.eposta),
                            basariMesaji: 'Yasak kaldırıldı',
                          );
                          setState(() {});
                        },
                        child: const Text('Yasağı kaldır'),
                      ),
                    ],
                  ),
                ),
            ],
            if (sahip) ...[
              const SizedBox(height: Olculer.boslukXl),
              IkincilButon(yazi: 'Grubu kapat', ikon: Icons.delete_outline, tiklandi: _kapat),
            ],
          ],
        ),
      ),
    );
  }

  Widget _basvuruKarti(GrupIstegi istek) {
    Kullanici? kisi = _kisi(istek.eposta);
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          Row(
            children: [
              Expanded(
                child: IkincilButon(
                  yazi: 'Reddet',
                  tiklandi: () {
                    islemYap(
                      context,
                      () => grupBasvurusunuSonuclandir(_grup, istek.eposta, onayla: false),
                      basariMesaji: 'Başvuru reddedildi',
                    );
                    setState(() {});
                  },
                ),
              ),
              const SizedBox(width: Olculer.boslukS),
              Expanded(
                child: AnaButon(
                  yazi: 'Kabul et',
                  tiklandi: () {
                    islemYap(
                      context,
                      () => grupBasvurusunuSonuclandir(_grup, istek.eposta, onayla: true),
                      basariMesaji: 'Başvuru kabul edildi',
                    );
                    setState(() {});
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _uyeKarti(GrupUyesi u, Kullanici ben) {
    Kullanici? kisi = _kisi(u.eposta);
    // Üye üzerinde işlem yapılabilir mi? (kural grup_islemleri.dart'ta tekrar denetlenir)
    bool sahip = grupSahibiMi(_grup, ben);
    bool islemVar =
        u.eposta != ben.eposta && u.rol != grupRolSahip && (sahip || u.rol == grupRolUye);
    return Kart(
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
          if (u.rol != grupRolUye) TurEtiketi(yazi: grupRolAdi(u.rol)),
          if (islemVar)
            IconButton(
              tooltip: 'Üye işlemleri',
              icon: const Icon(Icons.more_horiz),
              onPressed: () => _uyeMenusu(u),
            ),
        ],
      ),
    );
  }
}
