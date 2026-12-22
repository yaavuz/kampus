import 'package:flutter/material.dart';

import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'ders_ilani_detay_ekrani.dart';
import 'ders_ilani_formu_ekrani.dart';
import 'ders_verileri.dart';

// MODÜL N — DERS ARKADAŞI (Keşfet bölümü)
// Kendi üniversitendeki çalışma ilanları: ders adı/kodu araması, bölüm, sınıf ve çalışma
// tercihi süzgeçleri. "Benimkiler" sahibi ya da katılımcısı olduğun ilanlardır.
class DersArkadasiEkrani extends StatefulWidget {
  const DersArkadasiEkrani({super.key});

  @override
  State<DersArkadasiEkrani> createState() => _DersArkadasiEkraniState();
}

class _DersArkadasiEkraniState extends State<DersArkadasiEkrani> {
  static const String tumu = 'Tümü';
  static const String bolumum = 'Bölümüm';
  static const String benim = 'Benimkiler';

  String _kapsam = tumu;
  String _sinif = tumu;
  String _tercih = tumu;
  String _arama = '';

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    bool admin = ben?.rol == rolAdmin;
    List<Widget> icerik = [
      AnaSayfaBasligi(
        baslik: 'Ders arkadaşı',
        altBaslik: 'Aynı dersi alanlarla birlikte çalış',
        sag: dersIlaniVerebilirMi()
            ? IconButton(
                tooltip: 'Ders arkadaşı ara',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _ac(const DersIlaniFormuEkrani()),
              )
            : null,
      ),
      const SizedBox(height: Olculer.boslukL),
    ];

    if (ben == null || (!admin && !dersIlaniVerebilirMi(ben))) {
      icerik.addAll([
        const BilgiKutusu(
          ikon: Icons.school_outlined,
          baslik: 'Önce üniversiteni doğrula',
          aciklama: 'Ders arkadaşı ilanları yalnızca aynı üniversitenin doğrulanmış '
              'öğrencilerine görünür.',
          uyari: true,
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(
          yazi: 'Üniversiteni doğrula',
          tiklandi: () => _ac(const UniversiteDogrulamaEkrani()),
        ),
      ]);
    } else {
      List<DersIlani> liste = dersIlaniListesi(
        arama: _arama,
        sinif: _sinif == tumu ? null : _sinif,
        tercih: _tercih == tumu ? null : _tercih,
        yalnizcaBolumum: _kapsam == bolumum,
        yalnizcaBenim: _kapsam == benim,
      );
      icerik.addAll([
        AramaKutusu(
          ipucu: 'Ders adı ya da kodu (ör. BIL204)',
          aramaDegisti: (yazi) => setState(() => _arama = yazi),
        ),
        const SizedBox(height: Olculer.boslukM),
        if (!admin) ...[
          KompaktSegment(
            secenekler: const [tumu, bolumum, benim],
            secili: _kapsam,
            degisti: (yeni) => setState(() => _kapsam = yeni),
          ),
          const SizedBox(height: Olculer.boslukS),
        ],
        KompaktSegment(
          secenekler: const [tumu, ...dersSiniflari],
          etiketler: const {tumu: 'Tüm sınıflar'},
          secili: _sinif,
          degisti: (yeni) => setState(() => _sinif = yeni),
        ),
        const SizedBox(height: Olculer.boslukS),
        KompaktSegment(
          secenekler: const [tumu, tercihYuzYuze, tercihCevrimIci],
          etiketler: const {tumu: 'Her biçim'},
          secili: _tercih,
          degisti: (yeni) => setState(() => _tercih = yeni),
        ),
        const SizedBox(height: Olculer.boslukL),
        Text('${liste.length} ilan', style: YaziStilleri.bilgi),
        const SizedBox(height: Olculer.boslukS),
        if (liste.isEmpty)
          BosDurum(
            ikon: Icons.school_outlined,
            baslik: _kapsam == benim ? 'Henüz bir ilanın yok' : 'Bu filtreye uyan ilan yok',
            aciklama: _kapsam == bolumum && ben.bolum.isEmpty
                ? 'Profiline bölümünü eklersen bölümündeki ilanları görebilirsin.'
                : 'Sağ üstten kendi dersin için ders arkadaşı arayabilirsin.',
            veri: const ['dersIlanlari'],
          ),
        for (DersIlani ilan in liste)
          DersIlaniKarti(
            key: ValueKey(ilan.id),
            ilan: ilan,
            tiklandi: () => _ac(DersIlaniDetayEkrani(ilan: ilan)),
          ),
      ]);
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
}

class DersIlaniKarti extends StatelessWidget {
  final DersIlani ilan;
  final VoidCallback tiklandi;

  const DersIlaniKarti({super.key, required this.ilan, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    bool akademik = dersAkademikBilgisiGorunurMu(ilan);
    Kullanici? sahip = dersIlaniSahibi(ilan);
    return Kart(
      tiklandi: tiklandi,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Renkler.petrol,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ilan.dersKodu,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: YaziAgirligi.vurgu,
                  ),
                ),
              ),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Text(
                  ilan.dersAdi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi,
                ),
              ),
              if (!ilan.aktif) DurumRozeti(yazi: 'Kapandı', renk: Renkler.yaziGrisi),
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          Text(
            [
              if (akademik) ilan.bolum,
              if (akademik) ilan.sinif,
              ilan.calismaTercihi,
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: YaziStilleri.bilgi,
          ),
          const SizedBox(height: 4),
          Text(
            '${sahip?.adSoyad ?? 'Bir öğrenci'} · ${ilan.kisiSayisi}/${ilan.kontenjan} kişi'
            '${ilan.dolu ? ' · dolu' : ''}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: YaziStilleri.bilgi,
          ),
        ],
      ),
    );
  }
}
