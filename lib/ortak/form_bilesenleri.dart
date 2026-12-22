import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ortak_widgetlar.dart';
import 'tema.dart';

// ORTAK ÇEKİRDEK — Durum destekli form bileşenleri
// ortak_widgetlar.dart içindeki FormAlani ve SiyahButon'un yeni nesil karşılıkları.
// Şimdilik giriş ekranında kullanılıyor; diğer ekranlar ileride bunlara geçebilir.
// Ölçüler ve yazı stilleri tema.dart'taki tasarım sisteminden (Olculer, YaziStilleri) gelir.

// 1) Form alanı: etiket + ikonlu giriş kutusu
// Durumlar: normal, dolu, odakta, hata, pasif. Şifre alanında göster/gizle ikonu vardır.
class GirisAlani extends StatefulWidget {
  final String etiket; // alanın üstündeki yazı
  final TextEditingController kontrolcu;
  final String ipucu; // alan boşken görünen soluk yazı
  final IconData ikon; // alanın solundaki ikon
  final String? Function(String?)? dogrulayici; // hata varsa mesaj döndürür
  final TextInputType klavyeTipi;
  final List<TextInputFormatter>? girisSinirlari; // yazılabilecek karakterler (ör. yalnızca rakam)
  final bool gizli; // true ise şifre alanı: yazılanlar gizlenir, göz ikonu çıkar
  final bool etkin; // false ise alan pasif (ör. giriş yapılırken)
  final TextInputAction? klavyeEylemi; // klavyedeki "İleri" / "Git" tuşu
  final FocusNode? odak;
  final Iterable<String>? otomatikDoldurma; // tarayıcı/telefon şifre yöneticisi için
  final void Function(String)? degisti;
  final void Function(String)? gonderildi; // klavyede Enter / Git'e basılınca
  final int satirSayisi; // 1'den büyükse çok satırlı alan (ör. açıklama)
  final bool koyu; // true ise koyu zemin (giriş ekranının cam kartı) için açık renkler

  const GirisAlani({
    super.key,
    required this.etiket,
    required this.kontrolcu,
    required this.ikon,
    this.ipucu = '',
    this.dogrulayici,
    this.klavyeTipi = TextInputType.text,
    this.girisSinirlari,
    this.gizli = false,
    this.etkin = true,
    this.klavyeEylemi,
    this.odak,
    this.otomatikDoldurma,
    this.degisti,
    this.gonderildi,
    this.satirSayisi = 1,
    this.koyu = false,
  });

  @override
  State<GirisAlani> createState() => _GirisAlaniState();
}

class _GirisAlaniState extends State<GirisAlani> {
  late bool _sifreGizli = widget.gizli; // göz ikonuyla değişir

