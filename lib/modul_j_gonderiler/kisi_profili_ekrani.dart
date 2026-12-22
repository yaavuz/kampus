import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_e_profil/profil_duzenle_ekrani.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_h_mesajlar/sohbet_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'gonderi_detay_ekrani.dart';
import 'gonderi_islemleri.dart';
import 'gonderi_karti.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';
import 'kisi_profili.dart';
import 'sikayet_verileri.dart';
import 'takip_listesi_ekrani.dart';

// EKRAN 14e — KİŞİ PROFİLİ (Modül J)
// Gönderi sahibine, yorum yazarına ya da takip listesindeki kişiye dokununca açılır.
// Ekran yalnızca KisiProfili'ndeki alanları gösterir (kisi_profili.dart); e-posta, telefon
// ve öğrenci numarası bu ekrana hiç ulaşmaz. `eposta` yalnızca hesabı bulmak içindir.
class KisiProfiliEkrani extends StatefulWidget {
  final String eposta;

  const KisiProfiliEkrani({super.key, required this.eposta});

  @override
  State<KisiProfiliEkrani> createState() => _KisiProfiliEkraniState();
}

class _KisiProfiliEkraniState extends State<KisiProfiliEkrani> {
  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  Future<void> _menuAc(KisiProfili profil) async {
    String? secim = await altPencere<String>(
      context,
      baslik: profil.adSoyad,
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ProfilSatiri(
            ikon: Icons.flag_outlined,
            baslik: 'Şikâyet et',
            tiklandi: () => Navigator.pop(pencere, 'sikayet'),
          ),
          ProfilSatiri(
            ikon: Icons.block,
            baslik: 'Kullanıcıyı engelle',
            aciklama: 'Birbirinizin gönderilerini ve yorumlarını görmezsiniz',
            tiklandi: () => Navigator.pop(pencere, 'engelle'),
          ),
        ],
      ),
    );
    if (secim == null || !mounted) return;
    if (secim == 'sikayet') {
      await sikayetPenceresiGoster(
        context,
        hedefTuru: hedefKullanici,
        hedefId: widget.eposta,
        baslik: 'Kullanıcıyı şikâyet et',
      );
      return;
    }
    bool onay = await onayPenceresiGoster(
      context,
      baslik: '${profil.adSoyad} engellensin mi?',
      aciklama: 'Birbirinizin gönderilerini ve yorumlarını görmezsiniz, takipleşmeniz sona erer.',
      onayYazisi: 'Engelle',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    if (islemYap(
      context,
      () => kullaniciyiEngelle(widget.eposta),
      basariMesaji: '${profil.adSoyad} engellendi',
    )) {
      Navigator.pop(context); // artık bu profil görünmez
    }
  }

  @override
  Widget build(BuildContext context) {
    KisiProfili? profil;
    List<Gonderi> gonderilerim = [];
    String? hata;
    try {
      profil = kisiProfiliGetir(widget.eposta);
      gonderilerim = kisininGonderileri(widget.eposta);
    } on YetkiHatasi catch (e) {
      hata = e.mesaj;
    }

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
                if (profil != null && !profil.benimProfilim && aktifKullanici?.rol != rolAdmin)
                  IconButton(
                    tooltip: 'Profil seçenekleri',
                    icon: Icon(Icons.more_horiz, color: Renkler.siyah),
                    onPressed: () => _menuAc(profil!),
                  ),
              ],
            ),
            if (profil == null)
              BosDurum(
                ikon: Icons.lock_outline,
                baslik: 'Profil görüntülenemiyor',
                aciklama: hata,
              )
            else ...[
              _Baslik(profil: profil),
              const SizedBox(height: Olculer.boslukL),
              // Liste gizliyse sayılar görünür ama dokunulmaz (sahibi ve yönetim hariç)
              ProfilSayaclari(
                gonderi: profil.gonderiSayisi,
                takipci: profil.takipciSayisi,
                takip: profil.takipEdilenSayisi,
                takipciTiklandi: profil.listelerAcik
                    ? () => _ac(TakipListesiEkrani(eposta: widget.eposta))
                    : null,
                takipTiklandi: profil.listelerAcik
                    ? () => _ac(TakipListesiEkrani(eposta: widget.eposta, takipciler: false))
                    : null,
              ),
              const SizedBox(height: Olculer.boslukL),
              _Eylem(
                profil: profil,
                eposta: widget.eposta,
                degisti: () {
                  if (mounted) setState(() {});
                },
              ),
              if (profil.biyografi.isNotEmpty) ...[
                const SizedBox(height: Olculer.boslukL),
                Text(profil.biyografi, style: YaziStilleri.metin.copyWith(height: 1.45)),
              ],
              if (profil.ilgiAlanlari.isNotEmpty) ...[
                const SizedBox(height: Olculer.boslukM),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (String alan in profil.ilgiAlanlari)
                      TurEtiketi(yazi: alan, zemin: Renkler.acikGri),
                  ],
                ),
              ],
              const BolumBasligi(yazi: 'Gönderiler'),
              if (gonderilerim.isEmpty)
                const BosDurum(
                  ikon: Icons.edit_note,
                  baslik: 'Henüz gönderi yok',
                  aciklama: 'Paylaşılan gönderiler burada görünür.',
                  veri: ['gonderiler'],
                ),
              for (Gonderi gonderi in gonderilerim)
                GonderiKarti(
                  key: ValueKey(gonderi.id),
                  gonderi: gonderi,
                  profileGit: false, // zaten bu profildeyiz
                  degisti: () => setState(() {}),
                  tiklandi: () => _ac(GonderiDetayEkrani(gonderi: gonderi)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

// Fotoğraf, ad, üniversite ve akademik bilgi
class _Baslik extends StatelessWidget {
  final KisiProfili profil;

  const _Baslik({required this.profil});

  @override
  Widget build(BuildContext context) {
    String akademik = [
      profil.fakulte,
      profil.bolum,
      profil.sinif,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Column(
      children: [
        ProfilFotografi(adSoyad: profil.adSoyad, fotograf: profil.fotograf),
        const SizedBox(height: Olculer.boslukM),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                profil.adSoyad,
                textAlign: TextAlign.center,
                style: YaziStilleri.altBaslik.copyWith(fontWeight: YaziAgirligi.anaBaslik),
              ),
            ),
            if (profil.dogrulanmis) ...[
              const SizedBox(width: 6),
              Icon(Icons.verified, size: 18, color: Renkler.petrolYazi),
            ],
          ],
        ),
        if (profil.universite != null) ...[
          const SizedBox(height: 2),
          Text(profil.universite!.ad, textAlign: TextAlign.center, style: YaziStilleri.yardimci),
        ],
        if (akademik.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(akademik, textAlign: TextAlign.center, style: YaziStilleri.bilgi),
        ],
      ],
    );
  }
}

