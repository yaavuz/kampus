import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'duyuru_olustur_ekrani.dart';
import '../ortak/yardimcilar.dart';
import 'duyuru_verileri.dart';
import 'icerik_yonetimi.dart';

// EKRAN 8b — DUYURU DETAYI (Modül D)
// Duyurunun tam metni, yayımlayan birim ve tarihi gösterilir. Kulüp duyurularında
// anket, yorumlar ve (yetkisi olana) duyuru yönetimi de bulunur.
class DuyuruDetayEkrani extends StatefulWidget {
  final Duyuru duyuru;
  final Object? heroEtiketi; // karttan gelirken fotoğraf kayarak büyür

  const DuyuruDetayEkrani({super.key, required this.duyuru, this.heroEtiketi});

  @override
  State<DuyuruDetayEkrani> createState() => _DuyuruDetayEkraniState();
}

class _DuyuruDetayEkraniState extends State<DuyuruDetayEkrani> {
  final _yorumKontrolcu = TextEditingController();

  Duyuru get _duyuru => widget.duyuru;

  @override
  void dispose() {
    _yorumKontrolcu.dispose();
    super.dispose();
  }

  // Bir yönetim işlemi yapar; başarılıysa ekran yenilenir
  void _yap(void Function() islem, String basariMesaji) {
    if (islemYap(context, islem, basariMesaji: basariMesaji)) setState(() {});
  }

  void _oyVer(int secenek) => _yap(() => anketeOyVer(_duyuru, secenek), 'Oyun kaydedildi');

  void _yorumGonder() {
    String metin = _yorumKontrolcu.text;
    if (islemYap(context, () => yorumYap(_duyuru, metin))) {
      _yorumKontrolcu.clear();
      FocusScope.of(context).unfocus();
      setState(() {});
    }
  }

