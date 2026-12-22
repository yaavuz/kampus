import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import 'firebase_baglantisi.dart';
import 'kullanici.dart';
import 'ortak_widgetlar.dart';
import 'veri/kisi_kimlikleri.dart';
import 'yardimcilar.dart';

// KİMLİK SERVİSİ — giriş, kayıt, şifre sıfırlama, şifre değiştirme, çıkış
//
// Firebase bağlıysa (firebaseHazir) Firebase Auth kullanılır; değilse (test ortamı,
// bağlantı kurulamadı) eskisi gibi kullanici.dart'taki örnek liste. Ekranlar hangisinin
// çalıştığını bilmez, yalnızca bu dosyadaki fonksiyonları çağırır.
//
// Firestore'daki belgeler (kurallar: firestore.rules):
//   kullanicilar/{uid}  profil: ad, öğrenci no, e-posta, bölüm... Yalnızca sahibi okur/yazar.
//                       Rol ve askı bilgisi burada YOK: kişi kendini admin yapamasın.
//   yoneticiler/{uid}   { rol: 'Admin' } Üniversite yönetimi. Yalnızca başka bir admin yazar.
//   askidakiler/{uid}   { neden: '...' } Yönetimin askıya aldığı hesap. Admin yazar.
//
// Uygulamanın geri kalanı (kulüpler, gönderiler...) hâlâ bellekteki verilerle çalışır ve
// kişiyi aktifKullanici nesnesinden tanır. Bu yüzden girişte Firestore profilinden bir
// Kullanici nesnesi kurulur; aynı e-postalı örnek kullanıcı varsa (deneme hesapları) o
// nesne kullanılır ki ona bağlı örnek veriler (kulüp üyelikleri, gönderiler) görünsün.

const String koleksiyonKullanicilar = 'kullanicilar';
const String koleksiyonYoneticiler = 'yoneticiler';
const String koleksiyonAskidakiler = 'askidakiler';

// Profil belgesinde bulunabilecek alanlar (firestore.rules ile aynı liste)
const List<String> profilAlanlari = [
  'adSoyad',
  'ogrenciNo',
  'eposta',
  'universiteAdi',
  'fakulte',
  'bolum',
  'sinif',
  'telefon',
  'biyografi',
  'ilgiAlanlari',
  'fotograf',
  'olusturma',
  // Kişisel ayarlar (Profil → Gizlilik, Bildirim tercihleri)
  'kesfedilebilir',
  'profilGorunurlugu',
  'akademikBilgiGoster',
  'takipListesiniGoster',
  'bildirimTercihleri',
];

// Bağlı veriler (kulüp üyelikleri, katılımlar) e-postayla eşleşir. E-posta doğrulanıp
// değişince bunların da taşınması gerekir; main.dart bu kancayı profil modülüne bağlar.
void Function(String eskiEposta, String yeniEposta, String adSoyad)? epostaDegisince;

// Girişten sonra modüllerin verilerini veritabanından okuması için (main.dart bağlar).
// Okunamazsa giriş yine başarılı olur; uygulama örnek verilerle devam eder.
Future<void> Function(Kullanici kullanici)? girisVerileriniYukle;

// Çıkışta, giriş yapan kişiye özel verilerin bellekten silinmesi için (main.dart bağlar)
Future<void> Function()? cikistaTemizle;

// Bir işlemin sonucu: başarılıysa hata null
class KimlikSonucu {
  final Kullanici? kullanici;
  final String? hata; // kısa başlık, ör. "E-posta veya şifre hatalı"
  final String aciklama; // ikinci satır
  final bool epostaDogrulamasiGonderildi; // yeni e-postaya onay bağlantısı gitti
  const KimlikSonucu.basarili([this.kullanici])
      : hata = null,
        aciklama = '',
        epostaDogrulamasiGonderildi = false;
  const KimlikSonucu.dogrulamaBekliyor()
      : kullanici = null,
        hata = null,
        aciklama = '',
        epostaDogrulamasiGonderildi = true;
  const KimlikSonucu.hatali(this.hata, [this.aciklama = ''])
      : kullanici = null,
        epostaDogrulamasiGonderildi = false;
  bool get basariliMi => hata == null;
}

