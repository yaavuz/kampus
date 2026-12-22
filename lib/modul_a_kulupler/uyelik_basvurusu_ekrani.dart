import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/gorsel_kartlar.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import '../ortak/yardimcilar.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';

// EKRAN 4a — ÜYELİK BAŞVURUSU VE DURUM (Modül A)
// Kulübün fotoğraflı özeti, doğrulamalı başvuru formu ve öğrencinin
// başvurularının durumu. Giriş ekranıyla aynı form bileşenleri kullanılır.
class UyelikBasvurusuEkrani extends StatefulWidget {
  final Kulup kulup; // hangi kulübe başvuruluyor

  const UyelikBasvurusuEkrani({super.key, required this.kulup});

  @override
  State<UyelikBasvurusuEkrani> createState() => _UyelikBasvurusuEkraniState();
}

class _UyelikBasvurusuEkraniState extends State<UyelikBasvurusuEkrani> {
  final _formAnahtari = GlobalKey<FormState>();
  // Ad hesaptan gelir (üye listesi bu adla tutulur); numara ve bölüm de doldurulur
  final _adSoyadKontrolcu = TextEditingController(text: aktifKullanici?.adSoyad ?? '');
  final _ogrenciNoKontrolcu = TextEditingController(text: aktifKullanici?.ogrenciNo ?? '');
  final _bolumKontrolcu = TextEditingController(text: aktifKullanici?.bolum ?? '');
  final _nedenKontrolcu = TextEditingController();

  @override
  void dispose() {
    _adSoyadKontrolcu.dispose();
    _ogrenciNoKontrolcu.dispose();
    _bolumKontrolcu.dispose();
    _nedenKontrolcu.dispose();
    super.dispose();
  }

  void _basvurTiklandi() {
    // 1. Form kuralları: boş alan yok, öğrenci no 9 hane, neden en az 20 karakter
    if (!_formAnahtari.currentState!.validate()) return;

    // 2. Başvuru kulüp kurallarından geçer: alım kapalıysa, zaten üyeysen ya da
    //    bekleyen başvurun varsa kabul edilmez; otomatik onayda hemen üye olunur
    String durum;
    try {
      durum = uyelikBasvurusuYap(
        widget.kulup,
        Basvuru(
          kulupAdi: widget.kulup.ad,
          // Üye listesi hesaptaki adla eşleşsin diye hesap adı kullanılır
          adSoyad: aktifKullanici!.adSoyad,
          ogrenciNo: _ogrenciNoKontrolcu.text.trim(),
          bolum: _bolumKontrolcu.text.trim(),
          neden: _nedenKontrolcu.text.trim(),
          durum: durumBeklemede,
          tarih: '${bugun.day} ${aylar[bugun.month - 1]}',
          basvuranEposta: aktifKullanici!.eposta,
        ),
      );
    } on YetkiHatasi catch (hata) {
      mesajGoster(context, hata.mesaj);
      return;
    }
    setState(() {});

    // 3. Neden alanını temizle ve bilgi ver (hesaptan gelen bilgiler kalır)
    _nedenKontrolcu.clear();
    mesajGoster(
      context,
      durum == durumKabul
          ? 'Kulübe katıldın! Başvurular otomatik onaylanıyor.'
          : 'Başvurun alındı. Durum: BEKLEMEDE',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sadece giriş yapan kullanıcının başvuruları
    List<Basvuru> basvurularim = [];
    for (Basvuru basvuru in basvurular) {
      if (basvuru.basvuranEposta == aktifKullanici!.eposta) {
        basvurularim.add(basvuru);
      }
    }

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
              const FormUstBasligi(
                baslik: 'Üyelik başvurusu',
                aciklama: 'Formu doldur, kulüp yöneticisi başvurunu değerlendirsin.',
              ),
              const SizedBox(height: Olculer.boslukL),
              // Hangi kulübe başvurulduğu: fotoğraflı özet
              KulupOzetKarti(kulup: widget.kulup),
              const BolumBasligi(yazi: 'Bilgilerin'),
              Form(
                key: _formAnahtari,
                child: Column(
                  children: [
                    GirisAlani(
                      etiket: 'Ad Soyad',
                      ipucu: 'Adın ve soyadın',
                      ikon: Icons.person_outline,
                      kontrolcu: _adSoyadKontrolcu,
                      etkin: false, // hesaptaki ad; Profil'den değiştirilir
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: bosOlamaz,
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    GirisAlani(
                      etiket: 'Öğrenci No',
                      ipucu: '9 haneli numaran',
                      ikon: Icons.badge_outlined,
                      kontrolcu: _ogrenciNoKontrolcu,
                      klavyeTipi: TextInputType.number,
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: ogrenciNoKontrol,
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    GirisAlani(
                      etiket: 'Bölüm',
                      ipucu: 'Örn. Bilgisayar Mühendisliği',
                      ikon: Icons.school_outlined,
                      kontrolcu: _bolumKontrolcu,
                      klavyeEylemi: TextInputAction.next,
                      dogrulayici: bosOlamaz,
                    ),
                    const SizedBox(height: Olculer.boslukL),
                    GirisAlani(
                      etiket: 'Neden katılmak istiyorsun?',
                      ipucu: 'En az 20 karakter yaz',
                      ikon: Icons.edit_note,
                      kontrolcu: _nedenKontrolcu,
                      klavyeTipi: TextInputType.multiline,
                      satirSayisi: 3,
                      dogrulayici: nedenKontrol,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Olculer.boslukL),
              const BilgiKutusu(
                ikon: Icons.info_outline,
                baslik: 'Başvurun kulüp yöneticisine iletilir',
                aciklama: 'Sonucu Bildirimler ekranındaki Başvurular bölümünde görürsün.',
              ),
              const SizedBox(height: Olculer.boslukXl),
              AnaButon(yazi: 'Başvuruyu gönder', tiklandi: _basvurTiklandi),
              // Öğrencinin önceki başvuruları ve durumları
              if (basvurularim.isNotEmpty) ...[
                const BolumBasligi(yazi: 'Başvurularım'),
                for (Basvuru basvuru in basvurularim) _basvuruSatiri(basvuru),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Başvuru satırı: kulüp adı, tarih ve renkli durum etiketi
  Widget _basvuruSatiri(Basvuru basvuru) {
    Color renk = durumRengi(basvuru.durum);
    // Sarı zeminde sarı yazı okunmaz; koyu hardal tonu kullanılır
    Color yaziRengi = DurumRenkleri.okunur(renk);
    String durum = turkceKucukHarf(basvuru.durum);
    durum = turkceBuyukHarf(durum.substring(0, 1)) + durum.substring(1);
    return Kart(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  basvuru.kulupAdi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text('Başvuru: ${basvuru.tarih}', style: YaziStilleri.bilgi),
              ],
            ),
          ),
          const SizedBox(width: Olculer.boslukS),
          TurEtiketi(yazi: durum, zemin: renk.withValues(alpha: 0.14), yaziRengi: yaziRengi),
        ],
      ),
    );
  }
}
