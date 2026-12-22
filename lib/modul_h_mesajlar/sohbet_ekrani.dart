import 'dart:async';

import 'package:flutter/material.dart';

import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_j_gonderiler/gonderi_islemleri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../modul_j_gonderiler/kisi_profili_ekrani.dart';
import '../modul_j_gonderiler/sikayet_verileri.dart';
import '../modul_k_kisiler/eslesme_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/fotograf_sec.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'mesaj_bilesenleri.dart';
import 'mesaj_verileri.dart';

// EKRAN 12a — SOHBET (Modül H)
// İki kişi arasındaki mesajlar; benim mesajlarım sağda siyah, karşı tarafınki solda gri.
// Metin ve fotoğraf mesajı, okundu işareti, "yazıyor…", sayfalı geçmiş, şikâyet ve engelleme.
// Kuralları mesaj_verileri.dart uygular; ekran yalnızca gösterir.
class SohbetEkrani extends StatefulWidget {
  final Sohbet sohbet;

  const SohbetEkrani({super.key, required this.sohbet});

  @override
  State<SohbetEkrani> createState() => _SohbetEkraniState();
}

class _SohbetEkraniState extends State<SohbetEkrani> {
  final _mesajKontrolcu = TextEditingController();
  final _kaydirma = ScrollController();
  Timer? _zamanlayici;
  bool _yaziyorSon = false;
  int _adet = mesajSayfaBoyutu; // ekranda tutulan son mesaj sayısı (eskiler sayfa sayfa açılır)

  @override
  void initState() {
    super.initState();
    sohbetiOkunduSay(widget.sohbet);
    // Karşı taraf yazmaya başlayınca / bırakınca başlık yenilensin (yalnızca değişince çizer)
    _zamanlayici = Timer.periodic(const Duration(seconds: 1), (_) {
      // Sohbet ekrandayken gelen mesaj okunmuş sayılır
      if (mounted &&
          okunmamisMesajSayisi(widget.sohbet) > 0 &&
          (ModalRoute.of(context)?.isCurrent ?? true)) {
        setState(() => sohbetiOkunduSay(widget.sohbet));
      }
      bool simdi = karsiTarafYaziyorMu(widget.sohbet);
      if (simdi != _yaziyorSon && mounted) setState(() => _yaziyorSon = simdi);
    });
  }

  @override
  void dispose() {
    _zamanlayici?.cancel();
    yaziyorBitti(widget.sohbet);
    _mesajKontrolcu.dispose();
    _kaydirma.dispose();
    super.dispose();
  }

  void _gonder() {
    String metin = _mesajKontrolcu.text;
    if (metin.trim().isEmpty) return;
    if (islemYap(context, () => mesajGonder(widget.sohbet, metin))) {
      _mesajKontrolcu.clear();
      setState(() {});
    }
  }

  Future<void> _fotografGonder() async {
    // Fotoğrafı sunucuda da yalnızca bu sohbetin iki kişisi açabilir
    String? kaynak = await fotografSec(
      context,
      baslik: 'Fotoğraf gönder',
      kisiler: widget.sohbet.katilimcilar.toList(),
    );
    if (kaynak == null || !mounted) return;
    if (islemYap(context, () => mesajGonder(widget.sohbet, '', gorsel: kaynak))) {
      setState(() {});
    }
  }

