import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_islemleri.dart';
import 'package:kampus360/modul_j_gonderiler/anonim_sahipler.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'sinama_araclari.dart';

Future<void> gonderiSinamalari() async {
  Gonderi metinli(String m) => gonderiler.firstWhere((g) => g.metin == m);
  bool var_(String m) => gonderiler.any((g) => g.metin == m);

  await sina('gönderi, beğeni, yorum ve kaydetme karşı tarafa ulaşır', () async {
    await giris('ogrenci');
    bekle(gonderiler.length > 8, 'örnek gönderiler ${gonderiler.length}');
    bekle(kaydedilenGonderiler().isNotEmpty, 'örnek kaydedilen yok');
    gonderiPaylas(const GonderiBilgisi(metin: 'Sınama gönderisi #deneme'));
    await yazilsin();
    await giris('yonetici');
    Gonderi g = metinli('Sınama gönderisi #deneme');
    begeniyiDegistir(g);
    kaydetmeyiDegistir(g);
    yorumYap(g, 'Sınama yorumu');
    await yazilsin();
    await giris('ogrenci');
    g = metinli('Sınama gönderisi #deneme');
    bekle(g.begeniSayisi == 1 && g.yorumSayisi == 1, 'sayılar ${g.begeniSayisi} ${g.yorumSayisi}');
    bekle(!kaydedilenler.containsKey('yonetici@kampus360.edu.tr'), 'kaydedilen sızdı');
    bekle(bildirimlerim.any((b) => b.olay == olayBegeni), 'beğeni bildirimi yok');
    bekle(bildirimlerim.any((b) => b.olay == olayYorum), 'yorum bildirimi yok');
    yorumuSil(gonderiAnaYorumlari(g).single);
    gonderiyiDuzenle(g, const GonderiBilgisi(metin: 'Düzenlenen gönderi'));
    await yazilsin();
    await giris('yonetici');
    g = metinli('Düzenlenen gönderi');
    bekle(g.duzenlendi && g.yorumSayisi == 0, 'düzenleme/silme gelmedi');
    bekle(kaydettiMi(g), 'kaydetme kayboldu');
  });

  await sina('anonim gönderinin sahibi sızmaz, sahibi yine de bildirim alır', () async {
    await giris('ogrenci');
    gonderiPaylas(const GonderiBilgisi(metin: 'Anonim sınama', anonim: true));
    await yazilsin();
    await giris('yonetici');
    Gonderi g = metinli('Anonim sınama');
    bekle(g.anonim && g.yazarEposta.isEmpty, 'yazar göründü');
    bekle(anonimSahipKayitlari.isEmpty, 'sahip kayıtları sızdı');
    QuerySnapshot<Map<String, dynamic>> hepsi = await FirebaseFirestore.instance
        .collection('gonderiler')
        .where('durum', isEqualTo: gonderiAktif)
        .where('universiteId', isEqualTo: g.universiteId)
        .where('grupNo', isEqualTo: 0)
        .get();
    Map<String, dynamic> belge = hepsi.docs.firstWhere((b) => b.id == g.id).data();
    String uid = kullanicilar.firstWhere((k) => k.eposta == 'ogrenci@kampus360.edu.tr').kimlik!;
    bekle(!'$belge'.contains(uid), 'belgede kimlik var');
    begeniyiDegistir(g);
    yorumYap(g, 'Anonime yorum');
    await yazilsin();
    await giris('ogrenci');
    g = metinli('Anonim sınama');
    bekle(gonderiSahibiMi(g), 'sahibi tanınmadı');
    bekle(bildirimlerim.any((b) => b.aciklama.contains('anonim gönderini beğendi')), 'beğeni yok');
    GonderiYorumu y = gonderiAnaYorumlari(g).single;
    bekle(bildirimlerim.any((b) => b.kaynak == 'yorum:${y.id}:${aktifKullanici!.eposta}'),
        'yorum bildirimi yok');
    yorumYap(g, 'Anonim yanıt', cevaplanan: y);
    await yazilsin();
    await giris('yonetici');
    await yazilsin();
    Bildirim yanit = bildirimlerim.firstWhere((b) => b.olay == olayYanit);
    bekle(yanit.aciklama.startsWith('Gönderinin yazarı'), yanit.aciklama);
    bekle(yanit.gonderen == aktifKullanici!.kimlik, 'bildirimin göndereni yazarı ele veriyor');
    anonimYazariEngelle(g.id);
    await yazilsin();
    await giris('yonetici');
    bekle(!gonderiGorunurMu(metinli('Anonim sınama')), 'engellenen görünüyor');
    bekle(benimAnonimEngellerim().length == 1, 'engel kaydı yok');
  });

  await sina('özel grup: davet, katılma, grup gönderisi ve gizlilik', () async {
    await giris('yonetici');
    Grup g = grupOlustur(const GrupBilgisi(ad: 'Sınama grubu', kategori: 'Spor', tur: grupOzel));
    await yazilsin();
    gonderiPaylas(GonderiBilgisi(metin: 'Gruba özel', grupNo: g.no));
    grupKisiyiDavetEt(g, 'ogrenci@kampus360.edu.tr');
    await yazilsin();
    await giris('gercek@okul.tr');
    bekle(!gruplar.any((x) => x.ad == 'Sınama grubu'), 'özel grup göründü');
    bekle(!var_('Gruba özel'), 'gönderi göründü');
    await giris('ogrenci');
    g = grupDavetlerim().firstWhere((x) => x.ad == 'Sınama grubu');
    bekle(bildirimlerim.any((b) => b.olay == olayGrupDaveti), 'davet bildirimi yok');
    bekle(!var_('Gruba özel'), 'üye olmadan göründü');
    grubaKatil(g);
    // Yeniden giriş yapmadan: üyelik kaydedilince grubun gönderileri kendiliğinden gelir
    await gelene(() => var_('Gruba özel'), 'grup gönderisi');
    begeniyiDegistir(metinli('Gruba özel'));
    gonderiPaylas(GonderiBilgisi(metin: 'Üyeden', grupNo: g.no));
    await yazilsin();
    await giris('yonetici');
    g = gruplar.firstWhere((x) => x.ad == 'Sınama grubu');
    bekle(g.uyeSayisi == 2 && metinli('Gruba özel').begeniSayisi == 1, 'üye/beğeni gelmedi');
    gonderiSabitlemeyiDegistir(g, metinli('Üyeden'));
    grupUyesiniCikar(g, 'ogrenci@kampus360.edu.tr', yasakla: true);
    await yazilsin();
    await giris('ogrenci');
    bekle(!gruplar.any((x) => x.ad == 'Sınama grubu'), 'çıkarılan görüyor');
    bekle(!var_('Gruba özel'), 'çıkarılan gönderiyi görüyor');
    await giris('yonetici');
    grubuKapat(gruplar.firstWhere((x) => x.ad == 'Sınama grubu'));
    await yazilsin();
  });

  await sina('onaylı grup: başvuru, onay, sahiplik devri, kapatma', () async {
    await giris('ogrenci');
    Grup g = grupOlustur(const GrupBilgisi(ad: 'Onaylı sınama', kategori: 'Spor', tur: grupOnayli));
    int no = g.no;
    await yazilsin();
    await giris('yonetici');
    bekle(grubaKatil(grupBul(no)!) == KatilmaSonucu.basvuruldu, 'başvuru');
    await yazilsin();
    await giris('ogrenci');
    g = grupBul(no)!;
    bekle(bildirimlerim.any((b) => b.kaynak?.startsWith('grupistek:$no') ?? false), 'bildirim yok');
    grupBasvurusunuSonuclandir(g, g.istekler.single.eposta, onayla: true);
    await yazilsin();
    bekle(!bildirimlerim.any((b) => b.kaynak?.startsWith('grupistek:$no') ?? false),
        'bildirim kaldı');
    grupSahipliginiDevret(g, 'yonetici@kampus360.edu.tr');
    await yazilsin();
    await giris('yonetici');
    g = grupBul(no)!;
    bekle(grupSahibiMi(g), 'sahip olmadı');
    bekle(grupUyeligi(g, 'ogrenci@kampus360.edu.tr')!.rol == grupRolModerator, 'eski sahip');
    grubuKapat(g);
    await yazilsin();
    await giris('ogrenci');
    bekle(!gruplarim().any((x) => x.no == no), 'kapanan grup görünüyor');
  });
}
