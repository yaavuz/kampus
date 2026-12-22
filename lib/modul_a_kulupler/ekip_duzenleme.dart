import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';
import 'yonetim_bilesenleri.dart';

// YÖNETİM EKİBİ DÜZENLEME (Kulübü yönet panelinden açılan pencere)
// Yeni yönetici eklenir ya da var olanın görevi / yetkileri değişir, ekipten çıkarılır.
// Yalnızca vereni elinde olan ve devredilebilir yetkiler listelenir; kurallar
// kulup_yetkileri.dart'ta tekrar kontrol edilir. Döner: ekipte değişiklik olduysa true.
Future<bool> ekipUyesiDuzenle(BuildContext context, Kulup kulup, {KulupYonetici? mevcut}) async {
  Kullanici? veren = aktifKullanici;
  // Verilebilecek yetkiler: devredilebilir + verende olan
  Set<String> verenin = kulupYetkileri(kulup, veren);
  List<String> verilebilir = [
    for (String yetki in tumYetkiler)
      if (!devredilemezYetkiler.contains(yetki) && verenin.contains(yetki)) yetki,
  ];
  bool yetkiVerebilir = verenin.contains(yetkiYetkiAta);

  // Eklenebilecek kişiler: kulübün kayıtlı, askıda olmayan, henüz yönetici olmayan üyeleri
  List<Kullanici> adaylar = [
    for (Kullanici kisi in kayitliUyeler(kulup))
      if (kisi.rol != rolAdmin &&
          kulupGorevi(kulup, kisi) == null &&
          !uyeBilgisi(kulup, kisi.adSoyad).askida)
        kisi,
  ];

  String? seciliEposta = mevcut?.eposta;
  Set<String> yetkiler = {...?mevcut?.yetkiler};
  TextEditingController gorev = TextEditingController(text: mevcut?.gorev ?? '');
  String? hata;
  bool degisti = false;

  String baslik =
      mevcut == null ? 'Yönetici ekle' : (kullaniciBul(mevcut.eposta)?.adSoyad ?? mevcut.eposta);

  await altPencere<void>(
    context,
    baslik: baslik,
    aciklama: mevcut == null
        ? 'Kulüp üyelerinden birini yönetim ekibine al ve yetkilerini seç.'
        : 'Görevini ve yetkilerini değiştir ya da ekipten çıkar.',
    icerik: (pencere, yenile) {
      void kaydet() {
        try {
          if (seciliEposta == null) throw const YetkiHatasi('Önce bir üye seç');
          if (mevcut == null) {
            yoneticiEkle(kulup, seciliEposta!, gorev.text, yetkiler);
          } else {
            yoneticiyiGuncelle(kulup, mevcut.eposta, yetkiler, gorev: gorev.text);
          }
        } on YetkiHatasi catch (h) {
          yenile(() => hata = h.mesaj);
          return;
        }
        degisti = true;
        Navigator.pop(pencere);
        mesajGoster(context, mevcut == null ? 'Yönetici eklendi' : 'Yetkiler güncellendi');
      }

      Future<void> cikar() async {
        bool onay = await onayPenceresiGoster(
          pencere,
          baslik: '$baslik ekipten çıkarılsın mı?',
          aciklama: 'Bütün yönetim yetkileri kaldırılır; kulübün üyesi olarak kalır.',
          onayYazisi: 'Ekipten çıkar',
          tehlikeli: true,
        );
        if (!onay || !pencere.mounted) return;
        try {
          yoneticiCikar(kulup, mevcut!.eposta);
        } on YetkiHatasi catch (h) {
          yenile(() => hata = h.mesaj);
          return;
        }
        degisti = true;
        Navigator.pop(pencere);
        mesajGoster(context, '$baslik ekipten çıkarıldı');
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mevcut == null) ...[
            Text('Üye', style: YaziStilleri.etiket),
            const SizedBox(height: Olculer.boslukS),
            if (adaylar.isEmpty)
              const BilgiKutusu(
                ikon: Icons.person_search_outlined,
                baslik: 'Eklenebilecek üye yok',
                aciklama: 'Yönetici olacak kişinin önce kulübe üye olması gerekir.',
              ),
            for (Kullanici aday in adaylar)
              Kart(
                disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
                icBosluk: const EdgeInsets.symmetric(horizontal: Olculer.boslukM, vertical: 10),
                tiklandi: () => yenile(() => seciliEposta = aday.eposta),
                child: Row(
                  children: [
                    KisiAvatari(ad: aday.adSoyad, boyut: 34),
                    const SizedBox(width: Olculer.boslukM),
                    Expanded(
                      child: Text(
                        aday.adSoyad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                      ),
                    ),
                    Icon(
                      seciliEposta == aday.eposta
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: Renkler.petrolYazi,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: Olculer.boslukL),
          ],
          GirisAlani(
            etiket: 'Görev',
            ipucu: 'Örn. Başkan yardımcısı',
            ikon: Icons.badge_outlined,
            kontrolcu: gorev,
          ),
          const SizedBox(height: Olculer.boslukS),
          KompaktSegment(
            secenekler: const ['Başkan yardımcısı', 'Genel sekreter', 'Etkinlik koordinatörü'],
            secili: gorev.text.trim(),
            degisti: (secenek) => yenile(() => gorev.text = secenek),
          ),
          const BolumBasligi(yazi: 'Yetkiler'),
          if (!yetkiVerebilir)
            const BilgiKutusu(
              ikon: Icons.lock_outline,
              baslik: 'Yetki veremezsin',
              aciklama: 'Yetkileri yalnızca kulüp başkanı verir.',
            )
          else ...[
            Text(
              'Ekibi yönetme ve yetki verme başkana özeldir, devredilemez.',
              style: YaziStilleri.bilgi,
            ),
            const SizedBox(height: Olculer.boslukS),
            for (String yetki in verilebilir)
              AyarAnahtari(
                ikon: Icons.verified_user_outlined,
                baslik: yetkiAdlari[yetki]!,
                deger: yetkiler.contains(yetki),
                degisti: (acik) => yenile(() {
                  acik ? yetkiler.add(yetki) : yetkiler.remove(yetki);
                }),
              ),
          ],
          if (hata != null) ...[
            const SizedBox(height: Olculer.boslukM),
            UyariKutusu(baslik: 'Kaydedilemedi', aciklama: hata!),
          ],
          const SizedBox(height: Olculer.boslukXl),
          AnaButon(yazi: mevcut == null ? 'Ekibe ekle' : 'Kaydet', tiklandi: kaydet),
          if (mevcut != null) ...[
            const SizedBox(height: Olculer.boslukS),
            IkincilButon(
              yazi: 'Ekipten çıkar',
              ikon: Icons.person_remove_outlined,
              tiklandi: cikar,
            ),
          ],
        ],
      );
    },
  );
  return degisti;
}