  OutlineInputBorder _cerceve(Color renk, double kalinlik) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(Olculer.kose),
      borderSide: kalinlik == 0 ? BorderSide.none : BorderSide(color: renk, width: kalinlik),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.koyu) return _koyuAlan();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.etiket,
          style: YaziStilleri.etiket.copyWith(
            color: widget.etkin ? Renkler.siyah : DurumRenkleri.pasifYazi,
          ),
        ),
        const SizedBox(height: Olculer.boslukS),
        // Alan dolu mu boş mu? Doluysa ince bir çerçeve görünür (dolu durumu)
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.kontrolcu,
          builder: (context, deger, _) {
            bool dolu = deger.text.isNotEmpty;
            return TextFormField(
              controller: widget.kontrolcu,
              focusNode: widget.odak,
              validator: widget.dogrulayici,
              keyboardType: widget.klavyeTipi,
              inputFormatters: widget.girisSinirlari,
              textInputAction: widget.klavyeEylemi,
              autofillHints: widget.otomatikDoldurma,
              obscureText: _sifreGizli,
              minLines: widget.satirSayisi > 1 ? widget.satirSayisi : null,
              maxLines: widget.gizli ? 1 : (widget.satirSayisi > 1 ? widget.satirSayisi + 2 : 1),
              enableSuggestions: !widget.gizli,
              autocorrect: false,
              enabled: widget.etkin,
              onChanged: widget.degisti,
              onFieldSubmitted: widget.gonderildi,
              style: YaziStilleri.metin.copyWith(
                color: widget.etkin ? Renkler.siyah : DurumRenkleri.pasifYazi,
              ),
              cursorColor: Renkler.petrolYazi,
              decoration: InputDecoration(
                hintText: widget.ipucu,
                hintStyle: YaziStilleri.metin.copyWith(color: Renkler.yaziGrisi),
                filled: true,
                // Zemin rengi duruma göre: odakta beyaz, hatada açık kırmızı,
                // pasifken açık gri, diğer durumlarda açık gri
                fillColor: WidgetStateColor.resolveWith((durumlar) {
                  if (durumlar.contains(WidgetState.disabled)) return Renkler.acikGri;
                  if (durumlar.contains(WidgetState.error)) return DurumRenkleri.hataZemini;
                  if (durumlar.contains(WidgetState.focused)) return Renkler.zemin;
                  return Renkler.acikGri;
                }),
                // Soldaki ikon: hatada kırmızı, odakta petrol, diğerlerinde gri
                prefixIcon: Icon(widget.ikon, size: 20),
                prefixIconColor: WidgetStateColor.resolveWith((durumlar) {
                  if (durumlar.contains(WidgetState.disabled)) return DurumRenkleri.pasifYazi;
                  if (durumlar.contains(WidgetState.error)) return Renkler.kirmiziYazi;
                  if (durumlar.contains(WidgetState.focused)) return Renkler.petrolYazi;
                  return Renkler.yaziGrisi;
                }),
                // Şifre alanında göster/gizle düğmesi
                suffixIcon: widget.gizli
                    ? IconButton(
                        onPressed:
                            widget.etkin ? () => setState(() => _sifreGizli = !_sifreGizli) : null,
                        tooltip: _sifreGizli ? 'Şifreyi göster' : 'Şifreyi gizle',
                        icon: Icon(
                          _sifreGizli ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        color: Renkler.yaziGrisi,
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Olculer.boslukL,
                  vertical: 17,
                ),
                constraints: const BoxConstraints(minHeight: Olculer.alanYuksekligi),
                errorMaxLines: 2,
                errorStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: YaziAgirligi.vurgu,
                  color: Renkler.kirmiziYazi,
                ),
                // Çerçeveler: boş → yok, dolu → ince gri, odak → petrol,
                // hata → kırmızı, pasif → yok
                enabledBorder: _cerceve(Renkler.gri, dolu ? 1 : 0),
                focusedBorder: _cerceve(Renkler.petrolYazi, 1.5),
                errorBorder: _cerceve(Renkler.kirmiziYazi, 1.2),
                focusedErrorBorder: _cerceve(Renkler.kirmiziYazi, 1.5),
                disabledBorder: _cerceve(Renkler.gri, 0),
              ),
            );
          },
        ),
      ],
    );
  }

  // Koyu zemin sürümü: aynı alan ve durumlar, beyaz yazı ve yarı saydam beyaz zemin.
  // Hata rengi koyu zeminde okunabilsin diye açık kırmızı.
  static const Color _koyuHata = Color(0xFFFF8A80);
  static const Color _koyuSoluk = Color(0xB3FFFFFF); // %70 beyaz

  Widget _koyuAlan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.etiket,
          style: YaziStilleri.etiket.copyWith(
            color: widget.etkin ? Colors.white : const Color(0x66FFFFFF),
          ),
        ),
        const SizedBox(height: Olculer.boslukS),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.kontrolcu,
          builder: (context, deger, _) {
            bool dolu = deger.text.isNotEmpty;
            return TextFormField(
              controller: widget.kontrolcu,
              focusNode: widget.odak,
              validator: widget.dogrulayici,
              keyboardType: widget.klavyeTipi,
              inputFormatters: widget.girisSinirlari,
              textInputAction: widget.klavyeEylemi,
              autofillHints: widget.otomatikDoldurma,
              obscureText: _sifreGizli,
              maxLines: 1,
              enableSuggestions: !widget.gizli,
              autocorrect: false,
              enabled: widget.etkin,
              onChanged: widget.degisti,
              onFieldSubmitted: widget.gonderildi,
              style: YaziStilleri.metin.copyWith(
                color: widget.etkin ? Colors.white : const Color(0x66FFFFFF),
              ),
              cursorColor: Colors.white,
              decoration: InputDecoration(
                hintText: widget.ipucu,
                hintStyle: YaziStilleri.metin.copyWith(color: const Color(0x99FFFFFF)),
                filled: true,
                fillColor: WidgetStateColor.resolveWith((durumlar) {
                  if (durumlar.contains(WidgetState.disabled)) return const Color(0x0FFFFFFF);
                  if (durumlar.contains(WidgetState.error)) return const Color(0x26FF8A80);
                  if (durumlar.contains(WidgetState.focused)) return const Color(0x2EFFFFFF);
                  return const Color(0x1FFFFFFF);
                }),
                prefixIcon: Icon(widget.ikon, size: 20),
                prefixIconColor: WidgetStateColor.resolveWith((durumlar) {
                  if (durumlar.contains(WidgetState.disabled)) return const Color(0x66FFFFFF);
                  if (durumlar.contains(WidgetState.error)) return _koyuHata;
                  if (durumlar.contains(WidgetState.focused)) return Colors.white;
                  return _koyuSoluk;
                }),
                suffixIcon: widget.gizli
                    ? IconButton(
                        onPressed:
                            widget.etkin ? () => setState(() => _sifreGizli = !_sifreGizli) : null,
                        tooltip: _sifreGizli ? 'Şifreyi göster' : 'Şifreyi gizle',
                        icon: Icon(
                          _sifreGizli ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                        color: _koyuSoluk,
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: Olculer.boslukL,
                  vertical: 17,
                ),
                constraints: const BoxConstraints(minHeight: Olculer.alanYuksekligi),
                errorMaxLines: 2,
                errorStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: YaziAgirligi.vurgu,
                  color: _koyuHata,
                ),
                enabledBorder: _cerceve(const Color(0x40FFFFFF), dolu ? 1 : 0),
                focusedBorder: _cerceve(Colors.white, 1.5),
                errorBorder: _cerceve(_koyuHata, 1.2),
                focusedErrorBorder: _cerceve(_koyuHata, 1.5),
                disabledBorder: _cerceve(Colors.white, 0),
              ),
            );
          },
        ),
      ],
    );
  }
}