// Firebase Auth hata kodlarını Türkçe, yol gösterici mesaja çevirir
KimlikSonucu hataMesaji(String kod) {
  switch (kod) {
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-email':
      return const KimlikSonucu.hatali(
        'E-posta veya şifre hatalı',
        'Bilgilerini kontrol edip tekrar dene.',
      );
    case 'email-already-in-use':
      return const KimlikSonucu.hatali('Bu e-posta ile zaten kayıt olunmuş');
    case 'weak-password':
      return const KimlikSonucu.hatali(
        'Şifre çok zayıf',
        'En az $enAzYeniSifre karakterli bir şifre seç.',
      );
    case 'too-many-requests':
      return const KimlikSonucu.hatali(
        'Çok fazla deneme yapıldı',
        'Güvenlik için biraz bekleyip tekrar dene.',
      );
    case 'network-request-failed':
      return const KimlikSonucu.hatali(
        'İnternet bağlantısı yok',
        'Bağlantını kontrol edip tekrar dene.',
      );
    case 'user-disabled':
      return const KimlikSonucu.hatali(
        'Hesabın askıya alındı',
        'Öğrenci İşleri ile iletişime geç.',
      );
    case 'unavailable':
    case 'deadline-exceeded':
      return const KimlikSonucu.hatali(
        'Sunucuya ulaşılamadı',
        'İnternet bağlantını kontrol edip tekrar dene.',
      );
    case 'permission-denied':
      return const KimlikSonucu.hatali(
        'Bu işlem için yetkin yok',
        'Çıkış yapıp yeniden giriş yaptıktan sonra dene.',
      );
    case 'email-change-needs-verification':
    case 'operation-not-allowed':
      return const KimlikSonucu.hatali(
        'E-posta değiştirilemedi',
        'Yeni adrese gelen doğrulama bağlantısını onaylaman gerekir.',
      );
    case 'requires-recent-login':
      return const KimlikSonucu.hatali(
        'Güvenlik için tekrar giriş yap',
        'Çıkış yapıp yeniden giriş yaptıktan sonra dene.',
      );
    default:
      return KimlikSonucu.hatali('Bir sorun oluştu', 'Lütfen tekrar dene. ($kod)');
  }
}

// Kayıt formundan profil belgesi (rol ve askı alanı bilerek yok)
Map<String, dynamic> profilBelgesi(Kullanici k) => {
      'adSoyad': k.adSoyad,
      'ogrenciNo': k.ogrenciNo,
      'eposta': k.eposta,
      if (k.universiteAdi.isNotEmpty) 'universiteAdi': k.universiteAdi,
      'fakulte': k.fakulte,
      'bolum': k.bolum,
      'sinif': k.sinif,
      'telefon': k.telefon,
      'biyografi': k.biyografi,
      'ilgiAlanlari': k.ilgiAlanlari,
      'fotograf': k.fotograf,
      ...ayarBelgesi(k),
    };

// Kişisel ayarlar: gizlilik ve bildirim tercihleri
Map<String, dynamic> ayarBelgesi(Kullanici k) => {
      'kesfedilebilir': k.kesfedilebilir,
      'profilGorunurlugu': k.profilGorunurlugu,
      'akademikBilgiGoster': k.akademikBilgiGoster,
      'takipListesiniGoster': k.takipListesiniGoster,
      'bildirimTercihleri': Map.of(k.bildirimTercihleri),
    };

