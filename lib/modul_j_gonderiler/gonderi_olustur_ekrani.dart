import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'anonim_bilesenleri.dart';
import 'gonderi_verileri.dart';

// EKRAN 14 — GÖNDERİ PAYLAŞ / DÜZENLE (Modül J)
// Metin, en fazla 4 fotoğraf, kategori ve görünürlük. `gonderi` verilirse düzenleme modu.
// Kurallar gonderi_verileri.dart'ta denetlenir; burada yalnızca formun kendisi var.
class GonderiOlusturEkrani extends StatefulWidget {
  final Gonderi? gonderi;
  final bool anonimBaslat; // "Anonim paylaş" açık gelsin (Paylaş menüsündeki kısayol)
  final Grup? grup; // verilirse gönderi bu grupta paylaşılır (anonim ve görünürlük seçimi yok)
  final bool duyuru; // grup duyurusu (yalnızca sahip/moderatör)

  const GonderiOlusturEkrani({
    super.key,
    this.gonderi,
    this.anonimBaslat = false,
    this.grup,
    this.duyuru = false,
  });

  @override
  State<GonderiOlusturEkrani> createState() => _GonderiOlusturEkraniState();
}

class _GonderiOlusturEkraniState extends State<GonderiOlusturEkrani> {
  late final _metinKontrolcu = TextEditingController(text: widget.gonderi?.metin ?? '');
  late List<String> _medya = [...?widget.gonderi?.medya];
  late String _kategori = widget.gonderi?.kategori ?? 'Genel';
  late bool _sadeceUniversite = widget.gonderi?.gorunurluk == gorunurlukUniversite;
  late bool _anonim =
      widget.gonderi?.anonim ?? widget.anonimBaslat; // düzenlemede sonradan değişmez

  @override
  void dispose() {
    _metinKontrolcu.dispose();
    super.dispose();
  }

  Future<void> _fotografEkle() async {
    String? kaynak = await fotografSec(context);
    if (kaynak != null && mounted) setState(() => _medya = [..._medya, kaynak]);
  }

  int? get _grupNo => widget.grup?.no ?? widget.gonderi?.grupNo;

