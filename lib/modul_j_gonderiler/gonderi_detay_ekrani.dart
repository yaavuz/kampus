import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'anonim_bilesenleri.dart';
import 'anonim_islemleri.dart';
import 'gonderi_islemleri.dart';
import 'gonderi_karti.dart';
import 'gonderi_verileri.dart';
import 'kisi_profili_ekrani.dart';
import 'sikayet_verileri.dart';

// EKRAN 14a — GÖNDERİ DETAYI VE YORUMLAR (Modül J)
// Gönderinin tamamı, yorumlar ve cevaplar. Altta yorum yazma alanı.
class GonderiDetayEkrani extends StatefulWidget {
  final Gonderi gonderi;

  const GonderiDetayEkrani({super.key, required this.gonderi});

  @override
  State<GonderiDetayEkrani> createState() => _GonderiDetayEkraniState();
}

class _GonderiDetayEkraniState extends State<GonderiDetayEkrani> {
  final _yorumKontrolcu = TextEditingController();
  final _odak = FocusNode();
  GonderiYorumu? _cevaplanan;

  @override
  void dispose() {
    _yorumKontrolcu.dispose();
    _odak.dispose();
    super.dispose();
  }

  void _yenile() {
    if (mounted) setState(() {});
  }

  void _yorumGonder() {
    if (_yorumKontrolcu.text.trim().isEmpty) return;
    bool basarili = islemYap(
      context,
      () => yorumYap(widget.gonderi, _yorumKontrolcu.text, cevaplanan: _cevaplanan),
    );
    if (basarili) {
      _yorumKontrolcu.clear();
      _odak.unfocus();
      setState(() => _cevaplanan = null);
    }
  }

