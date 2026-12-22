// ORTAK ÇEKİRDEK — Kullanıcı modeli ve örnek (mock) kullanıcılar
// Gerçek hesaplar Firebase'dedir (bkz. kimlik_servisi.dart); giriş yapan kişi bu listeye
// eklenir. Firebase bağlı değilse (testler, çevrimdışı) yalnızca buradaki örnekler kullanılır.

// Kullanıcı rolleri. Rol, kullanıcının hangi butonları göreceğini belirler.
const String rolOgrenci = 'Öğrenci';
const String rolKulupYoneticisi = 'Kulüp Yöneticisi';
const String rolAdmin = 'Admin';

// Bildirim tercihi anahtarları (Profil → Bildirim tercihleri)
const String bildirimEtkinlik = 'etkinlik'; // etkinlik hatırlatmaları
const String bildirimBasvuru = 'basvuru'; // üyelik başvurusu sonuçları
const String bildirimKulup = 'kulup'; // üye olunan kulüplerin duyuruları
const String bildirimKayipEsya = 'kayipEsya'; // kayıp eşya eşleşmeleri
const String bildirimKampanya = 'kampanya'; // öğrenci indirimleri
// Sosyal ağ bildirimleri (Faz 11)
const String bildirimTakip = 'takip'; // yeni takipçi
const String bildirimBegeni = 'begeni'; // gönderi beğenisi
const String bildirimYorum = 'yorum'; // gönderiye yorum ve yoruma yanıt
const String bildirimMesaj = 'mesaj'; // yeni mesaj
const String bildirimEslesme = 'eslesme'; // yeni eşleşme
const String bildirimGrup = 'grup'; // grup daveti, katılım ve duyuruları
const String bildirimUniversite = 'universite'; // üniversite duyuruları

// Üniversite doğrulama durumu (Kullanici.universiteDogrulama, bkz. modul_i_universite)
const String dogrulamaYok = 'YOK';
const String dogrulamaBekliyor = 'KOD GÖNDERİLDİ';
const String dogrulamaOnayli = 'ONAYLI';

// Profilde seçilebilecek sınıflar ve ilgi alanları
const List<String> siniflar = ['Hazırlık', '1. sınıf', '2. sınıf', '3. sınıf', '4. sınıf'];
// Profilin kimlere açık olduğu (Kullanici.profilGorunurlugu, bkz. modul_j_gonderiler/iliski_verileri.dart)
const String profilHerkeseAcik = 'herkes';
const String profilUniversiteyeAcik = 'universite';

const List<String> ilgiAlaniSecenekleri = [
  'Teknoloji',
  'Sanat',
  'Spor',
  'Gezi',
  'Müzik',
  'Fotoğraf',
  'Kariyer',
  'Gönüllülük',
  'Edebiyat',
  'Oyun',
];

