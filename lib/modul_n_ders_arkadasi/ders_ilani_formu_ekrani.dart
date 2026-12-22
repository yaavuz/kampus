import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'ders_verileri.dart';

// MODÜL N — DERS ARKADAŞI ARA / İLANI DÜZENLE
// Fakülte, bölüm ve sınıf profilden gelir (değiştirilebilir). Üniversite sunucu tarafında
// doğrulanmış üniversiteden alınır, formda seçilmez.
class DersIlaniFormuEkrani extends StatefulWidget {
  final DersIlani? ilan;

  const DersIlaniFormuEkrani({super.key, this.ilan});

  @override
  State<DersIlaniFormuEkrani> createState() => _DersIlaniFormuEkraniState();
}

class _DersIlaniFormuEkraniState extends State<DersIlaniFormuEkrani> {
  static const List<String> kontenjanlar = ['2', '3', '4', '5', '6', '8', '10'];

  final _formAnahtari = GlobalKey<FormState>();
  late final Kullanici? _ben = aktifKullanici;
  late final _fakulte = TextEditingController(text: widget.ilan?.fakulte ?? _ben?.fakulte ?? '');
  late final _bolum = TextEditingController(text: widget.ilan?.bolum ?? _ben?.bolum ?? '');
  late final _dersAdi = TextEditingController(text: widget.ilan?.dersAdi ?? '');
  late final _dersKodu = TextEditingController(text: widget.ilan?.dersKodu ?? '');
  late final _aciklama = TextEditingController(text: widget.ilan?.aciklama ?? '');
  late String _sinif =
      widget.ilan?.sinif ?? (dersSiniflari.contains(_ben?.sinif) ? _ben!.sinif : dersSiniflari[1]);
  late String _tercih = widget.ilan?.calismaTercihi ?? tercihFarketmez;
  late String _kontenjan = widget.ilan == null
      ? '4'
      : (kontenjanlar.contains('${widget.ilan!.kontenjan}') ? '${widget.ilan!.kontenjan}' : '4');

  bool get _duzenleme => widget.ilan != null;

  @override
  void dispose() {
    for (TextEditingController k in [_fakulte, _bolum, _dersAdi, _dersKodu, _aciklama]) {
      k.dispose();
    }
    super.dispose();
  }

  void _kaydet() {
    if (!_formAnahtari.currentState!.validate()) return;
    DersIlaniBilgisi bilgi = DersIlaniBilgisi(
      fakulte: _fakulte.text,
      bolum: _bolum.text,
      dersAdi: _dersAdi.text,
      dersKodu: _dersKodu.text,
      sinif: _sinif,
      calismaTercihi: _tercih,
      aciklama: _aciklama.text,
      kontenjan: int.parse(_kontenjan),
    );
    bool tamam = islemYap(
      context,
      () => _duzenleme ? dersIlaniniDuzenle(widget.ilan!, bilgi) : dersIlaniOlustur(bilgi),
      basariMesaji: _duzenleme ? 'İlan güncellendi' : 'İlanın yayımlandı',
    );
    if (tamam) Navigator.pop(context);
  }

  String? _bos(String? d) => (d ?? '').trim().isEmpty ? 'Bu alan boş bırakılamaz' : null;

  @override
  Widget build(BuildContext context) {
    bool gizli = !(_ben?.akademikBilgiGoster ?? true);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          child: Form(
            key: _formAnahtari,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FormUstBasligi(
                  baslik: _duzenleme ? 'İlanı düzenle' : 'Ders arkadaşı ara',
                  aciklama:
                      'İlanın yalnızca kendi üniversitendeki doğrulanmış öğrencilere görünür.',
                ),
                if (gizli) ...[
                  const SizedBox(height: Olculer.boslukM),
                  const BilgiKutusu(
                    ikon: Icons.lock_outline,
                    baslik: 'Akademik bilgin gizli',
                    aciklama:
                        'Gizlilik ayarın nedeniyle fakülte, bölüm ve sınıf ilanda başkalarına '
                        'gösterilmez; yalnızca ders bilgileri görünür.',
                  ),
                ],
                const BolumBasligi(yazi: 'Ders'),
                GirisAlani(
                  etiket: 'Ders adı',
                  ipucu: 'Örn. Veri Yapıları',
                  ikon: Icons.menu_book_outlined,
                  kontrolcu: _dersAdi,
                  klavyeEylemi: TextInputAction.next,
                  dogrulayici: (d) =>
                      (d ?? '').trim().length < 2 ? 'Ders adı en az 2 karakter olmalı' : null,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Ders kodu',
                  ipucu: 'Örn. BIL204',
                  ikon: Icons.tag,
                  kontrolcu: _dersKodu,
                  klavyeEylemi: TextInputAction.next,
                  dogrulayici: (d) => dersKoduKalibi.hasMatch(dersKodunuDuzenle(d ?? ''))
                      ? null
                      : 'BIL204 ya da MAT 101 biçiminde yaz',
                ),
                const BolumBasligi(yazi: 'Akademik bilgi'),
                GirisAlani(
                  etiket: 'Fakülte',
                  ikon: Icons.apartment_outlined,
                  kontrolcu: _fakulte,
                  klavyeEylemi: TextInputAction.next,
                  dogrulayici: _bos,
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Bölüm',
                  ikon: Icons.school_outlined,
                  kontrolcu: _bolum,
                  klavyeEylemi: TextInputAction.next,
                  dogrulayici: _bos,
                ),
                const SizedBox(height: Olculer.boslukL),
                Text('Sınıf', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: dersSiniflari,
                  secili: _sinif,
                  degisti: (yeni) => setState(() => _sinif = yeni),
                ),
                const BolumBasligi(yazi: 'Çalışma'),
                Text('Çalışma tercihi', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: calismaTercihleri,
                  secili: _tercih,
                  degisti: (yeni) => setState(() => _tercih = yeni),
                ),
                const SizedBox(height: Olculer.boslukL),
                Text('Kaç kişi olsun? (sen dahil)', style: YaziStilleri.etiket),
                const SizedBox(height: Olculer.boslukS),
                KompaktSegment(
                  secenekler: kontenjanlar,
                  secili: _kontenjan,
                  degisti: (yeni) => setState(() => _kontenjan = yeni),
                ),
                const SizedBox(height: Olculer.boslukL),
                GirisAlani(
                  etiket: 'Açıklama (isteğe bağlı)',
                  ipucu: 'Ne zaman, nerede, nasıl çalışmak istersin?',
                  ikon: Icons.notes,
                  kontrolcu: _aciklama,
                  klavyeTipi: TextInputType.multiline,
                  satirSayisi: 3,
                  dogrulayici: (d) => (d ?? '').trim().length > enFazlaDersAciklamasi
                      ? 'En fazla $enFazlaDersAciklamasi karakter'
                      : null,
                ),
                const SizedBox(height: Olculer.boslukXl),
                AnaButon(
                  yazi: _duzenleme ? 'Değişiklikleri kaydet' : 'İlanı yayımla',
                  tiklandi: _kaydet,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
