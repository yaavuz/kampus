import 'package:flutter/material.dart';

import 'gorsel_kartlar.dart';
import 'tema.dart';

export 'durum_bilesenleri.dart' show BosDurum, BosYazi, GirisYukleniyorYazisi;

// ORTAK ÇEKİRDEK — Ortak widget'lar
// Birçok ekranda tekrar eden küçük tasarım parçaları burada.
// Böylece aynı butonu, aynı kartı her ekranda baştan yazmıyoruz ve
// bütün ekranlar aynı görünüyor (tasarım bütünlüğü).

// 1) Sol üstteki petrol geri dönüş butonu
class GeriButonu extends StatelessWidget {
  const GeriButonu({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Dokununca bir önceki ekrana döner
      // maybePop: sayfada kaydedilmemiş değişiklik varsa (PopScope) önce sorulur
      onTap: () => Navigator.maybePop(context),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Renkler.petrol,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.undo, color: Colors.white, size: 20),
      ),
    );
  }
}

// 2) Ekranın ortasındaki kalın, büyük harfli başlık (ör. "KULÜPLER")
class SayfaBasligi extends StatelessWidget {
  final String baslik;
  final String? altBaslik; // ? işareti: bu değer verilmeyebilir (null olabilir)

  const SayfaBasligi({super.key, required this.baslik, this.altBaslik});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          baslik,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: YaziTipi.baslik,
            fontSize: 22,
            fontWeight: YaziAgirligi.anaBaslik,
            letterSpacing: -0.4,
            color: Renkler.siyah,
          ),
        ),
        // Alt başlık sadece verilmişse gösterilir
        if (altBaslik != null)
          Text(
            altBaslik!,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Renkler.yaziGrisi),
          ),
      ],
    );
  }
}

// 3) Gri, yuvarlak kenarlı arama kutusu
class AramaKutusu extends StatelessWidget {
  final String ipucu; // kutu boşken görünen gri yazı
  final void Function(String) aramaDegisti; // her harf yazıldığında çalışır

  const AramaKutusu({super.key, required this.ipucu, required this.aramaDegisti});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Renkler.acikGri,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 20, color: Renkler.yaziGrisi),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              onChanged: aramaDegisti,
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: ipucu,
                hintStyle: TextStyle(fontSize: 13, color: Renkler.yaziGrisi),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 4) Filtre çipi: seçiliyse petrol, değilse gri görünür (ör. "TÜMÜ", "SPOR")
class FiltreCipi extends StatelessWidget {
  final String yazi;
  final bool secili;
  final void Function() tiklandi;

  const FiltreCipi({
    super.key,
    required this.yazi,
    required this.secili,
    required this.tiklandi,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: secili,
      child: GestureDetector(
        onTap: tiklandi,
        // Seçim değişince renk yumuşakça geçer
        child: AnimatedContainer(
          duration: Sureler.normal,
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: secili ? Renkler.petrol : Renkler.acikGri,
            borderRadius: BorderRadius.circular(Olculer.cipKose),
          ),
          child: AnimatedDefaultTextStyle(
            duration: Sureler.normal,
            style: TextStyle(
              fontFamily: YaziTipi.ana,
              fontSize: 12,
              fontWeight: YaziAgirligi.vurgu,
              color: secili ? Colors.white : Renkler.siyah,
            ),
            child: Text(yazi),
          ),
        ),
      ),
    );
  }
}

// 5) Petrol ana buton (ör. "GİRİŞ YAP", "BAŞVUR", "YAYIMLA")
class SiyahButon extends StatelessWidget {
  final String yazi;
  // Fonksiyon null verilirse buton pasif (gri) görünür
  final void Function()? tiklandi;

  const SiyahButon({super.key, required this.yazi, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity, // bulunduğu alanın tamamı kadar geniş
      height: 50,
      child: ElevatedButton(
        onPressed: tiklandi,
        style: ElevatedButton.styleFrom(
          backgroundColor: Renkler.petrol,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Olculer.kose)),
        ),
        child: Text(yazi, style: const TextStyle(fontSize: 15, fontWeight: YaziAgirligi.vurgu)),
      ),
    );
  }
}

