import 'package:flutter/material.dart' show Icons;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/fotograf.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';
import '../ortak/yardimcilar.dart';

// MODÜL H — MESAJLAR: birebir sohbetlerin veri modeli ve kuralları
//
// Birebir sohbet, metin ve fotoğraf mesajı, okundu bilgisi, yazıyor göstergesi, bildirim,
// engelleme, şikâyet (şikâyet kısmı sikayet_verileri.dart'ta), sınırlar ve sayfalı okuma.
//
// Kurallar (ekran karar vermez, hepsi bu dosyada):
//  • Yalnızca sohbetin katılımcıları mesajları okuyabilir ve yazabilir.
//  • Engel varsa (iki yönlü) yeni sohbet açılamaz, mesaj atılamaz; sohbet listede görünmez.
//  • "Yalnızca üniversitem" diyen kişiye başka üniversiteden biri mesaj atamaz
//    (üniversite yönetimi hesabı bu kuralın dışındadır: resmî iletişim kanalı).
//  • Mesaj uzunluğu 1000 karakter; dakikada en fazla 20 mesaj; günde en fazla 15 yeni sohbet.
//  • Fotoğraf mesajında yalnızca uygulamanın kendi seçicisinden gelen adresler kabul edilir
//    (yüklenen fotoğraf ya da örnek fotoğraf): dışarıdan bağlantı ya da dosya yolu verilemez.
//  • Mesaj bildirimi içerik taşımaz ("X sana mesaj gönderdi") ve aynı sohbetten gelenler
//    tek satırda birleşir: 10 mesaj 10 bildirim değildir.
//  • Katılımcı kimliği istemciden gelen değere değil, oturumdaki kullanıcıya bağlanır.
//
// Veritabanı bağlantısı mesaj_esitlemesi.dart dosyasındadır. Dakika ve gün sınırlarını yalnızca
// uygulama denetler; uzunluk, engel ve gizlilik sunucuda da denetlenir. Fotoğrafın kendisi
// ayrı belgede durur (ortak/fotograf.dart); onu da yalnızca sohbetin iki kişisi okuyabilir.

const int mesajEnFazlaUzunluk = 1000;
const int mesajDakikaSiniri = 20;
const int gunlukYeniSohbetSiniri = 15;
const int mesajSayfaBoyutu = 30;
const Duration yaziyorSuresi = Duration(seconds: 5);
const List<String> mesajGorselKaynaklari = ['Kamera', 'Galeri']; // eski kayıtlar
final RegExp _ornekFotograf = RegExp(r'^assets/images/kapaklar/[a-z_]+\.jpg$');

// Saat: sınırları ve "yazıyor" süresini test edebilmek için değiştirilebilir
DateTime Function() mesajSaati = DateTime.now;

class Mesaj {
  String gonderenEposta;
  final String metin;
  final DateTime zaman;
  final String? gorsel; // fotoğrafın adresi; yoksa yalnızca metin

  Mesaj({required this.gonderenEposta, required this.metin, required this.zaman, this.gorsel});
}

int _sonSohbetNo = 0;

// İki kişi arasındaki sohbet. `okunan`: kişinin okuduğu mesaj sayısı (e-posta → adet)
class Sohbet {
  int no;
  final Set<String> katilimcilar;
  final List<Mesaj> mesajlar;
  final Map<String, int> okunan;
  final Map<String, DateTime> yaziyor; // kişi → en son yazmaya başladığı an
  String? baslatan; // sohbeti açan kişi (yeni sohbet sınırı için); örnek verilerde yok
  DateTime? olusturma;

  Sohbet({
    required this.katilimcilar,
    List<Mesaj>? mesajlar,
    Map<String, int>? okunan,
    this.baslatan,
    this.olusturma,
  })  : no = kayitNo(++_sonSohbetNo),
        mesajlar = mesajlar ?? [],
        okunan = okunan ?? {},
        yaziyor = {};

