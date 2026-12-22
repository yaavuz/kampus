import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_j_gonderiler/sosyal_tasima.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// MODÜL E — PROFİL: ortak parçalar
//  • ProfilFotografi  → yuvarlak profil fotoğrafı; yoksa baş harfler
//  • ProfilSatiri     → profil menüsündeki ikonlu satır (ör. "Şifre değiştir")
//  • profilBaglantilariniGuncelle → e-posta / ad değişince ilgili kayıtları günceller

// Profil fotoğrafı: fotoğraf yoksa kişinin renginde baş harfler.
// `duzenlenebilir` ise sağ altta kamera rozeti çıkar ve dokunulabilir.
class ProfilFotografi extends StatelessWidget {
  final String adSoyad;
  final String? fotograf; // fotoğrafın adresi (ortak/fotograf.dart); null ise yok
  final double boyut;
  final void Function()? tiklandi;
  final bool duzenlenebilir;

  const ProfilFotografi({
    super.key,
    required this.adSoyad,
    this.fotograf,
    this.boyut = 96,
    this.tiklandi,
    this.duzenlenebilir = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget daire = Container(
      width: boyut,
      height: boyut,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Renkler.avatarTonu(adSoyad),
      ),
      child: Text(
        basHarfler(adSoyad),
        style: TextStyle(
          fontFamily: YaziTipi.ana,
          fontSize: boyut * 0.36,
          fontWeight: YaziAgirligi.anaBaslik,
          letterSpacing: -0.5,
          color: Colors.white,
        ),
      ),
    );
    daire = YuvarlakFotograf(yol: fotograf, boyut: boyut, yedek: daire);

    return Semantics(
      button: tiklandi != null,
      label: duzenlenebilir ? 'Profil fotoğrafını değiştir' : 'Profil: $adSoyad',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tiklandi,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            daire,
            if (duzenlenebilir)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: boyut * 0.34,
                  height: boyut * 0.34,
                  decoration: BoxDecoration(
                    color: Renkler.zemin,
                    shape: BoxShape.circle,
                    border: Border.all(color: Renkler.acikGri, width: 2),
                  ),
                  child:
                      Icon(Icons.photo_camera_outlined, size: boyut * 0.18, color: Renkler.siyah),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Profil menüsündeki satır: ikon kutusu, başlık, açıklama ve ok
class ProfilSatiri extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? aciklama;
  final void Function() tiklandi;

  const ProfilSatiri({
    super.key,
    required this.ikon,
    required this.baslik,
    this.aciklama,
    required this.tiklandi,
  });

  @override
  Widget build(BuildContext context) {
    return Kart(
      tiklandi: tiklandi,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Renkler.zemin,
              borderRadius: BorderRadius.circular(Olculer.boslukM - 2),
            ),
            child: Icon(ikon, size: 19, color: Renkler.siyah),
          ),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(baslik, style: YaziStilleri.kartBasligi.copyWith(fontSize: 14)),
                if (aciklama != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    aciklama!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.bilgi,
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
        ],
      ),
    );
  }
}

// Katılımlar ve başvurular kullanıcıya e-postayla, kulüp üye listeleri ad
// soyadla bağlı. Profilde bunlar değişince eski kayıtlar da yeni bilgiye
// taşınır; böylece öğrencinin katılımları ve başvuruları kaybolmaz.
void profilBaglantilariniGuncelle({
  required String eskiEposta,
  required String yeniEposta,
  required String eskiAd,
  required String yeniAd,
}) {
  if (eskiEposta != yeniEposta) {
    for (Katilim katilim in katilimlar) {
      if (katilim.eposta == eskiEposta) katilim.eposta = yeniEposta;
    }
    for (Basvuru basvuru in basvurular) {
      if (basvuru.basvuranEposta == eskiEposta) basvuru.basvuranEposta = yeniEposta;
    }
    // Gönderiler, yorumlar, takipler, engeller, kaydedilenler ve anonim sahiplik
    sosyalVerileriTasi(eskiEposta, yeniEposta);
  }
  if (eskiAd != yeniAd) {
    for (Kulup kulup in kulupler) {
      int sira = kulup.uyeler.indexOf(eskiAd);
      if (sira == -1) continue;
      ayniAdliUyeyiAyir(kulup, yeniAd); // yeni adı taşıyan başka üyeyle karışmasın
      kulup.uyeler[sira] = yeniAd;
    }
  }
  // Kulüp başkanlığı, yönetim ekibi, davetler ve üye görevleri de taşınır
  kulupBaglantilariniGuncelle(
    eskiEposta: eskiEposta,
    yeniEposta: yeniEposta,
    eskiAd: eskiAd,
    yeniAd: yeniAd,
  );
}

// Gönderi · Takipçi · Takip sayıları. Takipçi ve takip kutuları, ilgili listeye gidiliyorsa
// dokunulabilir (liste gizliyse null verilir: sayı görünür, dokunulmaz).
class ProfilSayaclari extends StatelessWidget {
  final int gonderi;
  final int takipci;
  final int takip;
  final void Function()? takipciTiklandi;
  final void Function()? takipTiklandi;

  const ProfilSayaclari({
    super.key,
    required this.gonderi,
    required this.takipci,
    required this.takip,
    this.takipciTiklandi,
    this.takipTiklandi,
  });

  Widget _kutu(String etiket, int sayi, void Function()? tiklandi) {
    return Expanded(
      child: Semantics(
        button: tiklandi != null,
        label: '$sayi $etiket',
        excludeSemantics: true,
        child: InkWell(
          onTap: tiklandi,
          borderRadius: BorderRadius.circular(Olculer.kartKose),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Olculer.boslukS),
            child: Column(
              children: [
                Text(
                  '$sayi',
                  style: YaziStilleri.altBaslik.copyWith(fontWeight: YaziAgirligi.anaBaslik),
                ),
                Text(etiket, style: YaziStilleri.bilgi),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _kutu('Gönderi', gonderi, null),
        _kutu('Takipçi', takipci, takipciTiklandi),
        _kutu('Takip', takip, takipTiklandi),
      ],
    );
  }
}