// Belgede bulunan alanları kullanıcıya uygular; belgede olmayan alana dokunmaz
// (deneme hesaplarının örnek biyografisi, ilgi alanları korunur). E-posta burada
// değişmez: o yalnızca Firebase Auth'taki doğrulanmış adresten gelir.
void profiliUygula(Kullanici k, Map<String, dynamic> p) {
  String? yazi(String alan) => p[alan] is String ? p[alan] as String : null;
  bool? evetHayir(String alan) => p[alan] is bool ? p[alan] as bool : null;
  k.adSoyad = yazi('adSoyad') ?? k.adSoyad;
  k.universiteAdi = yazi('universiteAdi') ?? k.universiteAdi;
  k.fakulte = yazi('fakulte') ?? k.fakulte;
  k.bolum = yazi('bolum') ?? k.bolum;
  k.sinif = yazi('sinif') ?? k.sinif;
  k.telefon = yazi('telefon') ?? k.telefon;
  k.biyografi = yazi('biyografi') ?? k.biyografi;
  if (p.containsKey('fotograf')) k.fotograf = yazi('fotograf');
  if (p['ilgiAlanlari'] is List) {
    k.ilgiAlanlari = [for (dynamic i in p['ilgiAlanlari'] as List) '$i'];
  }
  String? gorunurluk = yazi('profilGorunurlugu');
  if (gorunurluk == profilHerkeseAcik || gorunurluk == profilUniversiteyeAcik) {
    k.profilGorunurlugu = gorunurluk!;
  }
  k.kesfedilebilir = evetHayir('kesfedilebilir') ?? k.kesfedilebilir;
  k.akademikBilgiGoster = evetHayir('akademikBilgiGoster') ?? k.akademikBilgiGoster;
  k.takipListesiniGoster = evetHayir('takipListesiniGoster') ?? k.takipListesiniGoster;
  if (p['bildirimTercihleri'] is Map) {
    (p['bildirimTercihleri'] as Map).forEach((anahtar, deger) {
      if (deger is bool) k.bildirimTercihleri['$anahtar'] = deger;
    });
  }
}

// Firestore profilinden (ve rol/askı belgelerinden) Kullanici nesnesi.
// Aynı e-postalı örnek kullanıcı varsa onu günceller ve döndürür, yoksa listeye ekler.
Kullanici profildenKullanici(
  Map<String, dynamic> profil, {
  required String eposta,
  String? rol,
  String? askiNedeni,
  String? eskiEposta, // e-posta doğrulanıp değiştiyse belgedeki eski adres
}) {
  String gecerliRol = (rol == rolAdmin || rol == rolKulupYoneticisi) ? rol! : rolOgrenci;
  List<String> adresler = [eposta.toLowerCase(), if (eskiEposta != null) eskiEposta.toLowerCase()];
  for (Kullanici mevcut in kullanicilar) {
    if (adresler.contains(mevcut.eposta.toLowerCase())) {
      profiliUygula(mevcut, profil);
      if (mevcut.eposta.toLowerCase() != eposta.toLowerCase()) mevcut.eposta = eposta;
      mevcut.rol = gecerliRol;
      mevcut.askiNedeni = askiNedeni;
      return mevcut;
    }
  }
  List<dynamic> ilgi = (profil['ilgiAlanlari'] as List<dynamic>?) ?? const [];
  Kullanici yeni = Kullanici(
    adSoyad: (profil['adSoyad'] as String?) ?? eposta.split('@').first,
    ogrenciNo: (profil['ogrenciNo'] as String?) ?? '',
    eposta: eposta,
    sifre: '', // şifre uygulamada tutulmaz; Firebase Auth'ta
    rol: gecerliRol,
    fakulte: (profil['fakulte'] as String?) ?? '',
    bolum: (profil['bolum'] as String?) ?? '',
    sinif: (profil['sinif'] as String?) ?? '',
    telefon: (profil['telefon'] as String?) ?? '',
    biyografi: (profil['biyografi'] as String?) ?? '',
    ilgiAlanlari: [for (dynamic i in ilgi) '$i'],
    askiNedeni: askiNedeni,
  );
  profiliUygula(yeni, profil); // gizlilik ve bildirim ayarları
  kullanicilar.add(yeni);
  return yeni;
}

FirebaseFirestore get _db => FirebaseFirestore.instance;
FirebaseAuth get _auth => FirebaseAuth.instance;

// GİRİŞ
Future<KimlikSonucu> girisYap(String eposta, String sifre) async {
  if (!firebaseHazir) {
    // Örnek veri modu (testler ve çevrimdışı): eski kısa bekleme korunur
    await Future.delayed(const Duration(milliseconds: 500));
    Kullanici? k = girisKontrol(eposta, sifre);
    if (k == null) return hataMesaji('invalid-credential');
    return KimlikSonucu.basarili(k);
  }
  try {
    UserCredential giris = await _auth.signInWithEmailAndPassword(email: eposta, password: sifre);
    return KimlikSonucu.basarili(await _profiliYukle(giris.user!));
  } on FirebaseAuthException catch (h) {
    return hataMesaji(h.code);
  } on FirebaseException catch (h) {
    await _auth.signOut(); // profil okunamadıysa yarım oturum bırakma
    return hataMesaji(h.code);
  }
}

