import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'kayip_esya_detay_ekrani.dart';
import 'kayip_esya_formu_ekrani.dart';
import 'kayip_esya_karti.dart';
import 'kayip_esya_verileri.dart';

// EKRAN 10 — KAYIP EŞYA DUYURULARI (Modül F)
// Kayıp ve bulunan eşyalar listelenir; arama, tür, kategori ve tarih filtresi var.
// Altta sabit "Duyuru ver" butonu ile yeni duyuru eklenir.
class KayipEsyaEkrani extends StatefulWidget {
  const KayipEsyaEkrani({super.key});

  @override
  State<KayipEsyaEkrani> createState() => _KayipEsyaEkraniState();
}

class _KayipEsyaEkraniState extends State<KayipEsyaEkrani> {
  static const String tumu = 'Tümü';
  static const String benim = 'Duyurularım';

  String _arama = '';
  String _tur = tumu;
  String _kategori = tumu;
  String _tarih = tarihHerZaman;

  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    setState(() {}); // dönünce eklenen / değişen duyurular görünsün
  }

  List<KayipEsya> _suzulmusListe() {
    String arama = _arama.trim().toLowerCase();
    String? eposta = aktifKullanici?.eposta;
    List<KayipEsya> liste = kayipEsyalar.where((esya) {
      if (_tur == benim && esya.paylasanEposta != eposta) return false;
      if (_tur != tumu && _tur != benim && esya.tur != _tur) return false;
      if (_kategori != tumu && esya.kategori != _kategori) return false;
      if (!tarihFiltresineUyuyor(esya.tarih, _tarih)) return false;
      if (arama.isNotEmpty &&
          !esya.baslik.toLowerCase().contains(arama) &&
          !esya.konum.toLowerCase().contains(arama) &&
          !esya.aciklama.toLowerCase().contains(arama)) {
        return false;
      }
      return true;
    }).toList();
    // Aktif duyurular önce, her grupta en yeni en üstte
    liste.sort((a, b) {
      if (a.cozuldu != b.cozuldu) return a.cozuldu ? 1 : -1;
      return b.tarih.compareTo(a.tarih);
    });
    return liste;
  }

  @override
  Widget build(BuildContext context) {
    List<KayipEsya> liste = _suzulmusListe();
    bool filtreVar =
        _arama.isNotEmpty || _tur != tumu || _kategori != tumu || _tarih != tarihHerZaman;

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
              baslik: 'Kayıp eşya',
              aciklama: 'Kampüste kaybettiğin ya da bulduğun eşyaları paylaş.',
            ),
            const SizedBox(height: Olculer.boslukL),
            AramaKutusu(
              ipucu: 'Eşya, konum ya da açıklama ara',
              aramaDegisti: (yazi) => setState(() => _arama = yazi),
            ),
            const SizedBox(height: Olculer.boslukM),
            KompaktSegment(
              secenekler: const [tumu, turKayip, turBulundu, benim],
              etiketler: const {turBulundu: 'Bulunan'},
              secili: _tur,
              degisti: (yeni) => setState(() => _tur = yeni),
            ),
            const SizedBox(height: Olculer.boslukS),
            KompaktSegment(
              secenekler: [tumu, for (EsyaKategorisi k in esyaKategorileri) k.ad],
              etiketler: const {tumu: 'Tüm kategoriler'},
              secili: _kategori,
              degisti: (yeni) => setState(() => _kategori = yeni),
            ),
            const SizedBox(height: Olculer.boslukS),
            KompaktSegment(
              secenekler: const [tarihHerZaman, tarihSon7, tarihSon30],
              secili: _tarih,
              degisti: (yeni) => setState(() => _tarih = yeni),
            ),
            const SizedBox(height: Olculer.boslukL),
            Text(
              '${liste.length} duyuru',
              style: YaziStilleri.bilgi,
            ),
            const SizedBox(height: Olculer.boslukS),
            if (liste.isEmpty)
              BosDurum(
                ikon: Icons.travel_explore_outlined,
                baslik: _tur == benim && !filtreVar
                    ? 'Henüz duyuru vermedin'
                    : 'Bu filtrelere uyan duyuru yok',
                aciklama: _tur == benim
                    ? 'Kaybettiğin ya da bulduğun bir eşyayı aşağıdan paylaşabilirsin.'
                    : 'Filtreleri değiştirmeyi ya da farklı bir kelime aramayı dene.',
                veri: const ['kayipEsyalar'],
              ),
            for (KayipEsya esya in liste)
              KayipEsyaKarti(
                esya: esya,
                tiklandi: () => _ekranAc(KayipEsyaDetayEkrani(esya: esya)),
              ),
          ],
        ),
      ),
      // Duyuru ver: her zaman görünür, listeyi kapatmaz
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukS,
            Olculer.sayfaKenari,
            Olculer.boslukM,
          ),
          child: AnaButon(
            yazi: 'Duyuru ver',
            tiklandi: () => _ekranAc(const KayipEsyaFormuEkrani()),
          ),
        ),
      ),
    );
  }
}
