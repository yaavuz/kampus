import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_j_gonderiler/kisi_profili.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// EKRAN 9d — GİZLİLİK (Modül E)
// Profil → Gizlilik. Profilinde kimlerin neyi göreceğine sen karar verirsin.
// Her değişiklik anında kaydedilir (kuralları profilGizliliginiGuncelle uygular).
class GizlilikEkrani extends StatefulWidget {
  const GizlilikEkrani({super.key});

  @override
  State<GizlilikEkrani> createState() => _GizlilikEkraniState();
}

class _GizlilikEkraniState extends State<GizlilikEkrani> {
  static const Map<String, String> _gorunurlukEtiketleri = {
    profilHerkeseAcik: 'Herkes',
    profilUniversiteyeAcik: 'Yalnızca üniversitem',
  };

  void _degistir({
    bool? kesfedilebilir,
    String? profilGorunurlugu,
    bool? akademikBilgiGoster,
    bool? takipListesiniGoster,
  }) {
    bool tamam = islemYap(
      context,
      () => profilGizliliginiGuncelle(
        kesfedilebilir: kesfedilebilir,
        profilGorunurlugu: profilGorunurlugu,
        akademikBilgiGoster: akademikBilgiGoster,
        takipListesiniGoster: takipListesiniGoster,
      ),
    );
    setState(() {});
    if (tamam) ayarlariVeritabaninaYaz(context);
  }

  @override
  Widget build(BuildContext context) {
    Kullanici kullanici = aktifKullanici!;
    if (kullanici.rol == rolAdmin) {
      return const YetkisizEkran(
        baslik: 'Gizlilik ayarı yok',
        aciklama: 'Üniversite yönetimi hesabının sosyal profili yoktur.',
      );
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
            const FormUstBasligi(
              baslik: 'Gizlilik',
              aciklama: 'Profilinde kimlerin neyi göreceğine sen karar verirsin.',
            ),
            const SizedBox(height: Olculer.boslukL),
            const BolumBasligi(yazi: 'Profilimi kimler açabilir?'),
            KompaktSegment(
              secenekler: _gorunurlukEtiketleri.keys.toList(),
              etiketler: _gorunurlukEtiketleri,
              secili: kullanici.profilGorunurlugu,
              degisti: (deger) => _degistir(profilGorunurlugu: deger),
            ),
            const SizedBox(height: Olculer.boslukS),
            Text(
              kullanici.profilGorunurlugu == profilUniversiteyeAcik
                  ? 'Profilini yalnızca üniversiteni doğrulamış, senin üniversitendeki öğrenciler '
                      'açabilir ve seni takip edebilir.'
                  : 'Profilini üniversitesi doğrulanmış ya da doğrulanmamış tüm öğrenciler açabilir.',
              style: YaziStilleri.bilgi,
            ),
            const SizedBox(height: Olculer.boslukL),
            AyarAnahtari(
              ikon: Icons.explore_outlined,
              baslik: 'Keşfedilebilir',
              aciklama: kullanici.kesfedilebilir
                  ? 'Keşfet ve önerilerde görünürsün'
                  : 'Keşfet ve önerilerde görünmezsin',
              deger: kullanici.kesfedilebilir,
              degisti: (deger) => _degistir(kesfedilebilir: deger),
            ),
            AyarAnahtari(
              ikon: Icons.school_outlined,
              baslik: 'Akademik bilgilerim',
              aciklama: kullanici.akademikBilgiGoster
                  ? 'Fakülte, bölüm ve sınıfını herkes görür'
                  : 'Fakülte, bölüm ve sınıfını yalnızca sen görürsün',
              deger: kullanici.akademikBilgiGoster,
              degisti: (deger) => _degistir(akademikBilgiGoster: deger),
            ),
            AyarAnahtari(
              ikon: Icons.people_outline,
              baslik: 'Takipçi ve takip listem',
              aciklama: kullanici.takipListesiniGoster
                  ? 'Kimleri takip ettiğini ve takipçilerini başkaları görebilir'
                  : 'Listeleri yalnızca sen görürsün; sayılar görünmeye devam eder',
              deger: kullanici.takipListesiniGoster,
              degisti: (deger) => _degistir(takipListesiniGoster: deger),
            ),
            const SizedBox(height: Olculer.boslukM),
            const BilgiKutusu(
              ikon: Icons.shield_outlined,
              baslik: 'E-posta, telefon ve öğrenci numaran',
              aciklama: 'Hiçbir ayarda başkalarına gösterilmez. Anonim gönderilerin de '
                  'profilinde görünmez.',
            ),
          ],
        ),
      ),
    );
  }
}