  Mesaj? get sonMesaj => mesajlar.isEmpty ? null : mesajlar.last;
}

// Örnek sohbetler
List<Sohbet> sohbetler = [
  Sohbet(
    katilimcilar: {'yonetici@kampus360.edu.tr', 'ogrenci@kampus360.edu.tr'},
    mesajlar: [
      Mesaj(
        gonderenEposta: 'ogrenci@kampus360.edu.tr',
        metin: 'Merhaba, Flutter Atölyesi için bilgisayar getirmem gerekiyor mu?',
        zaman: DateTime(2026, 11, 23, 18, 4),
      ),
      Mesaj(
        gonderenEposta: 'yonetici@kampus360.edu.tr',
        metin: 'Selam Deniz! Evet, Flutter kurulu bir bilgisayar getirirsen çok iyi olur.',
        zaman: DateTime(2026, 11, 23, 18, 20),
      ),
    ],
    okunan: {'yonetici@kampus360.edu.tr': 2, 'ogrenci@kampus360.edu.tr': 1},
  ),
  Sohbet(
    katilimcilar: {'yonetici@kampus360.edu.tr', 'elif@kampus360.edu.tr'},
    mesajlar: [
      Mesaj(
        gonderenEposta: 'elif@kampus360.edu.tr',
        metin: 'Hackathon afişini bu akşam paylaşabilirim.',
        zaman: DateTime(2026, 11, 22, 21, 10),
      ),
    ],
    okunan: {'elif@kampus360.edu.tr': 1, 'yonetici@kampus360.edu.tr': 0},
  ),
];

Kullanici? _kisi(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k;
  }
  return null;
}

Sohbet? sohbetBul(int no) {
  for (Sohbet s in sohbetler) {
    if (s.no == no) return s;
  }
  return null;
}

// Sohbetteki diğer kişi (hesap silinmişse null)
Kullanici? sohbetKarsiTaraf(Sohbet sohbet, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  for (String eposta in sohbet.katilimcilar) {
    if (eposta != kullanici?.eposta) return _kisi(eposta);
  }
  return null;
}

// ---------------- İZİNLER ----------------

// Bu iki kişi birbirine mesaj atabilir mi? (engel, gizlilik)
// Reddin nedeni açıklanmaz: kimin kimi engellediği ya da gizlendiği sızmasın.
bool mesajGonderilebilirMi(Kullanici yapan, Kullanici karsi) {
  if (yapan.eposta == karsi.eposta) return false;
  if (engelVarMi(yapan.eposta, karsi.eposta)) return false;
  // Üniversite yönetimi hesabı resmî kanal: gizlilik tercihi onu bağlamaz
  if (yapan.rol == rolAdmin || karsi.rol == rolAdmin) return true;
  return profiliGorebilirMi(yapan, karsi);
}

// Kullanıcının sohbetleri: mesajı olanlar, en son yazışan en üstte; engelliler görünmez
List<Sohbet> sohbetlerim([Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return [];
  String eposta = kullanici.eposta;
  List<Sohbet> liste = sohbetler.where((s) {
    if (!s.katilimcilar.contains(eposta) || s.mesajlar.isEmpty) return false;
    Kullanici? karsi = sohbetKarsiTaraf(s, kullanici);
    return karsi == null || !engelVarMi(eposta, karsi.eposta);
  }).toList();
  liste.sort((a, b) => b.sonMesaj!.zaman.compareTo(a.sonMesaj!.zaman));
  return liste;
}

int okunmamisMesajSayisi(Sohbet sohbet, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return 0;
  int okunan = sohbet.okunan[kullanici.eposta] ?? 0;
  int gelen = 0;
  for (int i = okunan; i < sohbet.mesajlar.length; i++) {
    if (sohbet.mesajlar[i].gonderenEposta != kullanici.eposta) gelen++;
  }
  return gelen;
}

// Alt menüdeki Mesajlar rozeti: okunmamış mesajı olan sohbet sayısı
int okunmamisSohbetSayisi([Kullanici? kullanici]) =>
    sohbetlerim(kullanici).where((s) => okunmamisMesajSayisi(s, kullanici) > 0).length;

void sohbetiOkunduSay(Sohbet sohbet, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null || !sohbet.katilimcilar.contains(kullanici.eposta)) return;
  sohbet.okunan[kullanici.eposta] = sohbet.mesajlar.length;
  // Bu sohbetin bildirimi de okunmuş olur
  String anahtar = _bildirimAnahtari(sohbet);
  for (Bildirim b in bildirimler) {
    if (b.kaynak == anahtar && (b.alicilar?.contains(kullanici.eposta) ?? false)) {
      b.okundu = true;
    }
  }
}

