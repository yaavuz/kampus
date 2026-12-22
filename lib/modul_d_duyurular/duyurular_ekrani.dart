import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_b_etkinlikler/etkinlik_yonetimi.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'baskanlik_onay_ekrani.dart';
import 'duyuru_detay_ekrani.dart';
import 'duyuru_olustur_ekrani.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import 'duyuru_verileri.dart';
import 'icerik_yonetimi.dart';
import 'etkinlik_onay_ekrani.dart';
import 'kulup_dogrulama_ekrani.dart';
import 'rol_yonetimi_ekrani.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_o_yonetim/moderasyon_ekrani.dart';
import '../modul_o_yonetim/moderasyon_verileri.dart';
import '../modul_i_universite/universite_yonetimi_ekrani.dart';

// EKRAN 8 — RESMÎ DUYURULAR / YÖNETİM (Modül D)
// Resmî ve kulüp duyuruları listelenir. Admin; duyuru yayımlar, kulüp doğrular, rol yönetir.
class DuyurularEkrani extends StatefulWidget {
  const DuyurularEkrani({super.key});

  @override
  State<DuyurularEkrani> createState() => _DuyurularEkraniState();
}

class _DuyurularEkraniState extends State<DuyurularEkrani> {
  // Seçili filtre: 'RESMİ', 'KULÜP DUYURULARI' veya 'UYGULAMA'
  String _seciliTur = 'RESMİ';

  // Başka bir ekranı açar, geri dönünce bu ekranı yeniler (sayılar güncellensin)
  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Seçili filtreye göre duyuruları süz
    List<Duyuru> liste = [];
    for (Duyuru duyuru in duyurular) {
      if (duyuruTuru(duyuru) != _seciliTur) continue;
      // Süresi dolanı yalnızca yönetebilenler görür
      if (!duyuruGecerliMi(duyuru) &&
          !adminMi() &&
          !duyuruYetkisiVarMi(duyuru, yetkiGonderiYonet)) {
        continue;
      }
      liste.add(duyuru);
    }