// 2) Ana buton: petrol, 56 px yükseklik
// Durumlar: normal, basılı (daha koyu), pasif (gri), yükleniyor (dönen gösterge).
// Yüklenirken tıklanamaz; böylece aynı işlem iki kez başlatılamaz.
class AnaButon extends StatelessWidget {
  final String yazi;
  final void Function()? tiklandi; // null ise buton pasif
  final bool yukleniyor;
  final bool koyu; // true ise koyu zemin için ters renk: beyaz buton, siyah yazı

  const AnaButon({
    super.key,
    required this.yazi,
    required this.tiklandi,
    this.yukleniyor = false,
    this.koyu = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: Olculer.butonYuksekligi,
      child: ElevatedButton(
        // Yüklenirken tıklama kapalı
        onPressed: yukleniyor ? null : tiklandi,
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(Olculer.kose)),
          ),
          textStyle: WidgetStatePropertyAll(YaziStilleri.buton),
          foregroundColor: WidgetStateColor.resolveWith((durumlar) {
            if (koyu) return Renkler.koyu;
            bool pasif = durumlar.contains(WidgetState.disabled) && !yukleniyor;
            return pasif ? DurumRenkleri.pasifButonYazisi : Colors.white;
          }),
          backgroundColor: WidgetStateColor.resolveWith((durumlar) {
            Color zemin = koyu ? Colors.white : Renkler.petrol;
            if (yukleniyor) return zemin; // yüklenirken soluklaşmasın
            if (durumlar.contains(WidgetState.disabled)) {
              return koyu ? const Color(0x4DFFFFFF) : DurumRenkleri.pasifButon;
            }
            if (durumlar.contains(WidgetState.pressed)) {
              return koyu ? const Color(0xFFE0E0E0) : DurumRenkleri.basiliButon;
            }
            return zemin;
          }),
          overlayColor: WidgetStatePropertyAll(
            koyu ? const Color(0x14000000) : const Color(0x14FFFFFF),
          ),
        ),
        child: yukleniyor
            ? Semantics(
                label: '$yazi sürüyor',
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: koyu ? Renkler.koyu : Colors.white,
                  ),
                ),
              )
            : Text(yazi),
      ),
    );
  }
}

