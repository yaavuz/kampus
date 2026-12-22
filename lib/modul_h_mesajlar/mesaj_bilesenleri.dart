import 'package:flutter/material.dart';

import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'mesaj_verileri.dart';

// Mesaj balonu ve yazma alanı: birebir sohbet ile "Kampüste şu an" grup sohbeti kullanır

// Benim mesajım sağda petrol, başkasınınki solda gri
class MesajBalonu extends StatelessWidget {
  final Mesaj mesaj;
  final bool? okundu; // null: okundu işareti gösterilmez (grup sohbeti)
  final String? gonderenAdi; // grup sohbetinde balonun üstünde yazar
  final VoidCallback? gonderenTiklandi;

  const MesajBalonu({
    super.key,
    required this.mesaj,
    this.okundu,
    this.gonderenAdi,
    this.gonderenTiklandi,
  });

  @override
  Widget build(BuildContext context) {
    bool benim = mesaj.gonderenEposta == aktifKullanici?.eposta;
    bool okunduMu = okundu ?? false;
    Color yaziRengi = benim ? Colors.white : Renkler.siyah;
    return Align(
      alignment: benim ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        child: Container(
          margin: const EdgeInsets.only(bottom: Olculer.boslukS),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: benim ? Renkler.petrolKoyu : Renkler.kartZemini,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(benim ? 18 : 4),
              bottomRight: Radius.circular(benim ? 4 : 18),
            ),
          ),
          child: Column(
            crossAxisAlignment: benim ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (gonderenAdi != null) ...[
                InkWell(
                  onTap: gonderenTiklandi,
                  child: Text(
                    gonderenAdi!,
                    style: YaziStilleri.etiket.copyWith(fontSize: 12, color: Renkler.petrolYazi),
                  ),
                ),
                const SizedBox(height: 2),
              ],
              if (mesaj.gorsel != null) ...[
                _GorselKutusu(kaynak: mesaj.gorsel!),
                if (mesaj.metin.isNotEmpty) const SizedBox(height: Olculer.boslukS),
              ],
              if (mesaj.metin.isNotEmpty)
                Text(mesaj.metin, style: YaziStilleri.metin.copyWith(color: yaziRengi)),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    saatYazisi(mesaj.zaman),
                    style: YaziStilleri.bilgi.copyWith(
                      fontSize: 11,
                      color: benim ? Colors.white70 : Renkler.yaziGrisi,
                    ),
                  ),
                  if (benim && okundu != null) ...[
                    const SizedBox(width: 4),
                    Semantics(
                      label: okunduMu ? 'Okundu' : 'Gönderildi',
                      child: Icon(
                        okunduMu ? Icons.done_all : Icons.done,
                        size: 14,
                        color: okunduMu ? Colors.white : Colors.white54,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MesajYazmaAlani extends StatelessWidget {
  final TextEditingController kontrolcu;
  final VoidCallback gonder;
  final VoidCallback? fotografGonder; // null: fotoğraf düğmesi yok
  final void Function(String)? degisti;
  final int enFazlaUzunluk;

  const MesajYazmaAlani({
    super.key,
    required this.kontrolcu,
    required this.gonder,
    this.fotografGonder,
    this.degisti,
    this.enFazlaUzunluk = mesajEnFazlaUzunluk,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        fotografGonder == null ? Olculer.boslukM : Olculer.boslukXs,
        Olculer.boslukS,
        Olculer.boslukS,
        Olculer.boslukS,
      ),
      decoration: BoxDecoration(
        color: Renkler.zemin,
        border: Border(top: BorderSide(color: Renkler.gri, width: 0.5)),
      ),
      child: Row(
        children: [
          if (fotografGonder != null)
            IconButton(
              tooltip: 'Fotoğraf gönder',
              icon: Icon(Icons.photo_outlined, color: Renkler.petrolYazi),
              onPressed: fotografGonder,
            ),
          Expanded(
            child: TextField(
              controller: kontrolcu,
              minLines: 1,
              maxLines: 4,
              maxLength: enFazlaUzunluk,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => gonder(),
              onChanged: degisti,
              decoration: InputDecoration(
                hintText: 'Mesaj yaz',
                counterText: '',
                filled: true,
                fillColor: Renkler.kartZemini,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: Olculer.boslukXs),
          IconButton(
            tooltip: 'Gönder',
            icon: Icon(Icons.send, color: Renkler.petrolYazi),
            onPressed: gonder,
          ),
        ],
      ),
    );
  }
}

// Fotoğraf mesajı: dokununca tam ekran açılır. Eski kayıtlarda ('Kamera' / 'Galeri') fotoğraf
// yoktur, kaynağı gösteren yer tutucu görünür.
class _GorselKutusu extends StatelessWidget {
  final String kaynak; // fotoğrafın adresi (ortak/fotograf.dart)

  const _GorselKutusu({required this.kaynak});

  @override
  Widget build(BuildContext context) {
    if (gorselGosterilirMi(kaynak)) {
      return Semantics(
        button: true,
        label: 'Fotoğrafı büyüt',
        child: GestureDetector(
          onTap: () => fotografiBuyut(context, kaynak),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 200, height: 200, child: Fotograf(yol: kaynak)),
          ),
        ),
      );
    }
    return Semantics(
      label: 'Fotoğraf, $kaynak',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 180,
          height: 120,
          color: Renkler.acikGri,
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                kaynak == 'Kamera' ? Icons.photo_camera_outlined : Icons.photo_outlined,
                color: Renkler.yaziGrisi,
              ),
              const SizedBox(height: 4),
              Text('Fotoğraf · $kaynak', style: YaziStilleri.bilgi),
            ],
          ),
        ),
      ),
    );
  }
}
