import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../modul_e_profil/profil_bilesenleri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'iliski_verileri.dart';
import 'kisi_profili.dart';
import 'kisi_profili_ekrani.dart';

// EKRAN 14f — TAKİPÇİLER / TAKİP EDİLENLER (Modül J)
// Kişi profilindeki ya da kendi profilindeki sayılara dokununca açılır. Listeyi kimin
// göreceğine ve kimin listede çıkacağına kisi_profili.dart karar verir (engelli, kapalı
// profil ve yönetim hesapları görünmez; liste gizlenmişse hata mesajı gösterilir).
class TakipListesiEkrani extends StatefulWidget {
  final String eposta;
  final bool takipciler; // true: kimler takip ediyor, false: kimleri takip ediyor

  const TakipListesiEkrani({super.key, required this.eposta, this.takipciler = true});

  @override
  State<TakipListesiEkrani> createState() => _TakipListesiEkraniState();
}

class _TakipListesiEkraniState extends State<TakipListesiEkrani> {
  Future<void> _profilAc(String eposta) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => KisiProfiliEkrani(eposta: eposta)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _cikar(Kullanici kisi) async {
    bool onay = await onayPenceresiGoster(
      context,
      baslik: '${kisi.adSoyad} takipçilerinden çıkarılsın mı?',
      aciklama: 'Seni artık takip etmez, ama engellenmez. İstersen tekrar takip edebilir.',
      onayYazisi: 'Çıkar',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    islemYap(
      context,
      () => takipciyiCikar(kisi.eposta),
      basariMesaji: '${kisi.adSoyad} takipçilerinden çıkarıldı',
    );
    setState(() {});
  }

  void _birak(Kullanici kisi) {
    islemYap(
      context,
      () => takiptenCik(kisi.eposta),
      basariMesaji: '${kisi.adSoyad} takibi bırakıldı',
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Kullanici? ben = aktifKullanici;
    List<Kullanici> liste = [];
    String? hata;
    try {
      liste =
          widget.takipciler ? takipcileriGetir(widget.eposta) : takipEdilenleriGetir(widget.eposta);
    } on YetkiHatasi catch (e) {
      hata = e.mesaj;
    }
    bool kendiListem = ben != null && ben.eposta == widget.eposta;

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
            FormUstBasligi(baslik: widget.takipciler ? 'Takipçiler' : 'Takip edilenler'),
            const SizedBox(height: Olculer.boslukL),
            if (hata != null)
              BosDurum(ikon: Icons.lock_outline, baslik: 'Liste görüntülenemiyor', aciklama: hata)
            else if (liste.isEmpty)
              BosDurum(
                ikon: Icons.people_outline,
                baslik: widget.takipciler ? 'Henüz takipçi yok' : 'Henüz kimse takip edilmiyor',
                veri: const ['takipler'],
              ),
            for (Kullanici kisi in liste) _satir(kisi, kendiListem),
          ],
        ),
      ),
    );
  }

  Widget _satir(Kullanici kisi, bool kendiListem) {
    // Alt satır: başkasına gösterilebilen bilgiler (akademik bilgiyi kişi kapattıysa boş)
    KisiProfili profil = kisiProfiliGetir(kisi.eposta);
    String altSatir = [profil.bolum, profil.sinif].where((s) => s.isNotEmpty).join(' · ');
    if (altSatir.isEmpty) altSatir = profil.universite?.ad ?? '';
    bool ben = kisi.eposta == aktifKullanici?.eposta;
    return Kart(
      tiklandi: () => _profilAc(kisi.eposta),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfilFotografi(adSoyad: kisi.adSoyad, fotograf: kisi.fotograf, boyut: 40),
              const SizedBox(width: Olculer.boslukM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            kisi.adSoyad,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                          ),
                        ),
                        if (universiteDogrulandiMi(kisi)) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.verified, size: 14, color: Renkler.petrolYazi),
                        ],
                        if (ben) ...[
                          const SizedBox(width: 6),
                          Text('(sen)', style: YaziStilleri.bilgi),
                        ],
                      ],
                    ),
                    if (altSatir.isNotEmpty)
                      Text(
                        altSatir,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: YaziStilleri.bilgi,
                      ),
                  ],
                ),
              ),
            ],
          ),
          // Yalnızca kendi listemde: takipçiyi çıkar / takibi bırak
          if (kendiListem)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => widget.takipciler ? _cikar(kisi) : _birak(kisi),
                style: TextButton.styleFrom(
                  foregroundColor: Renkler.petrolYazi,
                  minimumSize: const Size(0, 44),
                ),
                child: Text(
                  widget.takipciler ? 'Takipçilerden çıkar' : 'Takibi bırak',
                  style: YaziStilleri.etiket,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
