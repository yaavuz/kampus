import 'package:flutter/material.dart';

import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';
import 'yonetim_bilesenleri.dart';

// EKRAN 4b — ÜYELİK BAŞVURULARI (Modül A, "Üyelik başvurularını onaylama" yetkisi)
// Bekleyen başvurular kabul / ret edilir; başvuruya yöneticiler için not eklenir.
// Ret ederken yazılan neden öğrenciye bildirimle gider. Sonuçlananlar ayrı sekmede.
// Kulübün üye listesi "Üyeler" ekranındadır (uye_yonetimi_ekrani.dart).
class BasvuruDegerlendirmeEkrani extends StatefulWidget {
  final Kulup kulup;

  const BasvuruDegerlendirmeEkrani({super.key, required this.kulup});

  @override
  State<BasvuruDegerlendirmeEkrani> createState() => _BasvuruDegerlendirmeEkraniState();
}

class _BasvuruDegerlendirmeEkraniState extends State<BasvuruDegerlendirmeEkrani> {
  static const String bekleyen = 'Bekleyen';
  static const String sonuclanan = 'Sonuçlanan';

  String _sekme = bekleyen;

  Kulup get _kulup => widget.kulup;

  // Karar yetki katmanından geçer: yetki ve kulüp kontrolü, üye ekleme,
  // öğrenciye bildirim ve işlem geçmişi kaydı orada yapılır.
  void _kabulEt(Basvuru basvuru) {
    islemYap(
      context,
      () => setState(() => basvuruyuSonuclandir(_kulup, basvuru, true)),
      basariMesaji: '${basvuru.adSoyad} kulübe katıldı',
    );
  }

  // Ret: isteğe bağlı neden sorulur (öğrenciye bildirimde gider)
  Future<void> _reddet(Basvuru basvuru) async {
    String? neden = await metinSor(
      context,
      baslik: 'Başvuru reddedilsin mi?',
      aciklama: '${basvuru.adSoyad} başvurusunun reddedildiğini bildirimle öğrenecek.',
      etiket: 'Neden (isteğe bağlı)',
      ipucu: 'Örn. Bu dönem kontenjanımız doldu',
      onayYazisi: 'Başvuruyu reddet',
      baslangic: basvuru.yoneticiNotu,
      satir: 2,
      tehlikeli: true,
    );
    if (neden == null || !mounted) return;
    islemYap(
      context,
      () => setState(() => basvuruyuSonuclandir(_kulup, basvuru, false, not: neden)),
      basariMesaji: '${basvuru.adSoyad} başvurusu reddedildi',
    );
  }