// 4) Uyarı kutusu: başarısız işlemi formun içinde, açıkça gösterir
class UyariKutusu extends StatelessWidget {
  final String baslik;
  final String aciklama;

  const UyariKutusu({super.key, required this.baslik, required this.aciklama});

  @override
  Widget build(BuildContext context) {
    // liveRegion: ekran okuyucu uyarı çıkınca bunu sesli okur
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Olculer.boslukM),
        decoration: BoxDecoration(
          color: DurumRenkleri.hataZemini,
          borderRadius: BorderRadius.circular(Olculer.boslukM),
          border: Border.all(color: Renkler.kirmiziYazi.withAlpha(60)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: Renkler.kirmiziYazi, size: 20),
            const SizedBox(width: Olculer.boslukS),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    baslik,
                    style: YaziStilleri.etiket.copyWith(color: DurumRenkleri.hataYazisi),
                  ),
                  const SizedBox(height: 2),
                  Text(aciklama, style: YaziStilleri.yardimci.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// 5) Form sayfası başlığı: geri butonu, sola yaslı büyük başlık ve kısa açıklama.
// Ana ekranların başlığıyla (AnaSayfaBasligi) aynı yazı stilini kullanır.
class FormUstBasligi extends StatelessWidget {
  final String baslik;
  final String? aciklama;

  const FormUstBasligi({super.key, required this.baslik, this.aciklama});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GeriButonu(),
        const SizedBox(height: Olculer.boslukL),
        Semantics(header: true, child: Text(baslik, style: YaziStilleri.sayfaBasligi)),
        if (aciklama != null) ...[
          const SizedBox(height: 2),
          Text(aciklama!, style: YaziStilleri.yardimci),
        ],
      ],
    );
  }
}