// Mesaj atılabilecek kişiler: kendisi, engelli olduklar ve mesaj kabul etmeyenler hariç
List<Kullanici> mesajAtilabilecekler([Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null) return [];
  Kullanici ben = kullanici;
  return kullanicilar.where((k) => mesajGonderilebilirMi(ben, k)).toList();
}

// ---------------- SOHBET AÇMA ----------------

int _yeniSohbetSayisi(String eposta) {
  DateTime sinir = mesajSaati().subtract(const Duration(hours: 24));
  return sohbetler
      .where((s) => s.baslatan == eposta && s.olusturma != null && s.olusturma!.isAfter(sinir))
      .length;
}

// Varsa mevcut sohbeti, yoksa yeni (boş) sohbeti döndürür
Sohbet sohbetBaslat(Kullanici karsi, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yapan == null) throw const YetkiHatasi('Mesaj göndermek için giriş yapmalısın');
  if (karsi.eposta == yapan.eposta) throw const YetkiHatasi('Kendine mesaj gönderemezsin');
  if (_kisi(karsi.eposta) == null) throw const YetkiHatasi('Bu kişi bulunamadı');
  if (!mesajGonderilebilirMi(yapan, karsi)) {
    throw const YetkiHatasi('Bu kişiye mesaj gönderemezsin');
  }
  for (Sohbet sohbet in sohbetler) {
    if (sohbet.katilimcilar.length == 2 &&
        sohbet.katilimcilar.contains(yapan.eposta) &&
        sohbet.katilimcilar.contains(karsi.eposta)) {
      return sohbet;
    }
  }
  if (_yeniSohbetSayisi(yapan.eposta) >= gunlukYeniSohbetSiniri) {
    throw const YetkiHatasi(
      'Bugün çok fazla yeni sohbet başlattın ($gunlukYeniSohbetSiniri). Yarın devam edebilirsin',
    );
  }
  Sohbet yeni = Sohbet(
    katilimcilar: {yapan.eposta, karsi.eposta},
    baslatan: yapan.eposta,
    olusturma: mesajSaati(),
  );
  sohbetler.add(yeni);
  return yeni;
}

// ---------------- MESAJ GÖNDERME ----------------

int _sonDakikadakiMesajSayisi(String eposta) {
  DateTime sinir = mesajSaati().subtract(const Duration(minutes: 1));
  int adet = 0;
  for (Sohbet s in sohbetler) {
    for (Mesaj m in s.mesajlar) {
      if (m.gonderenEposta == eposta && m.zaman.isAfter(sinir)) adet++;
    }
  }
  return adet;
}

String _bildirimAnahtari(Sohbet sohbet) => 'mesaj:${sohbet.no}';

