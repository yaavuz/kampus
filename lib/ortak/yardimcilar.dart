// ORTAK ÇEKİRDEK — Yardımcı fonksiyonlar
// Birden fazla modülün kullandığı küçük fonksiyonlar bu dosyada.

// Türkçe büyük harf: Dart'ın toUpperCase() fonksiyonu 'i' harfini 'I' yapar.
// Türkçede 'i' harfinin büyüğü 'İ' olmalı. Bu yüzden önce i'leri İ'ye çeviriyoruz.
// Örnek: "Mobil Kulübü" → "MOBİL KULÜBÜ"
String turkceBuyukHarf(String yazi) {
  return yazi.replaceAll('i', 'İ').toUpperCase();
}

// Türkçe küçük harf: 'I' → 'ı' ve 'İ' → 'i' olacak şekilde küçültür.
String turkceKucukHarf(String yazi) {
  return yazi.replaceAll('I', 'ı').replaceAll('İ', 'i').toLowerCase();
}

// Arama kutusu için: metnin içinde aranan kelime geçiyor mu?
// Büyük/küçük harf farkını önemsemez.
bool aramayaUyuyorMu(String metin, String aranan) {
  return turkceKucukHarf(metin).contains(turkceKucukHarf(aranan.trim()));
}

// Ay isimleri (tarihleri "28 Kasım 2026" şeklinde yazmak için)
const List<String> aylar = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

// DateTime(2026, 11, 28) → "28 Kasım 2026"
String tarihYazisi(DateTime tarih) {
  return '${tarih.day} ${aylar[tarih.month - 1]} ${tarih.year}';
}

// DateTime(2026, 11, 28, 14, 0) → "14:00"
String saatYazisi(DateTime tarih) {
  String saat = tarih.hour.toString().padLeft(2, '0');
  String dakika = tarih.minute.toString().padLeft(2, '0');
  return '$saat:$dakika';
}

// ---------------- FORM DOĞRULAMA FONKSİYONLARI ----------------
// Hepsi aynı kurala uyar: hata varsa hata mesajını (String) döndürür,
// sorun yoksa null döndürür. TextFormField'ın "validator" özelliğine verilir.

String? bosOlamaz(String? deger) {
  if (deger == null || deger.trim().isEmpty) {
    return 'Bu alan boş bırakılamaz';
  }
  return null;
}

String? epostaKontrol(String? deger) {
  if (deger == null || deger.trim().isEmpty) {
    return 'E-posta boş bırakılamaz';
  }
  if (!deger.contains('@') || !deger.contains('.')) {
    return 'Geçerli bir e-posta yaz';
  }
  return null;
}

// Yeni belirlenen şifreler (kayıt, şifre değiştirme) daha uzun olmalı. Giriş ekranı bu kuralı
// uygulamaz: eski, kısa şifreli hesaplar girebilmeye devam eder.
const int enAzYeniSifre = 8;
String? yeniSifreKontrol(String? deger) {
  if (deger == null || deger.length < enAzYeniSifre) {
    return 'Şifre en az $enAzYeniSifre karakter olmalı';
  }
  return null;
}

String? ogrenciNoKontrol(String? deger) {
  if (deger == null || deger.trim().isEmpty) {
    return 'Öğrenci numarası boş bırakılamaz';
  }
  // 9 karakter olmalı ve sadece rakamlardan oluşmalı
  if (deger.trim().length != 9 || int.tryParse(deger.trim()) == null) {
    return 'Öğrenci numarası 9 haneli olmalı.';
  }
  return null;
}

// Kaydın üzerinden geçen süre: "şimdi", "5 dk", "2 sa", "dün", "3 gün", "12 Kasım"
String gecenSure(DateTime an) {
  Duration fark = DateTime.now().difference(an);
  if (fark.inMinutes < 1) return 'şimdi';
  if (fark.inHours < 1) return '${fark.inMinutes} dk';
  if (fark.inHours < 24) return '${fark.inHours} sa';
  if (fark.inDays == 1) return 'dün';
  if (fark.inDays < 7) return '${fark.inDays} gün';
  return '${an.day} ${aylar[an.month - 1]}';
}