// Profil, rol ve askı belgelerini okuyup Kullanici kurar.
// Profil belgesi yoksa (ör. kayıt sırasında bağlantı koptu) en az bilgiyle oluşturulur.
Future<Kullanici> _profiliYukle(User kisi) async {
  String eposta = kisi.email ?? '';
  DocumentReference<Map<String, dynamic>> profilRef =
      _db.collection(koleksiyonKullanicilar).doc(kisi.uid);
  List<DocumentSnapshot<Map<String, dynamic>>> belgeler = await Future.wait([
    profilRef.get(),
    _db.collection(koleksiyonYoneticiler).doc(kisi.uid).get(),
    _db.collection(koleksiyonAskidakiler).doc(kisi.uid).get(),
  ]);
  Map<String, dynamic>? profil = belgeler[0].data();
  if (profil == null) {
    profil = {
      'adSoyad': kisi.displayName ?? eposta.split('@').first,
      'ogrenciNo': '',
      'eposta': eposta,
    };
    await profilRef.set({...profil, 'olusturma': FieldValue.serverTimestamp()});
  }
  // E-posta değişikliği doğrulandıysa (Auth'taki adres yeni) profil belgesi ve
  // e-postaya bağlı örnek veriler de yeni adrese taşınır
  String? belgedekiEposta = profil['eposta'] as String?;
  String? eskiEposta;
  if (belgedekiEposta != null && belgedekiEposta.toLowerCase() != eposta.toLowerCase()) {
    eskiEposta = belgedekiEposta;
    await profilRef.update({'eposta': eposta});
  }
  Kullanici kullanici = profildenKullanici(
    profil,
    eposta: eposta,
    eskiEposta: eskiEposta,
    rol: belgeler[1].data()?['rol'] as String?,
    askiNedeni: belgeler[2].data()?['neden'] as String?,
  );
  kullanici.kimlik = kisi.uid;
  kisiKimligiKaydet(kisi.uid, eposta);
  kullanici.epostaDogrulandi = kisi.emailVerified || denemeHesaplari.contains(eposta);
  if (eskiEposta != null) epostaDegisince?.call(eskiEposta, eposta, kullanici.adSoyad);

  // Askıdaki hesaba sunucu veri vermez; giriş ekranı gerekçeyi gösterip oturumu kapatır
  if (kullanici.askiNedeni != null) return kullanici;

  // Görünen ad profildekiyle aynı olmalı: kulüp üyeliği kuralları bu adı kullanır
  if (kisi.displayName != kullanici.adSoyad) {
    await kisi.updateDisplayName(kullanici.adSoyad);
    await kisi.getIdToken(true);
  }
  try {
    await girisVerileriniYukle?.call(kullanici);
  } catch (hata) {
    debugPrint('Giriş verileri okunamadı, örnek verilerle devam ediliyor: $hata');
    arkaPlanHatasiGoster(
        'Kulüp bilgileri veritabanından okunamadı; örnek verilerle devam ediliyor.');
  }
  return kullanici;
}

