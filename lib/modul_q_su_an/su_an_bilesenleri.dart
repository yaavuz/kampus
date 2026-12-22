import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart' show altPencere;
import '../modul_j_gonderiler/gonderi_islemleri.dart' show icerikSecenekleriGoster;
import '../modul_j_gonderiler/sikayet_verileri.dart' show hedefSuAn;
import '../modul_p_hikayeler/hikaye_bilesenleri.dart';
import '../modul_p_hikayeler/hikaye_verileri.dart' show kisiAdi;
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'su_an_sohbet_ekrani.dart';
import 'su_an_verileri.dart';

// "Kampüste şu an" kartları ve paylaşım penceresi

// Katıl / Katıldın düğmesi, yeniden dokununca vazgeçilir (kendi paylaşımında görünmez)
class KatilDugmesi extends StatelessWidget {
  final Aktivite aktivite;
  final VoidCallback degisti;
  final bool kucuk;

  const KatilDugmesi({
    super.key,
    required this.aktivite,
    required this.degisti,
    this.kucuk = false,
  });

  @override
  Widget build(BuildContext context) {
    Kullanici? kisi = aktifKullanici;
    if (kisi == null || kisi.eposta == aktivite.yazarEposta || !aktiviteEkleyebilirMi(kisi)) {
      return const SizedBox.shrink();
    }
    bool katildi = aktiviteyeKatildiMi(aktivite, kisi);
    return Semantics(
      button: true,
      selected: katildi,
      hint: katildi ? 'Vazgeçmek için dokun' : null,
      child: GestureDetector(
        key: ValueKey('katil-${aktivite.id}'),
        onTap: () {
          try {
            bool simdi = aktiviteKatiliminiDegistir(aktivite, yapan: kisi);
            degisti();
            mesajGoster(context, simdi ? 'Katıldın · ${aktivite.konum}' : 'Katılmaktan vazgeçtin');
          } on YetkiHatasi catch (hata) {
            mesajGoster(context, hata.mesaj);
          }
        },
        child: AnimatedContainer(
          duration: Sureler.normal,
          padding: EdgeInsets.symmetric(horizontal: kucuk ? 12 : 14, vertical: kucuk ? 6 : 8),
          decoration: BoxDecoration(
            color: katildi ? Renkler.zemin : Renkler.petrol,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Renkler.petrolYazi),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(katildi ? Icons.check : Icons.add,
                  size: 16, color: katildi ? Renkler.petrolYazi : Colors.white),
              const SizedBox(width: 4),
              Text(
                katildi ? 'Katıldın' : 'Katıl',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: YaziAgirligi.vurgu,
                  color: katildi ? Renkler.petrolYazi : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Katılımcı yığını: ilk üç kişinin avatarı + sayı
class KatilimciOzeti extends StatelessWidget {
  final Aktivite aktivite;
  final bool kisa; // dar kartta yalnızca sayı
  const KatilimciOzeti({super.key, required this.aktivite, this.kisa = false});

  @override
  Widget build(BuildContext context) {
    List<String> kisiler = aktivite.katilanlar.take(3).toList();
    int sayi = aktivite.katilanlar.length;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (kisiler.isNotEmpty)
          // Dar kartta avatarlar kırpılır, satır taşmaz
          Flexible(
            child: ClipRect(
              child: SizedBox(
                width: 20.0 + 14 * (kisiler.length - 1),
                height: 22,
                child: Stack(
                  children: [
                    for (int i = 0; i < kisiler.length; i++)
                      Positioned(
                        left: 14.0 * i,
                        child: Container(
                          padding: const EdgeInsets.all(1),
                          decoration: BoxDecoration(color: Renkler.zemin, shape: BoxShape.circle),
                          child: YuvarlakAvatar(eposta: kisiler[i], boyut: 20),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        if (kisiler.isNotEmpty) const SizedBox(width: 6),
        Flexible(
          child: Text(
            sayi == 0 ? 'Katılan yok' : (kisa ? '$sayi kişi' : '$sayi katılımcı'),
            key: ValueKey('katilimci-${aktivite.id}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: YaziStilleri.yardimci,
          ),
        ),
      ],
    );
  }
}

// Akıştaki yatay şerit için kompakt kart
class AktiviteKucukKarti extends StatelessWidget {
  final Aktivite aktivite;
  final VoidCallback degisti;
  final VoidCallback? tiklandi;

  const AktiviteKucukKarti({
    super.key,
    required this.aktivite,
    required this.degisti,
    this.tiklandi,
  });

  @override
  Widget build(BuildContext context) {
    AktiviteKategorisi tur = aktivite.tur;
    bool kendim = aktifKullanici?.eposta == aktivite.yazarEposta;
    return GestureDetector(
      onTap: tiklandi,
      child: Container(
        width: 236,
        padding: const EdgeInsets.all(Olculer.kartIcBosluk),
        decoration: BoxDecoration(
          color: Renkler.kartZemini,
          borderRadius: BorderRadius.circular(Olculer.kartKose),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(tur.emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: Olculer.boslukS),
                Expanded(
                  child: Text(
                    tur.ad,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.etiket,
                  ),
                ),
                Text(kalanSure(aktivite), style: YaziStilleri.yardimci),
              ],
            ),
            const SizedBox(height: 6),
            // Metin kalan yeri kullanır; büyük yazı boyutunda kısalır, kart taşmaz
            Expanded(
              child: Text(
                aktivite.metin.isEmpty
                    ? '${kisiAdi(aktivite.yazarEposta)} şu an burada'
                    : aktivite.metin,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: YaziStilleri.metin.copyWith(fontSize: 14),
              ),
            ),
            Row(
              children: [
                Icon(Icons.place_outlined, size: 14, color: Renkler.yaziGrisi),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    '${kendim ? 'Sen' : kisiAdi(aktivite.yazarEposta).split(' ').first} · '
                    '${aktivite.konum}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.yardimci,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Olculer.boslukS),
            Row(
              children: [
                Expanded(child: KatilimciOzeti(aktivite: aktivite, kisa: true)),
                KatilDugmesi(aktivite: aktivite, degisti: degisti, kucuk: true),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Tam listedeki kart: avatar, metin, isteğe bağlı fotoğraf, konum, katılım
class AktiviteKarti extends StatelessWidget {
  final Aktivite aktivite;
  final VoidCallback degisti;

  const AktiviteKarti({super.key, required this.aktivite, required this.degisti});

  Future<void> _sil(BuildContext context) async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'Paylaşım silinsin mi?',
      aciklama: 'Paylaşımın ve katılımcı listesi kaldırılır.',
      onayYazisi: 'Sil',
      tehlikeli: true,
    );
    if (!onay || !context.mounted) return;
    try {
      aktiviteyiSil(aktivite);
      degisti();
      mesajGoster(context, 'Paylaşım silindi');
    } on YetkiHatasi catch (hata) {
      mesajGoster(context, hata.mesaj);
    }
  }

  Future<void> _secenekler(BuildContext context) async {
    await icerikSecenekleriGoster(
      context,
      hedefTuru: hedefSuAn,
      hedefId: aktivite.id,
      yazarEposta: aktivite.yazarEposta,
      sikayetBasligi: 'Paylaşımı şikâyet et',
    );
    if (context.mounted) degisti();
  }

  @override
  Widget build(BuildContext context) {
    AktiviteKategorisi tur = aktivite.tur;
    bool kendim = aktifKullanici?.eposta == aktivite.yazarEposta;
    return Container(
      key: ValueKey('aktivite-${aktivite.id}'),
      padding: const EdgeInsets.all(Olculer.kartIcBosluk),
      decoration: BoxDecoration(
        color: Renkler.zemin,
        borderRadius: BorderRadius.circular(Olculer.kartKose),
        border: Border.all(color: Renkler.acikGri),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  YuvarlakAvatar(eposta: aktivite.yazarEposta, boyut: 40),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(color: Renkler.zemin, shape: BoxShape.circle),
                      child: Text(tur.emoji, style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kendim ? 'Sen' : kisiAdi(aktivite.yazarEposta),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi,
                    ),
                    Text(
                      '${tur.ad} · ${kalanSure(aktivite)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.yardimci,
                    ),
                  ],
                ),
              ),
              if (kendim || aktifKullanici?.rol == rolAdmin)
                IconButton(
                  key: ValueKey('sil-${aktivite.id}'),
                  tooltip: 'Paylaşımı sil',
                  onPressed: () => _sil(context),
                  icon: Icon(Icons.delete_outline, color: Renkler.yaziGrisi),
                )
              else if (aktifKullanici != null)
                IconButton(
                  key: ValueKey('secenekler-${aktivite.id}'),
                  tooltip: 'Seçenekler',
                  onPressed: () => _secenekler(context),
                  icon: Icon(Icons.more_horiz, color: Renkler.yaziGrisi),
                ),
            ],
          ),
          if (aktivite.metin.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukM),
            Text(aktivite.metin, style: YaziStilleri.metin),
          ],
          if (aktivite.gorsel != null) ...[
            const SizedBox(height: Olculer.boslukM),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(aspectRatio: 16 / 9, child: HikayeGorseli(yol: aktivite.gorsel!)),
            ),
          ],
          const SizedBox(height: Olculer.boslukM),
          BilgiSatiri(ikon: Icons.place_outlined, yazi: aktivite.konum),
          const SizedBox(height: Olculer.boslukM),
          Row(
            children: [
              Expanded(child: KatilimciOzeti(aktivite: aktivite)),
              KatilDugmesi(aktivite: aktivite, degisti: degisti),
            ],
          ),
          if (suAnSohbetindeMi(aktivite)) ...[
            const SizedBox(height: Olculer.boslukS),
            _SohbetSatiri(aktivite: aktivite, degisti: degisti),
          ],
        ],
      ),
    );
  }
}

// Katılanların grup sohbetini açar
class _SohbetSatiri extends StatelessWidget {
  final Aktivite aktivite;
  final VoidCallback degisti;
  const _SohbetSatiri({required this.aktivite, required this.degisti});

  @override
  Widget build(BuildContext context) {
    int sayi = suAnMesajlari(aktivite).length;
    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        key: ValueKey('su-an-sohbet-${aktivite.id}'),
        onPressed: () async {
          // "Katıldın" bildirimi sohbetin yazma alanını kapatmasın
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => SuAnSohbetEkrani(aktiviteId: aktivite.id)),
          );
          degisti();
        },
        style: TextButton.styleFrom(
          backgroundColor: Renkler.petrolAcik,
          foregroundColor: Renkler.petrolYazi,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        icon: const Icon(Icons.forum_outlined, size: 18),
        label: Text(
          sayi == 0 ? 'Grup sohbeti' : 'Grup sohbeti · $sayi mesaj',
          style: YaziStilleri.etiket.copyWith(color: Renkler.petrolYazi),
        ),
      ),
    );
  }
}

// Seçim çipi (kategori ve konum için)
class _SecimCipi extends StatelessWidget {
  final String yazi;
  final bool secili;
  final VoidCallback tiklandi;
  const _SecimCipi({super.key, required this.yazi, required this.secili, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: secili,
      child: GestureDetector(
        onTap: tiklandi,
        child: AnimatedContainer(
          duration: Sureler.normal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: secili ? Renkler.petrol : Renkler.kartZemini,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            yazi,
            style: TextStyle(
              fontSize: 13,
              fontWeight: YaziAgirligi.vurgu,
              color: secili ? Colors.white : Renkler.siyah,
            ),
          ),
        ),
      ),
    );
  }
}

// Yeni aktivite paylaşma penceresi. Paylaşılırsa aktiviteyi döndürür.
Future<Aktivite?> aktivitePaylasPenceresi(BuildContext context) async {
  if (!aktiviteEkleyebilirMi(aktifKullanici)) {
    mesajGoster(context, 'Üniversite yönetimi hesabıyla aktivite paylaşılamaz.');
    return null;
  }
  Aktivite? sonuc = await altPencere<Aktivite>(
    context,
    baslik: 'Kampüste şu an ne yapıyorsun?',
    aciklama: 'Paylaşımın 4 saat boyunca akışta görünür.',
    icerik: (context, yenile) => const _AktiviteFormu(),
  );
  if (sonuc != null && context.mounted) mesajGoster(context, 'Paylaşıldı · ${sonuc.konum}');
  return sonuc;
}

// Paylaşım penceresinin içeriği: kategori, kısa not, konum, isteğe bağlı fotoğraf
class _AktiviteFormu extends StatefulWidget {
  const _AktiviteFormu();

  @override
  State<_AktiviteFormu> createState() => _AktiviteFormuState();
}

class _AktiviteFormuState extends State<_AktiviteFormu> {
  String? _kategori;
  String? _konum;
  String? _gorsel;
  final TextEditingController _metin = TextEditingController();

  @override
  void dispose() {
    _metin.dispose();
    super.dispose();
  }

  bool get _hazir => _kategori != null && _konum != null;

  void _paylas() {
    try {
      Aktivite a = aktivitePaylas(AktiviteBilgisi(
        kategori: _kategori!,
        metin: _metin.text,
        konum: _konum!,
        gorsel: _gorsel,
      ));
      Navigator.pop(context, a);
    } on YetkiHatasi catch (hata) {
      mesajGoster(context, hata.mesaj);
    }
  }

  Widget _cipler(List<(String, String)> secenekler, String? secili, void Function(String) sec,
          String onEk) =>
      Wrap(
        spacing: Olculer.boslukS,
        runSpacing: Olculer.boslukS,
        children: [
          for ((String, String) s in secenekler)
            _SecimCipi(
              key: ValueKey('$onEk-${s.$1}'),
              yazi: s.$2,
              secili: secili == s.$1,
              tiklandi: () => setState(() => sec(s.$1)),
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ne yapıyorsun?', style: YaziStilleri.etiket),
        const SizedBox(height: Olculer.boslukS),
        _cipler([for (AktiviteKategorisi k in aktiviteKategorileri) (k.ad, '${k.emoji}  ${k.ad}')],
            _kategori, (d) => _kategori = d, 'kategori'),
        const SizedBox(height: Olculer.boslukL),
        TextField(
          key: const ValueKey('aktivite-metni'),
          controller: _metin,
          maxLength: enFazlaAktiviteMetni,
          maxLines: 3,
          minLines: 1,
          decoration: const InputDecoration(hintText: 'Kısa bir not ekle (isteğe bağlı)'),
        ),
        const SizedBox(height: Olculer.boslukS),
        Text('Neredesin?', style: YaziStilleri.etiket),
        const SizedBox(height: Olculer.boslukS),
        _cipler(
            [for (String yer in kampusKonumlari) (yer, yer)], _konum, (d) => _konum = d, 'konum'),
        const SizedBox(height: Olculer.boslukL),
        AnimatedSwitcher(
          duration: Sureler.normal,
          child: _gorsel == null
              ? IkincilButon(
                  key: const ValueKey('foto-ekle'),
                  yazi: 'Fotoğraf ekle (isteğe bağlı)',
                  ikon: Icons.add_photo_alternate_outlined,
                  tiklandi: () async {
                    String? secilen = await fotografSec(context);
                    if (secilen != null && mounted) setState(() => _gorsel = secilen);
                  },
                )
              : Stack(
                  key: const ValueKey('foto-var'),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                          height: 120, width: double.infinity, child: HikayeGorseli(yol: _gorsel!)),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: IconButton.filled(
                        tooltip: 'Fotoğrafı kaldır',
                        onPressed: () => setState(() => _gorsel = null),
                        style: IconButton.styleFrom(backgroundColor: const Color(0x99000000)),
                        icon: const Icon(Icons.close, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(yazi: 'Paylaş', tiklandi: _hazir ? _paylas : null),
        if (!_hazir)
          Padding(
            padding: const EdgeInsets.only(top: Olculer.boslukS),
            child: Center(
              child: Text('Paylaşmak için bir kategori ve konum seç', style: YaziStilleri.yardimci),
            ),
          ),
      ],
    );
  }
}