  void _kaydet() {
    GonderiBilgisi bilgi = GonderiBilgisi(
      metin: _metinKontrolcu.text,
      medya: _anonim ? const [] : _medya, // anonim gönderide fotoğraf yok
      kategori: _kategori,
      gorunurluk: _sadeceUniversite || _anonim ? gorunurlukUniversite : gorunurlukHerkes,
      anonim: _anonim,
      grupNo: _grupNo,
      grupDuyurusu: widget.duyuru || (widget.gonderi?.grupDuyurusu ?? false),
    );
    Gonderi? duzenlenen = widget.gonderi;
    bool basarili = islemYap(
      context,
      () => duzenlenen == null ? gonderiPaylas(bilgi) : gonderiyiDuzenle(duzenlenen, bilgi),
      basariMesaji: duzenlenen == null ? 'Gönderi paylaşıldı' : 'Gönderi güncellendi',
    );
    if (basarili) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    Kullanici kullanici = aktifKullanici!;
    bool duzenleme = widget.gonderi != null;
    Grup? grup = _grupNo == null ? null : grupBul(_grupNo!);
    bool duyuru = widget.duyuru || (widget.gonderi?.grupDuyurusu ?? false);

    if (kullanici.rol == rolAdmin) {
      return const YetkisizEkran(
        baslik: 'Gönderi paylaşamazsın',
        aciklama: 'Üniversite yönetimi hesabıyla kişisel gönderi paylaşılamaz. '
            'Resmî duyuruları Duyurular bölümünden yayımlayabilirsin.',
      );
    }
    // Üniversitesi doğrulanmamış kişi paylaşamaz: önce doğrulamaya yönlendirilir
    if (!duzenleme && !universiteDogrulandiMi(kullanici)) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(Olculer.sayfaKenari),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const GeriButonu(),
                const SizedBox(height: Olculer.boslukXl),
                const BosDurum(
                  ikon: Icons.school_outlined,
                  baslik: 'Önce üniversiteni doğrula',
                  aciklama: 'Gönderi paylaşmak için üniversite e-postanla öğrenci olduğunu '
                      'doğrulaman gerekiyor. Giriş bilgilerin değişmez.',
                ),
                AnaButon(
                  yazi: 'Üniversiteni doğrula',
                  tiklandi: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const UniversiteDogrulamaEkrani()),
                    );
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    Universite? universite = kullaniciUniversitesi(kullanici);
    int uzunluk = _metinKontrolcu.text.trim().length;
    bool bos = uzunluk == 0 && (_anonim || _medya.isEmpty);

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
              baslik: duzenleme
                  ? (duyuru ? 'Duyuruyu düzenle' : 'Gönderiyi düzenle')
                  : (duyuru
                      ? 'Duyuru yayımla'
                      : (grup != null ? 'Gruba paylaş' : 'Gönderi paylaş')),
            ),
            const SizedBox(height: Olculer.boslukL),
            // Önizleme: anonimde isim ve fotoğraf yerine sistemin vereceği takma kimlik gösterilir
            Row(
              children: [
                if (_anonim)
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Renkler.acikGri,
                      shape: BoxShape.circle,
                      border: Border.all(color: Renkler.gri),
                    ),
                    child: const Icon(Icons.visibility_off_outlined, size: 20),
                  )
                else
                  ProfilFotografi(
                      adSoyad: kullanici.adSoyad, fotograf: kullanici.fotograf, boyut: 40),
                const SizedBox(width: Olculer.boslukM),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              _anonim ? 'Anonim kullanıcı' : kullanici.adSoyad,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                            ),
                          ),
                          if (_anonim) ...[
                            const SizedBox(width: 6),
                            const AnonimEtiketi(),
                          ],
                        ],
                      ),
                      if (universite != null) Text(universite.ad, style: YaziStilleri.bilgi),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Olculer.boslukL),
            GirisAlani(
              etiket: 'Gönderi',
              kontrolcu: _metinKontrolcu,
              ipucu: 'Kampüste neler oluyor? #etiket ekleyebilirsin',
              ikon: Icons.edit_outlined,
              satirSayisi: 6,
              klavyeTipi: TextInputType.multiline,
              degisti: (_) => setState(() {}),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: Olculer.boslukXs),
                child: Text(
                  '$uzunluk/$enFazlaGonderiUzunlugu',
                  style: YaziStilleri.bilgi.copyWith(
                    color: uzunluk > enFazlaGonderiUzunlugu ? Renkler.kirmiziYazi : null,
                  ),
                ),
              ),
            ),
            // Anonim gönderide fotoğraf paylaşılamaz (kimliği ele verebilir, kötüye kullanılabilir)
            if (!_anonim) ...[
              const BolumBasligi(yazi: 'Fotoğraflar'),
              Wrap(
                spacing: Olculer.boslukS,
                runSpacing: Olculer.boslukS,
                children: [
                  for (int i = 0; i < _medya.length; i++) _fotografKutusu(i),
                  if (_medya.length < enFazlaMedya) _eklemeKutusu(),
                ],
              ),
            ],
            const BolumBasligi(yazi: 'Kategori'),
            KompaktSegment(
              secenekler: gonderiKategorileri,
              secili: _kategori,
              degisti: (kategori) => setState(() => _kategori = kategori),
            ),
            const SizedBox(height: Olculer.boslukL),
            // Anonimlik yalnızca paylaşırken seçilir; sonradan değiştirilemez. Grupta anonim yoktur.
            if (grup != null)
              BilgiKutusu(
                ikon: duyuru ? Icons.campaign_outlined : Icons.groups_outlined,
                baslik: grup.ad,
                aciklama: duyuru
                    ? 'Duyuru, grubun üyelerine bildirim olarak gider ve grup sayfasının başında görünür.'
                    : grup.tur == grupAcik
                        ? 'Üniversitendeki öğrenciler okuyabilir; yalnızca üyeler yorum yapabilir.'
                        : 'Yalnızca grubun üyeleri görür.',
              )
            else if (!duzenleme)
              AyarAnahtari(
                ikon: Icons.visibility_off_outlined,
                baslik: 'Anonim paylaş',
                aciklama: _anonim
                    ? 'Adın ve fotoğrafın görünmez; sistem sana takma bir ad verir'
                    : 'Gönderi adınla paylaşılır',
                deger: _anonim,
                degisti: (deger) => setState(() {
                  _anonim = deger;
                  if (deger) _medya = [];
                }),
              )
            else if (_anonim)
              const BilgiKutusu(
                ikon: Icons.visibility_off_outlined,
                baslik: 'Bu gönderi anonim',
                aciklama: 'Anonimlik, gönderi paylaşıldıktan sonra değiştirilemez.',
              ),
            const SizedBox(height: Olculer.boslukM),
            if (grup != null)
              const SizedBox.shrink()
            else if (_anonim) ...[
              const BilgiKutusu(
                ikon: Icons.lock_outline,
                baslik: 'Yalnızca üniversitenin doğrulanmış öğrencileri görür',
                aciklama: 'Anonim paylaşımda telefon, e-posta, bağlantı ve hakaret yazılamaz; '
                    'günde en fazla 3 anonim gönderi paylaşabilirsin. Kötüye kullanım '
                    'durumunda, şikâyet edilen gönderinin sahibini yalnızca yönetim '
                    'görebilir ve bu işlem kayda geçer.',
                uyari: true,
              ),
            ] else ...[
              Text('Kimler görsün', style: YaziStilleri.etiket),
              const SizedBox(height: Olculer.boslukS),
              KompaktSegment(
                secenekler: const [gorunurlukHerkes, gorunurlukUniversite],
                etiketler: const {
                  gorunurlukHerkes: 'Herkes',
                  gorunurlukUniversite: 'Üniversitem',
                },
                secili: _sadeceUniversite ? gorunurlukUniversite : gorunurlukHerkes,
                degisti: (secim) =>
                    setState(() => _sadeceUniversite = secim == gorunurlukUniversite),
              ),
              const SizedBox(height: Olculer.boslukS),
              Text(
                _sadeceUniversite
                    ? 'Sadece ${universite?.ad ?? 'üniversiten'} öğrencileri görür'
                    : 'Uygulamadaki herkes görebilir',
                style: YaziStilleri.yardimci,
              ),
            ],
            const SizedBox(height: Olculer.boslukXl),
            // Yazı da fotoğraf da yokken paylaşılacak bir şey yoktur
            AnaButon(yazi: duzenleme ? 'Kaydet' : 'Paylaş', tiklandi: bos ? null : _kaydet),
          ],
        ),
      ),
    );
  }

  Widget _fotografKutusu(int sira) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 72,
          height: 72,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
          child: Fotograf(yol: _medya[sira]),
        ),
        Positioned(
          top: -6,
          right: -6,
          child: Tooltip(
            message: 'Fotoğrafı kaldır',
            child: InkWell(
              onTap: () => setState(() => _medya = [..._medya]..removeAt(sira)),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: Renkler.petrol, shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _eklemeKutusu() {
    return Tooltip(
      message: 'Fotoğraf ekle',
      child: InkWell(
        onTap: _fotografEkle,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            border: Border.all(color: Renkler.gri),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.add_a_photo_outlined, color: Renkler.petrolYazi),
        ),
      ),
    );
  }
}
