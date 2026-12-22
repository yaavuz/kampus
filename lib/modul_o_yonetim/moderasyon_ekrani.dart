import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_j_gonderiler/anonim_islemleri.dart';
import '../modul_j_gonderiler/gonderi_detay_ekrani.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/sikayet_verileri.dart';
import '../modul_l_gruplar/grup_detay_ekrani.dart';
import '../modul_l_gruplar/grup_islemleri.dart';
import '../modul_l_gruplar/grup_verileri.dart';
import '../modul_m_pazar/pazar_ilan_detay_ekrani.dart';
import '../modul_m_pazar/pazar_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'moderasyon_verileri.dart';

// MODÜL O — MODERASYON MERKEZİ (yalnızca üniversite yönetimi)
// Duyurular > Yönetim bölümünden açılır. Mevcut yönetim ekranları (kulüp doğrulama, etkinlik
// onayları, rol yönetimi, üniversiteler) yerinde kalır; burası sosyal ağ moderasyonunu toplar.
const String bolumSikayetler = 'Şikâyetler';
const String bolumInceleme = 'İncelemede';
const String bolumAnonim = 'Anonim';
const String bolumKullanicilar = 'Kullanıcılar';
const String bolumGruplar = 'Gruplar';
const String bolumKayitlar = 'Kayıtlar';
const String bolumIstatistik = 'İstatistik';

class ModerasyonEkrani extends StatefulWidget {
  final String baslangic;

  const ModerasyonEkrani({super.key, this.baslangic = bolumSikayetler});

  @override
  State<ModerasyonEkrani> createState() => _ModerasyonEkraniState();
}

class _ModerasyonEkraniState extends State<ModerasyonEkrani> {
  late String _bolum = widget.baslangic;
  String _sikayetTuru = 'Tümü';
  bool _incelenenler = false;
  String _arama = '';

