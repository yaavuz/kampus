// MODÜL K — Kişileri keşfet ve eşleş
//
// Keşfet → Kişiler: öğrenciler birbirini üniversite, bölüm, fakülte, sınıf, ilgi alanı ve
// ortak topluluklara göre keşfeder, birbirini beğenir ya da geçer. İki taraf da birbirini
// beğenirse eşleşme oluşur. Amaç arkadaşlık, birlikte ders çalışma ve sosyal çevre edinmek.
//
// Kurallar (hepsi bu dosyadaki fonksiyonlarda; ekran karar vermez):
//  • Kendini beğenemezsin. Aynı iki kişi arasında en fazla BİR aktif eşleşme olur.
//  • Engel varsa (iki yönlü) beğenemez, eşleşemez; var olan eşleşme listede görünmez.
//  • Keşfedilebilirliği kapatan kişi listelerde çıkmaz ve beğenilemez.
//  • Yalnızca üniversitesini doğrulamış öğrenciler keşfeder ve keşfedilir.
//  • Kimin kimi beğendiği ASLA gösterilmez; yalnızca karşılıklı olunca eşleşme görünür.
//  • Aday kartında yalnızca başkasına gösterilebilen alanlar vardır (e-posta, telefon,
//    öğrenci no yok); akademik bilgiyi gizleyenin bölümü/fakültesi filtre ve puanda da yok sayılır.
//  • Günlük beğeni sınırı vardır (spam ve toplu beğeni koruması).
//  • beğenme ve eşleşme oluşturma tekrar çağrılsa da ikinci eşleşme ve ikinci bildirim üretmez.
// Not: Henüz sunucu (Firebase) yok. Firebase bağlanınca bu işlemler tek bir transaction
// içinde çalışan Cloud Function olacak: eslesmeler/{kucukUid_buyukUid} belge kimliği çifti
// tekilleştirir, tepkiler/{kim_kime} aynı kişinin aynı kişiye ikinci tepkisini engeller.

import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';

const String tepkiBegen = 'begen';
const String tepkiGec = 'gec';
const int gunlukBegeniSiniri = 50;

// Saat: testlerde ileri alınabilsin diye değiştirilebilir
DateTime Function() eslesmeSaati = DateTime.now;

// ---------------- MODELLER ----------------

// Birinin başkası hakkındaki kararı (kişi başına en çok bir kayıt)
class Tepki {
  final String kimEposta;
  final String kimeEposta;
  final String tur; // tepkiBegen veya tepkiGec
  final DateTime zaman;

  const Tepki({
    required this.kimEposta,
    required this.kimeEposta,
    required this.tur,
    required this.zaman,
  });
}

class Eslesme {
  final int no;
  // Çift her zaman sıralı tutulur (birinci < ikinci): aynı çift iki kez oluşmaz
  final String birinciEposta;
  final String ikinciEposta;
  final DateTime zaman;
  bool aktif;
  DateTime? bitis;

  Eslesme({
    required this.no,
    required this.birinciEposta,
    required this.ikinciEposta,
    required this.zaman,
    this.aktif = true,
    this.bitis,
  });

  bool kimin(String eposta) => birinciEposta == eposta || ikinciEposta == eposta;
  String digeri(String eposta) => birinciEposta == eposta ? ikinciEposta : birinciEposta;
}

class EslesmeSonucu {
  final bool eslesti; // bu işlemle (ya da önceden) aktif eşleşme var
  final Eslesme? eslesme;

  const EslesmeSonucu(this.eslesti, this.eslesme);
}

// Ekranda bir aday: yalnızca başkasına gösterilebilen alanlar.
// `eposta` yalnızca eylem (beğen/geç/profil) anahtarıdır, ekranda gösterilmez.
class Aday {
  final String eposta;
  final String adSoyad;
  final String? fotograf;
  final Universite? universite;
  final String fakulte; // akademik bilgiyi gizleyende boş
  final String bolum;
  final String sinif;
  final String biyografi;
  final List<String> ilgiAlanlari;
  final List<String> ortakIlgiAlanlari;
  final List<String> ortakTopluluklar; // ortak üye olunan kulüplerin adları
  final int uyum; // sıralama puanı (açıklanabilir, aşağıda)

