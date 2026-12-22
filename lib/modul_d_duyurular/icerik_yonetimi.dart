import 'package:flutter/material.dart';

import '../modul_a_kulupler/kulup_verileri.dart';
import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_b_etkinlikler/etkinlik_verileri.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'duyuru_verileri.dart';

// KULÜP İÇERİĞİ YÖNETİMİ (Modül D + Aşama 4 yetki kuralları)
// Kulüp duyuruları mevcut "duyurular" listesinde tutulur (ikinci bir gönderi sistemi yok).
// Her fonksiyon kişinin O kulüpteki yetkisini kontrol eder ve işlemi geçmişe yazar:
//   • Duyuru (isteğe bağlı anketle) yayımlama  → Duyuru yayımlama
//   • Duyuruyu düzenleme / silme / anketi kapatma / yorumları kapatma → Gönderi yönetme
//   • Uygunsuz yorumu kaldırma                 → Yorum denetleme
//   • Kulüp üyelerine toplu bildirim           → Toplu bildirim gönderme (günde en fazla 3)

const int gunlukTopluBildirimSiniri = 3;

// Kulüp duyurusunun bilgileri (yayımlama ve düzenleme formu için)
class DuyuruBilgisi {
  final String baslik;
  final String ozet;
  final String metin;
  final String? gorsel;
  final String? anketSorusu; // null: anket yok
  final List<String> anketSecenekleri;
  final DateTime? bitis; // son geçerlilik günü (null: süresiz)

  const DuyuruBilgisi({
    required this.baslik,
    required this.ozet,
    required this.metin,
    this.gorsel,
    this.anketSorusu,
    this.anketSecenekleri = const [],
    this.bitis,
  });
}

// Duyuruyu yayımlayan kulüp; kulüp duyurusu değilse kulüp yetkisiyle yönetilemez
Kulup _kulubu(Duyuru duyuru) {
  Kulup? kulup = duyuru.kulupDuyurusu ? kulupBul(duyuru.birim) : null;
  if (kulup == null) throw const YetkiHatasi('Bu duyuru bir kulübe ait değil');
  return kulup;
}

Kulup? duyurununKulubu(Duyuru duyuru) => duyuru.kulupDuyurusu ? kulupBul(duyuru.birim) : null;

// Ekranlarda butonları göstermek için (asıl kontrol işlem fonksiyonlarında)
bool duyuruYetkisiVarMi(Duyuru duyuru, String yetki, [Kullanici? kullanici]) {
  Kulup? kulup = duyurununKulubu(duyuru);
  return kulup != null && kulupYetkisiVarMi(kulup, yetki, kullanici);
}

List<Duyuru> kulubunDuyurulari(Kulup kulup) =>
    duyurular.where((d) => d.kulupDuyurusu && d.birim == kulup.ad).toList();

void _bilgiyiKontrolEt(DuyuruBilgisi bilgi, {bool anketVar = false}) {
  if (bilgi.baslik.trim().length < 3) throw const YetkiHatasi('Başlık en az 3 karakter olmalı');
  if (bilgi.ozet.trim().isEmpty) throw const YetkiHatasi('Kısa açıklama boş olamaz');
  if (bilgi.metin.trim().length < 20) {
    throw const YetkiHatasi('Duyuru metni en az 20 karakter olmalı');
  }
  if (anketVar) {
    List<String> secenekler = [
      for (String s in bilgi.anketSecenekleri)
        if (s.trim().isNotEmpty) s.trim(),
    ];
    if ((bilgi.anketSorusu ?? '').trim().length < 5) {
      throw const YetkiHatasi('Anket sorusu en az 5 karakter olmalı');
    }
    if (secenekler.length < 2) throw const YetkiHatasi('Ankette en az 2 seçenek olmalı');
    if (secenekler.map(turkceKucukHarf).toSet().length != secenekler.length) {
      throw const YetkiHatasi('Anket seçenekleri birbirinden farklı olmalı');
    }
  }
}

// Bitiş günün sonudur; geçmiş bir gün seçilemez (sunucu da reddeder)
DateTime? _bitisi(DateTime? gun) {
  if (gun == null) return null;
  DateTime bitis = gununSonu(gun);
  if (!bitis.isAfter(bugun)) throw const YetkiHatasi('Son geçerlilik günü geçmişte olamaz');
  return bitis;
}

// ---------------- DUYURU ----------------

