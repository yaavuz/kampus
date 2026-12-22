import 'package:flutter/material.dart';

import '../modul_o_yonetim/moderasyon_verileri.dart';
import '../ortak/form_bilesenleri.dart';
import '../modul_a_kulupler/yonetim_bilesenleri.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// EKRAN 8e — ROL YÖNETİMİ (Modül D, admin)
// Admin, kişiyi açılır listeden (DropdownButton) üniversite yönetimine alır ya da çıkarır.
// "Kulüp Yöneticisi" elle verilmez: kulübe başkan atanınca kendiliğinden gelir.
class RolYonetimiEkrani extends StatefulWidget {
  const RolYonetimiEkrani({super.key});

  @override
  State<RolYonetimiEkrani> createState() => _RolYonetimiEkraniState();
}

class _RolYonetimiEkraniState extends State<RolYonetimiEkrani> {
  Future<void> _degistir(Kullanici kullanici, String yeniRol) async {
    if (yeniRol == kullanici.rol) return;
    bool admin = yeniRol == rolAdmin;
    bool onay = await onayPenceresiGoster(
      context,
      baslik: admin
          ? '${kullanici.adSoyad} yönetime alınsın mı?'
          : '${kullanici.adSoyad} yönetimden çıkarılsın mı?',
      aciklama: admin
          ? 'Bütün hesapları görür, askıya alır, kulüpleri ve rolleri yönetir.'
          : 'Yönetim yetkileri hemen kalkar.',
      onayYazisi: admin ? 'Yönetime al' : 'Yönetimden çıkar',
      tehlikeli: true,
    );
    if (!onay || !mounted) return;
    setState(() => islemYap(
          context,
          () => yonetimRolunuDegistir(kullanici.eposta, admin),
          basariMesaji: '${kullanici.adSoyad}: ${admin ? rolAdmin : adminDisiRol(kullanici)}',
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const GeriButonu(),
              const SizedBox(height: 12),
              const Center(
                child: SayfaBasligi(
                  baslik: 'ROL YÖNETİMİ',
                  altBaslik: 'Rolü değiştirmek için listeden seç',
                ),
              ),
              const SizedBox(height: 16),
              for (Kullanici kullanici in kullanicilar)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Renkler.karanlik ? Renkler.kartZemini : Renkler.gri,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Renkler.avatarTonu(kullanici.adSoyad),
                        child: Text(
                          kullanici.adSoyad[0],
                          style: const TextStyle(
                              color: Colors.white, fontWeight: YaziAgirligi.altBaslik),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              kullanici.adSoyad,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  const TextStyle(fontSize: 13, fontWeight: YaziAgirligi.altBaslik),
                            ),
                            Text(
                              kullanici.eposta,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10, color: Renkler.yaziGrisi),
                            ),
                            // Açılır liste: seçilen rol kullanıcının yeni rolü olur
                            DropdownButton<String>(
                              value: kullanici.rol == rolAdmin ? rolAdmin : adminDisiRol(kullanici),
                              isDense: true,
                              isExpanded: true, // dar ekranda taşmasın, satıra sığsın
                              underline: const SizedBox(), // alttaki çizgiyi gizle
                              // DropdownButton temanın yazı stilini tamamen değiştirir;
                              // Inter korunsun diye temadaki stilden türetiyoruz
                              style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                                    fontSize: 12,
                                    color: Renkler.siyah,
                                    fontWeight: YaziAgirligi.vurgu,
                                  ),
                              items: [
                                for (String rol in [adminDisiRol(kullanici), rolAdmin])
                                  DropdownMenuItem(value: rol, child: Text(rol)),
                              ],
                              onChanged: kullanici.eposta == aktifKullanici?.eposta
                                  ? null // kendi rolünü değiştiremez
                                  : (yeniRol) => _degistir(kullanici, yeniRol!),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
