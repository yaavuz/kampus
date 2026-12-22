import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// EKRAN 9d — BİLDİRİM TERCİHLERİ (Modül E)
// Her bildirim türü ayrı bir anahtarla açılıp kapanır; değişiklik hemen kaydedilir.
class BildirimTercihleriEkrani extends StatefulWidget {
  const BildirimTercihleriEkrani({super.key});

  @override
  State<BildirimTercihleriEkrani> createState() => _BildirimTercihleriEkraniState();
}

class _BildirimTercihleriEkraniState extends State<BildirimTercihleriEkrani> {
  Map<String, bool> get _tercihler => aktifKullanici!.bildirimTercihleri;

  Widget _anahtar(String anahtar, IconData ikon, String baslik, String aciklama) {
    return AyarAnahtari(
      ikon: ikon,
      baslik: baslik,
      aciklama: aciklama,
      deger: _tercihler[anahtar] ?? true,
      degisti: (yeni) {
        setState(() => _tercihler[anahtar] = yeni);
        ayarlariVeritabaninaYaz(context);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FormUstBasligi(
                baslik: 'Bildirim tercihleri',
                aciklama:
                    'Hangi bildirimleri almak istediğini seç. Değişiklikler hemen kaydedilir.',
              ),
              const BolumBasligi(yazi: 'Sosyal'),
              _anahtar(
                bildirimTakip,
                Icons.person_add_alt_1_outlined,
                'Yeni takipçiler',
                'Biri seni takip etmeye başlayınca',
              ),
              _anahtar(
                bildirimBegeni,
                Icons.favorite_border,
                'Beğeniler',
                'Gönderin beğenilince',
              ),
              _anahtar(
                bildirimYorum,
                Icons.chat_bubble_outline,
                'Yorumlar ve yanıtlar',
                'Gönderine yorum ya da yorumuna yanıt gelince',
              ),
              _anahtar(
                bildirimMesaj,
                Icons.forum_outlined,
                'Mesajlar',
                'Yeni mesaj gelince (mesajlar yine sohbette görünür)',
              ),
              _anahtar(
                bildirimEslesme,
                Icons.handshake_outlined,
                'Eşleşmeler',
                'Biriyle eşleşince',
              ),
              _anahtar(
                bildirimGrup,
                Icons.groups_2_outlined,
                'Gruplar',
                'Grup daveti, katılım başvurusu ve grup duyuruları',
              ),
              const BolumBasligi(yazi: 'Kampüs'),
              _anahtar(
                bildirimUniversite,
                Icons.account_balance_outlined,
                'Üniversite duyuruları',
                'Üniversiten yeni bir duyuru yayımlayınca',
              ),
              _anahtar(
                bildirimEtkinlik,
                Icons.event_outlined,
                'Etkinlik hatırlatmaları',
                'Katıldığın etkinliklerden önce haber ver',
              ),
              _anahtar(
                bildirimBasvuru,
                Icons.how_to_reg_outlined,
                'Başvuru sonuçları',
                'Kulüp başvurun kabul ya da ret edilince',
              ),
              _anahtar(
                bildirimKulup,
                Icons.groups_outlined,
                'Kulüp duyuruları',
                'Üyesi olduğun kulüpler duyuru yayımlayınca',
              ),
              const BolumBasligi(yazi: 'Servisler'),
              _anahtar(
                bildirimKayipEsya,
                Icons.travel_explore_outlined,
                'Kayıp eşya',
                'Duyurunla eşleşen yeni bir ilan olunca',
              ),
              _anahtar(
                bildirimKampanya,
                Icons.local_offer_outlined,
                'İndirim ve kampanyalar',
                'Yeni öğrenci indirimleri eklenince',
              ),
              const SizedBox(height: Olculer.boslukM),
              const BilgiKutusu(
                ikon: Icons.info_outline,
                baslik: 'Uygulama duyuruları her zaman gelir',
                aciklama: 'Bakım ve güvenlik duyuruları kapatılamaz.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
