import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'eslesme_verileri.dart';
import 'eslesmelerim_ekrani.dart';

// EKRAN 15 — KİŞİLER (Modül K)
// Keşfet → Kişiler. Öğrencileri üniversite, bölüm, sınıf, ilgi alanı ve ortak topluluklara
// göre keşfet; beğen ya da geç. İki taraf da beğenirse eşleşirsiniz. Kimin kimi beğendiği
// hiç gösterilmez. Kuralları eslesme_verileri.dart uygular; ekran yalnızca gösterir.
class KisilerEkrani extends StatefulWidget {
  const KisilerEkrani({super.key});

  @override
  State<KisilerEkrani> createState() => _KisilerEkraniState();
}

class _KisilerEkraniState extends State<KisilerEkrani> {
  KesfetFiltresi _filtre = const KesfetFiltresi();

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  Future<void> _filtrele() async {
    KesfetFiltresi? yeni = await _filtrePenceresi(context, _filtre);
    if (yeni != null && mounted) setState(() => _filtre = yeni);
  }

  Future<void> _begen(Aday aday) async {
    EslesmeSonucu? sonuc;
    bool tamam = islemYap(context, () => sonuc = begen(aday.eposta));
    setState(() {});
    if (!tamam || sonuc == null || !sonuc!.eslesti || !mounted) return;
    bool profil = await onayPenceresiGoster(
      context,
      baslik: 'Eşleştiniz!',
      aciklama: '${aday.adSoyad} de seni beğenmişti. Eşleşmelerinde görünüyor.',
      onayYazisi: 'Profilini gör',
      vazgecYazisi: 'Devam et',
    );
    if (profil && mounted) await _ac(KisiProfiliEkrani(eposta: aday.eposta));
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    List<Widget> icerik = [
      const AnaSayfaBasligi(
        baslik: 'Kişiler',
        altBaslik: 'Arkadaş, ders arkadaşı ve sosyal çevre',
      ),
      const SizedBox(height: Olculer.boslukL),
    ];

    if (ben == null || ben.rol == rolAdmin) {
      icerik.add(
        const BosDurum(
          ikon: Icons.lock_outline,
          baslik: 'Yönetim hesabı kişileri keşfedemez',
          aciklama: 'Bu bölüm öğrencilerin birbirini tanıması içindir.',
        ),
      );
    } else if (!universiteDogrulandiMi(ben)) {
      icerik.addAll([
        const BilgiKutusu(
          ikon: Icons.school_outlined,
          baslik: 'Önce üniversiteni doğrula',
          aciklama: 'Kişileri keşfetmek ve keşfedilmek için üniversite e-postanla '
              'öğrenci olduğunu doğrulaman gerekir.',
          uyari: true,
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(
          yazi: 'Üniversiteni doğrula',
          tiklandi: () => _ac(const UniversiteDogrulamaEkrani()),
        ),
      ]);
    } else {
      List<Aday> liste = adaylar(filtre: _filtre);
      int eslesmeSayisi = eslesmelerim().length;
      icerik.addAll([
        ProfilSatiri(
          ikon: Icons.favorite_border,
          baslik: 'Eşleşmelerim',
          aciklama: eslesmeSayisi == 0 ? 'Henüz eşleşmen yok' : '$eslesmeSayisi eşleşme',
          tiklandi: () => _ac(const EslesmelerimEkrani()),
        ),
        if (!ben.kesfedilebilir) ...[
          const SizedBox(height: Olculer.boslukS),
          const BilgiKutusu(
            ikon: Icons.visibility_off_outlined,
            baslik: 'Keşfedilebilir kapalı',
            aciklama: 'Başkaları seni önerilerde görmez. Profil → Gizlilik\'ten açabilirsin.',
            uyari: true,
          ),
        ],
        BolumBasligi(
          yazi: 'Sana önerilenler',
          sagYazi: _filtre.etkinSayi == 0 ? 'Filtrele' : 'Filtrele (${_filtre.etkinSayi})',
          sagaTiklandi: _filtrele,
        ),
        if (liste.isEmpty)
          _bosDurum()
        else
          for (Aday aday in liste)
            _AdayKarti(
              key: ValueKey(aday.eposta),
              aday: aday,
              profilAc: () => _ac(KisiProfiliEkrani(eposta: aday.eposta)),
              gec: () {
                islemYap(context, () => gec(aday.eposta));
                setState(() {});
              },
              begen: () => _begen(aday),
            ),
      ]);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Olculer.sayfaKenari,
        Olculer.boslukL,
        Olculer.sayfaKenari,
        Olculer.boslukXl,
      ),
      children: icerik,
    );
  }

  Widget _bosDurum() {
    bool gecilenVar = gecilenVarMi();
    return Column(
      children: [
        BosDurum(
          ikon: Icons.people_outline,
          baslik: 'Şimdilik öneri yok',
          aciklama: _filtre.etkinSayi > 0
              ? 'Bu ölçütlere uyan kimse kalmadı. Filtreleri değiştirmeyi dene.'
              : 'Yeni öğrenciler katıldıkça burada görünür.',
          veri: const ['kisiler', 'universiteProfilleri'],
        ),
        if (_filtre.etkinSayi > 0)
          IkincilButon(
            yazi: 'Filtreleri temizle',
            tiklandi: () => setState(() => _filtre = const KesfetFiltresi()),
          ),
        if (gecilenVar) ...[
          const SizedBox(height: Olculer.boslukS),
          IkincilButon(
            yazi: 'Geçtiklerimi yeniden göster',
            tiklandi: () {
              gecilenleriSifirla();
              setState(() {});
            },
          ),
        ],
      ],
    );
  }
}

