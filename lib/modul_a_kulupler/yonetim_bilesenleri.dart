import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/veri/veri_durumu.dart';
import 'kulup_yetkileri.dart';

// KULÜP YÖNETİMİ — ORTAK PARÇALAR
//  • YetkisizEkran → yetkisi olmayan biri ekranı açarsa gösterilen kilit sayfası
//  • KisiAvatari   → baş harfli siyah daire
//  • altPencere    → bütün yönetim pencerelerinin ortak alttan açılan kabı
//  • metinSor      → tek alanlı yazı penceresi (not, görev, neden...)

class YetkisizEkran extends StatelessWidget {
  final String baslik;
  final String aciklama;

  const YetkisizEkran({super.key, required this.baslik, required this.aciklama});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Olculer.sayfaKenari),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GeriButonu(),
              const SizedBox(height: Olculer.boslukXl),
              BosDurum(ikon: Icons.lock_outline, baslik: baslik, aciklama: aciklama),
            ],
          ),
        ),
      ),
    );
  }
}

class KisiAvatari extends StatelessWidget {
  final String ad;
  final double boyut;

  const KisiAvatari({super.key, required this.ad, this.boyut = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: Renkler.avatarTonu(ad), shape: BoxShape.circle),
      child: Text(
        basHarfler(ad),
        style: TextStyle(
          color: Colors.white,
          fontSize: boyut * 0.33,
          fontWeight: YaziAgirligi.altBaslik,
        ),
      ),
    );
  }
}

// Alttan açılan pencere: tutamaç + başlık + içerik. Klavye açılınca yukarı kayar.
Future<T?> altPencere<T>(
  BuildContext context, {
  required String baslik,
  String? aciklama,
  required Widget Function(BuildContext context, StateSetter yenile) icerik,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Renkler.zemin,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => StatefulBuilder(
      builder: (context, yenile) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Olculer.sayfaKenari,
              Olculer.boslukM,
              Olculer.sayfaKenari,
              Olculer.boslukL,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Renkler.gri,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: Olculer.boslukXl),
                Semantics(header: true, child: Text(baslik, style: YaziStilleri.altBaslik)),
                if (aciklama != null) ...[
                  const SizedBox(height: Olculer.boslukS),
                  Text(aciklama, style: YaziStilleri.yardimci.copyWith(height: 1.4)),
                ],
                const SizedBox(height: Olculer.boslukL),
                icerik(context, yenile),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// Tek alanlı yazı penceresi. Vazgeçilirse null döner.
// `hizliSecenekler` verilirse alanın altında dokununca dolduran kapsüller çıkar.
Future<String?> metinSor(
  BuildContext context, {
  required String baslik,
  String? aciklama,
  required String etiket,
  required String ipucu,
  required String onayYazisi,
  String baslangic = '',
  int enAz = 0,
  int satir = 1,
  bool tehlikeli = false,
  List<String> hizliSecenekler = const [],
}) {
  TextEditingController kontrolcu = TextEditingController(text: baslangic);
  GlobalKey<FormState> formAnahtari = GlobalKey<FormState>();
  return altPencere<String>(
    context,
    baslik: baslik,
    aciklama: aciklama,
    icerik: (context, yenile) => Form(
      key: formAnahtari,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GirisAlani(
            etiket: etiket,
            ipucu: ipucu,
            ikon: Icons.edit_note,
            kontrolcu: kontrolcu,
            satirSayisi: satir,
            klavyeTipi: satir > 1 ? TextInputType.multiline : TextInputType.text,
            dogrulayici: (deger) {
              if ((deger ?? '').trim().length < enAz) {
                return enAz == 1 ? 'Bu alan boş olamaz' : 'En az $enAz karakter yaz';
              }
              return null;
            },
          ),
          if (hizliSecenekler.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukS),
            KompaktSegment(
              secenekler: hizliSecenekler,
              secili: kontrolcu.text.trim(),
              degisti: (secenek) => yenile(() => kontrolcu.text = secenek),
            ),
          ],
          const SizedBox(height: Olculer.boslukXl),
          SizedBox(
            height: Olculer.butonYuksekligi,
            child: ElevatedButton(
              onPressed: () {
                if (!formAnahtari.currentState!.validate()) return;
                Navigator.pop(context, kontrolcu.text.trim());
              },
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: tehlikeli ? Renkler.kirmizi : Renkler.petrol,
                foregroundColor: Colors.white,
                textStyle: YaziStilleri.buton,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Olculer.kose)),
              ),
              child: Text(onayYazisi),
            ),
          ),
          const SizedBox(height: Olculer.boslukS),
          IkincilButon(yazi: 'Vazgeç', tiklandi: () => Navigator.pop(context)),
        ],
      ),
    ),
  );
}

// Yönetim işlemini çalıştırır; kural ihlalinde mesajı gösterir. Başarılıysa true.
bool islemYap(BuildContext context, void Function() islem, {String? basariMesaji}) {
  try {
    islem();
  } on YetkiHatasi catch (hata) {
    ScaffoldMessenger.of(context).clearSnackBars();
    mesajGoster(context, hata.mesaj);
    return false;
  }
  if (basariMesaji != null) {
    ScaffoldMessenger.of(context).clearSnackBars();
    bool bekliyor = VeriDurumu.ornek.cevrimdisi;
    mesajGoster(context, bekliyor ? '$basariMesaji. İnternet gelince gönderilecek.' : basariMesaji);
  }
  return true;
}