// 6) Beyaz, petrol çerçeveli ikinci buton (ör. "REDDET", "KATILIMCI LİSTESİ")
class CerceveliButon extends StatelessWidget {
  final String yazi;
  final void Function() tiklandi;

  const CerceveliButon({super.key, required this.yazi, required this.tiklandi});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: OutlinedButton(
        onPressed: tiklandi,
        style: OutlinedButton.styleFrom(
          foregroundColor: Renkler.petrolYazi,
          side: BorderSide(color: Renkler.petrolYazi, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Olculer.kose)),
        ),
        child: Text(yazi, style: const TextStyle(fontSize: 14)),
      ),
    );
  }
}

// 7) Üstte küçük etiket, altında gri oval giriş alanı olan form alanı
class FormAlani extends StatelessWidget {
  final String etiket; // alanın üstündeki yazı
  final String ipucu; // alan boşken içinde görünen gri yazı
  final TextEditingController kontrolcu; // alana yazılan metni tutar
  final String? Function(String?)? dogrulayici; // hata kontrolü yapan fonksiyon
  final TextInputType klavyeTipi; // sayı klavyesi, e-posta klavyesi vb.
  final bool gizli; // şifre alanıysa yazılanlar nokta olarak görünür
  final int satirSayisi; // açıklama alanları için birden fazla satır

  const FormAlani({
    super.key,
    required this.etiket,
    required this.kontrolcu,
    this.ipucu = '',
    this.dogrulayici,
    this.klavyeTipi = TextInputType.text,
    this.gizli = false,
    this.satirSayisi = 1,
  });

  @override
  Widget build(BuildContext context) {
    // Tek satırlı alanlar tam oval, çok satırlılar daha az yuvarlak
    double kose = satirSayisi > 1 ? 14 : 30;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(etiket, style: TextStyle(fontSize: 13, color: Renkler.siyah)),
          const SizedBox(height: 4),
          TextFormField(
            controller: kontrolcu,
            validator: dogrulayici,
            keyboardType: klavyeTipi,
            obscureText: gizli,
            maxLines: satirSayisi,
            decoration: InputDecoration(
              hintText: ipucu,
              hintStyle: TextStyle(color: Renkler.yaziGrisi, fontSize: 13),
              filled: true,
              fillColor: Renkler.gri,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              // Normal hâlde çerçeve yok
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kose),
                borderSide: BorderSide.none,
              ),
              // Hata varsa kırmızı çerçeve (tasarımdaki öğrenci no örneği)
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kose),
                borderSide: BorderSide(color: Renkler.kirmiziYazi, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(kose),
                borderSide: BorderSide(color: Renkler.kirmiziYazi, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 8) Durum rozeti (ör. yeşil "KABUL EDİLDİ", sarı "BEKLEMEDE", siyah "RESMİ")
class DurumRozeti extends StatelessWidget {
  final String yazi;
  final Color renk;

  const DurumRozeti({super.key, required this.yazi, required this.renk});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: renk,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        yazi,
        style: TextStyle(
          fontSize: 10,
          fontWeight: YaziAgirligi.vurgu,
          // Sarı zeminde siyah yazı, diğerlerinde beyaz yazı daha okunaklı
          color: renk == Renkler.sari ? Renkler.koyu : Colors.white,
        ),
      ),
    );
  }
}

// 9) Kart resimleri: renkli kutu içinde ikon (kulüp logosu, etkinlik afişi yerine)
class ResimKutusu extends StatelessWidget {
  final IconData ikon;
  final Color arkaPlanRengi;
  final Color ikonRengi;
  final double genislik;

  const ResimKutusu({
    super.key,
    required this.ikon,
    required this.arkaPlanRengi,
    required this.ikonRengi,
    this.genislik = 80,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: genislik,
      height: genislik * 0.75, // en-boy oranı 4:3
      decoration: BoxDecoration(
        color: arkaPlanRengi,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(ikon, color: ikonRengi, size: genislik * 0.42),
    );
  }
}

// 10) Bölüm başlığı: solda kalın başlık, sağda isteğe bağlı küçük bağlantı
// (ör. "YAKLAŞAN ETKİNLİKLER ............ tümü")
class BolumBasligi extends StatelessWidget {
  final String yazi;
  final String? sagYazi;
  final void Function()? sagaTiklandi;