// PROFİL KAYDETME (Profil → Profili düzenle): değişiklikler önce veritabanına yazılır,
// ekran yalnızca başarılıysa kullanıcıyı günceller. E-posta burada değişmez: Firebase
// yeni adrese doğrulama bağlantısı gönderir, onaylanınca bir sonraki girişte taşınır.
// Yeni adrese bağlantı gittiyse sonuçta epostaDogrulamasiGonderildi true olur.
Future<KimlikSonucu> profiliKaydet(
  Kullanici k,
  Map<String, dynamic> degisiklikler, {
  String? yeniEposta,
}) async {
  if (!firebaseHazir) return KimlikSonucu.basarili(k);
  User? kisi = _auth.currentUser;
  if (kisi == null) return hataMesaji('requires-recent-login');
  try {
    // Öğrenci numarası kayıttan sonra değişmez (kural da izin vermez): geri yazılmaz
    await _db.collection(koleksiyonKullanicilar).doc(kisi.uid).update({
      ...profilBelgesi(k)..remove('ogrenciNo'),
      ...degisiklikler,
      'eposta': kisi.email, // doğrulanmış adres
    });
    // Ad değiştiyse görünen ad da değişir (kulüp üyelik kuralları bu adı kullanır)
    Object? yeniAd = degisiklikler['adSoyad'];
    if (yeniAd is String && yeniAd != kisi.displayName) {
      await kisi.updateDisplayName(yeniAd);
      await kisi.getIdToken(true);
    }
    if (yeniEposta != null && yeniEposta.toLowerCase() != (kisi.email ?? '').toLowerCase()) {
      await _auth.setLanguageCode('tr');
      await kisi.verifyBeforeUpdateEmail(yeniEposta);
      return const KimlikSonucu.dogrulamaBekliyor();
    }
    return KimlikSonucu.basarili(k);
  } on FirebaseAuthException catch (h) {
    return hataMesaji(h.code);
  } on FirebaseException catch (h) {
    return hataMesaji(h.code);
  }
}

// AYARLARI KAYDETME (gizlilik, bildirim tercihleri): ekran ayarı hemen uygular, sonra
// bu fonksiyon veritabanına yazar. Yazılamazsa ekran kişiye söyler.
Future<KimlikSonucu> ayarlariKaydet(Kullanici k) async {
  if (!firebaseHazir) return KimlikSonucu.basarili(k);
  User? kisi = _auth.currentUser;
  if (kisi == null) return hataMesaji('requires-recent-login');
  try {
    await _db.collection(koleksiyonKullanicilar).doc(kisi.uid).update(ayarBelgesi(k));
    return KimlikSonucu.basarili(k);
  } on FirebaseException catch (h) {
    return hataMesaji(h.code);
  }
}

// KAYIT: hesap + profil belgesi. Başarılıysa oturum kapatılır; kişi giriş
// ekranından girer. Doğrulama bağlantısı gittiyse epostaDogrulamasiGonderildi true olur.
Future<KimlikSonucu> kayitOl(Kullanici yeni, String sifre) async {
  if (yeniSifreKontrol(sifre) != null) return hataMesaji('weak-password');
  if (!firebaseHazir) {
    if (epostaKayitliMi(yeni.eposta)) return hataMesaji('email-already-in-use');
    kullanicilar.add(yeni);
    return KimlikSonucu.basarili(yeni);
  }
  try {
    UserCredential kayit =
        await _auth.createUserWithEmailAndPassword(email: yeni.eposta, password: sifre);
    await kayit.user!.updateDisplayName(yeni.adSoyad);
    String uid = kayit.user!.uid;
    await _db.collection(koleksiyonKullanicilar).doc(uid).set({
      ...profilBelgesi(yeni),
      'olusturma': FieldValue.serverTimestamp(),
    });
    bool gonderildi = false;
    try {
      await _dogrulamaBaglantisiGonder(kayit.user!);
      gonderildi = true;
    } on FirebaseAuthException catch (h) {
      // Hesap açıldı; bağlantı Profil → E-postanı doğrula'dan yeniden istenebilir
      debugPrint('Doğrulama e-postası gönderilemedi: ${h.code}');
    }
    await _auth.signOut();
    return gonderildi ? const KimlikSonucu.dogrulamaBekliyor() : const KimlikSonucu.basarili();
  } on FirebaseAuthException catch (h) {
    return hataMesaji(h.code);
  } on FirebaseException catch (h) {
    // Hesap açıldı ama profil yazılamadı: girişte profil yeniden oluşturulur
    await _auth.signOut();
    return hataMesaji(h.code);
  }
}

// E-POSTA DOĞRULAMA: kişi, adresine gelen bağlantıya dokunarak e-postanın kendisine ait
// olduğunu kanıtlar. Doğrulanmamış hesap uygulamayı gezebilir ama kulüplere katılamaz.
Future<void> _dogrulamaBaglantisiGonder(User kisi) async {
  await _auth.setLanguageCode('tr');
  await kisi.sendEmailVerification();
}