    // Onay bekleyen kulüp sayısı (Modül A'nın verisi)
    int bekleyenKulupSayisi = 0;
    int bekleyenBaskanlik = baskanlikTalepleri.where((t) => t.durum == talepBekliyor).length;
    int bekleyenEtkinlik = onayBekleyenEtkinlikler().length;
    for (Kulup kulup in kulupler) {
      if (!kulup.dogrulandi) bekleyenKulupSayisi++;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: [
        const AnaSayfaBasligi(
          baslik: 'Duyurular',
          altBaslik: 'Resmî, kulüp ve uygulama duyuruları',
        ),
        const SizedBox(height: Olculer.boslukL),
        KompaktSegment(
          secenekler: const ['RESMİ', 'KULÜP DUYURULARI', 'UYGULAMA'],
          etiketler: const {
            'RESMİ': 'Resmî',
            'KULÜP DUYURULARI': 'Kulüp duyuruları',
            'UYGULAMA': 'Uygulama',
          },
          secili: _seciliTur,
          degisti: (tur) => setState(() => _seciliTur = tur),
        ),
        const SizedBox(height: Olculer.boslukL),
        // Filtre değişince liste kısa bir solma ile geçer
        AnimatedSwitcher(
          duration: Sureler.normal,
          child: Column(
            key: ValueKey(_seciliTur),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Uygulama ile ilgili duyurular kendi başlığıyla ayrı bölümde
              if (_seciliTur == 'UYGULAMA')
                Padding(
                  padding: const EdgeInsets.only(bottom: Olculer.boslukM),
                  child: Text('Uygulama duyuruları', style: YaziStilleri.bolumBasligi),
                ),
              if (liste.isEmpty)
                const BosDurum(
                  ikon: Icons.campaign_outlined,
                  baslik: 'Bu bölümde duyuru yok',
                  aciklama: 'Yeni duyurular yayımlandığında burada görünecek.',
                  veri: ['duyurular'],
                ),
              for (Duyuru duyuru in liste) _duyuruKarti(duyuru),
            ],
          ),
        ),
        // YÖNETİM bölümü ve yayımla butonu sadece admin'e görünür
        if (adminMi()) ...[
          const BolumBasligi(yazi: 'Yönetim'),
          Padding(
            padding: const EdgeInsets.only(bottom: Olculer.boslukM),
            child: Text('Bu bölümü sadece yetkililer görür', style: YaziStilleri.bilgi),
          ),
          _yonetimSatiri(
            Icons.shield_outlined,
            'Moderasyon',
            bekleyenSikayetSayisi() == 0
                ? 'Şikâyetler, hesaplar, kayıtlar ve istatistikler'
                : '${bekleyenSikayetSayisi()} şikâyet inceleme bekliyor',
            () => _ekranAc(const ModerasyonEkrani()),
          ),
          _yonetimSatiri(
            Icons.verified_user_outlined,
            'Kulüp doğrulama',
            '$bekleyenKulupSayisi kulüp onay bekliyor',
            () => _ekranAc(const KulupDogrulamaEkrani()),
          ),
          _yonetimSatiri(
            Icons.event_available_outlined,
            'Etkinlik onayları',
            bekleyenEtkinlik == 0
                ? 'Bekleyen etkinlik talebi yok'
                : '$bekleyenEtkinlik etkinlik talebi onay bekliyor',
            () => _ekranAc(const EtkinlikOnayEkrani()),
          ),
          _yonetimSatiri(
            Icons.swap_horiz,
            'Kulüp başkanlığı',
            bekleyenBaskanlik == 0
                ? 'Bekleyen devir talebi yok'
                : '$bekleyenBaskanlik devir talebi onay bekliyor',
            () => _ekranAc(const BaskanlikOnayEkrani()),
          ),
          _yonetimSatiri(
            Icons.manage_accounts_outlined,
            'Rol yönetimi',
            'Kullanıcılara yönetici rolü ver',
            () => _ekranAc(const RolYonetimiEkrani()),
          ),
          _yonetimSatiri(
            Icons.school_outlined,
            'Üniversiteler',
            '${universiteler.length} üniversite · '
                '${universiteler.fold<int>(0, (t, u) => t + dogrulanmisOgrenciler(u).length)} '
                'doğrulanmış öğrenci',
            () => _ekranAc(const UniversiteYonetimiEkrani()),
          ),
          const SizedBox(height: Olculer.boslukM),
          AnaButon(
            yazi: 'Duyuru yayımla',
            tiklandi: () => _ekranAc(const DuyuruOlusturEkrani()),
          ),
        ],
      ],
    );
  }

  // Duyuru kartı: türüne göre resmî (sade), kulüp (fotoğraflı) veya uygulama (minimal)
  Widget _duyuruKarti(Duyuru duyuru) {
    Object hero = duyuruHeroEtiketi(duyuru, 'liste');
    bool kulupDuyurusu = !duyuru.resmi && !duyuru.uygulama;
    return DuyuruGorselKarti(
      duyuru: duyuru,
      heroEtiketi: hero,
      // Fotoğraf yalnızca kulüp duyurusu kartında var; Hero da sadece orada eşleşir
      tiklandi: () => _ekranAc(
        DuyuruDetayEkrani(duyuru: duyuru, heroEtiketi: kulupDuyurusu ? hero : null),
      ),
    );
  }

  // Yönetim satırı: ikon + başlık + açıklama + ok
  Widget _yonetimSatiri(
    IconData ikon,
    String baslik,
    String aciklama,
    void Function() tiklandi,
  ) {
    return Kart(
      tiklandi: tiklandi,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: Renkler.zemin, shape: BoxShape.circle),
            child: Icon(ikon, size: 20, color: Renkler.siyah),
          ),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(baslik, style: YaziStilleri.kartBasligi.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(aciklama, style: YaziStilleri.bilgi),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
        ],
      ),
    );
  }
}
