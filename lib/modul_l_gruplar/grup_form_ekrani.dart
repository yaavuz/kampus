import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'grup_islemleri.dart';
import 'grup_verileri.dart';

// EKRAN 16a — GRUP OLUŞTUR / DÜZENLE (Modül L)
// `grup` verilirse düzenleme modu (yalnızca sahip). Kurallar grup_islemleri.dart'ta denetlenir;
// üniversite ve sahiplik sunucu tarafında belirlenir, formda seçilemez.
class GrupFormEkrani extends StatefulWidget {
  final Grup? grup;

  const GrupFormEkrani({super.key, this.grup});

  @override
  State<GrupFormEkrani> createState() => _GrupFormEkraniState();
}

class _GrupFormEkraniState extends State<GrupFormEkrani> {
  late final _adKontrolcu = TextEditingController(text: widget.grup?.ad ?? '');
  late final _aciklamaKontrolcu = TextEditingController(text: widget.grup?.aciklama ?? '');
  late String _kategori = widget.grup?.kategori ?? grupKategorileri.first;
  late String _tur = widget.grup?.tur ?? grupAcik;

  @override
  void dispose() {
    _adKontrolcu.dispose();
    _aciklamaKontrolcu.dispose();
    super.dispose();
  }

  void _kaydet() {
    GrupBilgisi bilgi = GrupBilgisi(
      ad: _adKontrolcu.text,
      aciklama: _aciklamaKontrolcu.text,
      kategori: _kategori,
      tur: _tur,
    );
    Grup? duzenlenen = widget.grup;
    Grup? yeni;
    bool basarili = islemYap(
      context,
      () {
        if (duzenlenen == null) {
          yeni = grupOlustur(bilgi);
        } else {
          grubuDuzenle(duzenlenen, bilgi);
        }
      },
      basariMesaji: duzenlenen == null ? 'Grup oluşturuldu' : 'Grup güncellendi',
    );
    if (basarili) Navigator.pop(context, yeni ?? duzenlenen);
  }

  @override
  Widget build(BuildContext context) {
    bool duzenleme = widget.grup != null;
    int aciklamaUzunlugu = _aciklamaKontrolcu.text.trim().length;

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
            FormUstBasligi(
              baslik: duzenleme ? 'Grubu düzenle' : 'Grup oluştur',
              aciklama: duzenleme
                  ? null
                  : 'Grubu üniversiteni temsilen kurarsın; yalnızca aynı üniversitenin '
                      'öğrencileri katılabilir.',
            ),
            const SizedBox(height: Olculer.boslukL),
            GirisAlani(
              etiket: 'Grup adı',
              kontrolcu: _adKontrolcu,
              ipucu: 'Örn. Flutter Çalışma Grubu',
              ikon: Icons.groups_outlined,
            ),
            const SizedBox(height: Olculer.boslukM),
            GirisAlani(
              etiket: 'Açıklama',
              kontrolcu: _aciklamaKontrolcu,
              ipucu: 'Grup ne için? Kimler katılmalı?',
              ikon: Icons.notes_outlined,
              satirSayisi: 4,
              klavyeTipi: TextInputType.multiline,
              degisti: (_) => setState(() {}),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: Olculer.boslukXs),
                child: Text(
                  '$aciklamaUzunlugu/$enFazlaGrupAciklamasi',
                  style: YaziStilleri.bilgi.copyWith(
                    color: aciklamaUzunlugu > enFazlaGrupAciklamasi ? Renkler.kirmiziYazi : null,
                  ),
                ),
              ),
            ),
            const BolumBasligi(yazi: 'Kategori'),
            KompaktSegment(
              secenekler: grupKategorileri,
              secili: _kategori,
              degisti: (kategori) => setState(() => _kategori = kategori),
            ),
            const BolumBasligi(yazi: 'Grup türü'),
            KompaktSegment(
              secenekler: grupTurleri,
              etiketler: {for (String tur in grupTurleri) tur: grupTuruAdi(tur)},
              secili: _tur,
              degisti: (tur) => setState(() => _tur = tur),
            ),
            const SizedBox(height: Olculer.boslukS),
            BilgiKutusu(
              ikon: Icons.info_outline,
              baslik: grupTuruAdi(_tur),
              aciklama: grupTuruAciklamasi(_tur),
            ),
            const SizedBox(height: Olculer.boslukXl),
            AnaButon(yazi: duzenleme ? 'Kaydet' : 'Grubu oluştur', tiklandi: _kaydet),
          ],
        ),
      ),
    );
  }
}