// Bir kullanıcının bilgilerini tutan sınıf (model).
// Profil alanları (bölüm, sınıf, telefon...) isteğe bağlıdır; kayıt olurken
// boş başlar, öğrenci Profil → Profili düzenle ekranından doldurur.
class Kullanici {
  String adSoyad;
  final String ogrenciNo; // değiştirilemez (salt okunur)
  String eposta;
  String sifre;
  String rol;
  String universiteAdi; // kayıtta kişinin yazdığı ad; doğrulanmış üniversite değildir
  String fakulte;
  String bolum;
  String sinif;
  String telefon;
  String biyografi;
  List<String> ilgiAlanlari;
  // Profil fotoğrafının adresi (ortak/fotograf.dart); null ise fotoğraf yok.
  String? fotograf;
  Map<String, bool> bildirimTercihleri;
  // Üniversite doğrulaması: giriş e-postasından ayrı ikinci katman. Üniversite bilgisi
  // yalnızca doğrulama başarılı olunca (dogrulamaOnayli) geçerli sayılır.
  String universiteDogrulama;
  String? universiteId; // onaylı üniversitenin kimliği
  String? universiteEpostasi; // doğrulanan adres (yalnızca sahibi ve admin görür)
  DateTime? dogrulamaTarihi;
  // Gizlilik: ne kadar açıldığına kişi karar verir. E-posta, telefon ve öğrenci numarası
  // hiçbir ayarda başkalarına gösterilmez.
  bool kesfedilebilir; // false ise Keşfet ve öneri listelerinde görünmez
  String profilGorunurlugu; // profilHerkeseAcik veya profilUniversiteyeAcik
  bool akademikBilgiGoster; // fakülte, bölüm ve sınıf başkalarına görünür mü
  bool takipListesiniGoster; // takipçi ve takip edilen listeleri başkalarına açık mı
  // Yönetim hesabı askıya aldıysa gerekçe (null: hesap açık). Askıdaki hesap giriş yapamaz.
  // Firebase'de: Auth kullanıcısı disabled yapılır, gerekçe yalnızca yönetimin okuduğu
  // moderasyon belgesinde tutulur.
  String? askiNedeni;
  // Giriş e-postasının kendisine ait olduğunu, gelen bağlantıya dokunarak kanıtladı mı?
  // (Firebase Auth'tan gelir; örnek veri modunda hep true.)
  bool epostaDogrulandi = true;
  String? kimlik; // Firebase kullanıcı kimliği (uid); örnek veri modunda boş

  Kullanici({
    required this.adSoyad,
    required this.ogrenciNo,
    required this.eposta,
    required this.sifre,
    required this.rol,
    this.universiteAdi = '',
    this.fakulte = '',
    this.bolum = '',
    this.sinif = '',
    this.telefon = '',
    this.biyografi = '',
    List<String>? ilgiAlanlari,
    this.fotograf,
    Map<String, bool>? bildirimTercihleri,
    this.universiteDogrulama = dogrulamaYok,
    this.universiteId,
    this.universiteEpostasi,
    this.dogrulamaTarihi,
    this.kesfedilebilir = true,
    this.profilGorunurlugu = profilHerkeseAcik,
    this.akademikBilgiGoster = true,
    this.takipListesiniGoster = true,
    this.askiNedeni,
  })  : ilgiAlanlari = ilgiAlanlari ?? [],
        // Varsayılan: bütün bildirimler açık
        bildirimTercihleri = bildirimTercihleri ??
            {
              bildirimEtkinlik: true,
              bildirimBasvuru: true,
              bildirimKulup: true,
              bildirimKayipEsya: true,
              bildirimKampanya: true,
              bildirimTakip: true,
              bildirimBegeni: true,
              bildirimYorum: true,
              bildirimMesaj: true,
              bildirimEslesme: true,
              bildirimGrup: true,
              bildirimUniversite: true,
            };
}

// Ad soyaddan baş harfler: "Deniz Yaman" → "DY" (profil fotoğrafı yoksa görünür)
String basHarfler(String adSoyad) {
  List<String> parcalar = adSoyad.trim().split(RegExp(r'\s+'));
  String harfler = '';
  for (String parca in parcalar) {
    if (parca.isNotEmpty) harfler += parca.substring(0, 1);
    if (harfler.length == 2) break;
  }
  return harfler.toUpperCase();
}

