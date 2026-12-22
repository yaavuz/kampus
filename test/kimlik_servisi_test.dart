// Kimlik servisi: hata mesajları, profil ↔ kullanıcı dönüşümü ve örnek veri modundaki
// giriş/kayıt/şifre akışları. Testlerde Firebase bağlı değildir (firebaseHazir false),
// bu yüzden servis örnek kullanıcı listesiyle çalışır.
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/ortak/firebase_baglantisi.dart';
import 'package:kampus360/ortak/kimlik_servisi.dart';
import 'package:kampus360/ortak/kullanici.dart';

void main() {
  late List<Kullanici> yedek;
  setUp(() {
    yedek = List.of(kullanicilar);
    aktifKullanici = null;
  });
  tearDown(() {
    kullanicilar
      ..clear()
      ..addAll(yedek);
    aktifKullanici = null;
  });

  test('testlerde Firebase bağlı değil: servis örnek veriyle çalışır', () {
    expect(firebaseHazir, isFalse);
  });

  group('hata mesajları', () {
    test('yanlış e-posta/şifre kodları aynı mesajı verir (hangisinin yanlış olduğu söylenmez)', () {
      for (String kod in ['invalid-credential', 'user-not-found', 'wrong-password']) {
        expect(hataMesaji(kod).hata, 'E-posta veya şifre hatalı');
      }
    });

    test('bilinen kodlar Türkçe ve yol gösterici', () {
      expect(hataMesaji('email-already-in-use').hata, 'Bu e-posta ile zaten kayıt olunmuş');
      expect(hataMesaji('network-request-failed').hata, 'İnternet bağlantısı yok');
      expect(hataMesaji('too-many-requests').aciklama, contains('bekleyip'));
      expect(hataMesaji('weak-password').basariliMi, isFalse);
    });

    test('bilinmeyen kod da hata olarak döner, kodu açıklamada gösterir', () {
      KimlikSonucu s = hataMesaji('garip-bir-kod');
      expect(s.basariliMi, isFalse);
      expect(s.aciklama, contains('garip-bir-kod'));
    });
  });

  group('profil dönüşümü', () {
    test('profil belgesinde rol, askı ve şifre yok (kişi kendini admin yapamaz)', () {
      Map<String, dynamic> belge = profilBelgesi(kullanicilar.first);
      expect(belge.containsKey('rol'), isFalse);
      expect(belge.containsKey('askiNedeni'), isFalse);
      expect(belge.containsKey('sifre'), isFalse);
      // kurallardaki alan listesinin dışına çıkmaz
      expect(profilAlanlari, containsAll(belge.keys));
    });

    test('deneme hesabının e-postası: mevcut örnek kullanıcı kullanılır, rol belgeden gelir', () {
      Kullanici deniz = kullanicilar.firstWhere((k) => k.eposta == 'ogrenci@kampus360.edu.tr');
      int adet = kullanicilar.length;
      Kullanici k = profildenKullanici(
        {'adSoyad': 'Deniz Yaman'},
        eposta: 'OGRENCI@kampus360.edu.tr', // büyük/küçük harf fark etmez
        rol: rolKulupYoneticisi,
      );
      expect(identical(k, deniz), isTrue); // kulüp üyelikleri vb. bu nesneye bağlı
      expect(k.rol, rolKulupYoneticisi);
      expect(kullanicilar.length, adet);
    });

    test('yeni hesap: profilden kullanıcı kurulur ve listeye eklenir', () {
      Kullanici k = profildenKullanici(
        {
          'adSoyad': 'Yeni Öğrenci',
          'ogrenciNo': '200000001',
          'bolum': 'Fizik',
          'ilgiAlanlari': ['Spor', 'Müzik'],
        },
        eposta: 'yeni@kampus360.edu.tr',
        askiNedeni: 'Kural ihlali',
      );
      expect(k.adSoyad, 'Yeni Öğrenci');
      expect(k.bolum, 'Fizik');
      expect(k.ilgiAlanlari, ['Spor', 'Müzik']);
      expect(k.rol, rolOgrenci);
      expect(k.sifre, isEmpty); // şifre uygulamada tutulmaz
      expect(k.askiNedeni, 'Kural ihlali');
      expect(kullanicilar, contains(k));
    });

    test('tanınmayan rol değeri öğrenci sayılır', () {
      Kullanici k = profildenKullanici({}, eposta: 'x@kampus360.edu.tr', rol: 'Süper Admin');
      expect(k.rol, rolOgrenci);
      expect(k.adSoyad, 'x'); // ad yoksa e-postanın baş kısmı
    });
  });

  group('profil ve ayarların kalıcılığı', () {
    test('ayar belgesi gizlilik ve bildirim tercihlerini içerir, kurallardaki listede kalır', () {
      Kullanici k = kullanicilar.first;
      Map<String, dynamic> ayar = ayarBelgesi(k);
      expect(ayar.keys, containsAll(['kesfedilebilir', 'profilGorunurlugu', 'bildirimTercihleri']));
      expect(profilAlanlari, containsAll(profilBelgesi(k).keys));
      // kopya: belgeyi değiştirmek kullanıcıyı değiştirmez
      (ayar['bildirimTercihleri'] as Map<String, bool>)[bildirimMesaj] = false;
      expect(k.bildirimTercihleri[bildirimMesaj], isTrue);
    });

    test('belgeden uygulama: olan alanlar yazılır, olmayanlar korunur, geçersizler yok sayılır',
        () {
      Kullanici k = Kullanici(
        adSoyad: 'Eski Ad',
        ogrenciNo: '1',
        eposta: 'a@kampus360.edu.tr',
        sifre: '',
        rol: rolOgrenci,
        biyografi: 'Korunacak biyografi',
      );
      profiliUygula(k, {
        'adSoyad': 'Yeni Ad',
        'kesfedilebilir': false,
        'profilGorunurlugu': 'gizli', // geçersiz değer
        'akademikBilgiGoster': 'evet', // yanlış tür
        'bildirimTercihleri': {bildirimMesaj: false, bildirimTakip: 'hayır'},
        'eposta': 'baska@kampus360.edu.tr', // e-posta belgeden değişmez
      });
      expect(k.adSoyad, 'Yeni Ad');
      expect(k.biyografi, 'Korunacak biyografi');
      expect(profilBelgesi(k).containsKey('universiteAdi'), isFalse); // eski hesapta alan yok
      profiliUygula(k, {'universiteAdi': 'Örnek Üniversitesi'});
      expect(profilBelgesi(k)['universiteAdi'], 'Örnek Üniversitesi');
      expect(k.kesfedilebilir, isFalse);
      expect(k.profilGorunurlugu, profilHerkeseAcik);
      expect(k.akademikBilgiGoster, isTrue);
      expect(k.bildirimTercihleri[bildirimMesaj], isFalse);
      expect(k.bildirimTercihleri[bildirimTakip], isTrue);
      expect(k.eposta, 'a@kampus360.edu.tr');
    });

    test('doğrulanmış e-posta değişikliği: eski adresli kullanıcı bulunur, yeni adrese geçer', () {
      Kullanici deniz = kullanicilar.firstWhere((k) => k.eposta == 'ogrenci@kampus360.edu.tr');
      Kullanici k = profildenKullanici(
        {'adSoyad': 'Deniz Yaman'},
        eposta: 'deniz.yeni@kampus360.edu.tr',
        eskiEposta: 'ogrenci@kampus360.edu.tr',
      );
      expect(identical(k, deniz), isTrue);
      expect(deniz.eposta, 'deniz.yeni@kampus360.edu.tr');
      deniz.eposta = 'ogrenci@kampus360.edu.tr';
    });

    test('örnek veri modunda profil ve ayar kaydı hemen başarılı', () async {
      Kullanici k = kullanicilar.first;
      expect((await profiliKaydet(k, {'adSoyad': 'X'})).basariliMi, isTrue);
      expect((await ayarlariKaydet(k)).basariliMi, isTrue);
      expect(k.adSoyad, 'Deniz Yaman'); // ekran uygular, servis değil
    });

    test('veritabanı hata kodları da Türkçe', () {
      expect(hataMesaji('unavailable').hata, 'Sunucuya ulaşılamadı');
      expect(hataMesaji('permission-denied').hata, 'Bu işlem için yetkin yok');
    });
  });

  group('örnek veri modu akışları', () {
    test('giriş: doğru bilgide kullanıcı, yanlışta hata', () async {
      KimlikSonucu dogru = await girisYap('ogrenci@kampus360.edu.tr', '123456');
      expect(dogru.kullanici?.adSoyad, 'Deniz Yaman');
      KimlikSonucu yanlis = await girisYap('ogrenci@kampus360.edu.tr', 'yanlis1');
      expect(yanlis.hata, 'E-posta veya şifre hatalı');
    });

    test('kayıt: yeni e-posta eklenir, kayıtlı e-posta reddedilir', () async {
      Kullanici yeni = Kullanici(
        adSoyad: 'Deneme',
        ogrenciNo: '1',
        eposta: 'deneme@kampus360.edu.tr',
        sifre: 'sifre123',
        rol: rolOgrenci,
      );
      expect((await kayitOl(yeni, 'sifre123')).basariliMi, isTrue);
      expect(epostaKayitliMi('deneme@kampus360.edu.tr'), isTrue);
      expect((await kayitOl(yeni, 'sifre123')).hata, 'Bu e-posta ile zaten kayıt olunmuş');
    });

    test('şifre değiştirme: mevcut şifre yanlışsa değişmez', () async {
      Kullanici deniz = kullanicilar.firstWhere((k) => k.eposta == 'ogrenci@kampus360.edu.tr');
      aktifKullanici = deniz;
      expect((await sifreDegistir('yanlis', 'yeni1234')).hata, 'Mevcut şifre yanlış');
      expect(deniz.sifre, '123456');
      expect((await sifreDegistir('123456', 'yeni1234')).basariliMi, isTrue);
      expect(deniz.sifre, 'yeni1234');
      deniz.sifre = '123456';
    });

    test('yeni şifre en az 8 karakter; kısa şifreli eski hesap girmeye devam eder', () async {
      Kullanici yeni = Kullanici(
          adSoyad: 'Kısa', ogrenciNo: '2', eposta: 'kisa@x.edu.tr', sifre: '', rol: rolOgrenci);
      expect((await kayitOl(yeni, '1234567')).hata, 'Şifre çok zayıf');
      expect(epostaKayitliMi('kisa@x.edu.tr'), isFalse);
      aktifKullanici = kullanicilar.firstWhere((k) => k.eposta == 'ogrenci@kampus360.edu.tr');
      expect((await sifreDegistir('123456', '1234567')).hata, 'Şifre çok zayıf');
      expect((await girisYap('ogrenci@kampus360.edu.tr', '123456')).basariliMi, isTrue);
    });

    test('şifre sıfırlama çevrimdışıyken açıkça söylenir', () async {
      KimlikSonucu s = await sifreSifirlamaGonder('ogrenci@kampus360.edu.tr');
      expect(s.basariliMi, isFalse);
      expect(s.hata, 'Şu an çevrimdışısın');
    });

    test('çıkış aktif kullanıcıyı temizler', () async {
      aktifKullanici = kullanicilar.first;
      await cikisYap();
      expect(aktifKullanici, isNull);
    });
  });
}