// Yalnızca sohbetin katılımcısı yazabilir. Metin ya da fotoğraf (ya da ikisi) olmalı.
Mesaj mesajGonder(Sohbet sohbet, String metin, {Kullanici? yapan, String? gorsel}) {
  yapan ??= aktifKullanici;
  if (yapan == null || !sohbet.katilimcilar.contains(yapan.eposta)) {
    throw const YetkiHatasi('Bu sohbete mesaj gönderemezsin');
  }
  Kullanici? karsi = sohbetKarsiTaraf(sohbet, yapan);
  if (karsi == null || !mesajGonderilebilirMi(yapan, karsi)) {
    throw const YetkiHatasi('Bu sohbete mesaj gönderemezsin');
  }
  String temiz = metin.trim();
  if (gorsel != null &&
      !mesajGorselKaynaklari.contains(gorsel) &&
      !yuklenenFotografMi(gorsel) &&
      !_ornekFotograf.hasMatch(gorsel)) {
    throw const YetkiHatasi('Geçersiz fotoğraf kaynağı');
  }
  if (temiz.isEmpty && gorsel == null) throw const YetkiHatasi('Boş mesaj gönderilemez');
  if (temiz.length > mesajEnFazlaUzunluk) {
    throw const YetkiHatasi('Mesaj en fazla $mesajEnFazlaUzunluk karakter olabilir');
  }
  if (_sonDakikadakiMesajSayisi(yapan.eposta) >= mesajDakikaSiniri) {
    throw const YetkiHatasi('Çok hızlı mesaj gönderiyorsun. Birkaç saniye bekle');
  }

  Mesaj mesaj = Mesaj(
    gonderenEposta: yapan.eposta,
    metin: temiz,
    zaman: mesajSaati(),
    gorsel: gorsel,
  );
  sohbet.mesajlar.add(mesaj);
  sohbet.okunan[yapan.eposta] = sohbet.mesajlar.length; // kendi mesajı okunmuş sayılır
  sohbet.yaziyor.remove(yapan.eposta); // mesaj gidince "yazıyor" biter
  _mesajBildirimi(sohbet, yapan, karsi);
  return mesaj;
}

// Alıcıya içeriksiz, sohbet başına tek bir bildirim: sayı güncellenir, yenisi eklenmez
void _mesajBildirimi(Sohbet sohbet, Kullanici gonderen, Kullanici alici) {
  if (!bildirimTercihiAcikMi(alici, olayMesaj)) return;
  String anahtar = _bildirimAnahtari(sohbet);
  int adet = okunmamisMesajSayisi(sohbet, alici);
  String aciklama = adet <= 1
      ? '${gonderen.adSoyad} sana mesaj gönderdi'
      : '${gonderen.adSoyad} sana $adet mesaj gönderdi';
  for (Bildirim b in bildirimler) {
    if (b.kaynak == anahtar && !b.okundu && (b.alicilar?.contains(alici.eposta) ?? false)) {
      b.aciklama = aciklama;
      b.zaman = 'şimdi';
      if (b.an != null) b.an = mesajSaati();
      return;
    }
  }
  bildirimler.insert(
    0,
    Bildirim(
      baslik: 'Yeni mesaj',
      aciklama: aciklama,
      zaman: 'şimdi',
      ikon: Icons.chat_bubble_outline,
      tur: 'genel',
      alicilar: {alici.eposta},
      kaynak: anahtar,
      olay: olayMesaj,
    ),
  );
}

// ---------------- OKUMA ----------------

class MesajSayfasi {
  final List<Mesaj> mesajlar; // eskiden yeniye
  final bool dahaVar; // daha eski mesaj var mı

  const MesajSayfasi(this.mesajlar, this.dahaVar);
}

// Sohbetin son `adet` mesajı. Yalnızca katılımcı okuyabilir. Eski mesajlar için `adet`
// sayfa sayfa artırılır (Firebase'de startAfter ile bir sonraki sayfa çekilir).
MesajSayfasi mesajSayfasi(Sohbet sohbet, {Kullanici? izleyen, int adet = mesajSayfaBoyutu}) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null || !sohbet.katilimcilar.contains(kisi.eposta)) {
    throw const YetkiHatasi('Bu sohbeti görüntüleyemezsin');
  }
  int toplam = sohbet.mesajlar.length;
  int bas = toplam > adet ? toplam - adet : 0;
  return MesajSayfasi(List.unmodifiable(sohbet.mesajlar.sublist(bas)), bas > 0);
}