  Future<void> _yorumMenusu(GonderiYorumu yorum) async {
    Kullanici? ben = aktifKullanici;
    if (ben == null) return;
    bool benim = yorumSahibiMi(yorum, ben);
    String? secim = await altPencere<String>(
      context,
      baslik: 'Yorum',
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (yorumuKaldirabilirMi(yorum))
            ProfilSatiri(
              ikon: Icons.delete_outline,
              baslik: benim ? 'Yorumu sil' : 'Yorumu kaldır',
              tiklandi: () => Navigator.pop(pencere, 'sil'),
            ),
          if (!benim && ben.rol != rolAdmin)
            ProfilSatiri(
              ikon: Icons.flag_outlined,
              baslik: 'Şikâyet et',
              tiklandi: () => Navigator.pop(pencere, 'sikayet'),
            ),
          // Gönderi sahibinin anonim yorumunu yazan kişiyi tanımadan engelleyebilirsin
          if (!benim && yorum.anonim && ben.rol != rolAdmin)
            ProfilSatiri(
              ikon: Icons.block,
              baslik: 'Bu anonim kişiyi engelle',
              aciklama: 'Kimliğini görmezsin; onun anonim içerikleri sana görünmez',
              tiklandi: () => Navigator.pop(pencere, 'engelle'),
            ),
        ],
      ),
    );
    if (secim == null || !mounted) return;
    if (secim == 'engelle') {
      bool onay = await onayPenceresiGoster(
        context,
        baslik: '${yorum.anonimKimlik!.takmaAd} engellensin mi?',
        aciklama: '$anonimEngelKapsami '
            'Engeli Profil → Engellediğim kişiler bölümünden kaldırabilirsin.',
        onayYazisi: 'Engelle',
        tehlikeli: true,
      );
      if (!onay || !mounted) return;
      islemYap(
        context,
        () => anonimYazariEngelle(yorum.id),
        basariMesaji: 'Anonim kişi engellendi',
      );
      // Engel, bu gönderiyi de görünmez yapabilir
      if (!gonderiGorunurMu(widget.gonderi)) {
        Navigator.pop(context);
        return;
      }
    } else if (secim == 'sil') {
      bool onay = await onayPenceresiGoster(
        context,
        baslik: 'Yorum silinsin mi?',
        aciklama: 'Yoruma verilen cevaplar da görünmez olur.',
        onayYazisi: 'Sil',
        tehlikeli: true,
      );
      if (!onay || !mounted) return;
      islemYap(context, () => yorumuSil(yorum), basariMesaji: 'Yorum kaldırıldı');
    } else {
      await sikayetPenceresiGoster(
        context,
        hedefTuru: hedefYorum,
        hedefId: yorum.id,
        baslik: 'Yorumu şikâyet et',
      );
    }
    _yenile();
  }

  @override
  Widget build(BuildContext context) {
    Gonderi gonderi = widget.gonderi;
    Kullanici? ben = aktifKullanici;

    // Gönderi bu arada silindi / gizlendi / engel nedeniyle görünmez olduysa
    if (!gonderiGorunurMu(gonderi)) {
      return const YetkisizEkran(
        baslik: 'Bu gönderiye ulaşamıyorsun',
        aciklama: 'Gönderi silinmiş, incelemeye alınmış ya da görünürlüğü değişmiş olabilir.',
      );
    }
    List<GonderiYorumu> anaYorumlar = gonderiAnaYorumlari(gonderi);
    bool yorumYapabilir = ben != null && ben.rol != rolAdmin && gonderi.durum == gonderiAktif;
    bool dogrulanmamis = ben != null && ben.rol != rolAdmin && !universiteDogrulandiMi(ben);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Olculer.sayfaKenari,
                  Olculer.boslukL,
                  Olculer.sayfaKenari,
                  Olculer.boslukL,
                ),
                children: [
                  const FormUstBasligi(baslik: 'Gönderi'),
                  const SizedBox(height: Olculer.boslukL),
                  GonderiKarti(
                    gonderi: gonderi,
                    detay: true,
                    yorumTiklandi: () => _odak.requestFocus(),
                    degisti: () {
                      // Silinirse ya da engellenirse bu ekranda gösterecek bir şey kalmaz
                      if (!gonderiGorunurMu(gonderi)) {
                        Navigator.pop(context);
                      } else {
                        _yenile();
                      }
                    },
                  ),
                  BolumBasligi(yazi: 'Yorumlar (${gonderi.yorumSayisi})'),
                  if (anaYorumlar.isEmpty)
                    const BosDurum(
                      ikon: Icons.chat_bubble_outline,
                      baslik: 'Henüz yorum yok',
                      aciklama: 'İlk yorumu sen yaz.',
                      veri: ['gonderiYorumlari'],
                    ),
                  for (GonderiYorumu yorum in anaYorumlar) ...[
                    _yorumSatiri(yorum),
                    for (GonderiYorumu cevap in yorumCevaplari(yorum))
                      Padding(
                        padding: const EdgeInsets.only(left: 36),
                        child: _yorumSatiri(cevap, cevaplanabilir: false, ust: yorum),
                      ),
                  ],
                ],
              ),
            ),
            if (yorumYapabilir) _yazmaAlani(dogrulanmamis),
          ],
        ),
      ),
    );
  }

  // Yorumcunun adına ya da fotoğrafına dokununca profili açılır (anonim yorumda yazar null verilir)
  Widget _profileDokunulur(Kullanici? yazar, Widget cocuk) {
    if (yazar == null) return cocuk;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => KisiProfiliEkrani(eposta: yazar.eposta)),
        );
        if (mounted) setState(() {});
      },
      child: cocuk,
    );
  }

  Widget _yorumSatiri(GonderiYorumu yorum, {bool cevaplanabilir = true, GonderiYorumu? ust}) {
    Kullanici? yazar = gonderiYazari(yorum.yazarEposta);
    bool gonderiSahibi = yorumuGonderiSahibiYazdiMi(yorum);
    return Padding(
      padding: const EdgeInsets.only(bottom: Olculer.boslukM),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Anonim yorumda gerçek isim ve fotoğraf yoktur: gönderideki takma kimlik görünür
          if (yorum.anonim)
            AnonimAvatar(kimlik: yorum.anonimKimlik!, boyut: 30)
          else
            _profileDokunulur(
              yazar,
              ProfilFotografi(
                adSoyad: yazar?.adSoyad ?? '?',
                fotograf: yazar?.fotograf,
                boyut: 30,
              ),
            ),
          const SizedBox(width: Olculer.boslukS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: _profileDokunulur(
                        yorum.anonim ? null : yazar,
                        Text(
                          yorum.anonim
                              ? yorum.anonimKimlik!.takmaAd
                              : yazar?.adSoyad ?? 'Silinmiş hesap',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.etiket,
                        ),
                      ),
                    ),
                    if (gonderiSahibi) ...[
                      const SizedBox(width: 6),
                      TurEtiketi(yazi: 'Yazar', zemin: Renkler.acikGri),
                    ],
                    const SizedBox(width: 6),
                    Text(gonderiZamani(yorum.zaman), style: YaziStilleri.bilgi),
                  ],
                ),
                const SizedBox(height: 2),
                Text(yorum.metin, style: YaziStilleri.metin),
                if (cevaplanabilir && aktifKullanici?.rol != rolAdmin)
                  TextButton(
                    onPressed: () {
                      setState(() => _cevaplanan = yorum);
                      _odak.requestFocus();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: Renkler.yaziGrisi,
                      minimumSize: const Size(0, 36),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text('Cevapla', style: YaziStilleri.bilgi),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Yorum seçenekleri',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.more_horiz, size: 20, color: Renkler.yaziGrisi),
            onPressed: () => _yorumMenusu(yorum),
          ),
        ],
      ),
    );
  }

  Widget _yazmaAlani(bool dogrulanmamis) {
    if (dogrulanmamis) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Olculer.boslukL),
        decoration: BoxDecoration(
          color: Renkler.zemin,
          border: Border(top: BorderSide(color: Renkler.gri, width: 0.5)),
        ),
        child: Text(
          'Yorum yapmak için önce Profil → Üniversite doğrulaması bölümünden üniversiteni doğrula.',
          style: YaziStilleri.bilgi,
        ),
      );
    }
    Kullanici? cevapYazari = _cevaplanan == null ? null : gonderiYazari(_cevaplanan!.yazarEposta);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukS,
        Olculer.boslukS,
        Olculer.boslukS,
      ),
      decoration: BoxDecoration(
        color: Renkler.zemin,
        border: Border(top: BorderSide(color: Renkler.gri, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_cevaplanan != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${cevapYazari?.adSoyad ?? 'Yoruma'} cevap veriyorsun',
                    style: YaziStilleri.bilgi,
                  ),
                ),
                IconButton(
                  tooltip: 'Cevabı iptal et',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _cevaplanan = null),
                ),
              ],
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _yorumKontrolcu,
                  focusNode: _odak,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: enFazlaYorumUzunlugu,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _yorumGonder(),
                  decoration: InputDecoration(
                    hintText: 'Yorum yaz',
                    counterText: '',
                    filled: true,
                    fillColor: Renkler.kartZemini,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: Olculer.boslukXs),
              IconButton(
                tooltip: 'Yorumu gönder',
                icon: Icon(Icons.send, color: Renkler.petrolYazi),
                onPressed: _yorumGonder,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
