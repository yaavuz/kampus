import 'dart:async';

import 'package:flutter/material.dart';

import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'su_an_bilesenleri.dart';
import 'su_an_verileri.dart';

// Akıştaki "Kampüste şu an" bölümü: başlık, paylaş kartı ve en yeni paylaşımlar (yatay)
class SuAnBolumu extends StatefulWidget {
  const SuAnBolumu({super.key});

  @override
  State<SuAnBolumu> createState() => _SuAnBolumuState();
}

class _SuAnBolumuState extends State<SuAnBolumu> {
  static const int _gosterilen = 6;
  Timer? _dakika; // kalan süre ilerlesin, süresi dolan kalksın

  @override
  void initState() {
    super.initState();
    _dakika = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _dakika?.cancel();
    super.dispose();
  }

  Future<void> _tumunuAc() async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => const SuAnEkrani()));
    if (mounted) setState(() {});
  }

  Future<void> _paylas() async {
    await aktivitePaylasPenceresi(context);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    List<Aktivite> liste = aktiviteAkisi();
    bool paylasabilir = aktiviteEkleyebilirMi(aktifKullanici);
    if (liste.isEmpty && !paylasabilir) return const SizedBox.shrink();
    List<Aktivite> ilkler = liste.take(_gosterilen).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari),
          child: Row(
            children: [
              const _CanliNokta(),
              const SizedBox(width: Olculer.boslukS),
              Expanded(child: Text('Kampüste şu an', style: YaziStilleri.bolumBasligi)),
              TextButton(
                key: const ValueKey('su-an-tumu'),
                onPressed: _tumunuAc,
                style: TextButton.styleFrom(foregroundColor: Renkler.petrolYazi),
                child: Text(liste.isEmpty ? 'Aç' : 'Tümü (${liste.length})'),
              ),
            ],
          ),
        ),
        const SizedBox(height: Olculer.boslukXs),
        SizedBox(
          height: 164,
          child: ListView(
            key: const ValueKey('su-an-seridi'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari),
            children: [
              if (paylasabilir) ...[
                _PaylasKarti(bos: liste.isEmpty, tiklandi: _paylas),
                const SizedBox(width: Olculer.kartArasi),
              ],
              for (Aktivite a in ilkler) ...[
                AktiviteKucukKarti(
                  aktivite: a,
                  degisti: () => setState(() {}),
                  tiklandi: _tumunuAc,
                ),
                const SizedBox(width: Olculer.kartArasi),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// Bölüm başlığının yanındaki mandalina "canlı" noktası: sade, yavaş nabız
class _CanliNokta extends StatelessWidget {
  const _CanliNokta();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(color: Renkler.mandalina, shape: BoxShape.circle),
    );
  }
}

class _PaylasKarti extends StatelessWidget {
  final bool bos;
  final VoidCallback tiklandi;
  const _PaylasKarti({required this.bos, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Şu an ne yaptığını paylaş',
      child: GestureDetector(
        key: const ValueKey('su-an-paylas'),
        onTap: tiklandi,
        child: Container(
          width: 150,
          padding: const EdgeInsets.all(Olculer.kartIcBosluk),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Olculer.kartKose),
            border: Border.all(color: Renkler.gri),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: Renkler.petrol, shape: BoxShape.circle),
                child: const Icon(Icons.add, color: Colors.white, size: 20),
              ),
              const Spacer(),
              Text('Ne yapıyorsun?', style: YaziStilleri.kartBasligi),
              const SizedBox(height: 2),
              Text(
                bos ? 'Şu an kimse paylaşmadı, ilk sen ol' : 'Kahve, ders, spor… paylaş',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: YaziStilleri.yardimci,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Tam liste: kategori süzgeci, en yeni üstte, aşağı çekerek yenileme
class SuAnEkrani extends StatefulWidget {
  const SuAnEkrani({super.key});

  @override
  State<SuAnEkrani> createState() => _SuAnEkraniState();
}

class _SuAnEkraniState extends State<SuAnEkrani> {
  String? _kategori; // null: tümü
  Timer? _dakika; // kalan süre ilerlesin, süresi dolan kalksın

  @override
  void initState() {
    super.initState();
    _dakika = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _dakika?.cancel();
    super.dispose();
  }

  Future<void> _yenile() async {
    // Yenileme hissi: gerçek uygulamada sunucudan en yeni paylaşımlar istenir
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (mounted) setState(() {});
  }

  Future<void> _paylas() async {
    await aktivitePaylasPenceresi(context);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    List<Aktivite> liste = aktiviteAkisi(kategori: _kategori);
    bool paylasabilir = aktiviteEkleyebilirMi(aktifKullanici);
    return Scaffold(
      backgroundColor: Renkler.zemin,
      floatingActionButton: paylasabilir
          ? FloatingActionButton.extended(
              key: const ValueKey('su-an-yeni'),
              onPressed: _paylas,
              backgroundColor: Renkler.petrol,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text('Paylaş', style: YaziStilleri.buton),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          color: Renkler.petrolYazi,
          onRefresh: _yenile,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(Olculer.boslukS, Olculer.boslukS, 0, 0),
                child: Align(alignment: Alignment.centerLeft, child: GeriButonu()),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari),
                child: AnaSayfaBasligi(
                  baslik: 'Kampüste şu an',
                  altBaslik: 'Kim nerede, ne yapıyor? Paylaşımlar 4 saat sonra kaybolur.',
                ),
              ),
              const SizedBox(height: Olculer.boslukL),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: Olculer.sayfaKenari),
                  children: [
                    FiltreCipi(
                      yazi: 'Tümü',
                      secili: _kategori == null,
                      tiklandi: () => setState(() => _kategori = null),
                    ),
                    for (AktiviteKategorisi k in aktiviteKategorileri) ...[
                      const SizedBox(width: Olculer.boslukS),
                      FiltreCipi(
                        key: ValueKey('filtre-${k.ad}'),
                        yazi: '${k.emoji} ${k.ad}',
                        secili: _kategori == k.ad,
                        tiklandi: () => setState(() => _kategori = k.ad),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: Olculer.boslukL),
              if (liste.isEmpty)
                BosDurum(
                  ikon: Icons.near_me_outlined,
                  baslik: _kategori == null ? 'Şu an sessiz' : 'Bu kategoride paylaşım yok',
                  aciklama: paylasabilir
                      ? 'Ne yaptığını paylaş, kampüsteki arkadaşların sana katılsın.'
                      : 'Öğrenciler paylaştıkça burada görünecek.',
                  veri: const ['aktiviteler'],
                ),
              for (Aktivite a in liste)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      Olculer.sayfaKenari, 0, Olculer.sayfaKenari, Olculer.kartArasi),
                  child: AnimatedSize(
                    duration: Sureler.normal,
                    child: AktiviteKarti(aktivite: a, degisti: () => setState(() {})),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
