// MODÜL C — Bildirim servisi ("sunucu" tarafı, Faz 11)
//
// Sosyal ağ bildirimleri buradan oluşturulur. Kurallar:
//  • Bildirim kullanıcı bazında tutulur: her kayıt tek bir alıcıya aittir.
//  • İdempotent: aynı olay (aynı kaynak anahtarı) aynı kişiye ikinci kez bildirim üretmez.
//    Firebase'de Cloud Functions tetikleyicileri tekrar çalışabilir; belge kimliği bu
//    anahtardan türetilir (kullanicilar/{uid}/bildirimler/{kaynak}) ve create() yalnızca
//    belge yoksa yazar.
//  • Kişi kendi eylemi için bildirim almaz; aralarında engel olanlar birbirine bildirim üretmez.
//  • Kullanıcı bir türü kapattıysa o türden bildirim oluşturulmaz.
//  • Bildirim metni içerik taşımaz ya da en aza indirir (önizleme kilit ekranında görünebilir).
// FCM (anlık bildirim) Firebase bağlanınca bu fonksiyonun içinden gönderilir; uygulama içi
// kayıt her durumda oluşur.

import 'package:flutter/material.dart' show IconData;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/kullanici.dart';
import 'katilim_verileri.dart';

// Döner: oluşturulan (ya da daha önce oluşturulmuş) bildirim; gönderilmediyse null
Bildirim? bildirimGonder({
  required String alici,
  required String olay,
  required String baslik,
  required String aciklama,
  required IconData ikon,
  required String kaynak,
  String? yapan, // olayı tetikleyen kişinin e-postası
  String tur = 'sosyal',
}) {
  if (yapan != null && yapan == alici) return null;
  Kullanici? kisi = kullaniciBul(alici);
  if (kisi == null) return null;
  if (yapan != null && engelVarMi(yapan, alici)) return null;
  if (!bildirimTercihiAcikMi(kisi, olay)) return null;
  Bildirim? onceki = kaynaktanBildirim(kaynak, alici);
  if (onceki != null) return onceki;
  Bildirim yeni = Bildirim(
    baslik: baslik,
    aciklama: aciklama,
    zaman: 'şimdi',
    ikon: ikon,
    tur: tur,
    alicilar: {alici},
    kaynak: kaynak,
    olay: olay,
  );
  bildirimler.insert(0, yeni);
  return yeni;
}

Bildirim? kaynaktanBildirim(String kaynak, String alici) {
  for (Bildirim b in bildirimler) {
    if (b.kaynak == kaynak && (b.alicilar?.contains(alici) ?? false)) return b;
  }
  return null;
}

// Olay geri alındıysa (ör. beğeni kaldırıldı) henüz okunmamış bildirim de kalkar
void okunmamisBildirimiGeriAl(String kaynak, String alici) {
  bildirimler.removeWhere(
    (b) => b.kaynak == kaynak && !b.okundu && (b.alicilar?.contains(alici) ?? false),
  );
}

void tumBildirimleriOkunduYap([Kullanici? kullanici]) {
  kullanici ??= aktifKullanici;
  for (Bildirim b in bildirimler) {
    if (bildirimBanaMi(b, kullanici)) bildirimiOkunduYap(b, kullanici);
  }
}