  const BolumBasligi({super.key, required this.yazi, this.sagYazi, this.sagaTiklandi});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Olculer.boslukXl, bottom: Olculer.boslukM),
      child: LayoutBuilder(
        builder: (context, alan) => Row(
          children: [
            Expanded(child: Text(yazi, style: YaziStilleri.bolumBasligi)),
            if (sagYazi != null)
              // Sağdaki bağlantı: geniş dokunma alanı, yanında küçük ok.
              // Kendi genişliği kadar yer alır (en fazla satırın %45'i); kalan yer
              // başlığındır. Çok dar ekranda bağlantı yazısı kısalır, satır taşmaz.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: alan.maxWidth * 0.45),
                child: InkWell(
                  onTap: sagaTiklandi,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            sagYazi!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: YaziAgirligi.vurgu,
                              color: Renkler.petrolYazi,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right, size: 18, color: Renkler.petrolYazi),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// 11) Detay sayfalarındaki ikonlu bilgi satırı (ör. saat ikonu + "6 ARALIK 2026, 08:30")
class BilgiSatiri extends StatelessWidget {
  final IconData ikon;
  final String yazi;

  const BilgiSatiri({super.key, required this.ikon, required this.yazi});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(ikon, size: 22, color: Renkler.siyah),
          const SizedBox(width: 16),
          Expanded(child: Text(yazi, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }
}

// 12) Detay sayfalarının üstündeki büyük alan (kulüp, etkinlik, duyuru detayı).
// Kapak fotoğrafı (`gorsel`) ya da Hero etiketi verilirse fotoğraflı kapak
// gösterilir; karttaki fotoğraf bu alana kayarak büyür. Verilmezse renkli zemin
// ve büyük ikon görünür. Başlık altta, sola yaslı; üstünde isteğe bağlı tür etiketi.
class DetayBasligi extends StatelessWidget {
  final IconData ikon;
  final Color arkaPlanRengi;
  final Color ikonRengi;
  final String baslik;
  final String? gorsel;
  final Object? heroEtiketi;
  final String? etiket; // başlığın üstündeki küçük etiket (ör. "Etkinlik", "Resmî")
  final IconData? etiketIkonu;
  final Widget? sag; // sağ üstteki düğme (ör. paylaş)

  const DetayBasligi({
    super.key,
    required this.ikon,
    required this.arkaPlanRengi,
    required this.ikonRengi,
    required this.baslik,
    this.gorsel,
    this.heroEtiketi,
    this.etiket,
    this.etiketIkonu,
    this.sag,
  });

  @override
  Widget build(BuildContext context) {
    // Telefonun üstündeki durum çubuğunun (saat, pil) yüksekliği
    double ustBosluk = MediaQuery.of(context).padding.top;
    bool fotografli = gorsel != null || heroEtiketi != null;

    Widget kapak = KapakGorseli(
      gorsel: gorsel,
      ikon: ikon,
      renk: arkaPlanRengi,
      ikonRengi: ikonRengi,
    );
    if (heroEtiketi != null) kapak = Hero(tag: heroEtiketi!, child: kapak);

    // Stack: widget'ları üst üste koyar (arka plan, başlık, geri butonu)
    return SizedBox(
      height: (fotografli ? 280 : 240) + ustBosluk,
      child: Stack(
        children: [
          // Katman 1: kapak fotoğrafı ya da renkli arka plan ve büyük ikon
          if (fotografli)
            Positioned.fill(child: kapak)
          else
            Container(
              width: double.infinity,
              color: arkaPlanRengi,
              padding: EdgeInsets.only(top: ustBosluk),
              alignment: const Alignment(0, -0.35),
              child: Icon(ikon, size: 96, color: ikonRengi),
            ),
          // Üstte hafif koyu geçiş: geri butonu her fotoğrafta seçilsin
          if (fotografli)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 110 + ustBosluk,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x59000000), Colors.transparent],
                  ),
                ),
              ),
            ),
          // Katman 2: alttan koyulaşan geçiş, tür etiketi ve beyaz başlık
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                Olculer.sayfaKenari,
                56,
                Olculer.sayfaKenari,
                Olculer.boslukL + 2,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xD9000000)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (etiket != null) ...[
                    CamEtiket(yazi: etiket!, ikon: etiketIkonu),
                    const SizedBox(height: Olculer.boslukS),
                  ],
                  Semantics(
                    header: true,
                    child: Text(
                      baslik,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: YaziTipi.baslik,
                        fontSize: 24,
                        height: 1.15,
                        fontWeight: YaziAgirligi.anaBaslik,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Katman 3: sol üstte geri butonu
          Positioned(top: ustBosluk + 12, left: 16, child: const GeriButonu()),
          if (sag != null) Positioned(top: ustBosluk + 6, right: 12, child: sag!),
        ],
      ),
    );
  }
}

