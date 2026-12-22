import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_deposu.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_a_kulupler/kulup_yetkileri.dart';
import 'package:kampus360/ortak/kullanici.dart';

Kulup _ornekKulup() => Kulup(
      ad: 'Satranç Kulübü',
      kategori: 'Teknoloji',
      uyeSayisi: 12,
      toplanti: 'Cuma 15:00',
      yer: 'Kütüphane',
      aciklama: 'Haftalık turnuva',
      ikon: Icons.extension,
      renk: Colors.grey,
      ikonRengi: Colors.black,
      dogrulandi: true,
      uyeler: ['Can Demir', 'Elif Kaya'],
      baskanEposta: 'can@kampus360.edu.tr',
      yonetimEkibi: [
        KulupYonetici(
          eposta: 'elif@kampus360.edu.tr',
          gorev: 'Yardımcı',
          yetkiler: {yetkiUyeYonet, yetkiDuyuruYayimla},
          kimlik: 'uid-elif',
        ),
      ],
      uyeBilgileri: {
        'Elif Kaya': UyeBilgisi(gorev: 'Sayman', askiBitis: DateTime(2027, 1, 5), askiNedeni: 'x'),
      },
    );

// Kancalar çağrıldı mı? (veritabanı yerine sayan sahte kaydedici)
class _SayanKaydedici implements KulupKaydedici {
  final List<String> olaylar = [];
  @override
  void kulup(Kulup kulup) => olaylar.add('kulup');
  @override
  void kulupSilindi(Kulup kulup) => olaylar.add('silindi');
  @override
  void basvuru(Kulup kulup, Basvuru basvuru) => olaylar.add('basvuru:${basvuru.durum}');
  @override
  void davet(Kulup kulup, KulupDaveti davet) => olaylar.add('davet:${davet.durum}');
  @override
  void davetKabul(Kulup kulup, KulupDaveti davet) => olaylar.add('davetKabul');
  @override
  void talep(Kulup kulup, BaskanlikTalebi talep) => olaylar.add('talep');
  @override
  void islem(Kulup kulup, IslemKaydi kayit) => olaylar.add('islem');
}

