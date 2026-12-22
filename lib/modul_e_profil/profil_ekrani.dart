import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/kulup_yonetim_ekrani.dart';
import '../modul_i_universite/universite_dogrulama.dart';
import '../modul_i_universite/universite_dogrulama_ekrani.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/anonim_gonderilerim_ekrani.dart';
import '../modul_j_gonderiler/anonim_islemleri.dart';
import '../modul_j_gonderiler/engellenenler_ekrani.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../modul_j_gonderiler/kaydedilenler_ekrani.dart';
import '../modul_j_gonderiler/kisi_profili.dart';
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../modul_j_gonderiler/takip_listesi_ekrani.dart';
import '../modul_k_kisiler/eslesme_verileri.dart';
import '../modul_k_kisiler/eslesmelerim_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/giris_ekrani.dart';
import '../ortak/gorunum.dart';
import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'bildirim_tercihleri_ekrani.dart';
import 'eposta_dogrulama_penceresi.dart';
import 'gizlilik_ekrani.dart';
import 'gorunum_penceresi.dart';
import 'profil_bilesenleri.dart';
import 'profil_duzenle_ekrani.dart';
import 'sifre_degistir_ekrani.dart';

// EKRAN 9 — PROFİLİM (Modül E)
// Alt menünün Profil sekmesinde açılır. Üstte fotoğraf,
// ad, bölüm ve ilgi alanları; altında hesap ayarları ve çıkış.
class ProfilEkrani extends StatefulWidget {
  // Alt menünün Profil sekmesinde açılınca geri butonu yerine sayfa başlığı görünür
  final bool sekmede;

  const ProfilEkrani({super.key, this.sekmede = false});

  @override
  State<ProfilEkrani> createState() => _ProfilEkraniState();
}