// Örnek kullanıcılar. Giriş ekranında bu hesaplarla giriş yapılabilir.
// (Öğrenci numaraları gerçek değildir, sadece örnektir.)
List<Kullanici> kullanicilar = [
  Kullanici(
    adSoyad: 'Deniz Yaman',
    ogrenciNo: '100000001',
    eposta: 'ogrenci@kampus360.edu.tr',
    sifre: '123456',
    rol: rolOgrenci,
    fakulte: 'Mühendislik Fakültesi',
    bolum: 'Bilgisayar Mühendisliği',
    sinif: '3. sınıf',
    telefon: '05551234567',
    biyografi: 'Mobil uygulama geliştirmeyi ve doğa fotoğrafçılığını seviyorum.',
    ilgiAlanlari: ['Teknoloji', 'Fotoğraf', 'Gezi'],
    // Örnek: Deniz üniversitesini doğrulamış
    universiteDogrulama: dogrulamaOnayli,
    universiteId: 'kampus360-universitesi',
    universiteEpostasi: 'deniz.yaman@ogr.kampus360.edu.tr',
    dogrulamaTarihi: DateTime(2026, 9, 15),
  ),
  Kullanici(
    adSoyad: 'Mert Aydın',
    ogrenciNo: '100000002',
    eposta: 'yonetici@kampus360.edu.tr',
    sifre: '123456',
    rol: rolKulupYoneticisi,
    universiteDogrulama: dogrulamaOnayli,
    universiteId: 'kampus360-universitesi',
    universiteEpostasi: 'mert.aydin@ogr.kampus360.edu.tr',
    dogrulamaTarihi: DateTime(2026, 9, 18),
  ),
  Kullanici(
    adSoyad: 'Öğrenci İşleri',
    ogrenciNo: '100000003',
    eposta: 'admin@kampus360.edu.tr',
    sifre: '123456',
    rol: rolAdmin,
  ),
  Kullanici(
    adSoyad: 'Elif Kaya',
    ogrenciNo: '100000004',
    eposta: 'elif@kampus360.edu.tr',
    sifre: '123456',
    rol: rolOgrenci,
  ),
  Kullanici(
    adSoyad: 'Can Demir',
    ogrenciNo: '100000005',
    eposta: 'can@kampus360.edu.tr',
    sifre: '123456',
    rol: rolOgrenci,
  ),
  // Başka bir üniversiteden doğrulanmış öğrenci (Yakın Kampüsler akışı için)
  Kullanici(
    adSoyad: 'Ayşe Tekin',
    ogrenciNo: '100000006',
    eposta: 'ayse@kampus360.edu.tr',
    sifre: '123456',
    rol: rolOgrenci,
    fakulte: 'Güzel Sanatlar Fakültesi',
    bolum: 'Grafik Tasarım',
    sinif: '2. sınıf',
    universiteDogrulama: dogrulamaOnayli,
    universiteId: 'yesilvadi-universitesi',
    universiteEpostasi: 'ayse.tekin@ogr.yesilvadi.edu.tr',
    dogrulamaTarihi: DateTime(2026, 9, 20),
  ),
];

// Deneme hesaplarının gerçek posta kutusu yok, doğrulama bağlantısı alamazlar.
// firestore.rules → epostasiGuvenilir ile aynı liste.
const Set<String> denemeHesaplari = {
  'ogrenci@kampus360.edu.tr',
  'yonetici@kampus360.edu.tr',
  'admin@kampus360.edu.tr',
  'elif@kampus360.edu.tr',
  'can@kampus360.edu.tr',
  'ayse@kampus360.edu.tr',
};

// Şu an giriş yapmış kullanıcı. Giriş ekranında doldurulur,
// diğer ekranlar "kim giriş yaptı?" sorusunun cevabını buradan okur.
Kullanici? aktifKullanici;

// E-posta ve şifresi eşleşen kullanıcıyı bulur. Bulamazsa null döndürür.
Kullanici? girisKontrol(String eposta, String sifre) {
  for (Kullanici kullanici in kullanicilar) {
    if (kullanici.eposta == eposta && kullanici.sifre == sifre) {
      return kullanici;
    }
  }
  return null;
}

// Bu e-posta ile daha önce kayıt olunmuş mu?
bool epostaKayitliMi(String eposta) {
  for (Kullanici kullanici in kullanicilar) {
    if (kullanici.eposta == eposta) {
      return true;
    }
  }
  return false;
}

// Kulüp yönetim yetkileri global role değil, kulübe bağlıdır:
// bkz. modul_a_kulupler/kulup_yetkileri.dart (kulupYetkisiVarMi, kulupYoneticisiMi).
// Admin = üniversite yönetimi (resmî duyuru, kulüp doğrulama, rol yönetimi).

bool adminMi() {
  return aktifKullanici != null && aktifKullanici!.rol == rolAdmin;
}
