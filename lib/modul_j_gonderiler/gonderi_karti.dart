import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_l_gruplar/grup_islemleri.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'anonim_bilesenleri.dart';
import 'anonim_islemleri.dart';
import 'gonderi_islemleri.dart';
import 'gonderi_olustur_ekrani.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';
import 'kisi_profili_ekrani.dart';
import 'sikayet_verileri.dart';

// MODÜL J — GÖNDERİ KARTI
// Akışta ve gönderi detayında görünen kart: yazar, metin, fotoğraflar ve etkileşim çubuğu.
// Kart kendi verisini tutmaz; bir işlem sonrası `degisti` ile sahibi ekranı yeniletir.
class GonderiKarti extends StatelessWidget {
  final Gonderi gonderi;
  final void Function() degisti;
  final void Function()? tiklandi; // kartın gövdesine dokunma (detay açma)
  final bool detay; // detayda metin kısaltılmaz, yorum düğmesi ekrandaki yorumlara gider
  final void Function()? yorumTiklandi;
  final bool
      profileGit; // yazarın adına dokununca profili açılsın mı (profilin kendi içinde kapalı)

  const GonderiKarti({
    super.key,
    required this.gonderi,
    required this.degisti,
    this.tiklandi,
    this.detay = false,
    this.yorumTiklandi,
    this.profileGit = true,
  });