// Takip et / Takibi bırak ve Mesaj (başkasının profilinde), Profili düzenle (kendi profilimde)
class _Eylem extends StatelessWidget {
  final KisiProfili profil;
  final String eposta;
  final void Function() degisti;

  const _Eylem({required this.profil, required this.eposta, required this.degisti});

  // Varsa eski sohbet açılır, yoksa yenisi başlar (kurallar sohbetBaslat'ta)
  Future<void> _mesajAc(BuildContext context, Kullanici kisi) async {
    Sohbet? sohbet;
    if (!islemYap(context, () => sohbet = sohbetBaslat(kisi))) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SohbetEkrani(sohbet: sohbet!)),
    );
    degisti();
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    if (profil.benimProfilim) {
      return IkincilButon(
        yazi: 'Profili düzenle',
        ikon: Icons.edit_outlined,
        tiklandi: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ProfilDuzenleEkrani()),
          );
          degisti();
        },
      );
    }
    if (ben == null || ben.rol == rolAdmin) return const SizedBox.shrink(); // yönetim takip etmez
    // Mesaj düğmesi, mesaj kuralları (engel, gizlilik) izin veriyorsa görünür
    Kullanici? kisi = kullaniciBul(eposta);
    bool mesajAtabilir = kisi != null && mesajGonderilebilirMi(ben, kisi);
    Widget takip = profil.takipEdiyorum
        ? IkincilButon(
            yazi: 'Takibi bırak',
            tiklandi: () {
              islemYap(
                context,
                () => takiptenCik(eposta),
                basariMesaji: '${profil.adSoyad} takibi bırakıldı',
              );
              degisti();
            },
          )
        : AnaButon(
            yazi: profil.beniTakipEdiyor ? 'Sen de takip et' : 'Takip et',
            tiklandi: () {
              islemYap(
                context,
                () => takipEt(eposta),
                basariMesaji: '${profil.adSoyad} takip ediliyor',
              );
              degisti();
            },
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(flex: 3, child: takip),
            if (mesajAtabilir) ...[
              const SizedBox(width: Olculer.boslukS),
              Expanded(
                flex: 2,
                child: IkincilButon(yazi: 'Mesaj', tiklandi: () => _mesajAc(context, kisi)),
              ),
            ],
          ],
        ),
        if (profil.beniTakipEdiyor)
          Padding(
            padding: const EdgeInsets.only(top: Olculer.boslukS),
            child: Text('Seni takip ediyor', style: YaziStilleri.bilgi),
          ),
      ],
    );
  }
}