  const Aday({
    required this.eposta,
    required this.adSoyad,
    required this.fotograf,
    required this.universite,
    required this.fakulte,
    required this.bolum,
    required this.sinif,
    required this.biyografi,
    required this.ilgiAlanlari,
    required this.ortakIlgiAlanlari,
    required this.ortakTopluluklar,
    required this.uyum,
  });
}

// Keşfet filtreleri. Boş alan: o ölçüt yok.
class KesfetFiltresi {
  final bool sadeceUniversitem; // true: yalnızca kendi üniversitemdekiler
  final String sinif;
  final String ilgiAlani;
  final String bolumMetni; // bölüm ya da fakülte adında geçen metin
  final bool sadeceOrtakTopluluk;

  const KesfetFiltresi({
    this.sadeceUniversitem = true,
    this.sinif = '',
    this.ilgiAlani = '',
    this.bolumMetni = '',
    this.sadeceOrtakTopluluk = false,
  });

  // Varsayılandan farklı kaç ölçüt seçili ("Filtrele (2)" rozeti için)
  int get etkinSayi =>
      (sadeceUniversitem ? 0 : 1) +
      (sinif.isEmpty ? 0 : 1) +
      (ilgiAlani.isEmpty ? 0 : 1) +
      (bolumMetni.trim().isEmpty ? 0 : 1) +
      (sadeceOrtakTopluluk ? 1 : 0);
}

// ---------------- VERİ ----------------

// Örnek: Mert, Deniz'i beğenmiş. Deniz de Mert'i beğenirse eşleşirler.
// (Kimse kimin kimi beğendiğini göremez; yalnızca eşleşme görünür.)
List<Tepki> tepkiler = [
  Tepki(
    kimEposta: 'yonetici@kampus360.edu.tr',
    kimeEposta: 'ogrenci@kampus360.edu.tr',
    tur: tepkiBegen,
    zaman: DateTime(2026, 11, 20),
  ),
];

List<Eslesme> eslesmeler = [];
int _sonEslesmeNo = 0;

// Veritabanı bağlıyken karşı tarafın beğenisi bu cihazda bilinmez; eşleşme sunucuya sorulur
Future<void> Function(Kullanici ben, String hedefEposta)? eslesmeDenemesi;

// ---------------- YARDIMCILAR ----------------

Kullanici _girisGerekli(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

Kullanici? _kisiBul(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k;
  }
  return null;
}

Tepki? _tepki(String kim, String kime) {
  for (Tepki t in tepkiler) {
    if (t.kimEposta == kim && t.kimeEposta == kime) return t;
  }
  return null;
}

(String, String) _cift(String a, String b) => a.compareTo(b) <= 0 ? (a, b) : (b, a);

// İki kişi arasındaki AKTİF eşleşme (engel varsa yok sayılır)
Eslesme? aktifEslesme(String a, String b) {
  if (engelVarMi(a, b)) return null;
  var (k, b2) = _cift(a, b);
  for (Eslesme e in eslesmeler) {
    if (e.aktif && e.birinciEposta == k && e.ikinciEposta == b2) return e;
  }
  return null;
}

// Eşleşebilir mi? Hem eylemi yapan hem hedef için ortak ön koşullar.
// Hedefle ilgili HER red aynı genel mesajı verir: kimin kapalı/engelli olduğu sızmasın.
Kullanici _eslesilebilirHedef(Kullanici kisi, String hedefEposta) {
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabı eşleşmeye katılamaz.');
  }
  if (!universiteDogrulandiMi(kisi)) {
    throw const YetkiHatasi('Kişileri keşfetmek için önce üniversiteni doğrulamalısın.');
  }
  if (kisi.eposta == hedefEposta) throw const YetkiHatasi('Kendini beğenemezsin.');
  Kullanici? hedef = _kisiBul(hedefEposta);
  if (hedef == null ||
      hedef.rol == rolAdmin ||
      !hedef.kesfedilebilir ||
      !universiteDogrulandiMi(hedef) ||
      engelVarMi(kisi.eposta, hedefEposta) ||
      !profiliGorebilirMi(kisi, hedef)) {
    throw const YetkiHatasi('Bu kişi şu an keşfedilemiyor.');
  }
  return hedef;
}