// 6) Bilgi kutusu: formun içinde kısa bir not (ör. "Kontenjan dolu").
// `uyari` true ise sarı tonda, değilse açık gri zeminde görünür.
class BilgiKutusu extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? aciklama;
  final bool uyari;

  const BilgiKutusu({
    super.key,
    required this.ikon,
    required this.baslik,
    this.aciklama,
    this.uyari = false,
  });

  @override
  Widget build(BuildContext context) {
    // Sarı zeminde sarı yazı okunmaz; koyu hardal tonu kullanılır
    Color vurgu = uyari ? DurumRenkleri.uyariYazisi : Renkler.siyah;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Olculer.boslukM),
      decoration: BoxDecoration(
        color: uyari ? DurumRenkleri.uyariZemini : Renkler.kartZemini,
        borderRadius: BorderRadius.circular(Olculer.boslukM),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: vurgu),
          const SizedBox(width: Olculer.boslukS + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(baslik, style: YaziStilleri.etiket.copyWith(color: vurgu)),
                if (aciklama != null) ...[
                  const SizedBox(height: 2),
                  Text(aciklama!, style: YaziStilleri.yardimci.copyWith(fontSize: 12)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// 7) Onay kutusu: bütün satır dokunulabilir; işaretlenmeden gönderilirse
// çerçeve kırmızı olur ve altında hata mesajı çıkar.
class OnayKutusu extends StatelessWidget {
  final bool secili;
  final String yazi;
  final void Function(bool secili) degisti;
  final String? hata; // null değilse hata gösterilir

  const OnayKutusu({
    super.key,
    required this.secili,
    required this.yazi,
    required this.degisti,
    this.hata,
  });

  @override
  Widget build(BuildContext context) {
    bool hatali = hata != null;
    BorderRadius kose = BorderRadius.circular(Olculer.kose);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: hatali ? DurumRenkleri.hataZemini : Renkler.acikGri,
          borderRadius: kose,
          child: InkWell(
            borderRadius: kose,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Renkler.basili,
            onTap: () => degisti(!secili),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, Olculer.boslukL, 6),
              decoration: BoxDecoration(
                borderRadius: kose,
                border: hatali ? Border.all(color: Renkler.kirmiziYazi, width: 1.2) : null,
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: secili,
                    onChanged: (deger) => degisti(deger ?? false),
                    activeColor: Renkler.petrol,
                    checkColor: Colors.white,
                    side: BorderSide(
                      color: hatali ? Renkler.kirmiziYazi : Renkler.yaziGrisi,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child:
                        Text(yazi, style: YaziStilleri.metin.copyWith(fontSize: 13, height: 1.35)),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hatali)
          Padding(
            padding: const EdgeInsets.only(left: Olculer.boslukM, top: 6),
            child: Text(
              hata!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: YaziAgirligi.vurgu,
                color: Renkler.kirmiziYazi,
              ),
            ),
          ),
      ],
    );
  }
}

// 8) İkinci buton: beyaz zemin, ince petrol çerçeve; ana butonla aynı ölçüde.
// Ana işlemin yanındaki yan işlemler için (ör. "Katılımcı listesi").
class IkincilButon extends StatelessWidget {
  final String yazi;
  final void Function()? tiklandi;
  final IconData? ikon;

  const IkincilButon({super.key, required this.yazi, required this.tiklandi, this.ikon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: Olculer.butonYuksekligi,
      child: OutlinedButton.icon(
        onPressed: tiklandi,
        icon: ikon == null ? null : Icon(ikon, size: 20),
        label: Text(yazi),
        style: OutlinedButton.styleFrom(
          foregroundColor: Renkler.petrolYazi,
          backgroundColor: Renkler.zemin,
          textStyle: YaziStilleri.buton,
          side: BorderSide(color: Renkler.petrolYazi, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Olculer.kose)),
        ),
      ),
    );
  }
}

// 9) Çoklu seçim kapsülleri (ör. ilgi alanları): filtre kapsülleriyle aynı
// görünüm; seçili olanlar petrol zemin + tik ikonu. Satıra sığmayanlar alta geçer.
class CokluSecim extends StatelessWidget {
  final List<String> secenekler;
  final List<String> secililer;
  final void Function(String secenek) degisti; // dokunulan seçeneği bildirir
  final bool etkin;

  const CokluSecim({
    super.key,
    required this.secenekler,
    required this.secililer,
    required this.degisti,
    this.etkin = true,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Olculer.boslukS,
      runSpacing: Olculer.boslukS,
      children: [for (String secenek in secenekler) _kapsul(secenek)],
    );
  }

