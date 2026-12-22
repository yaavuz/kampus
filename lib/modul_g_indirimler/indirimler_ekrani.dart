import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'indirim_detay_ekrani.dart';
import 'indirim_verileri.dart';
import 'kampanya_karti.dart';

// EKRAN 11 — ÖĞRENCİ İNDİRİMLERİ VE KAMPANYALAR (Modül G)
// Kampanyalar arama ve kategoriye göre süzülür; en yakında biten en üstte.
// Yer işareti ile kaydedilen kampanyalar "Kaydettiklerim" filtresinde görünür.
class IndirimlerEkrani extends StatefulWidget {
  const IndirimlerEkrani({super.key});

  @override
  State<IndirimlerEkrani> createState() => _IndirimlerEkraniState();
}

class _IndirimlerEkraniState extends State<IndirimlerEkrani> {
  static const String tumu = 'Tümü';
  static const String kaydedilenler = 'Kaydettiklerim';

  String _arama = '';
  String _filtre = tumu;

  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    setState(() {}); // detayda kaydedilen kampanya listede de güncellensin
  }

  void _kaydet(Kampanya kampanya) {
    setState(kampanya.kaydetDegistir);
    ScaffoldMessenger.of(context).clearSnackBars();
    mesajGoster(
      context,
      kampanya.kaydedildi ? 'Kampanya kaydedildi' : 'Kaydedilenlerden çıkarıldı',
    );
  }

  List<Kampanya> _suzulmusListe() {
    String arama = _arama.trim().toLowerCase();
    List<Kampanya> liste = kampanyalar.where((kampanya) {
      if (_filtre == kaydedilenler && !kampanya.kaydedildi) return false;
      if (_filtre != tumu && _filtre != kaydedilenler && kampanya.kategori != _filtre) {
        return false;
      }
      if (arama.isNotEmpty &&
          !kampanya.isletme.toLowerCase().contains(arama) &&
          !kampanya.baslik.toLowerCase().contains(arama) &&
          !kampanya.kategori.toLowerCase().contains(arama)) {
        return false;
      }
      return true;
    }).toList();
    // Geçerli kampanyalar önce ve en yakında biten en üstte; sona erenler en altta
    liste.sort((a, b) {
      if (a.sonaErdi != b.sonaErdi) return a.sonaErdi ? 1 : -1;
      return a.sonTarih.compareTo(b.sonTarih);
    });
    return liste;
  }

  @override
  Widget build(BuildContext context) {
    List<Kampanya> liste = _suzulmusListe();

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
              baslik: 'İndirimler',
              aciklama: 'Kampüs çevresindeki öğrenci indirimleri ve kampanyalar.',
            ),
            const SizedBox(height: Olculer.boslukL),
            AramaKutusu(
              ipucu: 'İşletme ya da kampanya ara',
              aramaDegisti: (yazi) => setState(() => _arama = yazi),
            ),
            const SizedBox(height: Olculer.boslukM),
            KompaktSegment(
              secenekler: [tumu, kaydedilenler, ...indirimKategorileri.keys],
              secili: _filtre,
              degisti: (yeni) => setState(() => _filtre = yeni),
            ),
            const SizedBox(height: Olculer.boslukL),
            Text('${liste.length} kampanya', style: YaziStilleri.bilgi),
            const SizedBox(height: Olculer.boslukS),
            if (liste.isEmpty)
              BosDurum(
                ikon: _filtre == kaydedilenler ? Icons.bookmark_border : Icons.local_offer_outlined,
                baslik: _filtre == kaydedilenler && _arama.isEmpty
                    ? 'Henüz kampanya kaydetmedin'
                    : 'Bu aramaya uyan kampanya yok',
                aciklama: _filtre == kaydedilenler
                    ? 'Beğendiğin kampanyaları yer işaretine dokunarak kaydedebilirsin.'
                    : 'Farklı bir kategori ya da kelime dene.',
                veri: const ['kampanyaKayitlari'],
              ),
            for (Kampanya kampanya in liste)
              KampanyaKarti(
                kampanya: kampanya,
                tiklandi: () => _ekranAc(IndirimDetayEkrani(kampanya: kampanya)),
                kaydetTiklandi: () => _kaydet(kampanya),
              ),
            const SizedBox(height: Olculer.boslukS),
            const BilgiKutusu(
              ikon: Icons.info_outline,
              baslik: 'İndirimler işletmelerin sorumluluğundadır',
              aciklama: 'Kampanya şartları işletme tarafından değiştirilebilir.',
            ),
          ],
        ),
      ),
    );
  }
}