Future<KimlikSonucu> epostaDogrulamasiGonder() async {
  User? kisi = firebaseHazir ? _auth.currentUser : null;
  if (kisi == null) return hataMesaji('requires-recent-login');
  try {
    await _dogrulamaBaglantisiGonder(kisi);
    return KimlikSonucu.basarili(aktifKullanici);
  } on FirebaseAuthException catch (h) {
    return hataMesaji(h.code);
  }
}

// Kişi bağlantıya dokunduktan sonra: durumu sunucudan yeniden okur. Jeton da yenilenir,
// çünkü veritabanı kuralları doğrulama bilgisini jetondan okur.
Future<KimlikSonucu> epostaDogrulamasiniKontrolEt() async {
  User? kisi = firebaseHazir ? _auth.currentUser : null;
  Kullanici? aktif = aktifKullanici;
  if (kisi == null || aktif == null) return hataMesaji('requires-recent-login');
  try {
    await kisi.reload();
    if (_auth.currentUser?.emailVerified != true) {
      return const KimlikSonucu.hatali(
        'E-postan henüz doğrulanmamış',
        'Gelen bağlantıya dokunduktan sonra tekrar dene.',
      );
    }
    await _auth.currentUser!.getIdToken(true);
    aktif.epostaDogrulandi = true;
    return KimlikSonucu.basarili(aktif);
  } on FirebaseAuthException catch (h) {
    return hataMesaji(h.code);
  }
}

// ŞİFRE SIFIRLAMA: e-postanın kayıtlı olup olmadığı söylenmez (güvenlik). Sunucu "böyle bir
// hesap yok" derse de kişi aynı "gönderildi" yanıtını görür.
Future<KimlikSonucu> sifreSifirlamaGonder(String eposta) async {
  if (!firebaseHazir) {
    return const KimlikSonucu.hatali(
      'Şu an çevrimdışısın',
      'Şifre sıfırlama bağlantısı için internete bağlanman gerekir.',
    );
  }
  try {
    await _auth.setLanguageCode('tr');
    await _auth.sendPasswordResetEmail(email: eposta);
    return const KimlikSonucu.basarili();
  } on FirebaseAuthException catch (h) {
    if (h.code == 'user-not-found') return const KimlikSonucu.basarili();
    return hataMesaji(h.code);
  }
}

// ŞİFRE DEĞİŞTİRME: önce mevcut şifreyle kimlik yeniden doğrulanır
Future<KimlikSonucu> sifreDegistir(String mevcut, String yeni) async {
  Kullanici? aktif = aktifKullanici;
  if (aktif == null) return hataMesaji('requires-recent-login');
  if (yeniSifreKontrol(yeni) != null) return hataMesaji('weak-password');
  if (!firebaseHazir) {
    if (mevcut != aktif.sifre) return const KimlikSonucu.hatali('Mevcut şifre yanlış');
    aktif.sifre = yeni;
    return KimlikSonucu.basarili(aktif);
  }
  User? kisi = _auth.currentUser;
  if (kisi == null) return hataMesaji('requires-recent-login');
  try {
    await kisi.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: kisi.email!, password: mevcut),
    );
    await kisi.updatePassword(yeni);
    return KimlikSonucu.basarili(aktif);
  } on FirebaseAuthException catch (h) {
    if (h.code == 'invalid-credential' || h.code == 'wrong-password') {
      return const KimlikSonucu.hatali('Mevcut şifre yanlış');
    }
    return hataMesaji(h.code);
  }
}

// ÇIKIŞ
Future<void> cikisYap() async {
  aktifKullanici = null;
  await cikistaTemizle?.call();
  if (firebaseHazir) await _auth.signOut();
}

// Ayar ekranlarının ortak kaydetme adımı: anahtar hemen değişir, veritabanına arka
// planda yazılır. Yazılamazsa kişiye söylenir (ayar bu oturumda geçerli kalır ama
// uygulama kapanınca eski hâline döner).
Future<void> ayarlariVeritabaninaYaz(BuildContext context) async {
  Kullanici? k = aktifKullanici;
  if (k == null) return;
  KimlikSonucu sonuc = await ayarlariKaydet(k);
  if (!sonuc.basariliMi && context.mounted) {
    mesajGoster(context, 'Ayar kaydedilemedi: ${sonuc.hata}. ${sonuc.aciklama}'.trim());
  }
}
