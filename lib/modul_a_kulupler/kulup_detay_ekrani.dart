import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import '../modul_b_etkinlikler/etkinlik_karti.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_yonetimi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'kulup_yetkileri.dart';
import 'kulup_yonetim_ekrani.dart';
import 'kulup_verileri.dart';
import 'yonetim_bilesenleri.dart';
import 'uyelik_basvurusu_ekrani.dart';

// EKRAN 3b — KULÜP DETAYI (Modül A)
// Kulüp bilgileri, kulübün etkinlikleri ve üyelik başvurusu butonu.
class KulupDetayEkrani extends StatefulWidget {
  final Kulup kulup;
  final Object? heroEtiketi; // karttan gelirken fotoğraf kayarak büyür

  const KulupDetayEkrani({super.key, required this.kulup, this.heroEtiketi});

  @override
  State<KulupDetayEkrani> createState() => _KulupDetayEkraniState();
}

class _KulupDetayEkraniState extends State<KulupDetayEkrani> {
  @override
  Widget build(BuildContext context) {
    Kulup kulup = widget.kulup;

    // Bu kulübün düzenlediği etkinlikleri bul
    List<Etkinlik> kulubunEtkinlikleri = [];
    for (Etkinlik etkinlik in etkinlikler) {
      if (!etkinlik.kisiEtkinligi &&
          etkinlik.duzenleyen == kulup.ad &&
          etkinlikGorunurMu(etkinlik)) {
        kulubunEtkinlikleri.add(etkinlik);
      }
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetayBasligi(
              ikon: kulup.ikon,
              arkaPlanRengi: kulup.renk,
              ikonRengi: kulup.ikonRengi,
              baslik: kulup.ad,
              etiket: kulup.kategori,
              gorsel: kulup.kapak,
              heroEtiketi: widget.heroEtiketi,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Olculer.sayfaKenari,
                Olculer.boslukXl,
                Olculer.sayfaKenari,
                Olculer.boslukXxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (kulup.logo != null) ...[
                    Semantics(
                      image: true,
                      label: '${kulup.ad} logosu',
                      child: ClipOval(
                        child: SizedBox.square(dimension: 64, child: Fotograf(yol: kulup.logo!)),
                      ),
                    ),
                    const SizedBox(height: Olculer.boslukM),
                  ],
                  DetayBilgiKarti(
                    bilgiler: [
                      DetayBilgi(Icons.people_outline, 'Üyeler', '${kulup.uyeSayisi} üye'),
                      DetayBilgi(Icons.event_repeat_outlined, 'Toplantı', 'Her ${kulup.toplanti}'),
                      DetayBilgi(Icons.place_outlined, 'Yer', kulup.yer),
                    ],
                  ),
                  const BolumBasligi(yazi: 'Hakkında'),
                  Text(kulup.aciklama, style: YaziStilleri.metin.copyWith(height: 1.5)),
                  const BolumBasligi(yazi: 'Kulübün etkinlikleri'),
                  if (kulubunEtkinlikleri.isEmpty)
                    const BosYazi('Henüz etkinlik yok', veri: ['etkinlikler']),
                  // Her etkinlik için fotoğraflı liste kartı; dokununca etkinlik detayı açılır
                  for (Etkinlik etkinlik in kulubunEtkinlikleri)
                    EtkinlikKarti(
                      etkinlik: etkinlik,
                      gecmis: !yaklasanMi(etkinlik, bugun),
                      heroEtiketi: etkinlikHeroEtiketi(etkinlik, 'kulup-detay'),
                      tiklandi: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => EtkinlikDetayEkrani(
                              etkinlik: etkinlik,
                              heroEtiketi: etkinlikHeroEtiketi(etkinlik, 'kulup-detay'),
                            ),
                          ),
                        );
                        setState(() {}); // katılımcı sayısı değişmiş olabilir
                      },
                    ),
                  if (kulup.eposta.isNotEmpty || kulup.instagram.isNotEmpty) ...[
                    const BolumBasligi(yazi: 'İletişim'),
                    DetayBilgiKarti(
                      bilgiler: [
                        if (kulup.eposta.isNotEmpty)
                          DetayBilgi(Icons.mail_outline, 'E-posta', kulup.eposta),
                        if (kulup.instagram.isNotEmpty)
                          DetayBilgi(Icons.alternate_email, 'Instagram', kulup.instagram),
                      ],
                    ),
                  ],
                  const SizedBox(height: Olculer.boslukL),
                  _uyelikAlani(kulup),
                  // Yalnızca bu kulübün başkanı ve yönetim ekibi görür
                  if (kulupYoneticisiMi(kulup)) ...[
                    const SizedBox(height: Olculer.boslukM),
                    IkincilButon(
                      yazi: 'Kulübü yönet',
                      ikon: Icons.admin_panel_settings_outlined,
                      tiklandi: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => KulupYonetimEkrani(kulup: kulup),
                          ),
                        );
                        setState(() {}); // üye sayısı değişmiş olabilir
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Üyelik durumu: üye / yönetici, davet, bekleyen başvuru, alım kapalı ya da başvuru butonu
  Widget _uyelikAlani(Kulup kulup) {
    if (aktifKullanici?.rol == rolAdmin) return const SizedBox.shrink();
    if (kulupUyesiMi(kulup)) {
      UyeBilgisi bilgi = uyeBilgisi(kulup, aktifKullanici!.adSoyad);
      String gorev = kulupGorevi(kulup) ?? bilgi.gorev;
      return BilgiKutusu(
        ikon: bilgi.askida ? Icons.pause_circle_outline : Icons.verified_outlined,
        baslik: bilgi.askida ? 'Üyeliğin askıda' : 'Bu kulübün üyesisin',
        aciklama: bilgi.askida
            ? '${tarihYazisi(bilgi.askiBitis!)} tarihine kadar kulüp etkinliklerine katılamazsın.'
            : 'Görevin: $gorev',
        uyari: bilgi.askida,
      );
    }
    KulupDaveti? davet = bekleyenDavet(kulup);
    if (davet != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BilgiKutusu(
            ikon: Icons.mark_email_unread_outlined,
            baslik: 'Kulübe davet edildin',
            aciklama: '${davet.davetEden} seni ${kulup.ad} kulübüne davet etti.',
          ),
          const SizedBox(height: Olculer.boslukM),
          AnaButon(
            yazi: 'Daveti kabul et',
            tiklandi: () => islemYap(
              context,
              () => setState(() => davetiYanitla(kulup, davet, true)),
              basariMesaji: '${kulup.ad} kulübüne katıldın',
            ),
          ),
          const SizedBox(height: Olculer.boslukS),
          IkincilButon(
            yazi: 'Reddet',
            tiklandi: () => islemYap(
              context,
              () => setState(() => davetiYanitla(kulup, davet, false)),
              basariMesaji: 'Davet reddedildi',
            ),
          ),
        ],
      );
    }
    if (bekleyenBasvuruVarMi(kulup)) {
      return const BilgiKutusu(
        ikon: Icons.hourglass_top_outlined,
        baslik: 'Başvurun değerlendiriliyor',
        aciklama: 'Kulüp yönetimi karar verince bildirim alacaksın.',
      );
    }
    if (!kulup.uyelikAcik) {
      return const BilgiKutusu(
        ikon: Icons.block_outlined,
        baslik: 'Üye alımı şu an kapalı',
        aciklama: 'Kulüp yeniden üye almaya başladığında başvurabilirsin.',
      );
    }
    return AnaButon(
      yazi: 'Üyelik başvurusu yap',
      tiklandi: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => UyelikBasvurusuEkrani(kulup: kulup)),
        );
        setState(() {}); // başvuru durumu değişmiş olabilir
      },
    );
  }
}