  Future<void> _menuAc(Kullanici karsi) async {
    String? secim = await altPencere<String>(
      context,
      baslik: karsi.adSoyad,
      icerik: (pencere, yenile) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Üniversite yönetimi hesabının profili öğrencilere kapalıdır
          if (karsi.rol != rolAdmin)
            ProfilSatiri(
              ikon: Icons.person_outline,
              baslik: 'Profili gör',
              tiklandi: () => Navigator.pop(pencere, 'profil'),
            ),
          ProfilSatiri(
            ikon: Icons.flag_outlined,
            baslik: 'Sohbeti şikâyet et',
            aciklama: 'Kişinin son mesajları yönetime iletilir',
            tiklandi: () => Navigator.pop(pencere, 'sikayet'),
          ),
          if (karsi.rol != rolAdmin)
            ProfilSatiri(
              ikon: Icons.block,
              baslik: 'Kullanıcıyı engelle',
              aciklama: 'Birbirinize mesaj atamaz, birbirinizi göremezsiniz',
              tiklandi: () => Navigator.pop(pencere, 'engelle'),
            ),
        ],
      ),
    );
    if (secim == null || !mounted) return;
    if (secim == 'profil') {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => KisiProfiliEkrani(eposta: karsi.eposta)),
      );
      if (mounted) setState(() {});
    } else if (secim == 'sikayet') {
      await sikayetPenceresiGoster(
        context,
        hedefTuru: hedefSohbet,
        hedefId: '${widget.sohbet.no}',
        baslik: 'Sohbeti şikâyet et',
        bilgi: 'Şikâyet ettiğin kişinin son mesajları yönetime iletilir. '
            'Karşı taraf kimin şikâyet ettiğini görmez.',
      );
    } else if (secim == 'engelle') {
      bool onay = await onayPenceresiGoster(
        context,
        baslik: '${karsi.adSoyad} engellensin mi?',
        aciklama: 'Birbirinize mesaj atamazsınız ve sohbet listenizden kalkar. '
            'Engeli istediğin zaman kaldırabilirsin.',
        onayYazisi: 'Engelle',
        tehlikeli: true,
      );
      if (!onay || !mounted) return;
      if (islemYap(
        context,
        () => kullaniciyiEngelle(karsi.eposta),
        basariMesaji: '${karsi.adSoyad} engellendi',
      )) {
        Navigator.pop(context); // artık bu sohbet görünmez
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    Kullanici? karsi = sohbetKarsiTaraf(widget.sohbet);
    MesajSayfasi sayfa = mesajSayfasi(widget.sohbet, adet: _adet);
    // En yeni mesaj en altta; liste ters çizilir ki açılınca en alt görünsün
    List<Mesaj> mesajlar = sayfa.mesajlar.reversed.toList();
    bool yazabilir = ben != null && karsi != null && mesajGonderilebilirMi(ben, karsi);
    bool yaziyor = karsiTarafYaziyorMu(widget.sohbet);
    bool eslesme = ben != null && karsi != null && aktifEslesme(ben.eposta, karsi.eposta) != null;
    String altYazi = yaziyor
        ? 'yazıyor…'
        : eslesme
            ? 'Eşleştiniz'
            : (karsi != null && karsi.bolum.isNotEmpty ? karsi.bolum : '');

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Üst çubuk: geri, karşı tarafın fotoğrafı ve adı, seçenekler
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Olculer.sayfaKenari,
                Olculer.boslukM,
                Olculer.boslukS,
                Olculer.boslukM,
              ),
              child: Row(
                children: [
                  const GeriButonu(),
                  const SizedBox(width: Olculer.boslukM),
                  ProfilFotografi(
                    adSoyad: karsi?.adSoyad ?? '?',
                    fotograf: karsi?.fotograf,
                    boyut: 36,
                  ),
                  const SizedBox(width: Olculer.boslukS),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          karsi?.adSoyad ?? 'Silinmiş hesap',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: YaziStilleri.kartBasligi.copyWith(fontSize: 15),
                        ),
                        if (altYazi.isNotEmpty)
                          Semantics(
                            liveRegion: yaziyor, // ekran okuyucu "yazıyor"u duyurur
                            child: Text(
                              altYazi,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: YaziStilleri.bilgi.copyWith(
                                fontStyle: yaziyor ? FontStyle.italic : null,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (karsi != null)
                    IconButton(
                      tooltip: 'Sohbet seçenekleri',
                      icon: Icon(Icons.more_horiz, color: Renkler.siyah),
                      onPressed: () => _menuAc(karsi),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: Renkler.gri),
            Expanded(
              child: mesajlar.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(Olculer.sayfaKenari),
                        child: BosYazi(
                          '${karsi?.adSoyad.split(' ').first ?? 'Bu kişi'} ile ilk mesajını yaz.',
                          veri: const ['mesajlar'],
                          hizalama: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _kaydirma,
                      reverse: true,
                      padding: const EdgeInsets.all(Olculer.sayfaKenari),
                      itemCount: mesajlar.length + (sayfa.dahaVar ? 1 : 0),
                      itemBuilder: (context, sira) {
                        if (sira == mesajlar.length) return _oncekileriGoster();
                        Mesaj mesaj = mesajlar[sira];
                        Widget balon = MesajBalonu(
                          mesaj: mesaj,
                          okundu: mesajOkunduMu(widget.sohbet, mesaj),
                        );
                        // Liste ters: bir önceki mesaj sıradaki elemandır. Gün değişince ayraç.
                        bool yeniGun = sira == mesajlar.length - 1 ||
                            !ayniGunMu(mesajlar[sira + 1].zaman, mesaj.zaman);
                        if (!yeniGun) return balon;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: Olculer.boslukS),
                              child: Text(
                                mesajGunu(mesaj.zaman),
                                textAlign: TextAlign.center,
                                style: YaziStilleri.bilgi,
                              ),
                            ),
                            balon,
                          ],
                        );
                      },
                    ),
            ),
            if (yazabilir)
              MesajYazmaAlani(
                kontrolcu: _mesajKontrolcu,
                gonder: _gonder,
                fotografGonder: _fotografGonder,
                // Yazarken karşı tarafta "yazıyor…" görünür; alan boşalınca kalkar
                degisti: (metin) => metin.trim().isEmpty
                    ? yaziyorBitti(widget.sohbet)
                    : yaziyorBildir(widget.sohbet),
              )
            else
              const Padding(
                padding: EdgeInsets.all(Olculer.sayfaKenari),
                child: BilgiKutusu(
                  ikon: Icons.block,
                  baslik: 'Mesaj gönderemezsin',
                  aciklama: 'Bu kişiye artık mesaj gönderilemiyor.',
                  uyari: true,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Listenin en üstünde: daha eski mesajlar varsa bir sayfa daha yükler
  Widget _oncekileriGoster() {
    return Padding(
      padding: const EdgeInsets.only(bottom: Olculer.boslukM),
      child: Center(
        child: TextButton(
          onPressed: () => setState(() => _adet += mesajSayfaBoyutu),
          style: TextButton.styleFrom(
            foregroundColor: Renkler.petrolYazi,
            minimumSize: const Size(0, 44),
          ),
          child: Text('Önceki mesajları göster', style: YaziStilleri.etiket),
        ),
      ),
    );
  }
}