int _bugunBegeniSayisi(String eposta) {
  DateTime sinir = eslesmeSaati().subtract(const Duration(hours: 24));
  return tepkiler
      .where((t) => t.kimEposta == eposta && t.tur == tepkiBegen && t.zaman.isAfter(sinir))
      .length;
}

void _tepkiKaydet(String kim, String kime, String tur) {
  tepkiler.removeWhere((t) => t.kimEposta == kim && t.kimeEposta == kime);
  tepkiler.add(Tepki(kimEposta: kim, kimeEposta: kime, tur: tur, zaman: eslesmeSaati()));
}

// ---------------- EŞLEŞME ----------------

// Beğen. Karşı taraf da seni beğenmişse eşleşme oluşur. Tekrar çağrılması güvenlidir:
// ikinci eşleşme, ikinci bildirim ya da ikinci beğeni kaydı üretmez.
EslesmeSonucu begen(String hedefEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  Kullanici hedef = _eslesilebilirHedef(kisi, hedefEposta);

  Eslesme? mevcut = aktifEslesme(kisi.eposta, hedef.eposta);
  if (mevcut != null) return EslesmeSonucu(true, mevcut);

  // Yeni bir beğeni için günlük sınır (zaten beğenilmişse yeniden sayılmaz)
  bool zatenBegenmis = _tepki(kisi.eposta, hedef.eposta)?.tur == tepkiBegen;
  if (!zatenBegenmis && _bugunBegeniSayisi(kisi.eposta) >= gunlukBegeniSiniri) {
    throw const YetkiHatasi(
      'Bugünlük beğeni sınırına ulaştın ($gunlukBegeniSiniri). Yarın devam edebilirsin.',
    );
  }

  // Aşağısı tek parça: ya beğeni + (varsa) eşleşme + bildirimler birlikte olur ya da hiçbiri
  if (!zatenBegenmis) _tepkiKaydet(kisi.eposta, hedef.eposta, tepkiBegen);
  if (_tepki(hedef.eposta, kisi.eposta)?.tur == tepkiBegen) {
    Eslesme yeni = _eslesmeOlustur(kisi, hedef);
    return EslesmeSonucu(true, yeni);
  }
  eslesmeDenemesi?.call(kisi, hedef.eposta);
  return const EslesmeSonucu(false, null);
}

Eslesme _eslesmeOlustur(Kullanici a, Kullanici b) {
  var (k, i) = _cift(a.eposta, b.eposta);
  _sonEslesmeNo++;
  Eslesme yeni =
      Eslesme(no: kayitNo(_sonEslesmeNo), birinciEposta: k, ikinciEposta: i, zaman: eslesmeSaati());
  eslesmeler.add(yeni);
  // Bildirim yalnızca eşleşme İLK oluşurken, iki tarafa birer kez gider
  for ((Kullanici, Kullanici) cift in [(a, b), (b, a)]) {
    if (!bildirimTercihiAcikMi(cift.$1, olayEslesme)) continue;
    bildirimler.insert(
      0,
      Bildirim(
        baslik: 'Yeni eşleşme',
        aciklama: '${cift.$2.adSoyad} ile eşleştin. Merhaba demek için profiline bakabilirsin.',
        zaman: 'şimdi',
        ikon: Icons.favorite_border,
        tur: 'genel',
        alicilar: {cift.$1.eposta},
        olay: olayEslesme,
      ),
    );
  }
  return yeni;
}

// Geç: bu kişi bir daha önerilmez (istersen "Geçtiklerimi yeniden göster" ile sıfırlanır)
void gec(String hedefEposta, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  Kullanici hedef = _eslesilebilirHedef(kisi, hedefEposta);
  if (aktifEslesme(kisi.eposta, hedef.eposta) != null) {
    throw const YetkiHatasi('Bu kişiyle zaten eşleştin. Önce eşleşmeyi sonlandırabilirsin.');
  }
  _tepkiKaydet(kisi.eposta, hedef.eposta, tepkiGec);
}

