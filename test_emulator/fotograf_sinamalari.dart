import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:kampus360/modul_h_mesajlar/mesaj_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_verileri.dart';
import 'package:kampus360/ortak/fotograf.dart';
import 'package:kampus360/ortak/kimlik_servisi.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'sinama_araclari.dart';

// Fotoğraf bir hesapla yüklenir, başka hesapla sunucudan açılır

const String _deniz = 'ogrenci@kampus360.edu.tr';
const String _mert = 'yonetici@kampus360.edu.tr';

Future<Uint8List> _ornek(String ad) async =>
    (await rootBundle.load('assets/images/kapaklar/$ad.jpg')).buffer.asUint8List();

// Bu cihazda saklanan kopya değil, sunucudaki okunur
Future<bool> _sunucudaVar(String yol) async {
  try {
    DocumentSnapshot<Map<String, dynamic>> b = await FirebaseFirestore.instance
        .collection(koleksiyonFotograflar)
        .doc(yol.split(':').last)
        .get(const GetOptions(source: Source.server));
    return b.exists;
  } on FirebaseException {
    return false; // kural izin vermedi
  }
}

Future<void> fotografSinamalari() async {
  late String gonderiFoto, mesajFoto, profilFoto;

  await sina('fotoğraf: Deniz gönderi, mesaj ve profil fotoğrafı yükler', () async {
    Kullanici deniz = await giris('ogrenci');
    gonderiFoto = await fotografYukle(await _ornek('kamp_atesi'));
    gonderiPaylas(GonderiBilgisi(metin: 'Fotoğraf sınaması', medya: [gonderiFoto]));
    Sohbet s = sohbetler.firstWhere((s) => s.katilimcilar.contains(_mert));
    mesajFoto = await fotografYukle(await _ornek('satranc'), kisiler: s.katilimcilar.toList());
    mesajGonder(s, '', gorsel: mesajFoto);
    profilFoto = await fotografYukle(await _ornek('dag'));
    KimlikSonucu k = await profiliKaydet(deniz, {'fotograf': profilFoto});
    bekle(k.basariliMi, 'profil: ${k.hata}');
    deniz.fotograf = profilFoto;
    await yazilsin();
  });

  await sina('fotoğraf: Mert üçünü de görür', () async {
    await giris('yonetici');
    Gonderi g = gonderiler.firstWhere((g) => g.metin == 'Fotoğraf sınaması');
    bekle(g.medya.single == gonderiFoto, 'gönderi ${g.medya}');
    Mesaj m = sohbetler.firstWhere((s) => s.katilimcilar.contains(_deniz)).mesajlar.last;
    bekle(m.gorsel == mesajFoto, 'mesaj ${m.gorsel}');
    Kullanici deniz = kullanicilar.firstWhere((k) => k.eposta == _deniz);
    bekle(deniz.fotograf == profilFoto, 'profil ${deniz.fotograf}');
    for (String yol in [gonderiFoto, mesajFoto, profilFoto]) {
      bekle(await _sunucudaVar(yol), 'sunucuda yok: $yol');
      bekle((await fotografOku(yol)).length > 10000, 'boş: $yol');
    }
  });

  await sina('fotoğraf: mesaj fotoğrafını üçüncü kişi açamaz', () async {
    await giris('elif');
    bekle(await _sunucudaVar(gonderiFoto), 'gönderi fotoğrafı açılmadı');
    bekle(!await _sunucudaVar(mesajFoto), 'mesaj fotoğrafı açıldı');
  });

  await sina('fotoğraf: çıkıp girince profil fotoğrafı durur, silinen hikâyeninki silinir',
      () async {
    Kullanici deniz = await giris('ogrenci');
    bekle(deniz.fotograf == profilFoto, 'profil ${deniz.fotograf}');
    String yol = await fotografYukle(await _ornek('sergi'));
    Hikaye h = hikayePaylas(HikayeBilgisi(tur: hikayeFoto, gorsel: yol));
    await yazilsin();
    bekle(await _sunucudaVar(yol), 'hikâye fotoğrafı yok');
    hikayeyiSil(h);
    await yazilsin();
    bekle(!await _sunucudaVar(yol), 'hikâye fotoğrafı silinmedi');
  });
}