// 12b) Detay sayfalarındaki bilgi kartı: her satırda ikon kutusu, küçük gri
// etiket ve altında değer (ör. "Tarih" / "6 Aralık 2026").
class DetayBilgi {
  final IconData ikon;
  final String etiket;
  final String deger;

  const DetayBilgi(this.ikon, this.etiket, this.deger);
}

class DetayBilgiKarti extends StatelessWidget {
  final List<DetayBilgi> bilgiler;
  final Widget? alt; // kartın altına eklenecek parça (ör. kontenjan çubuğu)

  const DetayBilgiKarti({super.key, required this.bilgiler, this.alt});

  @override
  Widget build(BuildContext context) {
    return Kart(
      icBosluk: const EdgeInsets.all(Olculer.boslukL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int i = 0; i < bilgiler.length; i++) ...[
            if (i > 0) const SizedBox(height: Olculer.boslukM),
            _detaySatiri(bilgiler[i]),
          ],
          if (alt != null) ...[
            const SizedBox(height: Olculer.boslukL),
            Divider(height: 1, thickness: 1, color: Renkler.gri),
            const SizedBox(height: Olculer.boslukM),
            alt!,
          ],
        ],
      ),
    );
  }

  Widget _detaySatiri(DetayBilgi bilgi) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Renkler.zemin,
            borderRadius: BorderRadius.circular(Olculer.boslukM - 2),
          ),
          child: Icon(bilgi.ikon, size: 19, color: Renkler.siyah),
        ),
        const SizedBox(width: Olculer.boslukM),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bilgi.etiket, style: YaziStilleri.bilgi),
              const SizedBox(height: 1),
              Text(
                bilgi.deger,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: YaziAgirligi.altBaslik,
                  color: Renkler.siyah,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- ANA EKRAN TASARIM SİSTEMİ ----------------
// Alt menüdeki 5 ana ekranın (Akış, Kulüpler, Etkinlikler, Bildirimler,
// Duyurular) ortak parçaları. Ölçüler tema.dart'taki Olculer'den gelir.

// 13) Ana ekranların büyük, sola yaslı başlığı; altında açıklama, sağda
// isteğe bağlı bir buton (ör. çıkış)
class AnaSayfaBasligi extends StatelessWidget {
  final String baslik;
  final String? altBaslik;
  final Widget? sag;

  const AnaSayfaBasligi({super.key, required this.baslik, this.altBaslik, this.sag});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(baslik, style: YaziStilleri.sayfaBasligi)),
              if (altBaslik != null) ...[
                const SizedBox(height: 2),
                Text(altBaslik!, style: YaziStilleri.yardimci),
              ],
            ],
          ),
        ),
        if (sag != null) sag!,
      ],
    );
  }
}

// Gruplu liste: satırlar tek kartın içinde, ince çizgiyle ayrılır (Profil, Kulübü yönet)
class SatirGrubu extends StatelessWidget {
  final List<Widget> satirlar;

  const SatirGrubu({super.key, required this.satirlar});

  @override
  Widget build(BuildContext context) {
    if (satirlar.isEmpty) return const SizedBox.shrink();
    return Kart(
      icBosluk: EdgeInsets.zero,
      child: Column(
        children: [
          for (int i = 0; i < satirlar.length; i++) ...[
            if (i > 0) Divider(height: 1, indent: 66, color: Renkler.gri),
            satirlar[i],
          ],
        ],
      ),
    );
  }
}