// Geçtiğim kimse var mı? (ekran ham tepki listesini okumasın; kimin kimi beğendiği ona hiç açılmaz)
bool gecilenVarMi([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  return kisi != null && tepkiler.any((t) => t.kimEposta == kisi.eposta && t.tur == tepkiGec);
}

void gecilenleriSifirla({Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  tepkiler.removeWhere((t) => t.kimEposta == kisi.eposta && t.tur == tepkiGec);
}

// Eşleşmeyi sonlandırır; iki tarafın beğenisi de silinir (yeniden eşleşmek için ikisi de
// yeniden beğenmeli). Yalnızca eşleşmenin taraflarından biri yapabilir.
void eslesmeyiSonlandir(int eslesmeNo, {Kullanici? yapan}) {
  Kullanici kisi = _girisGerekli(yapan);
  Eslesme? e = eslesmeler.where((x) => x.no == eslesmeNo && x.aktif).firstOrNull;
  if (e == null || !e.kimin(kisi.eposta)) throw const YetkiHatasi('Eşleşme bulunamadı.');
  e.aktif = false;
  e.bitis = eslesmeSaati();
  tepkiler.removeWhere(
    (t) =>
        (t.kimEposta == e.birinciEposta && t.kimeEposta == e.ikinciEposta) ||
        (t.kimEposta == e.ikinciEposta && t.kimeEposta == e.birinciEposta),
  );
}

class EslesmeOzeti {
  final Eslesme eslesme;
  final Kullanici kisi; // eşleşilen kişi (ekranlar yalnızca ad ve fotoğrafını kullanır)

  const EslesmeOzeti(this.eslesme, this.kisi);
}

// Benim aktif eşleşmelerim (en yeni başta); engel varsa görünmez
List<EslesmeOzeti> eslesmelerim([Kullanici? kullanici]) {
  Kullanici? kisi = kullanici ?? aktifKullanici;
  if (kisi == null) return [];
  List<EslesmeOzeti> liste = [];
  for (Eslesme e in eslesmeler) {
    if (!e.aktif || !e.kimin(kisi.eposta)) continue;
    Kullanici? diger = _kisiBul(e.digeri(kisi.eposta));
    if (diger == null || engelVarMi(kisi.eposta, diger.eposta)) continue;
    liste.add(EslesmeOzeti(e, diger));
  }
  liste.sort((a, b) => b.eslesme.zaman.compareTo(a.eslesme.zaman));
  return liste;
}

// ---------------- KEŞFET ----------------

List<String> _ortakKulupler(Kullanici a, Kullanici b) => [
      for (Kulup kulup in kulupler)
        if (kulupUyesiMi(kulup, a) && kulupUyesiMi(kulup, b)) kulup.ad,
    ];

bool _icerir(String metin, String aranan) =>
    metin.toLowerCase().contains(aranan.trim().toLowerCase());

// Sana önerilenler, uyum puanına göre. Puan açıklanabilirdir:
//   ortak ilgi alanı +3 (her biri) · ortak topluluk +4 (her biri) · aynı bölüm +5
//   aynı fakülte +2 · aynı sınıf +1 · aynı üniversite +2
// Akademik bilgisini gizleyen kişinin bölümü/fakültesi/sınıfı ne puana ne filtreye girer.
List<Aday> adaylar({KesfetFiltresi filtre = const KesfetFiltresi(), Kullanici? izleyen}) {
  Kullanici ben = _girisGerekli(izleyen);
  if (ben.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabı kişileri keşfedemez.');
  }
  Universite? benimUni = kullaniciUniversitesi(ben);
  if (benimUni == null) {
    throw const YetkiHatasi('Kişileri keşfetmek için önce üniversiteni doğrulamalısın.');
  }

  List<Aday> liste = [];
  for (Kullanici k in kullanicilar) {
    if (k.eposta == ben.eposta || k.rol == rolAdmin || !k.kesfedilebilir) continue;
    Universite? uni = kullaniciUniversitesi(k);
    if (uni == null) continue;
    if (engelVarMi(ben.eposta, k.eposta) || !profiliGorebilirMi(ben, k)) continue;
    if (filtre.sadeceUniversitem && uni.id != benimUni.id) continue;
    // Karar verdiğim ya da eşleştiğim kişiler tekrar önerilmez
    if (_tepki(ben.eposta, k.eposta) != null || aktifEslesme(ben.eposta, k.eposta) != null) {
      continue;
    }

    bool akademik = k.akademikBilgiGoster;
    String fakulte = akademik ? k.fakulte : '';
    String bolum = akademik ? k.bolum : '';
    String sinif = akademik ? k.sinif : '';

    List<String> ortakIlgi = [
      for (String alan in k.ilgiAlanlari)
        if (ben.ilgiAlanlari.contains(alan)) alan,
    ];
    List<String> ortakTopluluk = _ortakKulupler(ben, k);

    if (filtre.sinif.isNotEmpty && sinif != filtre.sinif) continue;
    if (filtre.ilgiAlani.isNotEmpty && !k.ilgiAlanlari.contains(filtre.ilgiAlani)) continue;
    if (filtre.bolumMetni.trim().isNotEmpty &&
        !_icerir(bolum, filtre.bolumMetni) &&
        !_icerir(fakulte, filtre.bolumMetni)) {
      continue;
    }
    if (filtre.sadeceOrtakTopluluk && ortakTopluluk.isEmpty) continue;

    int uyum = 3 * ortakIlgi.length + 4 * ortakTopluluk.length;
    if (bolum.isNotEmpty && bolum == (ben.bolum.isEmpty ? '?' : ben.bolum)) uyum += 5;
    if (fakulte.isNotEmpty && fakulte == (ben.fakulte.isEmpty ? '?' : ben.fakulte)) uyum += 2;
    if (sinif.isNotEmpty && sinif == (ben.sinif.isEmpty ? '?' : ben.sinif)) uyum += 1;
    if (uni.id == benimUni.id) uyum += 2;

    liste.add(
      Aday(
        eposta: k.eposta,
        adSoyad: k.adSoyad,
        fotograf: k.fotograf,
        universite: uni,
        fakulte: fakulte,
        bolum: bolum,
        sinif: sinif,
        biyografi: k.biyografi,
        ilgiAlanlari: List.of(k.ilgiAlanlari),
        ortakIlgiAlanlari: ortakIlgi,
        ortakTopluluklar: ortakTopluluk,
        uyum: uyum,
      ),
    );
  }
  liste.sort((a, b) {
    int fark = b.uyum.compareTo(a.uyum);
    return fark != 0 ? fark : a.adSoyad.compareTo(b.adSoyad);
  });
  return liste;
}

// Profilde e-posta değişince tepkiler ve eşleşmeler yeni adrese taşınır
void eslesmeEpostasiniTasi(String eski, String yeni) {
  String degistir(String e) => e == eski ? yeni : e;
  List<Tepki> yeniTepkiler = [
    for (Tepki t in tepkiler)
      Tepki(
        kimEposta: degistir(t.kimEposta),
        kimeEposta: degistir(t.kimeEposta),
        tur: t.tur,
        zaman: t.zaman,
      ),
  ];
  tepkiler
    ..clear()
    ..addAll(yeniTepkiler);
  List<Eslesme> yeniEslesmeler = [];
  for (Eslesme e in eslesmeler) {
    if (!e.kimin(eski)) {
      yeniEslesmeler.add(e);
      continue;
    }
    var (k, i) = _cift(degistir(e.birinciEposta), degistir(e.ikinciEposta));
    yeniEslesmeler.add(
      Eslesme(
        no: e.no,
        birinciEposta: k,
        ikinciEposta: i,
        zaman: e.zaman,
        aktif: e.aktif,
        bitis: e.bitis,
      ),
    );
  }
  eslesmeler
    ..clear()
    ..addAll(yeniEslesmeler);
}
