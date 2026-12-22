import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'etkinlik_verileri.dart';
import 'etkinlik_yonetimi.dart';

// ETKİNLİK SİSTEMİ — katılım, yedek liste, katılımcılar, paylaşım ve hatırlatma kuralları
// ("sunucu" tarafı). Ekranlar yalnızca bu fonksiyonları çağırır.
//
// Firebase'e geçerken:
//  • etkinlikler/{id}/katilimcilar/{uid} belgesi + etkinlikler/{id}.katilimciSayisi sayacı
//    BİR TRANSACTION içinde birlikte yazılır; kontenjan kontrolü transaction içinde okunur,
//    böylece eş zamanlı iki katılım kontenjanı aşamaz. Burada her fonksiyon tek adımda
//    (kontrol + sayaç + kayıt) çalışır, aynı garantiyi verir.
//  • Hatırlatma, Cloud Scheduler ile her 15 dakikada tetiklenen bir Cloud Function'dır.

const List<Duration> hatirlatmaPencereleri = [Duration(hours: 1), Duration(hours: 24)];
const int enFazlaGorunenKatilimci = 8;

Kullanici _giris(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

void _bildirimEkle(String eposta, String baslik, String aciklama, IconData ikon, {String? olay}) {
  bildirimler.insert(
    0,
    Bildirim(
      baslik: baslik,
      aciklama: aciklama,
      zaman: 'şimdi',
      ikon: ikon,
      tur: 'katilim',
      alicilar: {eposta},
      olay: olay,
    ),
  );
}

// ---------------- KATILIM ----------------

// "Katılacağım": görünürlük, katılıma açıklık ve tekrar kontrolü burada yapılır.
// Kontenjan doluysa kişi yedek listeye, onaylı etkinlikte onay bekleyenlere yazılır.
Katilim etkinligeKatil(
  Etkinlik etkinlik, {
  String? adSoyad,
  String? ogrenciNo,
  String? telefon,
  Kullanici? yapan,
}) {
  Kullanici kisi = _giris(yapan);
  if (!etkinlikGorunurMu(etkinlik, kisi)) throw const YetkiHatasi('Bu etkinliğe ulaşamıyorsun.');
  if (!katilimaAcikMi(etkinlik)) {
    throw const YetkiHatasi('Bu etkinliğe şu an katılım bildirilemiyor');
  }
  if (katilimVarMi(etkinlik, kisi.eposta)) {
    throw const YetkiHatasi('Bu etkinliğe zaten katılım bildirdin');
  }
  Katilim katilim = katilimOlustur(
    etkinlik,
    (adSoyad ?? kisi.adSoyad).trim(),
    (ogrenciNo ?? kisi.ogrenciNo).trim(),
    (telefon ?? kisi.telefon).trim(),
    kisi.eposta,
  );
  katilimlar.add(katilim);
  switch (katilim.durum) {
    case durumKatilimOnayBekliyor:
      _bildirimEkle(kisi.eposta, 'Katılım başvurun alındı', '${etkinlik.ad} · onay bekleniyor',
          Icons.hourglass_top);
    case durumKatiliyor:
      _bildirimEkle(kisi.eposta, 'Katılımın onaylandı',
          '${etkinlik.ad} · ${tarihYazisi(etkinlik.tarih)}', Icons.event_available);
    default:
      _bildirimEkle(kisi.eposta, 'Yedek listeye alındın',
          '${etkinlik.ad} · sıran: ${katilim.yedekSirasi}', Icons.groups);
  }
  return katilim;
}

// Katılımdan vazgeçme. Yer açılırsa yedek listenin başındaki kişi otomatik katılımcı olur.
void katilimdanVazgec(Etkinlik etkinlik, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  Katilim? katilim = katilimBul(etkinlik, kisi.eposta);
  if (katilim == null) throw const YetkiHatasi('Bu etkinlikte katılım kaydın yok');
  if (etkinlik.iptalEdildi || !yaklasanMi(etkinlik, bugun)) {
    throw const YetkiHatasi('Bu etkinlikten artık vazgeçilemez');
  }
  if (katilim.durum == durumKatilimRet) {
    throw const YetkiHatasi('Reddedilen başvuru geri alınamaz');
  }
  if (katilim.geldi) throw const YetkiHatasi('Girişin yapıldı, vazgeçemezsin');
  bool yerAcildi = katilim.durum == durumKatiliyor;
  katilimlar.remove(katilim);
  if (yerAcildi) etkinlik.katilimciSayisi--;
  yedekListeyiIlerlet(etkinlik);
}

// Boş yer varsa yedek listeyi sırayla katılımcıya çevirir ve kalan sıraları yeniler
void yedekListeyiIlerlet(Etkinlik etkinlik) {
  List<Katilim> yedekler = [
    for (Katilim k in katilimlar)
      if (k.etkinlik == etkinlik && k.durum == durumYedek) k,
  ]..sort((a, b) => a.yedekSirasi.compareTo(b.yedekSirasi));
  for (Katilim k in List.of(yedekler)) {
    if (kontenjanDoluMu(etkinlik)) break;
    k
      ..durum = durumKatiliyor
      ..yedekSirasi = 0;
    etkinlik.katilimciSayisi++;
    yedekler.remove(k);
    _bildirimEkle(k.eposta, 'Yedek listeden katılımcı oldun', etkinlik.ad, Icons.event_available);
  }
  for (int i = 0; i < yedekler.length; i++) {
    yedekler[i].yedekSirasi = i + 1;
  }
}

// ---------------- KATILIMCILAR ----------------

class EtkinlikKatilimcilari {
  final List<String> adlar; // görünen katılımcılar (en fazla $enFazlaGorunenKatilimci)
  final int digerSayisi; // listede gösterilmeyen (kalabalık ya da gizlilik nedeniyle)
  const EtkinlikKatilimcilari(this.adlar, this.digerSayisi);
}

// Etkinlik sayfasındaki "Katılımcılar": yalnızca ad görünür (telefon ve numara asla).
// Keşfedilebilir olmayan kişiler ve engel ilişkisi olanlar adıyla gösterilmez.
EtkinlikKatilimcilari etkinlikKatilimcilari(Etkinlik etkinlik, {Kullanici? izleyen}) {
  Kullanici kisi = _giris(izleyen);
  if (!etkinlikGorunurMu(etkinlik, kisi)) throw const YetkiHatasi('Bu etkinliğe ulaşamıyorsun.');
  List<String> adlar = [];
  int gizli = 0;
  for (Katilim k in katilimlar) {
    if (k.etkinlik != etkinlik || k.durum != durumKatiliyor) continue;
    if (k.eposta == kisi.eposta) {
      adlar.add('${k.adSoyad} (sen)');
      continue;
    }
    Kullanici? profil = kullaniciBul(k.eposta);
    bool gizliMi = k.adSoyad.isEmpty ||
        (profil != null && !profil.kesfedilebilir) ||
        engelVarMi(kisi.eposta, k.eposta);
    if (gizliMi) {
      gizli++;
    } else {
      adlar.add(k.adSoyad);
    }
  }
  int fazla = adlar.length > enFazlaGorunenKatilimci ? adlar.length - enFazlaGorunenKatilimci : 0;
  return EtkinlikKatilimcilari(adlar.take(enFazlaGorunenKatilimci).toList(), gizli + fazla);
}

// ---------------- PAYLAŞIM ----------------

String etkinlikPaylasimMetni(Etkinlik etkinlik) =>
    '${etkinlik.ad} · ${tarihYazisi(etkinlik.tarih)} ${saatYazisi(etkinlik.tarih)} · '
    '${etkinlik.yer}\n${etkinlik.kategori} · Kampüs360 → Keşfet → Etkinlikler';

// Etkinliği kampüs akışında paylaşır (yalnızca üniversitedekilere görünür)
Gonderi etkinligiAkistaPaylas(Etkinlik etkinlik, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  if (!etkinlikGorunurMu(etkinlik, kisi) || !etkinlik.yayinda || etkinlik.iptalEdildi) {
    throw const YetkiHatasi('Bu etkinlik paylaşılamaz.');
  }
  return gonderiPaylas(
    GonderiBilgisi(
      metin: etkinlikPaylasimMetni(etkinlik),
      kategori: 'Etkinlik',
      gorunurluk: gorunurlukUniversite,
    ),
    yapan: kisi,
  );
}

// ---------------- HATIRLATMA ----------------

// Gönderilmiş hatırlatmaların anahtarları: aynı hatırlatma ikinci kez gitmez (idempotent).
// Firestore'da bu kayıt hatirlatmalar/{etkinlikNo_uid_pencere} belgesidir.
final Set<String> etkinlikHatirlatmaKayitlari = {};

// Zamanlayıcının bir turu: başlamasına 24 saat ya da 1 saat kalan etkinliklerin katılımcılarına
// hatırlatma gönderir. İki kez çalışsa da çift bildirim oluşmaz; tur kaçırılırsa (ör. 24 saat
// penceresi atlandıysa) yalnızca içinde bulunulan en yakın pencerenin hatırlatması gider.
// Zaman karşılaştırması UTC anlarıyla yapılır; [simdi] Türkiye yerel saatidir.
// Döner: oluşturulan hatırlatma sayısı
int etkinlikHatirlatmalariniGonder({DateTime? simdi}) {
  DateTime an = yerelSaattenUtc(simdi ?? bugun, istanbulSaatDilimi);
  int gonderilen = 0;
  for (Etkinlik etkinlik in etkinlikler) {
    if (!etkinlik.yayinda || etkinlik.iptalEdildi) continue;
    Duration kalan = etkinlikAniUtc(etkinlik).difference(an);
    if (kalan <= Duration.zero) continue;
    Duration? pencere;
    for (Duration p in hatirlatmaPencereleri) {
      if (kalan <= p) {
        pencere = p;
        break;
      }
    }
    if (pencere == null) continue;
    for (Katilim katilim in List.of(katilimlar)) {
      if (katilim.etkinlik != etkinlik || katilim.durum != durumKatiliyor) continue;
      String anahtar = '${etkinlik.no}:${katilim.eposta}:${pencere.inHours}';
      if (etkinlikHatirlatmaKayitlari.contains(anahtar)) continue;
      // Daha geniş pencereler de kapanır: 1 saat kala 24 saatlik hatırlatma artık gitmez
      for (Duration p in hatirlatmaPencereleri) {
        if (p >= pencere) {
          etkinlikHatirlatmaKayitlari.add('${etkinlik.no}:${katilim.eposta}:${p.inHours}');
        }
      }
      Kullanici? kisi = kullaniciBul(katilim.eposta);
      if (kisi != null && kisi.bildirimTercihleri[bildirimEtkinlik] == false) continue;
      _bildirimEkle(
        katilim.eposta,
        pencere.inHours <= 1 ? 'Etkinlik 1 saat sonra' : 'Etkinlik yarın',
        '${etkinlik.ad} · ${saatYazisi(etkinlik.tarih)} · ${etkinlik.yer}',
        Icons.alarm,
        olay: olayEtkinlikHatirlatma,
      );
      gonderilen++;
    }
  }
  return gonderilen;
}

// E-posta değişince öğrenci etkinliği sahipliği ve katılım kayıtları yeni adrese taşınır
void etkinlikEpostasiniTasi(String eskiEposta, String yeniEposta) {
  for (Etkinlik e in etkinlikler) {
    if (e.olusturanEposta == eskiEposta) e.olusturanEposta = yeniEposta;
  }
  for (Katilim k in katilimlar) {
    if (k.eposta == eskiEposta) k.eposta = yeniEposta;
  }
}