  Widget _kapsul(String secenek) {
    bool secili = secililer.contains(secenek);
    return Semantics(
      button: true,
      selected: secili,
      enabled: etkin,
      child: Material(
        color: secili ? Renkler.petrol : Renkler.acikGri,
        borderRadius: BorderRadius.circular(Olculer.cipKose),
        child: InkWell(
          borderRadius: BorderRadius.circular(Olculer.cipKose),
          splashFactory: NoSplash.splashFactory,
          onTap: etkin ? () => degisti(secenek) : null,
          child: AnimatedContainer(
            duration: Sureler.normal,
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (secili) ...[
                  const Icon(Icons.check, size: 15, color: Colors.white),
                  const SizedBox(width: 4),
                ],
                Text(
                  secenek,
                  style: TextStyle(
                    fontFamily: YaziTipi.ana,
                    fontSize: 13,
                    fontWeight: secili ? YaziAgirligi.altBaslik : YaziAgirligi.vurgu,
                    color: secili ? Colors.white : Renkler.yaziGrisi,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// 10) Ayar anahtarı: ikon kutusu, başlık, açıklama ve sağda açma-kapama anahtarı.
// Bütün satır dokunulabilir; anahtar açıkken petrol.
class AyarAnahtari extends StatelessWidget {
  final IconData ikon;
  final String baslik;
  final String? aciklama;
  final bool deger;
  final void Function(bool yeniDeger) degisti;

  const AyarAnahtari({
    super.key,
    required this.ikon,
    required this.baslik,
    this.aciklama,
    required this.deger,
    required this.degisti,
  });

  @override
  Widget build(BuildContext context) {
    return Kart(
      tiklandi: () => degisti(!deger),
      icBosluk: const EdgeInsets.fromLTRB(Olculer.kartIcBosluk, 10, 8, 10),
      child: MergeSemantics(
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Renkler.zemin,
                borderRadius: BorderRadius.circular(Olculer.boslukM - 2),
              ),
              child: Icon(ikon, size: 19, color: Renkler.siyah),
            ),
            const SizedBox(width: Olculer.boslukM),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(baslik, style: YaziStilleri.kartBasligi.copyWith(fontSize: 14)),
                  if (aciklama != null) ...[
                    const SizedBox(height: 2),
                    Text(aciklama!, style: YaziStilleri.bilgi),
                  ],
                ],
              ),
            ),
            Switch(
              value: deger,
              onChanged: degisti,
              activeThumbColor: Colors.white,
              activeTrackColor: Renkler.petrol,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: Renkler.gri,
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            ),
          ],
        ),
      ),
    );
  }
}

// 11) Onay penceresi: alttan açılan pencere; kullanıcı onaylarsa true döner.
// `tehlikeli` true ise onay butonu kırmızı olur (ör. "Çık", "Değişiklikleri sil").
Future<bool> onayPenceresiGoster(
  BuildContext context, {
  required String baslik,
  required String aciklama,
  required String onayYazisi,
  String vazgecYazisi = 'Vazgeç',
  bool tehlikeli = false,
}) async {
  bool? sonuc = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Renkler.zemin,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukM,
            Olculer.sayfaKenari,
            Olculer.boslukL,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Üstteki küçük gri tutamaç çizgisi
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
              const SizedBox(height: Olculer.boslukS),
              Text(aciklama, style: YaziStilleri.yardimci.copyWith(fontSize: 14, height: 1.4)),
              const SizedBox(height: Olculer.boslukXl),
              SizedBox(
                width: double.infinity,
                height: Olculer.butonYuksekligi,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: tehlikeli ? Renkler.kirmizi : Renkler.petrol,
                    foregroundColor: Colors.white,
                    textStyle: YaziStilleri.buton,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Olculer.kose),
                    ),
                  ),
                  child: Text(onayYazisi),
                ),
              ),
              const SizedBox(height: Olculer.boslukS),
              IkincilButon(yazi: vazgecYazisi, tiklandi: () => Navigator.pop(context, false)),
            ],
          ),
        ),
      );
    },
  );
  return sonuc ?? false;
}