  Future<void> _notEkle(Basvuru basvuru) async {
    String? not = await metinSor(
      context,
      baslik: 'Başvuruya not ekle',
      aciklama: 'Not yalnızca kulüp yöneticilerine görünür; ret edilirse neden olarak gider.',
      etiket: 'Not',
      ipucu: 'Örn. Mülakata çağrılacak',
      onayYazisi: 'Notu kaydet',
      baslangic: basvuru.yoneticiNotu,
      satir: 2,
      enAz: 1,
    );
    if (not == null || !mounted) return;
    islemYap(
      context,
      () => setState(() => basvuruNotuEkle(_kulup, basvuru, not)),
      basariMesaji: 'Not kaydedildi',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Başvuruları yalnızca bu kulüpte onay yetkisi olanlar görür
    if (!kulupYetkisiVarMi(_kulup, yetkiUyeBasvuruOnayla)) {
      return const YetkisizEkran(
        baslik: 'Bu kulübün başvurularını görme yetkin yok',
        aciklama: 'Başvuruları kulübün başkanı ve yetkili yöneticileri görür.',
      );
    }

    List<Basvuru> kulubun = basvurular.where((b) => b.kulupAdi == _kulup.ad).toList();
    List<Basvuru> bekleyenler = kulubun.where((b) => b.durum == durumBeklemede).toList();
    List<Basvuru> sonuclananlar =
        kulubun.where((b) => b.durum != durumBeklemede).toList().reversed.toList();
    List<Basvuru> liste = _sekme == bekleyen ? bekleyenler : sonuclananlar;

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
            FormUstBasligi(baslik: 'Üyelik başvuruları', aciklama: _kulup.ad),
            const SizedBox(height: Olculer.boslukL),
            if (!_kulup.uyelikAcik || _kulup.otomatikOnay) ...[
              BilgiKutusu(
                ikon: _kulup.uyelikAcik ? Icons.bolt_outlined : Icons.block_outlined,
                baslik: _kulup.uyelikAcik ? 'Otomatik onay açık' : 'Üye alımı kapalı',
                aciklama: _kulup.uyelikAcik
                    ? 'Yeni başvurular beklemeden kabul ediliyor.'
                    : 'Öğrenciler şu an bu kulübe başvuru yapamıyor.',
              ),
              const SizedBox(height: Olculer.boslukM),
            ],
            KompaktSegment(
              secenekler: const [bekleyen, sonuclanan],
              etiketler: {
                bekleyen: 'Bekleyen · ${bekleyenler.length}',
                sonuclanan: 'Sonuçlanan · ${sonuclananlar.length}',
              },
              secili: _sekme,
              degisti: (yeni) => setState(() => _sekme = yeni),
            ),
            const SizedBox(height: Olculer.boslukL),
            if (liste.isEmpty)
              BosDurum(
                ikon: Icons.how_to_reg_outlined,
                baslik: _sekme == bekleyen ? 'Bekleyen başvuru yok' : 'Sonuçlanan başvuru yok',
                aciklama: _sekme == bekleyen
                    ? 'Yeni başvurular geldiğinde burada görünecek.'
                    : 'Kabul ve ret ettiğin başvurular burada listelenir.',
                veri: const ['kulupler'],
              ),
            for (Basvuru basvuru in liste) _basvuruKarti(basvuru),
          ],
        ),
      ),
    );
  }

  Widget _basvuruKarti(Basvuru basvuru) {
    bool beklemede = basvuru.durum == durumBeklemede;
    return Kart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              KisiAvatari(ad: basvuru.adSoyad),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      basvuru.adSoyad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${basvuru.bolum} · ${basvuru.tarih}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.bilgi,
                    ),
                  ],
                ),
              ),
              if (!beklemede) ...[
                const SizedBox(width: Olculer.boslukS),
                _durumEtiketi(basvuru.durum),
              ],
            ],
          ),
          const SizedBox(height: Olculer.boslukM),
          Text('"${basvuru.neden}"', style: YaziStilleri.yardimci.copyWith(height: 1.4)),
          if (basvuru.yoneticiNotu.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukM),
            Container(
              padding: const EdgeInsets.all(Olculer.boslukM),
              decoration: BoxDecoration(
                color: Renkler.zemin,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.sticky_note_2_outlined, size: 16, color: Renkler.yaziGrisi),
                  const SizedBox(width: Olculer.boslukS),
                  Expanded(child: Text(basvuru.yoneticiNotu, style: YaziStilleri.bilgi)),
                ],
              ),
            ),
          ],
          if (beklemede) ...[
            const SizedBox(height: Olculer.boslukM),
            Row(
              children: [
                Expanded(child: AnaButon(yazi: 'Kabul et', tiklandi: () => _kabulEt(basvuru))),
                const SizedBox(width: Olculer.boslukS),
                Expanded(child: IkincilButon(yazi: 'Reddet', tiklandi: () => _reddet(basvuru))),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _notEkle(basvuru),
                style: TextButton.styleFrom(
                  foregroundColor: Renkler.petrolYazi,
                  textStyle: YaziStilleri.etiket,
                ),
                icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
                label: Text(basvuru.yoneticiNotu.isEmpty ? 'Not ekle' : 'Notu düzenle'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _durumEtiketi(String durum) {
    bool kabul = durum == durumKabul;
    return TurEtiketi(
      yazi: kabul ? 'Kabul' : 'Ret',
      ikon: kabul ? Icons.check : Icons.close,
      zemin: kabul ? DurumRenkleri.basariZemini : DurumRenkleri.hataZemini,
      yaziRengi: kabul ? Renkler.yesilYazi : DurumRenkleri.hataYazisi,
    );
  }
}