  Future<void> _ac(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  void _yap(void Function() islem, String mesaj) {
    setState(() => islemYap(context, islem, basariMesaji: mesaj));
  }

  @override
  Widget build(BuildContext context) {
    if (!adminMi()) {
      return const YetkisizEkran(
        baslik: 'Bu sayfa üniversite yönetimine açık',
        aciklama: 'Moderasyon işlemlerini yalnızca yetkili birim yapabilir.',
      );
    }
    int bekleyen = bekleyenSikayetSayisi();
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
            const FormUstBasligi(
              baslik: 'Moderasyon',
              aciklama: 'Şikâyetler, incelemedeki içerik, hesaplar ve yönetim kayıtları. '
                  'Her işlem kayda geçer.',
            ),
            const SizedBox(height: Olculer.boslukL),
            KompaktSegment(
              secenekler: const [
                bolumSikayetler,
                bolumInceleme,
                bolumAnonim,
                bolumKullanicilar,
                bolumGruplar,
                bolumKayitlar,
                bolumIstatistik,
              ],
              etiketler: {bolumSikayetler: bekleyen == 0 ? 'Şikâyetler' : 'Şikâyetler ($bekleyen)'},
              secili: _bolum,
              degisti: (yeni) => setState(() => _bolum = yeni),
            ),
            const SizedBox(height: Olculer.boslukL),
            ...switch (_bolum) {
              bolumInceleme => _inceleme(),
              bolumAnonim => _anonim(),
              bolumKullanicilar => _kullanicilar(),
              bolumGruplar => _gruplar(),
              bolumKayitlar => _kayitlar(),
              bolumIstatistik => _istatistik(),
              _ => _sikayetler(),
            },
          ],
        ),
      ),
    );
  }

  // ---------------- ŞİKÂYETLER ----------------

  static const Map<String, String?> _turler = {
    'Tümü': null,
    'Gönderi': hedefGonderi,
    'Yorum': hedefYorum,
    'Hikâye': hedefHikaye,
    'Şu an': hedefSuAn,
    'Kullanıcı': hedefKullanici,
    'Sohbet': hedefSohbet,
    'İlan': hedefIlan,
    'Ders ilanı': hedefDersIlani,
  };

  List<Widget> _sikayetler() {
    List<SikayetGrubu> liste = sikayetKuyrugu(
      hedefTuru: _turler[_sikayetTuru],
      yalnizcaBekleyen: !_incelenenler,
    );
    return [
      KompaktSegment(
        secenekler: _turler.keys.toList(),
        secili: _sikayetTuru,
        degisti: (yeni) => setState(() => _sikayetTuru = yeni),
      ),
      const SizedBox(height: Olculer.boslukS),
      KompaktSegment(
        secenekler: const ['Bekleyen', 'Tümü'],
        secili: _incelenenler ? 'Tümü' : 'Bekleyen',
        degisti: (yeni) => setState(() => _incelenenler = yeni == 'Tümü'),
      ),
      const SizedBox(height: Olculer.boslukL),
      if (liste.isEmpty)
        const BosDurum(
          ikon: Icons.verified_user_outlined,
          baslik: 'Bekleyen şikâyet yok',
          aciklama: 'Yeni şikâyetler burada toplanır.',
          veri: ['sikayetler'],
        ),
      for (SikayetGrubu g in liste) _sikayetKarti(g),
    ];
  }

  Future<void> _karar(SikayetGrubu grup, String karar) async {
    String neden = '';
    if (karar == kararKaldir) {
      String? yazilan = await metinSor(
        context,
        baslik: kaldirmaEylemi(grup.hedefTuru),
        aciklama: 'Gerekçe yönetim kayıtlarına yazılır.',
        etiket: 'Gerekçe',
        ipucu: 'Örn. Taciz içeriği',
        onayYazisi: kaldirmaEylemi(grup.hedefTuru),
        enAz: 3,
        tehlikeli: true,
        hizliSecenekler: sikayetNedenleri.where((n) => n != 'Diğer').toList(),
      );
      if (yazilan == null || !mounted) return;
      neden = yazilan;
    }
    _yap(
      () => sikayetiSonuclandir(grup, karar, neden: neden),
      karar == kararKaldir ? 'Karar uygulandı' : 'Şikâyet kapatıldı, içerik yayında',
    );
  }

  Widget _sikayetKarti(SikayetGrubu g) {
    Gonderi? gonderi = g.hedefTuru == hedefGonderi ? gonderiBul(g.hedefId) : null;
    PazarIlani? ilan = g.hedefTuru == hedefIlan ? ilanBul(g.hedefId) : null;
    return Kart(
      key: ValueKey('sikayet-${g.hedefTuru}-${g.hedefId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TurEtiketi(yazi: sikayetTuruAdi(g.hedefTuru), zemin: Renkler.acikGri),
              Text('${g.kisiSayisi} kişi şikâyet etti', style: YaziStilleri.bilgi),
              if (!g.bekliyor) DurumRozeti(yazi: 'İncelendi', renk: Renkler.yaziGrisi),
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          Text(sikayetHedefOzeti(g), style: YaziStilleri.metin),
          const SizedBox(height: 4),
          Text(
            g.nedenler.entries.map((e) => '${e.key} (${e.value})').join(' · '),
            style: YaziStilleri.bilgi,
          ),
          for (String a in g.sikayetler.map((s) => s.aciklama).where((a) => a.isNotEmpty))
            Text('“$a”', style: YaziStilleri.bilgi),
          if (g.kanit.isNotEmpty) ...[
            const SizedBox(height: Olculer.boslukS),
            Text(
              g.hedefTuru == hedefSohbet ? 'Şikâyetle gelen mesajlar' : 'Şikâyet edilen içerik',
              style: YaziStilleri.etiket,
            ),
            for (String m in g.kanit.toSet().take(5)) Text('• $m', style: YaziStilleri.bilgi),
          ],
          const SizedBox(height: Olculer.boslukS),
          Wrap(
            spacing: 4,
            children: [
              if (gonderi != null)
                TextButton(
                  onPressed: () => _ac(GonderiDetayEkrani(gonderi: gonderi)),
                  child: const Text('Gönderiyi aç'),
                ),
              if (ilan != null)
                TextButton(
                  onPressed: () => _ac(PazarIlanDetayEkrani(ilan: ilan)),
                  child: const Text('İlanı aç'),
                ),
              if (g.bekliyor) ...[
                TextButton(
                  onPressed: () => _karar(g, kararYoksay),
                  child: const Text('İhlal yok'),
                ),
                TextButton(
                  onPressed: () => _karar(g, kararKaldir),
                  style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                  child: Text(kaldirmaEylemi(g.hedefTuru)),
                ),
              ],
              if (gonderi != null && gonderi.anonim && g.bekliyor)
                TextButton(
                  onPressed: () => _yap(
                    () => anonimPaylasimYasagiVer(gonderi),
                    'Sahibine anonim paylaşım yasağı verildi',
                  ),
                  child: const Text('Anonim yasağı ver'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- İNCELEMEDEKİ İÇERİK ----------------

  List<Widget> _inceleme() {
    List<Gonderi> gonderiListesi = incelemedekiGonderiler();
    List<PazarIlani> ilanlar = incelemedekiIlanlar();
    return [
      const BilgiKutusu(
        ikon: Icons.info_outline,
        baslik: 'Şikâyet eşiğini aşan içerik',
        aciklama: 'Yeterince şikâyet alan gönderi ve ilanlar sen karar verene kadar gizlenir.',
      ),
      const BolumBasligi(yazi: 'Gönderiler'),
      if (gonderiListesi.isEmpty)
        const BosDurum(
          ikon: Icons.inbox_outlined,
          baslik: 'İncelemede gönderi yok',
          veri: ['gonderiler'],
        ),
      for (Gonderi g in gonderiListesi)
        Kart(
          key: ValueKey('inceleme-${g.id}'),
          tiklandi: () => _ac(GonderiDetayEkrani(gonderi: g)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                g.anonim ? 'Anonim gönderi' : gonderiYazari(g.yazarEposta)?.adSoyad ?? '-',
                style: YaziStilleri.kartBasligi,
              ),
              Text(g.metin, maxLines: 3, overflow: TextOverflow.ellipsis),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => _yap(() => gizliGonderiyiGeriAc(g), 'Gönderi yeniden yayında'),
                    child: const Text('Yayına al'),
                  ),
                  TextButton(
                    onPressed: () => _yap(() => gonderiyiSil(g), 'Gönderi kaldırıldı'),
                    style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                    child: const Text('Kaldır'),
                  ),
                ],
              ),
            ],
          ),
        ),
      const BolumBasligi(yazi: 'Pazar ilanları'),
      if (ilanlar.isEmpty)
        const BosDurum(
          ikon: Icons.inbox_outlined,
          baslik: 'İncelemede ilan yok',
          veri: ['pazarIlanlari'],
        ),
      for (PazarIlani i in ilanlar)
        Kart(
          key: ValueKey('inceleme-${i.id}'),
          tiklandi: () => _ac(PazarIlanDetayEkrani(ilan: i)),
          child: Row(
            children: [
              Icon(pazarKategoriIkonu(i.kategori)),
              const SizedBox(width: Olculer.boslukM),
              Expanded(child: Text(i.baslik, style: YaziStilleri.kartBasligi)),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
    ];
  }

  // ---------------- ANONİM İÇERİK ----------------

  List<Widget> _anonim() {
    List<Gonderi> liste = anonimGonderilerYonetim();
    return [
      const BilgiKutusu(
        ikon: Icons.visibility_off_outlined,
        baslik: 'Anonimlik korunur',
        aciklama: 'Anonim gönderilerin sahibi burada gösterilmez. Sahibini görmek yalnızca '
            'şikâyet edilmiş gönderide mümkündür ve kayda geçer.',
      ),
      const SizedBox(height: Olculer.boslukL),
      if (liste.isEmpty)
        const BosDurum(
          ikon: Icons.inbox_outlined,
          baslik: 'Anonim gönderi yok',
          veri: ['gonderiler', 'anonimSahipler'],
        ),
      for (Gonderi g in liste)
        Kart(
          key: ValueKey('anonim-${g.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  Text(g.anonimKimlik?.takmaAd ?? 'Anonim', style: YaziStilleri.kartBasligi),
                  if (g.durum == gonderiGizli)
                    const DurumRozeti(yazi: 'İncelemede', renk: Renkler.sari),
                  if (gonderiSikayetliMi(g))
                    const DurumRozeti(yazi: 'Şikâyetli', renk: Renkler.kirmizi),
                ],
              ),
              Text(g.metin, maxLines: 3, overflow: TextOverflow.ellipsis),
              Wrap(
                children: [
                  TextButton(
                    onPressed: () => _ac(GonderiDetayEkrani(gonderi: g)),
                    child: const Text('Aç'),
                  ),
                  TextButton(
                    onPressed: () => _yap(() => gonderiyiSil(g), 'Gönderi kaldırıldı'),
                    style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                    child: const Text('Kaldır'),
                  ),
                  if (gonderiSikayetliMi(g))
                    TextButton(
                      onPressed: () => _sahibiniGor(g),
                      child: const Text('Sahibini gör'),
                    ),
                ],
              ),
            ],
          ),
        ),
    ];
  }

  Future<void> _sahibiniGor(Gonderi g) async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'Anonim gönderinin sahibi gösterilsin mi?',
      aciklama: 'Bu işlem kimliği açığa çıkarır ve adınla yönetim kayıtlarına yazılır. '
          'Yalnızca ciddi kural ihlallerinde kullan.',
      onayYazisi: 'Sahibini göster',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    Kullanici? sahip;
    if (islemYap(context, () => sahip = anonimGonderiSahibiniGor(g)) && sahip != null) {
      mesajGoster(context, 'Gönderinin sahibi: ${sahip!.adSoyad}');
      setState(() {});
    }
  }

  // ---------------- KULLANICILAR ----------------

  Future<void> _askiyaAl(Kullanici k) async {
    String? neden = await metinSor(
      context,
      baslik: '${k.adSoyad} askıya alınsın mı?',
      aciklama: 'Askıdaki hesap giriş yapamaz. Gerekçe kayda geçer ve kişiye girişte gösterilir.',
      etiket: 'Gerekçe',
      ipucu: 'Örn. Tekrarlayan taciz şikâyetleri',
      onayYazisi: 'Askıya al',
      enAz: 3,
      tehlikeli: true,
    );
    if (neden == null || !mounted) return;
    _yap(() => hesabiAskiyaAl(k.eposta, neden), 'Hesap askıya alındı');
  }

  List<Widget> _kullanicilar() {
    List<Kullanici> liste = yonetimKullanicilari(arama: _arama);
    return [
      AramaKutusu(
        ipucu: 'Ad ya da e-posta ara',
        aramaDegisti: (yazi) => setState(() => _arama = yazi),
      ),
      const SizedBox(height: Olculer.boslukM),
      Text('${liste.length} hesap', style: YaziStilleri.bilgi),
      const SizedBox(height: Olculer.boslukS),
      for (Kullanici k in liste) _kullaniciKarti(k),
    ];
  }

  Widget _kullaniciKarti(Kullanici k) {
    KullaniciOzeti ozet = kullaniciOzeti(k);
    bool askida = k.askiNedeni != null;
    return Kart(
      key: ValueKey('kullanici-${k.eposta}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(k.adSoyad, style: YaziStilleri.kartBasligi)),
              if (askida) const DurumRozeti(yazi: 'Askıda', renk: Renkler.kirmizi),
            ],
          ),
          Text('${k.rol} · ${ozet.universite}', style: YaziStilleri.bilgi),
          Text(
            '${ozet.gonderi} gönderi · ${ozet.pazarIlani} açık ilan · '
            '${ozet.sikayetEdildi} kullanıcı şikâyeti',
            style: YaziStilleri.bilgi,
          ),
          if (askida) Text('Gerekçe: ${k.askiNedeni}', style: YaziStilleri.bilgi),
          if (k.rol != rolAdmin)
            Align(
              alignment: Alignment.centerRight,
              child: askida
                  ? TextButton(
                      onPressed: () => _yap(() => hesabiAc(k.eposta), 'Hesap yeniden açıldı'),
                      child: const Text('Hesabı aç'),
                    )
                  : TextButton(
                      onPressed: () => _askiyaAl(k),
                      style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                      child: const Text('Askıya al'),
                    ),
            ),
        ],
      ),
    );
  }

  // ---------------- GRUPLAR ----------------

  Future<void> _grubuKapat(Grup g) async {
    String? neden = await metinSor(
      context,
      baslik: '"${g.ad}" kapatılsın mı?',
      aciklama: 'Kapanan grup ve gönderileri kimseye gösterilmez. Gerekçe kayda geçer.',
      etiket: 'Gerekçe',
      ipucu: 'Örn. Kural dışı içerik',
      onayYazisi: 'Grubu kapat',
      enAz: 3,
      tehlikeli: true,
    );
    if (neden == null || !mounted) return;
    _yap(() => grubuKapat(g, neden: neden), 'Grup kapatıldı');
  }

  List<Widget> _gruplar() {
    List<Grup> liste = List.of(gruplar)
      ..sort((a, b) => a.aktif == b.aktif ? a.ad.compareTo(b.ad) : (a.aktif ? -1 : 1));
    return [
      for (Grup g in liste)
        Kart(
          key: ValueKey('grup-${g.no}'),
          tiklandi: () => _ac(GrupDetayEkrani(grup: g)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(g.ad, style: YaziStilleri.kartBasligi)),
                  if (!g.aktif) DurumRozeti(yazi: 'Kapalı', renk: Renkler.yaziGrisi),
                ],
              ),
              Text('${grupTuruAdi(g.tur)} · ${g.uyeSayisi} üye · ${g.kategori}',
                  style: YaziStilleri.bilgi),
              if (!g.aktif && g.kapatmaNedeni.isNotEmpty)
                Text('Gerekçe: ${g.kapatmaNedeni}', style: YaziStilleri.bilgi),
              if (g.aktif)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _grubuKapat(g),
                    style: TextButton.styleFrom(foregroundColor: Renkler.kirmiziYazi),
                    child: const Text('Grubu kapat'),
                  ),
                ),
            ],
          ),
        ),
    ];
  }

  // ---------------- KAYITLAR ----------------

  List<Widget> _kayitlar() {
    List<IslemKaydi> liste = moderasyonKayitlari();
    return [
      Text('${liste.length} kayıt · en yeni en üstte', style: YaziStilleri.bilgi),
      const SizedBox(height: Olculer.boslukS),
      if (liste.isEmpty)
        const BosDurum(
          ikon: Icons.history,
          baslik: 'Henüz kayıt yok',
          veri: ['yonetimKayitlari'],
        ),
      for (IslemKaydi k in liste.take(100))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(k.yetkisiz ? Icons.gpp_bad_outlined : Icons.history,
                  size: 20, color: k.yetkisiz ? Renkler.kirmiziYazi : Renkler.siyah),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(k.islem, style: YaziStilleri.etiket),
                    Text('${k.kulupAdi} · ${k.yapanAd} · ${tarihYazisi(k.tarih)}',
                        style: YaziStilleri.bilgi),
                    if (k.ayrinti.isNotEmpty) Text(k.ayrinti, style: YaziStilleri.bilgi),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  // ---------------- İSTATİSTİK ----------------

  List<Widget> _istatistik() {
    YonetimIstatistikleri s = yonetimIstatistikleri();
    Widget kutu(String deger, String etiket) => Container(
          constraints: const BoxConstraints(minWidth: 120),
          padding: const EdgeInsets.all(Olculer.boslukM),
          decoration: BoxDecoration(
            color: Renkler.acikGri,
            borderRadius: BorderRadius.circular(Olculer.kartKose),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(deger, style: YaziStilleri.sayfaBasligi),
              Text(etiket, style: YaziStilleri.bilgi),
            ],
          ),
        );
    return [
      const BolumBasligi(yazi: 'Hesaplar'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        kutu('${s.kullanici}', 'öğrenci ve yönetici'),
        kutu('${s.dogrulanmis}', 'doğrulanmış'),
        kutu('${s.askida}', 'askıda'),
      ]),
      const BolumBasligi(yazi: 'İçerik'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        kutu('${s.gonderi}', 'yayında gönderi'),
        kutu('${s.anonimGonderi}', 'anonim gönderi'),
        kutu('${s.incelemedeGonderi}', 'incelemede'),
        kutu('${s.yorum}', 'yorum'),
      ]),
      const BolumBasligi(yazi: 'Topluluk'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        kutu('${s.aktifGrup}', 'aktif grup'),
        kutu('${s.yaklasanEtkinlik}', 'yaklaşan etkinlik'),
        kutu('${s.acikIlan}', 'açık pazar ilanı'),
        kutu('${s.acikDersIlani}', 'ders arkadaşı ilanı'),
        kutu('${s.bekleyenSikayet}', 'bekleyen şikâyet'),
      ]),
      const BolumBasligi(yazi: 'Üniversiteler'),
      for (MapEntry<String, int> u in s.universiteBasina.entries)
        BilgiSatiri(
            ikon: Icons.account_balance_outlined, yazi: '${u.key}: ${u.value} doğrulanmış öğrenci'),
    ];
  }
}