Duyuru kulupDuyurusuYayimla(Kulup kulup, DuyuruBilgisi bilgi, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiDuyuruYayimla, islemDuyuruYayimlandi, yapan: yapan);
  bool anketVar = bilgi.anketSorusu != null;
  _bilgiyiKontrolEt(bilgi, anketVar: anketVar);
  Duyuru duyuru = Duyuru(
    baslik: bilgi.baslik.trim(),
    ozet: bilgi.ozet.trim(),
    metin: bilgi.metin.trim(),
    birim: kulup.ad,
    tarih: '${bugun.day} ${aylar[bugun.month - 1]}',
    resmi: false,
    ikon: Icons.campaign,
    renk: const Color(0xFFFFF1C1),
    ikonRengi: const Color(0xFF231F20),
    gorsel: bilgi.gorsel,
    bitis: _bitisi(bilgi.bitis),
    anket: anketVar
        ? Anket(
            soru: bilgi.anketSorusu!.trim(),
            secenekler: [
              for (String s in bilgi.anketSecenekleri)
                if (s.trim().isNotEmpty) s.trim(),
            ],
          )
        : null,
  );
  duyurular.insert(0, duyuru);
  bildirimler.insert(
    0,
    Bildirim(
      baslik: 'Yeni kulüp duyurusu',
      aciklama: '${kulup.ad}: ${duyuru.baslik}',
      zaman: 'şimdi',
      ikon: Icons.campaign,
      tur: 'genel',
      olay: olayKulupDuyurusu,
    ),
  );
  islemKaydet(kulup, yapan, islemDuyuruYayimlandi, duyuru.baslik);
  return duyuru;
}

// Metin ve kapak düzenlenir; oy verilmiş anket değiştirilemez (sonuçlar bozulmasın)
void kulupDuyurusunuDuzenle(Duyuru duyuru, DuyuruBilgisi bilgi, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup kulup = _kulubu(duyuru);
  yetkiGerektir(kulup, yetkiGonderiYonet, islemDuyuruDuzenlendi, yapan: yapan);
  if (!duyurular.contains(duyuru)) throw const YetkiHatasi('Duyuru artık yok');
  _bilgiyiKontrolEt(bilgi);
  // Süresi dolmuş duyurunun yazısı, bitişine dokunmadan da düzeltilebilir
  DateTime? bitis = bilgi.bitis == duyuru.bitis ? duyuru.bitis : _bitisi(bilgi.bitis);
  duyuru
    ..bitis = bitis
    ..baslik = bilgi.baslik.trim()
    ..ozet = bilgi.ozet.trim()
    ..metin = bilgi.metin.trim()
    ..gorsel = bilgi.gorsel
    ..duzenlendi = true;
  islemKaydet(kulup, yapan, islemDuyuruDuzenlendi, duyuru.baslik);
}

void kulupDuyurusunuSil(Duyuru duyuru, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup kulup = _kulubu(duyuru);
  yetkiGerektir(kulup, yetkiGonderiYonet, islemDuyuruSilindi, yapan: yapan);
  if (!duyurular.remove(duyuru)) throw const YetkiHatasi('Duyuru artık yok');
  islemKaydet(kulup, yapan, islemDuyuruSilindi, duyuru.baslik);
}

// ---------------- ANKET ----------------

// Her kişi bir kez oy verir; kapalı ankete oy verilmez
void anketeOyVer(Duyuru duyuru, int secenek, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Anket? anket = duyuru.anket;
  if (yapan == null) throw const YetkiHatasi('Oy vermek için giriş yapmalısın');
  if (anket == null) throw const YetkiHatasi('Bu duyuruda anket yok');
  if (anket.kapali) throw const YetkiHatasi('Anket oylamaya kapandı');
  if (!duyuruGecerliMi(duyuru)) throw const YetkiHatasi('Bu duyurunun süresi doldu');
  if (anket.oylar.containsKey(yapan.eposta)) throw const YetkiHatasi('Bu ankete zaten oy verdin');
  if (secenek < 0 || secenek >= anket.secenekler.length) {
    throw const YetkiHatasi('Geçersiz seçenek');
  }
  anket.oylar[yapan.eposta] = secenek;
}

void anketiKapat(Duyuru duyuru, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup kulup = _kulubu(duyuru);
  yetkiGerektir(kulup, yetkiGonderiYonet, islemAnketKapatildi, yapan: yapan);
  Anket? anket = duyuru.anket;
  if (anket == null || anket.kapali) throw const YetkiHatasi('Açık bir anket yok');
  anket.kapali = true;
  islemKaydet(kulup, yapan, islemAnketKapatildi, '${duyuru.baslik} · ${anket.toplamOy} oy');
}

// ---------------- YORUMLAR ----------------