  Future<void> _yorumuKaldir(Yorum yorum) async {
    bool kendi = yorum.yazarEposta == aktifKullanici?.eposta;
    bool onay = await onayPenceresiGoster(
      context,
      baslik: kendi ? 'Yorumun silinsin mi?' : 'Yorum kaldırılsın mı?',
      aciklama: kendi
          ? 'Yorumun duyurudan tamamen silinir.'
          : '${yorum.yazarAd} adlı kişinin yorumu herkesten gizlenir. '
              'İşlem kulübün işlem geçmişine yazılır.',
      onayYazisi: kendi ? 'Sil' : 'Kaldır',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    _yap(() => yorumuKaldir(_duyuru, yorum), kendi ? 'Yorumun silindi' : 'Yorum kaldırıldı');
  }

  Future<void> _duzenle() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => DuyuruOlusturEkrani(duzenlenecek: _duyuru)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _anketiKapat() async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'Anket kapatılsın mı?',
      aciklama: 'Artık oy verilemez; sonuçlar görünmeye devam eder.',
      onayYazisi: 'Anketi kapat',
    );
    if (onay && mounted) _yap(() => anketiKapat(_duyuru), 'Anket kapatıldı');
  }

  Future<void> _sil() async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'Duyuru silinsin mi?',
      aciklama: '"${_duyuru.baslik}" yorumları ve anketiyle birlikte kaldırılır. '
          'Bu işlem geri alınamaz.',
      onayYazisi: 'Duyuruyu sil',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    if (islemYap(context, () => kulupDuyurusunuSil(_duyuru), basariMesaji: 'Duyuru silindi')) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Duyuru türü: başlığın üstündeki etiket ve bilgi kartındaki yazı
    String tur = _duyuru.uygulama ? 'Uygulama' : (_duyuru.resmi ? 'Resmî' : 'Kulüp');
    IconData turIkonu = _duyuru.uygulama
        ? Icons.phone_iphone
        : (_duyuru.resmi ? Icons.verified_outlined : Icons.groups_outlined);
    bool gonderiYonetimi = duyuruYetkisiVarMi(_duyuru, yetkiGonderiYonet);

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetayBasligi(
              ikon: _duyuru.ikon,
              arkaPlanRengi: _duyuru.renk,
              ikonRengi: _duyuru.ikonRengi,
              baslik: _duyuru.baslik,
              etiket: '$tur duyurusu',
              etiketIkonu: turIkonu,
              // Uygulama duyurularında fotoğraf yok: renkli zemin ve ikon kalır
              gorsel: _duyuru.uygulama ? null : _duyuru.gorsel,
              heroEtiketi: widget.heroEtiketi,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Olculer.sayfaKenari,
                Olculer.boslukXl,
                Olculer.sayfaKenari,
                Olculer.boslukXxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DetayBilgiKarti(
                    bilgiler: [
                      DetayBilgi(Icons.account_balance_outlined, 'Yayımlayan', _duyuru.birim),
                      DetayBilgi(
                        Icons.calendar_today_outlined,
                        'Yayın tarihi',
                        _duyuru.duzenlendi ? '${_duyuru.tarih} · düzenlendi' : _duyuru.tarih,
                      ),
                      if (_duyuru.bitis != null)
                        DetayBilgi(
                          Icons.event_busy_outlined,
                          duyuruGecerliMi(_duyuru) ? 'Son geçerlilik günü' : 'Süresi doldu',
                          tarihYazisi(_duyuru.bitis!),
                        ),
                    ],
                  ),
                  const SizedBox(height: Olculer.boslukXl),
                  // Özet öne çıkan kısa giriş, altında tam metin
                  Text(
                    _duyuru.ozet,
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.35,
                      fontWeight: YaziAgirligi.altBaslik,
                      color: Renkler.siyah,
                    ),
                  ),
                  const SizedBox(height: Olculer.boslukM),
                  Text(_duyuru.metin, style: YaziStilleri.metin.copyWith(height: 1.55)),
                  if (_duyuru.anket != null) _anketBolumu(_duyuru.anket!),
                  if (_duyuru.kulupDuyurusu) _yorumBolumu(),
                  if (gonderiYonetimi) _yonetimBolumu(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Anket: oy vermemişse seçenekler, oy verdiyse / kapalıysa sonuç çubukları
  Widget _anketBolumu(Anket anket) {
    String? eposta = aktifKullanici?.eposta;
    int? benimOyum = eposta == null ? null : anket.oylar[eposta];
    bool sonucGoster = benimOyum != null || anket.kapali;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BolumBasligi(yazi: anket.kapali ? 'Anket · kapandı' : 'Anket'),
        Kart(
          disBosluk: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(anket.soru, style: YaziStilleri.kartBasligi.copyWith(fontSize: 15)),
              const SizedBox(height: Olculer.boslukM),
              for (int i = 0; i < anket.secenekler.length; i++)
                sonucGoster
                    ? _sonucSatiri(anket, i, i == benimOyum)
                    : Padding(
                        padding: const EdgeInsets.only(bottom: Olculer.boslukS),
                        child: IkincilButon(
                          yazi: anket.secenekler[i],
                          tiklandi: () => _oyVer(i),
                        ),
                      ),
              const SizedBox(height: Olculer.boslukXs),
              Text(
                '${anket.toplamOy} oy${benimOyum != null ? ' · oy verdin' : ''}',
                style: YaziStilleri.bilgi,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sonucSatiri(Anket anket, int i, bool benim) {
    int oy = anket.oySayisi(i);
    double oran = anket.toplamOy == 0 ? 0 : oy / anket.toplamOy;
    return Padding(
      padding: const EdgeInsets.only(bottom: Olculer.boslukM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (benim) ...[
                Icon(Icons.check_circle, size: 16, color: Renkler.petrolYazi),
                const SizedBox(width: Olculer.boslukXs),
              ],
              Expanded(
                child: Text(
                  anket.secenekler[i],
                  style: YaziStilleri.metin.copyWith(
                    fontWeight: benim ? YaziAgirligi.altBaslik : null,
                  ),
                ),
              ),
              Text('%${(oran * 100).round()}', style: YaziStilleri.bilgi),
            ],
          ),
          const SizedBox(height: Olculer.boslukXs),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: oran,
              minHeight: 6,
              backgroundColor: Renkler.acikGri,
              color: Renkler.petrolYazi,
            ),
          ),
        ],
      ),
    );
  }

  Widget _yorumBolumu() {
    List<Yorum> yorumlar = _duyuru.yorumlar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BolumBasligi(yazi: 'Yorumlar · ${_duyuru.gorunurYorumlar.length}'),
        if (yorumlar.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: Olculer.boslukM),
            child: BosYazi('Henüz yorum yok',
                veri: const ['duyuruYorumlari'], stil: YaziStilleri.bilgi),
          ),
        for (Yorum yorum in yorumlar) _yorumKarti(yorum),
        const SizedBox(height: Olculer.boslukS),
        if (!_duyuru.yorumlaraAcik)
          const BilgiKutusu(
            ikon: Icons.comments_disabled_outlined,
            baslik: 'Yorumlar kapalı',
            aciklama: 'Kulüp yönetimi bu duyuruyu yorumlara kapattı.',
          )
        else if (aktifKullanici != null) ...[
          GirisAlani(
            etiket: 'Yorum yaz',
            ipucu: 'Saygılı ve konuyla ilgili ol',
            ikon: Icons.chat_bubble_outline,
            kontrolcu: _yorumKontrolcu,
            satirSayisi: 2,
            klavyeTipi: TextInputType.multiline,
          ),
          const SizedBox(height: Olculer.boslukS),
          IkincilButon(yazi: 'Gönder', ikon: Icons.send_outlined, tiklandi: _yorumGonder),
        ],
      ],
    );
  }

  Widget _yorumKarti(Yorum yorum) {
    if (yorum.kaldirildi) {
      return Kart(
        disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
        child: Row(
          children: [
            Icon(Icons.block, size: 18, color: Renkler.yaziGrisi),
            const SizedBox(width: Olculer.boslukS),
            Expanded(
              child: Text('Bu yorum kulüp yönetimince kaldırıldı', style: YaziStilleri.bilgi),
            ),
          ],
        ),
      );
    }
    bool kaldirabilir = yorumuKaldirabilirMi(_duyuru, yorum);
    return Kart(
      disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KisiAvatari(ad: yorum.yazarAd, boyut: 34),
          const SizedBox(width: Olculer.boslukM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${yorum.yazarAd} · ${yorum.zaman}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.bilgi,
                ),
                const SizedBox(height: 2),
                Text(yorum.metin, style: YaziStilleri.metin),
              ],
            ),
          ),
          if (kaldirabilir)
            IconButton(
              tooltip: yorum.yazarEposta == aktifKullanici?.eposta ? 'Sil' : 'Kaldır',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.delete_outline, size: 20, color: Renkler.yaziGrisi),
              onPressed: () => _yorumuKaldir(yorum),
            ),
        ],
      ),
    );
  }

  // "Gönderi yönetme" yetkisi olanlar için
  Widget _yonetimBolumu() {
    Anket? anket = _duyuru.anket;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BolumBasligi(yazi: 'Duyuru yönetimi'),
        ProfilSatiri(
          ikon: Icons.edit_outlined,
          baslik: 'Duyuruyu düzenle',
          aciklama: 'Başlık, açıklama ve metin',
          tiklandi: _duzenle,
        ),
        if (anket != null && !anket.kapali)
          ProfilSatiri(
            ikon: Icons.how_to_vote_outlined,
            baslik: 'Anketi kapat',
            aciklama: '${anket.toplamOy} oy verildi',
            tiklandi: _anketiKapat,
          ),
        ProfilSatiri(
          ikon:
              _duyuru.yorumlaraAcik ? Icons.comments_disabled_outlined : Icons.chat_bubble_outline,
          baslik: _duyuru.yorumlaraAcik ? 'Yorumları kapat' : 'Yorumları aç',
          aciklama: _duyuru.yorumlaraAcik
              ? 'Yeni yorum yazılamaz; eski yorumlar kalır'
              : 'Öğrenciler yeniden yorum yazabilir',
          tiklandi: () => _yap(
            () => yorumlariAcKapat(_duyuru, !_duyuru.yorumlaraAcik),
            _duyuru.yorumlaraAcik ? 'Yorumlar kapatıldı' : 'Yorumlar açıldı',
          ),
        ),
        ProfilSatiri(
          ikon: Icons.delete_outline,
          baslik: 'Duyuruyu sil',
          aciklama: 'Onay istenir, geri alınamaz',
          tiklandi: _sil,
        ),
      ],
    );
  }
}
