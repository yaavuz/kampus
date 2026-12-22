import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_k_kisiler/eslesme_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'mesaj_verileri.dart';
import 'sohbet_ekrani.dart';

// EKRAN 12 — MESAJLAR (Modül H)
// Alt menüdeki Mesajlar sekmesi: kişinin sohbetleri, en son yazışan en üstte.
// "Yeni mesaj" ile kayıtlı bir kişi seçilip sohbet başlatılır.
class MesajlarEkrani extends StatefulWidget {
  final void Function() degisti; // okunmamış sayısı değişince alt menü rozeti yenilensin

  const MesajlarEkrani({super.key, required this.degisti});

  @override
  State<MesajlarEkrani> createState() => _MesajlarEkraniState();
}

class _MesajlarEkraniState extends State<MesajlarEkrani> {
  String _aramaMetni = '';

  Future<void> _sohbetAc(Sohbet sohbet) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => SohbetEkrani(sohbet: sohbet)),
    );
    if (!mounted) return;
    setState(() {});
    widget.degisti();
  }

  // Alttan kişi listesi açılır; seçilen kişiyle sohbet açılır
  Future<void> _yeniMesaj() async {
    Kullanici? secilen = await altPencere<Kullanici>(
      context,
      baslik: 'Yeni mesaj',
      aciklama: 'Kime yazmak istiyorsun?',
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (Kullanici kisi in mesajAtilabilecekler())
            Kart(
              disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
              tiklandi: () => Navigator.pop(pencere, kisi),
              child: Row(
                children: [
                  ProfilFotografi(adSoyad: kisi.adSoyad, fotograf: kisi.fotograf, boyut: 36),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kisi.adSoyad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                        ),
                        Text(
                          kisi.bolum.isEmpty ? kisi.rol : kisi.bolum,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.bilgi,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (secilen == null || !mounted) return;
    Sohbet? sohbet;
    if (islemYap(context, () => sohbet = sohbetBaslat(secilen))) await _sohbetAc(sohbet!);
  }

  @override
  Widget build(BuildContext context) {
    List<Sohbet> liste = [
      for (Sohbet sohbet in sohbetlerim())
        if (aramayaUyuyorMu(sohbetKarsiTaraf(sohbet)?.adSoyad ?? '', _aramaMetni)) sohbet,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: [
        AnaSayfaBasligi(
          baslik: 'Mesajlar',
          altBaslik: 'Kampüsteki kişilerle yazış',
          sag: IconButton.filled(
            tooltip: 'Yeni mesaj',
            style: IconButton.styleFrom(backgroundColor: Renkler.petrol),
            icon: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
            onPressed: _yeniMesaj,
          ),
        ),
        const SizedBox(height: Olculer.boslukL),
        AramaKutusu(
          ipucu: 'Kişi ara',
          aramaDegisti: (metin) => setState(() => _aramaMetni = metin),
        ),
        const SizedBox(height: Olculer.boslukM),
        if (liste.isEmpty)
          BosDurum(
            ikon: Icons.chat_bubble_outline,
            baslik: _aramaMetni.isEmpty ? 'Henüz mesajın yok' : 'Sonuç bulunamadı',
            aciklama: _aramaMetni.isEmpty
                ? 'Sağ üstteki kalemle bir kişiye ilk mesajını yaz.'
                : 'Farklı bir isimle aramayı dene.',
            veri: const ['sohbetler', 'mesajlar'],
          ),
        for (int i = 0; i < liste.length; i++) ...[
          if (i > 0) Divider(height: 1, indent: 64, color: Renkler.gri),
          _sohbetSatiri(liste[i]),
        ],
      ],
    );
  }

  Widget _sohbetSatiri(Sohbet sohbet) {
    Kullanici? karsi = sohbetKarsiTaraf(sohbet);
    Mesaj son = sohbet.sonMesaj!;
    int okunmamis = okunmamisMesajSayisi(sohbet);
    bool benim = son.gonderenEposta == aktifKullanici?.eposta;
    bool eslesme = karsi != null &&
        aktifKullanici != null &&
        aktifEslesme(aktifKullanici!.eposta, karsi.eposta) != null;
    return InkWell(
      onTap: () => _sohbetAc(sohbet),
      borderRadius: BorderRadius.circular(Olculer.kose),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Olculer.boslukM),
        child: Row(
          children: [
            ProfilFotografi(
              adSoyad: karsi?.adSoyad ?? '?',
              fotograf: karsi?.fotograf,
              boyut: 52,
            ),
            const SizedBox(width: Olculer.boslukM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          karsi?.adSoyad ?? 'Silinmiş hesap',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.kartBasligi,
                        ),
                      ),
                      if (eslesme) ...[
                        const SizedBox(width: 4),
                        Tooltip(
                          message: 'Eşleşme',
                          child: Icon(Icons.favorite_border, size: 14, color: Renkler.yaziGrisi),
                        ),
                      ],
                      const SizedBox(width: Olculer.boslukS),
                      Text(
                        mesajZamani(son.zaman),
                        style: YaziStilleri.bilgi.copyWith(
                          color: okunmamis > 0 ? Renkler.petrolYazi : null,
                          fontWeight: okunmamis > 0 ? YaziAgirligi.altBaslik : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          benim ? 'Sen: ${mesajOnizlemesi(son)}' : mesajOnizlemesi(son),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.bilgi.copyWith(
                            color: okunmamis > 0 ? Renkler.siyah : null,
                            fontWeight: okunmamis > 0 ? YaziAgirligi.altBaslik : null,
                          ),
                        ),
                      ),
                      if (okunmamis > 0) ...[
                        const SizedBox(width: Olculer.boslukS),
                        Container(
                          constraints: const BoxConstraints(minWidth: 20),
                          height: 20,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Renkler.petrol,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$okunmamis',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: YaziAgirligi.altBaslik,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
