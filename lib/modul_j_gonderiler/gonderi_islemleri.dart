import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_p_hikayeler/hikaye_verileri.dart' show kisiAdi;
import '../ortak/form_bilesenleri.dart' show onayPenceresiGoster;
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';
import 'sikayet_verileri.dart';

// MODÜL J — Gönderi ve yorumlar için ortak alt pencereler (şikâyet, paylaşma)

// Şikâyet nedeni seçtirir ve şikâyeti kaydeder. "Diğer" seçilirse kısa açıklama istenir.
Future<void> sikayetPenceresiGoster(
  BuildContext context, {
  required String hedefTuru,
  required String hedefId,
  String baslik = 'Şikâyet et',
  String bilgi = 'Şikâyetin yönetime iletilir, karşı taraf kimin şikâyet ettiğini görmez.',
}) async {
  String? neden = await altPencere<String>(
    context,
    baslik: baslik,
    aciklama: bilgi,
    icerik: (pencere, yenile) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (String secenek in sikayetNedenleri)
          ProfilSatiri(
            ikon: Icons.flag_outlined,
            baslik: secenek,
            tiklandi: () => Navigator.pop(pencere, secenek),
          ),
      ],
    ),
  );
  if (neden == null || !context.mounted) return;

  String aciklama = '';
  if (neden == 'Diğer') {
    String? yazilan = await metinSor(
      context,
      baslik: 'Ne oldu?',
      etiket: 'Açıklama',
      ipucu: 'Kısaca anlat',
      onayYazisi: 'Gönder',
      enAz: 5,
      satir: 3,
    );
    if (yazilan == null || !context.mounted) return;
    aciklama = yazilan;
  }
  islemYap(
    context,
    () => sikayetEt(hedefTuru, hedefId, neden, aciklama: aciklama),
    basariMesaji: 'Şikâyetin alındı, teşekkürler',
  );
}

// Hikâye ve "şu an" paylaşımının seçenekleri: şikâyet et ya da paylaşan kişiyi engelle.
// Kişi engellendiyse true döner (içeriği ekrandan kalkmalıdır).
Future<bool> icerikSecenekleriGoster(
  BuildContext context, {
  required String hedefTuru,
  required String hedefId,
  required String yazarEposta,
  required String sikayetBasligi,
}) async {
  String ad = kisiAdi(yazarEposta);
  bool hesabiVar = gonderiYazari(yazarEposta) != null; // hesabı olmayan örnek kişi engellenemez
  bool sikayetEdildi = sikayetEttiMi(hedefTuru, hedefId);
  String? secim = await altPencere<String>(
    context,
    baslik: ad,
    icerik: (pencere, yenile) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfilSatiri(
          ikon: Icons.flag_outlined,
          baslik: sikayetEdildi ? 'Şikâyet edildi' : 'Şikâyet et',
          aciklama: sikayetEdildi ? 'Yönetim inceliyor' : null,
          tiklandi: () => Navigator.pop(pencere, sikayetEdildi ? null : 'sikayet'),
        ),
        if (hesabiVar)
          ProfilSatiri(
            ikon: Icons.block,
            baslik: 'Kişiyi engelle',
            aciklama: 'Birbirinizin paylaşımlarını görmezsiniz',
            tiklandi: () => Navigator.pop(pencere, 'engelle'),
          ),
      ],
    ),
  );
  if (secim == null || !context.mounted) return false;
  if (secim == 'sikayet') {
    await sikayetPenceresiGoster(
      context,
      hedefTuru: hedefTuru,
      hedefId: hedefId,
      baslik: sikayetBasligi,
    );
    return false;
  }
  bool onay = await onayPenceresiGoster(
    context,
    baslik: '$ad engellensin mi?',
    aciklama: 'Birbirinizi takip edemez, paylaşımlarınızı ve yorumlarınızı göremezsiniz. '
        'Engeli Profil → Engellediğim kişiler bölümünden kaldırabilirsin.',
    onayYazisi: 'Engelle',
    tehlikeli: true,
  );
  if (!onay || !context.mounted) return false;
  return islemYap(
    context,
    () => kullaniciyiEngelle(yazarEposta),
    basariMesaji: 'Kullanıcı engellendi',
  );
}

// Gönderiyi paylaşma: bağlantıyı kopyala ya da uygulama içinden birine mesaj olarak gönder
Future<void> gonderiPaylasPenceresiGoster(BuildContext context, Gonderi gonderi) async {
  String? secim = await altPencere<String>(
    context,
    baslik: 'Gönderiyi paylaş',
    icerik: (pencere, yenile) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ProfilSatiri(
          ikon: Icons.link,
          baslik: 'Bağlantıyı kopyala',
          tiklandi: () => Navigator.pop(pencere, 'baglanti'),
        ),
        ProfilSatiri(
          ikon: Icons.send_outlined,
          baslik: 'Mesajla gönder',
          aciklama: 'Kampüsteki birine özel mesaj olarak',
          tiklandi: () => Navigator.pop(pencere, 'mesaj'),
        ),
      ],
    ),
  );
  if (secim == null || !context.mounted) return;

  if (secim == 'baglanti') {
    await Clipboard.setData(ClipboardData(text: 'kampus360://gonderi/${gonderi.id}'));
    if (context.mounted) mesajGoster(context, 'Bağlantı kopyalandı');
    return;
  }

  // Gönderiyi görebilen kişilere gönderilir (görünürlük kuralı bozulmasın)
  List<Kullanici> kisiler = [
    for (Kullanici kisi in mesajAtilabilecekler())
      if (kisi.rol != rolAdmin && gonderiGorunurMu(gonderi, kisi)) kisi,
  ];
  Kullanici? alici = await altPencere<Kullanici>(
    context,
    baslik: 'Kime gönderilsin?',
    icerik: (pencere, yenile) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (kisiler.isEmpty)
          BosYazi('Gönderebileceğin kimse yok', veri: const ['kisiler'], stil: YaziStilleri.bilgi),
        for (Kullanici kisi in kisiler)
          Kart(
            disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
            tiklandi: () => Navigator.pop(pencere, kisi),
            child: Row(
              children: [
                ProfilFotografi(adSoyad: kisi.adSoyad, fotograf: kisi.fotograf, boyut: 36),
                const SizedBox(width: Olculer.boslukM),
                Expanded(
                  child: Text(
                    kisi.adSoyad,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
  if (alici == null || !context.mounted) return;

  String yazar = gonderi.anonim
      ? gonderi.anonimKimlik!.takmaAd
      : gonderiYazari(gonderi.yazarEposta)?.adSoyad ?? 'Bir öğrenci';
  String ozet = gonderi.metin.length > 120 ? '${gonderi.metin.substring(0, 120)}…' : gonderi.metin;
  islemYap(
    context,
    () => mesajGonder(
      sohbetBaslat(alici),
      'Sana bir gönderi paylaştı — $yazar: ${ozet.isEmpty ? '(fotoğraf)' : ozet}\n'
      'kampus360://gonderi/${gonderi.id}',
    ),
    basariMesaji: '${alici.adSoyad} kişisine gönderildi',
  );
}
