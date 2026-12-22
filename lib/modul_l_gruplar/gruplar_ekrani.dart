import 'package:flutter/material.dart';

import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'grup_detay_ekrani.dart';
import 'grup_form_ekrani.dart';
import 'grup_islemleri.dart';
import 'grup_verileri.dart';

// EKRAN 16 — GRUPLAR (Modül L)
// Keşfet sekmesinin "Gruplar" bölümü: üye olduklarım, keşfedilecek gruplar ve davetlerim.
// Özel gruplar keşfette ve aramada çıkmaz; yalnızca davet edilen kişi davetinde görür.
const String grupBolumGruplarim = 'Gruplarım';
const String grupBolumKesfet = 'Keşfet';
const String grupBolumDavetler = 'Davetler';

class GruplarEkrani extends StatefulWidget {
  const GruplarEkrani({super.key});

  @override
  State<GruplarEkrani> createState() => _GruplarEkraniState();
}

class _GruplarEkraniState extends State<GruplarEkrani> {
  String _bolum = grupBolumGruplarim;
  String _arama = '';
  String? _kategori;

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    List<Widget> icerik = [
      AnaSayfaBasligi(
        baslik: 'Gruplar',
        altBaslik: 'İlgi alanına göre topluluklar',
        sag: ben != null && ben.rol != rolAdmin
            ? IconButton(
                tooltip: 'Grup oluştur',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _ac(const GrupFormEkrani()),
              )
            : null,
      ),
      const SizedBox(height: Olculer.boslukL),
    ];

    if (ben == null || ben.rol == rolAdmin) {
      icerik.add(
        const BosDurum(
          ikon: Icons.lock_outline,
          baslik: 'Yönetim hesabı gruplara katılamaz',
          aciklama: 'Gruplar öğrencilerin kendi toplulukları içindir.',
        ),
      );
    } else if (!universiteDogrulandiMi(ben)) {
      icerik.addAll([
        const BilgiKutusu(
          ikon: Icons.school_outlined,
          baslik: 'Önce üniversiteni doğrula',
          aciklama: 'Gruplara katılmak ve grup kurmak için üniversite e-postanla '
              'öğrenci olduğunu doğrulaman gerekir.',
          uyari: true,
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(
          yazi: 'Üniversiteni doğrula',
          tiklandi: () => _ac(const UniversiteDogrulamaEkrani()),
        ),
      ]);
    } else {
      icerik.addAll(_ogrenciIcerigi());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: icerik,
    );
  }

  List<Widget> _ogrenciIcerigi() {
    int davetSayisi = grupDavetlerim().length;
    return [
      KompaktSegment(
        secenekler: const [grupBolumGruplarim, grupBolumKesfet, grupBolumDavetler],
        etiketler: {grupBolumDavetler: davetSayisi == 0 ? 'Davetler' : 'Davetler ($davetSayisi)'},
        secili: _bolum,
        degisti: (bolum) => setState(() => _bolum = bolum),
      ),
      const SizedBox(height: Olculer.boslukM),
      ...switch (_bolum) {
        grupBolumKesfet => _kesfet(),
        grupBolumDavetler => _davetler(),
        _ => _benimkiler(),
      },
    ];
  }

  List<Widget> _benimkiler() {
    List<Grup> liste = gruplarim();
    List<Grup> bekleyen = bekleyenGrupBasvurularim();
    return [
      if (liste.isEmpty)
        const BosDurum(
          ikon: Icons.groups_outlined,
          baslik: 'Henüz bir gruba üye değilsin',
          aciklama: 'Keşfet bölümünden ilgini çeken bir gruba katıl ya da kendi grubunu kur.',
          veri: ['gruplar'],
        )
      else
        for (Grup grup in liste)
          _GrupKarti(grup: grup, tiklandi: () => _ac(GrupDetayEkrani(grup: grup))),
      if (bekleyen.isNotEmpty) ...[
        const BolumBasligi(yazi: 'Başvurularım'),
        for (Grup grup in bekleyen)
          _GrupKarti(grup: grup, tiklandi: () => _ac(GrupDetayEkrani(grup: grup))),
      ],
    ];
  }

  List<Widget> _kesfet() {
    List<Grup> liste = kesfedilecekGruplar(arama: _arama, kategori: _kategori);
    return [
      AramaKutusu(
        ipucu: 'Grup ara',
        aramaDegisti: (metin) => setState(() => _arama = metin),
      ),
      const SizedBox(height: Olculer.boslukM),
      KompaktSegment(
        secenekler: const ['Tümü', ...grupKategorileri],
        secili: _kategori ?? 'Tümü',
        degisti: (kategori) => setState(() => _kategori = kategori == 'Tümü' ? null : kategori),
      ),
      const SizedBox(height: Olculer.boslukM),
      if (liste.isEmpty)
        BosDurum(
          ikon: Icons.search_off,
          baslik: _arama.trim().isEmpty && _kategori == null
              ? 'Katılabileceğin yeni grup yok'
              : 'Sonuç bulunamadı',
          aciklama: 'Kendi grubunu kurarak topluluk oluşturabilirsin.',
          veri: const ['gruplar'],
        )
      else
        for (Grup grup in liste)
          _GrupKarti(grup: grup, tiklandi: () => _ac(GrupDetayEkrani(grup: grup))),
    ];
  }

  List<Widget> _davetler() {
    List<Grup> liste = grupDavetlerim();
    if (liste.isEmpty) {
      return [
        const BosDurum(
          ikon: Icons.mail_outline,
          baslik: 'Bekleyen davetin yok',
          aciklama: 'Bir grup seni davet ettiğinde burada görünür.',
          veri: ['gruplar'],
        ),
      ];
    }
    return [
      for (Grup grup in liste)
        _GrupKarti(grup: grup, tiklandi: () => _ac(GrupDetayEkrani(grup: grup))),
    ];
  }
}

// Listedeki grup satırı: ad, tür, kategori, üye sayısı ve kısa açıklama
class _GrupKarti extends StatelessWidget {
  final Grup grup;
  final void Function() tiklandi;

  const _GrupKarti({required this.grup, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    String? rol = ben == null ? null : grupUyeligi(grup, ben.eposta)?.rol;
    return Kart(
      tiklandi: tiklandi,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Renkler.acikGri,
                  borderRadius: BorderRadius.circular(Olculer.kartKose),
                  border: Border.all(color: Renkler.gri),
                ),
                child: Icon(grupTuruIkonu(grup.tur)),
              ),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      grup.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi,
                    ),
                    Text(
                      '${grup.kategori} · ${grup.uyeSayisi} üye',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.bilgi,
                    ),
                  ],
                ),
              ),
              if (rol != null && rol != grupRolUye) TurEtiketi(yazi: grupRolAdi(rol)),
            ],
          ),
          if (grup.aciklama.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukS),
            Text(grup.aciklama, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          const SizedBox(height: Olculer.boslukS),
          Wrap(
            spacing: Olculer.boslukS,
            runSpacing: Olculer.boslukXs,
            children: [
              TurEtiketi(yazi: grupTuruAdi(grup.tur), ikon: grupTuruIkonu(grup.tur)),
            ],
          ),
        ],
      ),
    );
  }
}

IconData grupTuruIkonu(String tur) => switch (tur) {
      grupAcik => Icons.public,
      grupOnayli => Icons.how_to_reg_outlined,
      _ => Icons.lock_outline,
    };