void main() {
  test('kulüp kimliği Türkçe harflerden sade ve kalıcı üretilir', () {
    expect(kulupKimligiUret('Satranç Kulübü'), 'satranc-kulubu');
    expect(kulupKimligiUret('Dağcılık ve Doğa Sporları'), 'dagcilik-ve-doga-sporlari');
    expect(kulupKimligiUret('İŞLETME  Kulübü!'), 'isletme-kulubu');
    expect(kulupKimligiUret('!!!'), 'kulup');
  });

  test('üyeler e-postayla değil kimlikle saklanır; hesabı bilinmeyen üye ad: anahtarı alır', () {
    Kulup k = _ornekKulup();
    Map<String, dynamic> belge = kulupBelgesi(k, benimKimligim: 'uid-can', benimAdim: 'Can Demir');
    expect(belge['uyeler'], {'uid-can': 'Can Demir', 'ad:Elif Kaya': 'Elif Kaya'});
    expect(belge['uyeGorevleri'], {'ad:Elif Kaya': 'Sayman'});
    expect(belge['uyeAskilari'].keys, ['ad:Elif Kaya']);
    expect('${belge['uyeler']}', isNot(contains('@'))); // e-posta yok
    expect(belge['yetkiHaritasi'], {
      'uid-elif': [yetkiDuyuruYayimla, yetkiUyeYonet]..sort(),
    });
    // Bir kez belirlenen anahtar sonra da aynı kalır
    expect(kulupBelgesi(k)['uyeler'], belge['uyeler']);
  });

  test('veritabanı belgesi geri okununca kulüp aynı kalır, ikon ve renk korunur', () {
    Kulup kaynak = _ornekKulup();
    Map<String, dynamic> belge =
        kulupBelgesi(kaynak, benimKimligim: 'uid-can', benimAdim: 'Can Demir');

    Kulup hedef = _ornekKulup()
      ..ad = 'Eski ad'
      ..uyeler = ['Elif Kaya']
      ..uyeBilgileri = {}
      ..yonetimEkibi = [];
    kulubuUygula(hedef, 'satranc-kulubu', belge);
    expect(hedef.belgeKimligi, 'satranc-kulubu');
    expect(hedef.ad, 'Satranç Kulübü');
    expect(hedef.uyeler, ['Elif Kaya', 'Can Demir']); // önceki sıra korunur, yeni sona
    expect(hedef.uyeAnahtarlari['Can Demir'], 'uid-can');
    expect(hedef.uyeBilgileri['Elif Kaya']!.gorev, 'Sayman');
    expect(hedef.uyeBilgileri['Elif Kaya']!.askiBitis, DateTime(2027, 1, 5));
    expect(hedef.yonetimEkibi.single.yetkiler, {yetkiUyeYonet, yetkiDuyuruYayimla});
    expect(hedef.ikon, Icons.extension);
    // Tekrar yazınca aynı belge çıkar (değişmeyen alan gönderilmez)
    expect(degerlerAyni(kulupBelgesi(hedef), belge), isTrue);
  });

  test('ad benzerliği üyelik vermez: aynı adlı üye "(2)" ile ayrılır, veritabanında adı değişmez',
      () {
    Kulup kaynak = _ornekKulup();
    Map<String, dynamic> belge = kulupBelgesi(kaynak)
      ..['uyeler'] = {'uid-1': 'Ali Yılmaz', 'uid-2': 'Ali Yılmaz', 'ad:Elif Kaya': 'Elif Kaya'};

    // Giriş yapan Ali kulüpte değil: listedeki iki Ali de başkası
    Kulup disaridan = _ornekKulup();
    kulubuUygula(disaridan, 'k', belge, benimKimligim: 'uid-3', benimAdim: 'Ali Yılmaz');
    expect(disaridan.uyeler, isNot(contains('Ali Yılmaz')));
    expect(disaridan.uyeler.length, 3);

    // Giriş yapan ikinci Ali: kendi adı kendi kimliğinde
    Kulup iceriden = _ornekKulup();
    kulubuUygula(iceriden, 'k', belge, benimKimligim: 'uid-2', benimAdim: 'Ali Yılmaz');
    expect(iceriden.uyeAnahtarlari['Ali Yılmaz'], 'uid-2');
    expect(iceriden.uyeAnahtarlari['Ali Yılmaz (2)'], 'uid-1');

    // Geri yazılınca iki kayıt da gerçek adıyla durur, kimse silinmez
    expect(degerlerAyni(kulupBelgesi(iceriden)['uyeler'], belge['uyeler']), isTrue);
    expect(degerlerAyni(kulupBelgesi(disaridan)['uyeler'], belge['uyeler']), isTrue);
  });

  test('aynı adlı kişinin başvurusu kabul edilince ayrı üye olur; çıkarılınca yalnızca o gider',
      () {
    Kulup k = kulupler.firstWhere((k) => k.baskanEposta == 'yonetici@kampus360.edu.tr');
    Kullanici baskan = kullanicilar.firstWhere((u) => u.eposta == k.baskanEposta);
    String ad = k.uyeler.firstWhere((a) => a != baskan.adSoyad && a != 'Elif Kaya');
    int sayi = k.uyeSayisi;
    Basvuru b = Basvuru(
      kulupAdi: k.ad,
      adSoyad: ad,
      ogrenciNo: '1',
      bolum: 'Fizik',
      neden: 'Merak',
      durum: durumBeklemede,
      tarih: '1 Ocak',
      basvuranEposta: 'adas@x.tr',
    )..basvuranKimlik = 'uid-adas';
    basvurular.add(b);
    addTearDown(() => basvurular.remove(b));

    basvuruyuSonuclandir(k, b, true, yapan: baskan);
    expect(k.uyeSayisi, sayi + 1);
    expect(uyeKimligi(k, '$ad (2)'), 'uid-adas');
    expect(kulupBelgesi(k)['uyeler']['uid-adas'], ad);

    uyeyiCikar(k, '$ad (2)', yapan: baskan);
    expect(k.uyeler, contains(ad));
    expect(k.uyeSayisi, sayi);
    expect(uyeKimligi(k, '$ad (2)'), isNull);
  });

  test('yalnızca değişen kişi yazılır, üye sayısı sunucudakine eklenir', () {
    Map<String, dynamic> eski = kulupBelgesi(_ornekKulup());
    Kulup k = _ornekKulup();
    k.uyeler.add('Yeni Üye');
    k.uyeAnahtarlari['Yeni Üye'] = 'uid-yeni';
    k.uyeler.remove('Elif Kaya');
    k.uyeBilgileri.remove('Elif Kaya');
    k.uyeSayisi += 3;
    k.aciklama = 'Yeni açıklama';
    Map<FieldPath, Object?> fark = kulupFarki(eski, kulupBelgesi(k));
    expect(fark, {
      FieldPath(const ['uyeler', 'uid-yeni']): 'Yeni Üye',
      FieldPath(const ['uyeler', 'ad:Elif Kaya']): FieldValue.delete(),
      FieldPath(const ['uyeGorevleri', 'ad:Elif Kaya']): FieldValue.delete(),
      FieldPath(const ['uyeAskilari', 'ad:Elif Kaya']): FieldValue.delete(),
      FieldPath(const ['uyeSayisi']): FieldValue.increment(3),
      FieldPath(const ['aciklama']): 'Yeni açıklama',
    });
    expect(kulupFarki(eski, eski), isEmpty);
  });

  test('e-postası değişen başkan kimliğinden tanınır', () {
    Kulup k = _ornekKulup()..baskanKimlik = 'uid-can';
    Map<String, dynamic> belge = kulupBelgesi(k);
    kulubuUygula(k, 'k', belge,
        benimKimligim: 'uid-can', benimAdim: 'Can Demir', benimEpostam: 'yeni@x.tr');
    expect(k.baskanEposta, 'yeni@x.tr');
    kulubuUygula(k, 'k', belge,
        benimKimligim: 'uid-elif', benimAdim: 'Elif Kaya', benimEpostam: 'elif2@x.tr');
    expect(k.baskanEposta, 'can@kampus360.edu.tr');
    expect(k.yonetimEkibi.single.eposta, 'elif2@x.tr');
  });

  test('e-postasını doğrulamayan hesap kulübe başvuramaz', () {
    Kullanici can = kullanicilar.firstWhere((u) => u.eposta == 'can@kampus360.edu.tr');
    can.epostaDogrulandi = false;
    addTearDown(() => can.epostaDogrulandi = true);
    Kulup k = kulupler.firstWhere((k) => k.uyelikAcik && !kulupUyesiMi(k, can));
    int adet = basvurular.length;
    expect(
      () => uyelikBasvurusuYap(
        k,
        Basvuru(
          kulupAdi: k.ad,
          adSoyad: can.adSoyad,
          ogrenciNo: can.ogrenciNo,
          bolum: '',
          neden: 'Merak',
          durum: durumBeklemede,
          tarih: '',
          basvuranEposta: can.eposta,
        ),
        yapan: can,
      ),
      throwsA(isA<YetkiHatasi>().having((h) => h.mesaj, 'mesaj', contains('doğrula'))),
    );
    expect(basvurular.length, adet);
  });

  test('başvurudaki kimlik, kabul edilen üyenin anahtarı olur', () {
    Kulup k = _ornekKulup();
    Basvuru b = Basvuru(
      kulupAdi: k.ad,
      adSoyad: 'Yeni Öğrenci',
      ogrenciNo: '1',
      bolum: 'Fizik',
      neden: 'Merak',
      durum: durumKabul,
      tarih: '1 Ocak',
      basvuranEposta: 'yeni@kampus360.edu.tr',
    )..basvuranKimlik = 'uid-yeni';
    basvurular.add(b);
    addTearDown(() => basvurular.remove(b));
    k.uyeler.add('Yeni Öğrenci');
    expect(kulupBelgesi(k)['uyeler']['uid-yeni'], 'Yeni Öğrenci');
  });

  test('başvuru, davet ve talep belgeleri geri okunabilir', () {
    Kulup k = _ornekKulup();
    Basvuru b = Basvuru(
      kulupAdi: k.ad,
      adSoyad: 'A',
      ogrenciNo: '1',
      bolum: 'B',
      neden: 'C',
      durum: durumBeklemede,
      tarih: '2 Ocak',
      basvuranEposta: 'a@kampus360.edu.tr',
    );
    Basvuru okunan = basvuruOku(k, 'b1', basvuruBelgesi(b, 'satranc-kulubu'));
    expect([okunan.belgeKimligi, okunan.adSoyad, okunan.durum], ['b1', 'A', durumBeklemede]);

    KulupDaveti d = KulupDaveti(
      kulupAdi: k.ad,
      eposta: 'a@kampus360.edu.tr',
      davetEden: 'Can Demir',
      tarih: DateTime(2026, 12, 1),
    );
    Map<String, dynamic> davet = davetBelgesi(d, 'satranc-kulubu');
    expect(davet['tarih'], isA<Timestamp>());
    expect(davetOku(k, davet).durum, davetBekliyor);

    BaskanlikTalebi t = BaskanlikTalebi(
      kulupAdi: k.ad,
      mevcutBaskanEposta: 'can@kampus360.edu.tr',
      yeniBaskanEposta: 'elif@kampus360.edu.tr',
      gerekce: 'Mezun oluyorum',
      tarih: DateTime(2026, 12, 2),
    );
    expect(talepOku(k, 't1', talepBelgesi(t, 'satranc-kulubu')).yeniBaskanEposta,
        'elif@kampus360.edu.tr');
  });

  test('derin karşılaştırma iç içe harita ve listeleri ayırt eder', () {
    expect(
        degerlerAyni({
          'a': [1, 2]
        }, {
          'a': [1, 2]
        }),
        isTrue);
    expect(
        degerlerAyni({
          'a': [1, 2]
        }, {
          'a': [2, 1]
        }),
        isFalse);
    expect(degerlerAyni({'a': null}, {'b': null}), isFalse);
  });

  test('kurallardan geçen işlemler kaydediciye bildirilir, yetkisiz işlem bildirilmez', () {
    _SayanKaydedici sayan = _SayanKaydedici();
    kulupKaydedici = sayan;
    addTearDown(() => kulupKaydedici = null);

    Kulup k = kulupler.firstWhere((k) => k.baskanEposta == 'yonetici@kampus360.edu.tr');
    Kullanici baskan = kullanicilar.firstWhere((u) => u.eposta == 'yonetici@kampus360.edu.tr');
    Kullanici ogrenci = kullanicilar.firstWhere((u) => u.eposta == 'ogrenci@kampus360.edu.tr');

    expect(() => uyeGoreviBelirle(k, k.uyeler.first, 'Sayman', yapan: ogrenci),
        throwsA(isA<YetkiHatasi>()));
    expect(sayan.olaylar.where((o) => o == 'kulup'), isEmpty);

    String ad = k.uyeler.firstWhere((a) => a != baskan.adSoyad && a != 'Elif Kaya');
    uyeGoreviBelirle(k, ad, 'Sayman', yapan: baskan);
    expect(sayan.olaylar, containsAllInOrder(['kulup', 'islem']));
  });
}