  @override
  Widget build(BuildContext context) {
    Kullanici? yazar = gonderiYazari(gonderi.yazarEposta);
    bool anonim = gonderi.anonim;
    Universite? universite = universiteBul(gonderi.universiteId);
    bool incelemede = gonderi.durum == gonderiGizli;
    bool begendi = begendiMi(gonderi);
    bool kaydetti = kaydettiMi(gonderi);

    Grup? grup = gonderi.grupNo == null ? null : grupBul(gonderi.grupNo!);
    String altSatir = [
      if (gonderi.grupDuyurusu) 'Duyuru',
      if (grup != null && gonderiSabitMi(grup, gonderi)) 'Sabit',
      if (universite != null) universite.ad,
      gonderiZamani(gonderi.olusturma),
      if (gonderi.duzenlendi) 'düzenlendi',
    ].join(' · ');

    return Kart(
      tiklandi: tiklandi,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Yazar bölümüne dokununca profili açılır. Anonim gönderide gerçek isim, fotoğraf
              // ve profil yoktur: takma ad ve avatar gösterilir, dokunulacak profil de yoktur.
              Expanded(
                child: InkWell(
                  onTap: profileGit && !anonim && yazar != null ? () => _profilAc(context) : null,
                  borderRadius: BorderRadius.circular(Olculer.kartKose),
                  child: Row(
                    children: [
                      if (anonim)
                        AnonimAvatar(kimlik: gonderi.anonimKimlik!, boyut: 40)
                      else
                        ProfilFotografi(
                          adSoyad: yazar?.adSoyad ?? '?',
                          fotograf: yazar?.fotograf,
                          boyut: 40,
                        ),
                      const SizedBox(width: Olculer.boslukM),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    anonim
                                        ? gonderi.anonimKimlik!.takmaAd
                                        : yazar?.adSoyad ?? 'Silinmiş hesap',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                                  ),
                                ),
                                if (anonim) ...[
                                  const SizedBox(width: 6),
                                  const AnonimEtiketi(),
                                ] else if (yazar != null && universiteDogrulandiMi(yazar)) ...[
                                  const SizedBox(width: 4),
                                  Icon(Icons.verified, size: 14, color: Renkler.petrolYazi),
                                ],
                              ],
                            ),
                            Text(
                              altSatir,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: YaziStilleri.bilgi,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Daha fazla',
                icon: Icon(Icons.more_horiz, color: Renkler.siyah),
                onPressed: () => _menuAc(context),
              ),
            ],
          ),
          if (incelemede) ...[
            const SizedBox(height: Olculer.boslukS),
            const UyariKutusu(
              baslik: 'Gönderin inceleniyor',
              aciklama: 'Şikâyetler nedeniyle yönetim bu gönderiyi inceleyene kadar kimse göremez.',
            ),
          ],
          if (gonderi.metin.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukM),
            Text.rich(
              _metinParcalari(gonderi.metin),
              maxLines: detay ? null : 6,
              overflow: detay ? TextOverflow.clip : TextOverflow.ellipsis,
              style: YaziStilleri.metin.copyWith(height: 1.45),
            ),
          ],
          if (gonderi.medya.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukM),
            _MedyaAlani(medya: gonderi.medya),
          ],
          const SizedBox(height: Olculer.boslukS),
          Row(
            children: [
              _EylemDugmesi(
                ikon: begendi ? Icons.favorite : Icons.favorite_border,
                renk: begendi ? Renkler.kirmiziYazi : Renkler.siyah,
                sayi: gonderi.begeniSayisi,
                ipucu: begendi ? 'Beğeniyi geri al' : 'Beğen',
                tiklandi: () {
                  if (islemYap(context, () => begeniyiDegistir(gonderi))) degisti();
                },
              ),
              _EylemDugmesi(
                ikon: Icons.chat_bubble_outline,
                sayi: gonderi.yorumSayisi,
                ipucu: 'Yorumlar',
                tiklandi: yorumTiklandi ?? tiklandi,
              ),
              const Spacer(),
              _EylemDugmesi(
                ikon: kaydetti ? Icons.bookmark : Icons.bookmark_border,
                ipucu: kaydetti ? 'Kaydedileni kaldır' : 'Kaydet',
                tiklandi: () {
                  if (islemYap(context, () => kaydetmeyiDegistir(gonderi))) degisti();
                },
              ),
              _EylemDugmesi(
                ikon: Icons.ios_share,
                ipucu: 'Paylaş',
                tiklandi: () => gonderiPaylasPenceresiGoster(context, gonderi),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // #etiketler kalın yazılır
  TextSpan _metinParcalari(String metin) {
    List<TextSpan> parcalar = [];
    int son = 0;
    for (RegExpMatch eslesme in RegExp(r'#[\p{L}\p{N}_]{2,30}', unicode: true).allMatches(metin)) {
      if (eslesme.start > son) parcalar.add(TextSpan(text: metin.substring(son, eslesme.start)));
      parcalar.add(
        TextSpan(
          text: eslesme.group(0),
          style: const TextStyle(fontWeight: YaziAgirligi.altBaslik),
        ),
      );
      son = eslesme.end;
    }
    if (son < metin.length) parcalar.add(TextSpan(text: metin.substring(son)));
    return TextSpan(children: parcalar);
  }

  // Yazarın profilini açar; dönüşte takip durumu değişmiş olabilir
  Future<void> _profilAc(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => KisiProfiliEkrani(eposta: gonderi.yazarEposta)),
    );
    if (context.mounted) degisti();
  }

  // ⋯ menüsü: kişinin yetkisine göre seçenekler
  Future<void> _menuAc(BuildContext context) async {
    Kullanici? ben = aktifKullanici;
    if (ben == null) return;
    bool anonim = gonderi.anonim;
    bool benim = gonderiSahibiMi(gonderi, ben);
    bool yonetim = ben.rol == rolAdmin;
    Kullanici? yazar = gonderiYazari(gonderi.yazarEposta); // anonimde null
    Grup? grup = gonderi.grupNo == null ? null : grupBul(gonderi.grupNo!);
    bool grupYoneticisi =
        grup != null && grupYoneticisiMi(grup, ben) && gonderi.durum == gonderiAktif;
    bool sabit = grup != null && gonderiSabitMi(grup, gonderi);
    // Grup yöneticisi, kendi yetkisi dahilindeki içeriği kaldırabilir (başkasının gönderisinde)
    bool grupKaldirabilir = !benim &&
        !yonetim &&
        gonderi.grupNo != null &&
        grupIcerigiYonetebilirMi(gonderi.grupNo!, ben, gonderi.yazarEposta);
    bool takipte = !anonim && takipEdiyorMu(ben.eposta, gonderi.yazarEposta);
    String? secim = await altPencere<String>(
      context,
      baslik: 'Gönderi',
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (grupYoneticisi)
            ProfilSatiri(
              ikon: sabit ? Icons.push_pin : Icons.push_pin_outlined,
              baslik: sabit ? 'Sabitlemeyi kaldır' : 'Grupta sabitle',
              tiklandi: () => Navigator.pop(pencere, 'sabitle'),
            ),
          if (benim) ...[
            ProfilSatiri(
              ikon: Icons.edit_outlined,
              baslik: 'Düzenle',
              tiklandi: () => Navigator.pop(pencere, 'duzenle'),
            ),
            ProfilSatiri(
              ikon: Icons.delete_outline,
              baslik: 'Sil',
              tiklandi: () => Navigator.pop(pencere, 'sil'),
            ),
          ] else if (yonetim) ...[
            ProfilSatiri(
              ikon: Icons.delete_outline,
              baslik: 'Gönderiyi kaldır',
              aciklama: 'Yönetim işlemi olarak kaydedilir',
              tiklandi: () => Navigator.pop(pencere, 'sil'),
            ),
            if (anonim) ...[
              ProfilSatiri(
                ikon: Icons.visibility_outlined,
                baslik: 'Sahibini göster',
                aciklama: 'Yalnızca şikâyet edilmiş gönderilerde; işlem geçmişine yazılır',
                tiklandi: () => Navigator.pop(pencere, 'sahibi'),
              ),
              ProfilSatiri(
                ikon: Icons.gavel,
                baslik: 'Anonim paylaşımı yasakla',
                aciklama: 'Kimliği görmeden ${varsayilanAnonimYasak.inDays} gün',
                tiklandi: () => Navigator.pop(pencere, 'yasakla'),
              ),
            ],
          ] else ...[
            if (grupKaldirabilir)
              ProfilSatiri(
                ikon: Icons.delete_outline,
                baslik: 'Gönderiyi kaldır',
                aciklama: 'Grup yöneticisi işlemi olarak kaydedilir',
                tiklandi: () => Navigator.pop(pencere, 'sil'),
              ),
            // Anonim gönderinin kimsesi yoktur: takip edilemez
            if (!anonim && yazar != null && profiliGorebilirMi(ben, yazar))
              ProfilSatiri(
                ikon: takipte ? Icons.person_remove_outlined : Icons.person_add_alt,
                baslik: takipte ? 'Takibi bırak' : 'Takip et',
                aciklama: yazar.adSoyad,
                tiklandi: () => Navigator.pop(pencere, 'takip'),
              ),
            ProfilSatiri(
              ikon: Icons.flag_outlined,
              baslik: 'Şikâyet et',
              tiklandi: () => Navigator.pop(pencere, 'sikayet'),
            ),
            ProfilSatiri(
              ikon: Icons.block,
              baslik: anonim ? 'Bu anonim kişiyi engelle' : 'Kullanıcıyı engelle',
              aciklama: anonim
                  ? 'Kimliğini görmezsin; onun anonim içerikleri sana görünmez'
                  : 'Birbirinizin gönderilerini ve yorumlarını görmezsiniz',
              tiklandi: () => Navigator.pop(pencere, 'engelle'),
            ),
          ],
        ],
      ),
    );
    if (secim == null || !context.mounted) return;

    switch (secim) {
      case 'duzenle':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => GonderiOlusturEkrani(gonderi: gonderi)),
        );
        degisti();
      case 'sabitle':
        islemYap(
          context,
          () => gonderiSabitlemeyiDegistir(grup!, gonderi),
        );
        degisti();
      case 'sil':
        bool onay = await onayPenceresiGoster(
          context,
          baslik: benim ? 'Gönderi silinsin mi?' : 'Gönderi kaldırılsın mı?',
          aciklama: 'Gönderi, beğenileri ve yorumlarıyla birlikte herkesten gizlenir.',
          onayYazisi: benim ? 'Sil' : 'Kaldır',
          tehlikeli: true,
        );
        if (!onay || !context.mounted) return;
        if (islemYap(
          context,
          () => gonderiyiSil(gonderi),
          basariMesaji: benim ? 'Gönderi silindi' : 'Gönderi kaldırıldı',
        )) {
          degisti();
        }
      case 'takip':
        islemYap(
          context,
          () => takipte ? takiptenCik(gonderi.yazarEposta) : takipEt(gonderi.yazarEposta),
          basariMesaji: takipte
              ? '${yazar?.adSoyad ?? 'Kişi'} takibi bırakıldı'
              : '${yazar?.adSoyad ?? 'Kişi'} takip ediliyor',
        );
        degisti();
      case 'sikayet':
        await sikayetPenceresiGoster(
          context,
          hedefTuru: hedefGonderi,
          hedefId: gonderi.id,
          baslik: 'Gönderiyi şikâyet et',
        );
        degisti();
      case 'engelle':
        bool onay = await onayPenceresiGoster(
          context,
          baslik: anonim
              ? '${gonderi.anonimKimlik!.takmaAd} engellensin mi?'
              : '${yazar?.adSoyad ?? 'Kullanıcı'} engellensin mi?',
          aciklama: anonim
              ? 'Kimliğini görmezsin. $anonimEngelKapsami '
                  'Engeli Profil → Engellediğim kişiler bölümünden kaldırabilirsin.'
              : 'Birbirinizi takip edemez, gönderilerinizi ve yorumlarınızı göremezsiniz. '
                  'Engeli Profil → Engellediğim kişiler bölümünden kaldırabilirsin.',
          onayYazisi: 'Engelle',
          tehlikeli: true,
        );
        if (!onay || !context.mounted) return;
        if (islemYap(
          context,
          () => anonim ? anonimYazariEngelle(gonderi.id) : kullaniciyiEngelle(gonderi.yazarEposta),
          basariMesaji: anonim ? 'Anonim kişi engellendi' : 'Kullanıcı engellendi',
        )) {
          degisti();
        }
      case 'sahibi':
        bool onay = await onayPenceresiGoster(
          context,
          baslik: 'Gönderinin sahibi gösterilsin mi?',
          aciklama: 'Anonimlik yalnızca şikâyet edilen gönderilerde kaldırılabilir. '
              'Bu işlem işlem geçmişine kaydedilir.',
          onayYazisi: 'Göster',
        );
        if (!onay || !context.mounted) return;
        Kullanici? sahip;
        if (islemYap(context, () => sahip = anonimGonderiSahibiniGor(gonderi))) {
          await _sahibiGoster(context, sahip!);
        }
      case 'yasakla':
        bool onay = await onayPenceresiGoster(
          context,
          baslik: 'Anonim paylaşım yasaklansın mı?',
          aciklama: 'Gönderinin sahibi ${varsayilanAnonimYasak.inDays} gün anonim paylaşım '
              'yapamaz. Kimliği görmene gerek yok; işlem geçmişine kaydedilir.',
          onayYazisi: 'Yasakla',
          tehlikeli: true,
        );
        if (!onay || !context.mounted) return;
        islemYap(
          context,
          () => anonimPaylasimYasagiVer(gonderi),
          basariMesaji: 'Anonim paylaşım yasağı verildi',
        );
    }
  }

  Future<void> _sahibiGoster(BuildContext context, Kullanici sahip) {
    return altPencere<void>(
      context,
      baslik: 'Gönderi sahibi',
      aciklama: 'Bu görüntüleme işlem geçmişine kaydedildi.',
      icerik: (pencere, yenile) => Row(
        children: [
          ProfilFotografi(adSoyad: sahip.adSoyad, fotograf: sahip.fotograf, boyut: 44),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sahip.adSoyad, style: YaziStilleri.kartBasligi.copyWith(fontSize: 15)),
                Text(sahip.eposta, style: YaziStilleri.bilgi),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Fotoğraflar: 1 tane geniş, 2 yan yana, 3-4 ikili ızgara
class _MedyaAlani extends StatelessWidget {
  final List<String> medya;

  const _MedyaAlani({required this.medya});

  @override
  Widget build(BuildContext context) {
    if (medya.length == 1) {
      return AspectRatio(aspectRatio: 16 / 10, child: _MedyaKutusu(kaynak: medya.first));
    }
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: GridView.count(
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: [for (String kaynak in medya) _MedyaKutusu(kaynak: kaynak)],
      ),
    );
  }
}

class _MedyaKutusu extends StatelessWidget {
  final String kaynak; // fotoğrafın adresi (ortak/fotograf.dart)

  const _MedyaKutusu({required this.kaynak});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: gorselGosterilirMi(kaynak)
          ? KapakGorseli(
              gorsel: kaynak,
              ikon: Icons.image_outlined,
              renk: Renkler.acikGri,
              ikonRengi: Renkler.yaziGrisi,
            )
          : Container(
              color: Renkler.acikGri,
              alignment: Alignment.center,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    kaynak == 'Kamera' ? Icons.photo_camera_outlined : Icons.photo_outlined,
                    color: Renkler.yaziGrisi,
                  ),
                  const SizedBox(height: 4),
                  Text('Fotoğraf · $kaynak', style: YaziStilleri.bilgi),
                ],
              ),
            ),
    );
  }
}

class _EylemDugmesi extends StatelessWidget {
  final IconData ikon;
  final Color? renk; // null: metin rengi
  final int? sayi;
  final String ipucu;
  final void Function()? tiklandi;

  const _EylemDugmesi({
    required this.ikon,
    required this.ipucu,
    this.renk,
    this.sayi,
    this.tiklandi,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ipucu,
      child: InkWell(
        onTap: tiklandi,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Olculer.boslukS),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(ikon, size: 22, color: renk ?? Renkler.siyah),
                if (sayi != null) ...[
                  const SizedBox(width: 4),
                  Text('$sayi', style: YaziStilleri.etiket),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