// SatirGrubu içindeki satır: solda ikon ya da `sol`, ortada başlık ve açıklama, sağda
// `sag` ve (dokunulabiliyorsa) ok
class GrupSatiri extends StatelessWidget {
  final IconData? ikon;
  final Widget? sol; // ikon yerine (ör. kişi resmi)
  final String baslik;
  final String? aciklama;
  final Widget? sag;
  final void Function()? tiklandi;
  final bool okVar; // yalnızca seçim yapılan satırda (sayfa açmayan) kapatılır

  const GrupSatiri({
    super.key,
    this.ikon,
    this.sol,
    required this.baslik,
    this.aciklama,
    this.sag,
    this.tiklandi,
    this.okVar = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: tiklandi,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Renkler.basili,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            sol ??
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
                  Text(
                    baslik,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                  ),
                  if (aciklama != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      aciklama!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: YaziStilleri.bilgi,
                    ),
                  ],
                ],
              ),
            ),
            if (sag != null) ...[const SizedBox(width: Olculer.boslukS), sag!],
            if (tiklandi != null && okVar)
              Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
          ],
        ),
      ),
    );
  }
}

// 14) Liste kartı: açık gri zemin, 16 px köşe, hafif gölge.
// Dokunulabilir kartlar basılınca hafifçe küçülür ve koyulaşır.
class Kart extends StatefulWidget {
  final Widget child;
  final void Function()? tiklandi; // null ise kart dokunulamaz
  final Color? renk; // null: kart zemini
  final EdgeInsetsGeometry icBosluk;
  final EdgeInsetsGeometry disBosluk;

  const Kart({
    super.key,
    required this.child,
    this.tiklandi,
    this.renk,
    this.icBosluk = const EdgeInsets.all(Olculer.kartIcBosluk),
    this.disBosluk = const EdgeInsets.only(bottom: Olculer.kartArasi),
  });

  @override
  State<Kart> createState() => _KartState();
}

class _KartState extends State<Kart> {
  bool _basili = false;