// Gönderenin kendi mesajı, karşı taraf sohbeti açıp okuduysa "okundu" olur
bool mesajOkunduMu(Sohbet sohbet, Mesaj mesaj, {Kullanici? izleyen}) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null || mesaj.gonderenEposta != kisi.eposta) return false;
  int sira = sohbet.mesajlar.indexOf(mesaj);
  if (sira < 0) return false;
  for (String eposta in sohbet.katilimcilar) {
    if (eposta != kisi.eposta) return (sohbet.okunan[eposta] ?? 0) > sira;
  }
  return false;
}

// ---------------- YAZIYOR GÖSTERGESİ ----------------

void yaziyorBildir(Sohbet sohbet, {Kullanici? yapan}) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null || !sohbet.katilimcilar.contains(kisi.eposta)) return;
  sohbet.yaziyor[kisi.eposta] = mesajSaati();
}

void yaziyorBitti(Sohbet sohbet, {Kullanici? yapan}) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi != null) sohbet.yaziyor.remove(kisi.eposta);
}

// Karşı taraf şu an yazıyor mu? Süresi dolan ya da engelli kişi için hep hayır.
bool karsiTarafYaziyorMu(Sohbet sohbet, {Kullanici? izleyen}) {
  Kullanici? kisi = izleyen ?? aktifKullanici;
  if (kisi == null || !sohbet.katilimcilar.contains(kisi.eposta)) return false;
  Kullanici? karsi = sohbetKarsiTaraf(sohbet, kisi);
  if (karsi == null || engelVarMi(kisi.eposta, karsi.eposta)) return false;
  DateTime? an = sohbet.yaziyor[karsi.eposta];
  return an != null && mesajSaati().difference(an) < yaziyorSuresi;
}

// ---------------- GÖSTERİM ----------------

// Listede görünen zaman: bugünse saat, değilse "23 Kasım"
String mesajZamani(DateTime zaman) {
  DateTime simdi = mesajSaati();
  return ayniGunMu(zaman, simdi) ? saatYazisi(zaman) : '${zaman.day} ${aylar[zaman.month - 1]}';
}

bool ayniGunMu(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

// Sohbetteki gün ayracı: "Bugün", "Dün", "23 Kasım"; başka yıldaysa "23 Kasım 2025"
String mesajGunu(DateTime zaman) {
  DateTime simdi = mesajSaati();
  if (ayniGunMu(zaman, simdi)) return 'Bugün';
  if (ayniGunMu(zaman, DateTime(simdi.year, simdi.month, simdi.day - 1))) return 'Dün';
  return zaman.year == simdi.year ? '${zaman.day} ${aylar[zaman.month - 1]}' : tarihYazisi(zaman);
}

// Sohbet satırında ve şikâyette görünen kısa özet (fotoğraf mesajı metinsiz olabilir)
String mesajOnizlemesi(Mesaj mesaj) {
  if (mesaj.metin.isNotEmpty) return mesaj.metin;
  return mesaj.gorsel != null ? 'Fotoğraf' : '';
}

// ---------------- E-POSTA DEĞİŞİNCE ----------------

// Profilde e-posta değişince sohbetler, mesajlar ve okunma/yazma kayıtları yeni adrese taşınır
void mesajEpostasiniTasi(String eski, String yeni) {
  for (Sohbet s in sohbetler) {
    if (s.katilimcilar.remove(eski)) s.katilimcilar.add(yeni);
    for (Mesaj m in s.mesajlar) {
      if (m.gonderenEposta == eski) m.gonderenEposta = yeni;
    }
    int? okunan = s.okunan.remove(eski);
    if (okunan != null) s.okunan[yeni] = okunan;
    DateTime? an = s.yaziyor.remove(eski);
    if (an != null) s.yaziyor[yeni] = an;
    if (s.baslatan == eski) s.baslatan = yeni;
  }
}