Yorum yorumYap(Duyuru duyuru, String metin, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yapan == null) throw const YetkiHatasi('Yorum yapmak için giriş yapmalısın');
  if (!duyuru.kulupDuyurusu) throw const YetkiHatasi('Bu duyuruya yorum yapılamaz');
  if (!duyuru.yorumlaraAcik) throw const YetkiHatasi('Bu duyuru yorumlara kapalı');
  if (!duyuruGecerliMi(duyuru)) throw const YetkiHatasi('Bu duyurunun süresi doldu');
  String temiz = metin.trim();
  if (temiz.length < 2) throw const YetkiHatasi('Yorum en az 2 karakter olmalı');
  if (temiz.length > 300) throw const YetkiHatasi('Yorum en fazla 300 karakter olabilir');
  Yorum yorum = Yorum(yazarAd: yapan.adSoyad, yazarEposta: yapan.eposta, metin: temiz);
  duyuru.yorumlar.add(yorum);
  return yorum;
}

// Kişi kendi yorumunu siler; başkasının yorumunu yalnızca yorum denetleyicisi kaldırır
bool yorumuKaldirabilirMi(Duyuru duyuru, Yorum yorum, [Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  if (kullanici == null || yorum.kaldirildi) return false;
  if (yorum.yazarEposta == kullanici.eposta) return true;
  return duyuruYetkisiVarMi(duyuru, yetkiYorumDenetle, kullanici);
}

void yorumuKaldir(Duyuru duyuru, Yorum yorum, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yorum.kaldirildi || !duyuru.yorumlar.contains(yorum)) {
    throw const YetkiHatasi('Yorum zaten kaldırılmış');
  }
  if (yapan != null && yorum.yazarEposta == yapan.eposta) {
    duyuru.yorumlar.remove(yorum); // kendi yorumu: tamamen silinir
    return;
  }
  Kulup kulup = _kulubu(duyuru);
  yetkiGerektir(kulup, yetkiYorumDenetle, islemYorumKaldirildi, yapan: yapan);
  yorum.kaldirildi = true;
  String kisa = yorum.metin.length > 40 ? '${yorum.metin.substring(0, 40)}…' : yorum.metin;
  islemKaydet(kulup, yapan, islemYorumKaldirildi, '${yorum.yazarAd}: "$kisa"');
}

void yorumlariAcKapat(Duyuru duyuru, bool acik, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  Kulup kulup = _kulubu(duyuru);
  yetkiGerektir(kulup, yetkiGonderiYonet, islemYorumlarKapatildi, yapan: yapan);
  duyuru.yorumlaraAcik = acik;
  islemKaydet(
    kulup,
    yapan,
    islemYorumlarKapatildi,
    '${duyuru.baslik} · yorumlar ${acik ? 'açıldı' : 'kapatıldı'}',
  );
}

// ---------------- TOPLU BİLDİRİM ----------------

// Bugün gönderilen toplu bildirim sayısı (spam olmasın diye günlük sınır var)
int bugunkuTopluBildirimSayisi(Kulup kulup) {
  DateTime simdi = DateTime.now();
  return kulupIslemGecmisi(kulup)
      .where(
        (k) =>
            k.islem == islemTopluBildirim &&
            k.tarih.year == simdi.year &&
            k.tarih.month == simdi.month &&
            k.tarih.day == simdi.day,
      )
      .length;
}

// Bildirim yalnızca kulübün askıda olmayan kayıtlı üyelerine gider. Döner: alıcı sayısı
int topluBildirimGonder(Kulup kulup, String mesaj, {Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  yetkiGerektir(kulup, yetkiBildirimGonder, islemTopluBildirim, yapan: yapan);
  String temiz = mesaj.trim();
  if (temiz.length < 10) throw const YetkiHatasi('Mesaj en az 10 karakter olmalı');
  if (temiz.length > 200) throw const YetkiHatasi('Mesaj en fazla 200 karakter olabilir');
  if (bugunkuTopluBildirimSayisi(kulup) >= gunlukTopluBildirimSiniri) {
    throw const YetkiHatasi(
      'Bugün en fazla $gunlukTopluBildirimSiniri toplu bildirim gönderilebilir',
    );
  }
  Set<String> alicilar = {
    for (Kullanici uye in kayitliUyeler(kulup))
      if (!(kulup.uyeBilgileri[uye.adSoyad]?.askida ?? false)) uye.eposta,
  };
  if (alicilar.isEmpty) throw const YetkiHatasi('Bildirim gönderilecek üye yok');
  bildirimler.insert(
    0,
    Bildirim(
      baslik: kulup.ad,
      aciklama: temiz,
      zaman: 'şimdi',
      ikon: Icons.campaign_outlined,
      tur: 'genel',
      alicilar: alicilar,
      olay: olayKulupDuyurusu,
    ),
  );
  islemKaydet(kulup, yapan, islemTopluBildirim, '${alicilar.length} üyeye: $temiz');
  return alicilar.length;
}