  @override
  Widget build(BuildContext context) {
    final BorderRadius kose = BorderRadius.circular(Olculer.kartKose);
    return Padding(
      padding: widget.disBosluk,
      child: AnimatedScale(
        scale: _basili ? 0.98 : 1,
        duration: Sureler.kisa,
        curve: Curves.easeOut,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: kose, boxShadow: Golgeler.kart),
          child: Material(
            color: widget.renk ?? Renkler.kartZemini,
            borderRadius: kose,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.tiklandi,
              onHighlightChanged: (basili) => setState(() => _basili = basili),
              // Material dalgası yerine sade bir koyulaşma
              splashFactory: NoSplash.splashFactory,
              highlightColor: Renkler.basili,
              child: Padding(padding: widget.icBosluk, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

// 15) Boş, yükleniyor, hata ve internet yok durumları: durum_bilesenleri.dart

// 16) Küçük ikon + gri yazı (ör. saat ikonu + "14:00", konum ikonu + "Amfi 2")
class BilgiEtiketi extends StatelessWidget {
  final IconData ikon;
  final String yazi;

  const BilgiEtiketi({super.key, required this.ikon, required this.yazi});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(ikon, size: 14, color: Renkler.yaziGrisi),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            yazi,
            style: YaziStilleri.bilgi,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// 17) Tür etiketi: kart içinde küçük beyaz kapsül (ör. "Gezi", "Teknoloji")
class TurEtiketi extends StatelessWidget {
  final String yazi;
  final IconData? ikon;
  final Color? zemin; // null: sayfa zemini
  final Color? yaziRengi; // null: metin rengi

  const TurEtiketi({
    super.key,
    required this.yazi,
    this.ikon,
    this.zemin,
    this.yaziRengi,
  });

  @override
  Widget build(BuildContext context) {
    Color renk = yaziRengi ?? Renkler.siyah;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
          BoxDecoration(color: zemin ?? Renkler.zemin, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 12, color: renk),
            const SizedBox(width: 4),
          ],
          // Dar kartta yazı kısalır, etiket taşmaz
          Flexible(
            child: Text(
              yazi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: YaziStilleri.kucukEtiket.copyWith(color: renk),
            ),
          ),
        ],
      ),
    );
  }
}

// 18) Kompakt filtre satırı.
// Seçenekler tek satırda, aralarında boşluk olan ayrı kapsüllerdir; seçili olan
// petrol zemin + beyaz yazı ile öne çıkar. Sayfa başlığı gibi sola yaslanır;
// dar ekranda sığmazsa yatay kaydırılır. Değerler (ör. 'RESMİ') aynen geri
// döner, ekranda görünen yazı `etiketler` ile ayrıca verilebilir.
class KompaktSegment extends StatefulWidget {
  final List<String> secenekler; // filtre değerleri (state'te tutulan değerler)
  final String secili;
  final void Function(String) degisti;
  final Map<String, String> etiketler; // değer → ekranda görünen yazı

  const KompaktSegment({
    super.key,
    required this.secenekler,
    required this.secili,
    required this.degisti,
    this.etiketler = const {},
  });

  @override
  State<KompaktSegment> createState() => _KompaktSegmentState();
}

class _KompaktSegmentState extends State<KompaktSegment> {
  bool _soldaVar = false; // sola / sağa kaydırınca görünecek kapsül var mı?
  bool _sagdaVar = false;

  bool _olculdu(ScrollMetrics olcu) {
    bool sol = olcu.extentBefore > 1, sag = olcu.extentAfter > 1;
    if (sol != _soldaVar || sag != _sagdaVar) {
      setState(() {
        _soldaVar = sol;
        _sagdaVar = sag;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Devamı olan kenarda kapsüller solar ve küçük bir ok görünür: kaydırılabildiği anlaşılır
    return Align(
      alignment: Alignment.centerLeft,
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (alan) {
              double pay = alan.width <= 0 ? 0 : (44 / alan.width).clamp(0.0, 0.4);
              return LinearGradient(
                colors: [
                  _soldaVar ? const Color(0x00000000) : const Color(0xFF000000),
                  const Color(0xFF000000),
                  const Color(0xFF000000),
                  _sagdaVar ? const Color(0x00000000) : const Color(0xFF000000),
                ],
                stops: [0, pay, 1 - pay, 1],
              ).createShader(alan);
            },
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (olay) => _olculdu(olay.metrics),
              child: NotificationListener<ScrollUpdateNotification>(
                onNotification: (olay) => _olculdu(olay.metrics),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < widget.secenekler.length; i++) ...[
                        if (i > 0) const SizedBox(width: Olculer.boslukS),
                        _bolum(widget.secenekler[i]),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_sagdaVar)
            IgnorePointer(
              child: Icon(Icons.chevron_right, size: 20, color: Renkler.yaziGrisi),
            ),
        ],
      ),
    );
  }

  Widget _bolum(String deger) {
    bool aktif = deger == widget.secili;
    return Semantics(
      button: true,
      selected: aktif,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.degisti(deger),
        child: AnimatedContainer(
          duration: Sureler.normal,
          curve: Curves.easeOut,
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: aktif ? Renkler.petrol : Renkler.acikGri,
            borderRadius: BorderRadius.circular(Olculer.cipKose),
          ),
          child: AnimatedDefaultTextStyle(
            duration: Sureler.normal,
            curve: Curves.easeOut,
            style: TextStyle(
              fontFamily: YaziTipi.ana,
              fontSize: 12,
              height: 1.0,
              fontWeight: aktif ? YaziAgirligi.altBaslik : YaziAgirligi.vurgu,
              color: aktif ? Colors.white : Renkler.yaziGrisi,
            ),
            child: Text(widget.etiketler[deger] ?? deger, maxLines: 1),
          ),
        ),
      ),
    );
  }
}

// Ekranın altında kısa bilgi mesajı (SnackBar) göstermek için kısa yol
void mesajGoster(BuildContext context, String mesaj) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mesaj)));
}

// Küçük kırmızı sayı rozeti (alt menü ve bildirim zili). 99'dan fazlası "99+".
class SayiRozeti extends StatelessWidget {
  final int sayi;

  const SayiRozeti({super.key, required this.sayi});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 17),
      height: 17,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Renkler.kirmizi,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Renkler.zemin, width: 1.5),
      ),
      child: Text(
        sayi > 99 ? '99+' : '$sayi',
        style: const TextStyle(
          fontFamily: YaziTipi.ana,
          fontSize: 9,
          height: 1.0,
          fontWeight: YaziAgirligi.altBaslik,
          color: Colors.white,
        ),
      ),
    );
  }
}