// Filtre penceresi: Uygula ile yeni filtre, Temizle ile varsayılan filtre döner
Future<KesfetFiltresi?> _filtrePenceresi(BuildContext context, KesfetFiltresi baslangic) {
  bool sadeceUniversitem = baslangic.sadeceUniversitem;
  String sinif = baslangic.sinif;
  String ilgiAlani = baslangic.ilgiAlani;
  bool ortak = baslangic.sadeceOrtakTopluluk;
  TextEditingController bolum = TextEditingController(text: baslangic.bolumMetni);

  return altPencere<KesfetFiltresi>(
    context,
    baslik: 'Filtrele',
    aciklama: 'Kimleri görmek istediğini seç.',
    icerik: (pencere, yenile) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Üniversite', style: YaziStilleri.etiket),
        const SizedBox(height: Olculer.boslukS),
        KompaktSegment(
          secenekler: const ['kampus', 'tumu'],
          etiketler: const {'kampus': 'Kampüsüm', 'tumu': 'Tüm üniversiteler'},
          secili: sadeceUniversitem ? 'kampus' : 'tumu',
          degisti: (deger) => yenile(() => sadeceUniversitem = deger == 'kampus'),
        ),
        const SizedBox(height: Olculer.boslukL),
        Text('Sınıf', style: YaziStilleri.etiket),
        const SizedBox(height: Olculer.boslukS),
        CokluSecim(
          secenekler: siniflar,
          secililer: [sinif],
          // Seçili olana yeniden dokunmak seçimi kaldırır (Tümü)
          degisti: (deger) => yenile(() => sinif = sinif == deger ? '' : deger),
        ),
        const SizedBox(height: Olculer.boslukL),
        Text('İlgi alanı', style: YaziStilleri.etiket),
        const SizedBox(height: Olculer.boslukS),
        CokluSecim(
          secenekler: ilgiAlaniSecenekleri,
          secililer: [ilgiAlani],
          degisti: (deger) => yenile(() => ilgiAlani = ilgiAlani == deger ? '' : deger),
        ),
        const SizedBox(height: Olculer.boslukL),
        GirisAlani(
          etiket: 'Bölüm veya fakülte',
          ipucu: 'Örn. Bilgisayar',
          ikon: Icons.school_outlined,
          kontrolcu: bolum,
        ),
        const SizedBox(height: Olculer.boslukM),
        AyarAnahtari(
          ikon: Icons.groups_outlined,
          baslik: 'Ortak topluluğumuz olsun',
          aciklama: 'Üyesi olduğun kulüplerden birinde olanlar',
          deger: ortak,
          degisti: (deger) => yenile(() => ortak = deger),
        ),
        const SizedBox(height: Olculer.boslukL),
        AnaButon(
          yazi: 'Uygula',
          tiklandi: () => Navigator.pop(
            pencere,
            KesfetFiltresi(
              sadeceUniversitem: sadeceUniversitem,
              sinif: sinif,
              ilgiAlani: ilgiAlani,
              bolumMetni: bolum.text.trim(),
              sadeceOrtakTopluluk: ortak,
            ),
          ),
        ),
        const SizedBox(height: Olculer.boslukS),
        IkincilButon(
          yazi: 'Temizle',
          tiklandi: () => Navigator.pop(pencere, const KesfetFiltresi()),
        ),
      ],
    ),
  );
}

// Bir aday: kişi bilgisi, ortak yönler ve Geç / Beğen düğmeleri
class _AdayKarti extends StatelessWidget {
  final Aday aday;
  final void Function() profilAc;
  final void Function() gec;
  final void Function() begen;

  const _AdayKarti({
    super.key,
    required this.aday,
    required this.profilAc,
    required this.gec,
    required this.begen,
  });

  @override
  Widget build(BuildContext context) {
    String akademik = [
      aday.fakulte,
      aday.bolum,
      aday.sinif,
    ].where((s) => s.isNotEmpty).join(' · ');
    return Kart(
      tiklandi: profilAc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfilFotografi(adSoyad: aday.adSoyad, fotograf: aday.fotograf, boyut: 56),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            aday.adSoyad,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.verified, size: 14, color: Renkler.petrolYazi),
                      ],
                    ),
                    if (aday.universite != null)
                      Text(
                        aday.universite!.ad,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: YaziStilleri.bilgi,
                      ),
                    if (akademik.isNotEmpty)
                      Text(
                        akademik,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: YaziStilleri.bilgi,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (aday.biyografi.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukM),
            Text(
              aday.biyografi,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: YaziStilleri.metin.copyWith(height: 1.4),
            ),
          ],
          if (aday.ilgiAlanlari.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukM),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (String alan in aday.ilgiAlanlari)
                  // Ortak ilgi alanları koyu zeminle öne çıkar
                  aday.ortakIlgiAlanlari.contains(alan)
                      ? TurEtiketi(
                          yazi: alan,
                          ikon: Icons.check,
                          zemin: Renkler.petrol,
                          yaziRengi: Colors.white,
                        )
                      : TurEtiketi(yazi: alan, zemin: Renkler.acikGri),
              ],
            ),
          ],
          if (aday.ortakTopluluklar.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukS),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.groups_outlined, size: 16, color: Renkler.yaziGrisi),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Ortak topluluk: ${aday.ortakTopluluklar.join(', ')}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: YaziStilleri.bilgi,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Olculer.boslukM),
          Row(
            children: [
              Expanded(child: IkincilButon(yazi: 'Geç', tiklandi: gec)),
              const SizedBox(width: Olculer.boslukS),
              Expanded(child: AnaButon(yazi: 'Beğen', tiklandi: begen)),
            ],
          ),
        ],
      ),
    );
  }
}