class _ProfilEkraniState extends State<ProfilEkrani> {
  // Ayar ekranından dönünce profil yeniden çizilsin (ad, bölüm değişmiş olabilir)
  Future<void> _ekranAc(Widget ekran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (context) => ekran));
    if (mounted) setState(() {});
  }

  // Çıkış: önce onay al, sonra aktif kullanıcıyı sil ve giriş ekranına dön
  Future<void> _cikisYap() async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: 'Çıkış yapılsın mı?',
      aciklama: 'Tekrar kullanmak için e-posta ve şifrenle giriş yapman gerekecek.',
      onayYazisi: 'Çıkış yap',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    await cikisYap(); // Firebase oturumu da kapanır
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const GirisEkrani()),
      (route) => false, // önceki bütün ekranları kapat
    );
  }

  // "Herkese açık · Keşfedilebilir" gibi kısa özet
  String _gizlilikOzeti(Kullanici kullanici) => [
        kullanici.profilGorunurlugu == profilUniversiteyeAcik
            ? 'Üniversiteme açık'
            : 'Herkese açık',
        kullanici.kesfedilebilir ? 'Keşfedilebilir' : 'Keşfette gizli',
      ].join(' · ');

  Widget _sayaclar(Kullanici kullanici) {
    KisiProfili profil = kisiProfiliGetir(kullanici.eposta, izleyen: kullanici);
    return ProfilSayaclari(
      gonderi: profil.gonderiSayisi,
      takipci: profil.takipciSayisi,
      takip: profil.takipEdilenSayisi,
      takipciTiklandi: () => _ekranAc(TakipListesiEkrani(eposta: kullanici.eposta)),
      takipTiklandi: () =>
          _ekranAc(TakipListesiEkrani(eposta: kullanici.eposta, takipciler: false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    Kullanici kullanici = aktifKullanici!;
    // "Bilgisayar Mühendisliği · 3. sınıf" (boş olanlar atlanır)
    String bolumSatiri = [kullanici.bolum, kullanici.sinif].where((s) => s.isNotEmpty).join(' · ');
    bool ogrenci = kullanici.rol != rolAdmin;
    int acikBildirim = kullanici.bildirimTercihleri.values.where((acik) => acik).length;
    Universite? universite = kullaniciUniversitesi(kullanici);
    String dogrulamaAciklamasi = universite != null
        ? '${universite.ad} · doğrulandı'
        : bekleyenDogrulamaEpostasi(kullanici) != null
            ? 'Kod gönderildi, onay bekliyor'
            : 'Üniversite e-postanla öğrenci olduğunu doğrula';

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.sekmede) ...[
                const GeriButonu(),
                const SizedBox(height: Olculer.boslukL),
              ],
              AnaSayfaBasligi(
                baslik: widget.sekmede ? 'Profil' : 'Profilim',
                altBaslik: widget.sekmede ? 'Hesabın ve ayarların' : null,
                sag: TextButton.icon(
                  onPressed: () => _ekranAc(const ProfilDuzenleEkrani()),
                  style: TextButton.styleFrom(
                    foregroundColor: Renkler.petrolYazi,
                    minimumSize: const Size(44, 44),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text('Düzenle', style: YaziStilleri.etiket),
                ),
              ),
              const SizedBox(height: Olculer.boslukXl),
              // Kimlik kartı: fotoğraf, ad, bölüm, rol
              Center(
                child: Column(
                  children: [
                    ProfilFotografi(
                      adSoyad: kullanici.adSoyad,
                      fotograf: kullanici.fotograf,
                      duzenlenebilir: true,
                      tiklandi: () => _ekranAc(const ProfilDuzenleEkrani()),
                    ),
                    const SizedBox(height: Olculer.boslukM),
                    Text(
                      kullanici.adSoyad,
                      textAlign: TextAlign.center,
                      style: YaziStilleri.altBaslik.copyWith(fontWeight: YaziAgirligi.anaBaslik),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      bolumSatiri.isEmpty ? kullanici.eposta : bolumSatiri,
                      textAlign: TextAlign.center,
                      style: YaziStilleri.yardimci,
                    ),
                    if (universite != null)
                      Text(
                        universite.ad,
                        textAlign: TextAlign.center,
                        style: YaziStilleri.bilgi,
                      ),
                    const SizedBox(height: Olculer.boslukS),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        TurEtiketi(
                          yazi: kullanici.rol,
                          ikon: Icons.badge_outlined,
                          zemin: Renkler.acikGri,
                        ),
                        // Yalnızca üniversite e-postasıyla doğrulananlarda görünür
                        if (universite != null)
                          TurEtiketi(
                            yazi: 'Doğrulanmış öğrenci',
                            ikon: Icons.verified,
                            zemin: Renkler.acikGri,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              // Gönderi · Takipçi · Takip: yönetim hesabının sosyal profili yoktur
              if (ogrenci) ...[
                const SizedBox(height: Olculer.boslukM),
                _sayaclar(kullanici),
              ],
              // Hakkımda ve ilgi alanları (doldurulduysa)
              if (kullanici.biyografi.isNotEmpty || kullanici.ilgiAlanlari.isNotEmpty) ...[
                const BolumBasligi(yazi: 'Hakkımda'),
                if (kullanici.biyografi.isNotEmpty)
                  Text(kullanici.biyografi, style: YaziStilleri.metin.copyWith(height: 1.5)),
                if (kullanici.ilgiAlanlari.isNotEmpty) ...[
                  const SizedBox(height: Olculer.boslukM),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (String alan in kullanici.ilgiAlanlari)
                        TurEtiketi(yazi: alan, zemin: Renkler.acikGri),
                    ],
                  ),
                ],
              ],
              // Yönettiği kulüpler: panele kısayol (yetki panelde tekrar kontrol edilir)
              if (yonetilenKulupler().isNotEmpty) ...[
                const BolumBasligi(yazi: 'Yönettiğin kulüpler'),
                SatirGrubu(
                  satirlar: [
                    for (Kulup kulup in yonetilenKulupler())
                      GrupSatiri(
                        ikon: Icons.admin_panel_settings_outlined,
                        baslik: kulup.ad,
                        aciklama: kulupGorevi(kulup) ?? 'Yönetici',
                        tiklandi: () => _ekranAc(KulupYonetimEkrani(kulup: kulup)),
                      ),
                  ],
                ),
              ],
              const BolumBasligi(yazi: 'Hesap'),
              SatirGrubu(
                satirlar: [
                  if (!kullanici.epostaDogrulandi)
                    GrupSatiri(
                      ikon: Icons.mark_email_unread_outlined,
                      baslik: 'E-postanı doğrula',
                      aciklama: 'Kulüp ve üniversite işlemleri için gerekli',
                      tiklandi: () async {
                        await epostaDogrulamaPenceresiAc(context);
                        if (mounted) setState(() {});
                      },
                    ),
                  // Yönetim hesabının (Öğrenci İşleri) sosyal profili ve doğrulaması yoktur
                  if (ogrenci) ...[
                    GrupSatiri(
                      ikon: Icons.badge_outlined,
                      baslik: 'Profilim nasıl görünüyor?',
                      aciklama: 'Başkalarının gördüğü profil',
                      tiklandi: () => _ekranAc(KisiProfiliEkrani(eposta: kullanici.eposta)),
                    ),
                    GrupSatiri(
                      ikon: Icons.school_outlined,
                      baslik: 'Üniversite doğrulaması',
                      aciklama: dogrulamaAciklamasi,
                      tiklandi: () => _ekranAc(const UniversiteDogrulamaEkrani()),
                    ),
                  ],
                  GrupSatiri(
                    ikon: Icons.notifications_none,
                    baslik: 'Bildirim tercihleri',
                    aciklama: '$acikBildirim bildirim türü açık',
                    tiklandi: () => _ekranAc(const BildirimTercihleriEkrani()),
                  ),
                  GrupSatiri(
                    ikon: Icons.dark_mode_outlined,
                    baslik: 'Görünüm',
                    aciklama: gorunumSecimi.value.ad,
                    tiklandi: () => gorunumPenceresiAc(context),
                  ),
                ],
              ),
              const BolumBasligi(yazi: 'Gizlilik ve güvenlik'),
              SatirGrubu(
                satirlar: [
                  if (ogrenci)
                    GrupSatiri(
                      ikon: Icons.shield_outlined,
                      baslik: 'Gizlilik',
                      aciklama: _gizlilikOzeti(kullanici),
                      tiklandi: () => _ekranAc(const GizlilikEkrani()),
                    ),
                  GrupSatiri(
                    ikon: Icons.block,
                    baslik: 'Engellediğim kişiler',
                    aciklama:
                        '${engellediklerim(kullanici).length + benimAnonimEngellerim(kullanici).length} kişi',
                    tiklandi: () => _ekranAc(const EngellenenlerEkrani()),
                  ),
                  GrupSatiri(
                    ikon: Icons.lock_outline,
                    baslik: 'Şifre değiştir',
                    aciklama: 'Hesabının şifresini güncelle',
                    tiklandi: () => _ekranAc(const SifreDegistirEkrani()),
                  ),
                ],
              ),
              const BolumBasligi(yazi: 'İçeriklerim'),
              SatirGrubu(
                satirlar: [
                  GrupSatiri(
                    ikon: Icons.bookmark_border,
                    baslik: 'Kaydettiklerim',
                    aciklama: '${kaydedilenGonderiler(kullanici).length} gönderi',
                    tiklandi: () => _ekranAc(const KaydedilenlerEkrani()),
                  ),
                  GrupSatiri(
                    ikon: Icons.visibility_off_outlined,
                    baslik: 'Anonim gönderilerim',
                    aciklama:
                        '${benimAnonimGonderilerim(kullanici).length} anonim gönderi · yalnızca sen görürsün',
                    tiklandi: () => _ekranAc(const AnonimGonderilerimEkrani()),
                  ),
                  if (ogrenci)
                    GrupSatiri(
                      ikon: Icons.favorite_border,
                      baslik: 'Eşleşmelerim',
                      aciklama: '${eslesmelerim(kullanici).length} eşleşme',
                      tiklandi: () => _ekranAc(const EslesmelerimEkrani()),
                    ),
                ],
              ),
              const SizedBox(height: Olculer.boslukXl),
              IkincilButon(yazi: 'Çıkış yap', ikon: Icons.logout, tiklandi: _cikisYap),
            ],
          ),
        ),
      ),
    );
  }
}
