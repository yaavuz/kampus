// BİRİM TESTLERİ (unit test): Uygulamadaki kuralların doğru çalıştığını kontrol eder.
// Çalıştırmak için: flutter test
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_d_duyurular/duyuru_verileri.dart';
import 'package:kampus360/ortak/yardimcilar.dart';

// Testlerde kullanılacak örnek etkinlik oluşturan yardımcı fonksiyon
Etkinlik ornekEtkinlik({int kontenjan = 10, int katilimci = 0, DateTime? tarih}) {
  return Etkinlik(
    ad: 'Test Etkinliği',
    tur: 'Etkinlik',
    tarih: tarih ?? DateTime(2026, 12, 1, 10, 0),
    yer: 'Amfi 1',
    kontenjan: kontenjan,
    katilimciSayisi: katilimci,
    aciklama: 'Test',
    duzenleyen: 'Test Kulübü',
    ikon: Icons.event,
    renk: Colors.white,
    ikonRengi: Colors.black,
  );
}

void main() {
  group('Kontenjan kuralı', () {
    test('Katılımcı kontenjandan azsa etkinlik dolu değildir', () {
      expect(kontenjanDoluMu(ornekEtkinlik(kontenjan: 40, katilimci: 32)), false);
    });

    test('Katılımcı kontenjana ulaşınca etkinlik doludur', () {
      expect(kontenjanDoluMu(ornekEtkinlik(kontenjan: 80, katilimci: 80)), true);
    });

    test('Yer varsa öğrenci katılımcı olur ve sayı 1 artar', () {
      Etkinlik etkinlik = ornekEtkinlik(kontenjan: 2, katilimci: 1);
      Katilim katilim = katilimOlustur(etkinlik, 'A', '100000001', '05550000000', 'a@x.com');
      expect(katilim.durum, durumKatiliyor);
      expect(etkinlik.katilimciSayisi, 2);
    });

    test('Kontenjan doluysa öğrenci yedek olur, katılımcı sayısı kontenjanı aşmaz', () {
      Etkinlik etkinlik = ornekEtkinlik(kontenjan: 2, katilimci: 2);
      Katilim katilim = katilimOlustur(etkinlik, 'B', '100000002', '05550000000', 'b@x.com');
      expect(katilim.durum, durumYedek);
      expect(katilim.yedekSirasi, 1);
      expect(etkinlik.katilimciSayisi, 2);
    });

    test('Kontenjan yazısı dolu etkinlikte "(dolu)" içerir', () {
      expect(kontenjanYazisi(ornekEtkinlik(kontenjan: 80, katilimci: 80)), '80/80 (dolu)');
      expect(kontenjanYazisi(ornekEtkinlik(kontenjan: 40, katilimci: 32)), '32/40');
    });
  });

  group('Yaklaşan / geçmiş etkinlik ayrımı', () {
    DateTime bugunTest = DateTime(2026, 11, 24);

    test('Bugünden sonraki etkinlik yaklaşandır', () {
      expect(yaklasanMi(ornekEtkinlik(tarih: DateTime(2026, 11, 28, 14)), bugunTest), true);
    });

    test('Bugünden önceki etkinlik geçmiştir', () {
      expect(yaklasanMi(ornekEtkinlik(tarih: DateTime(2026, 11, 15, 9)), bugunTest), false);
    });
  });

  group('Form doğrulama', () {
    test('Öğrenci numarası 9 haneli olmalı', () {
      expect(ogrenciNoKontrol('123456789'), null);
      expect(ogrenciNoKontrol('3002'), 'Öğrenci numarası 9 haneli olmalı.');
      expect(ogrenciNoKontrol('30022500a'), 'Öğrenci numarası 9 haneli olmalı.');
    });

    test('E-posta @ ve nokta içermeli', () {
      expect(epostaKontrol('ogrenci@kampus360.edu.tr'), null);
      expect(epostaKontrol('ogrenci'), isNotNull);
    });

    test('Başvuru nedeni en az 20 karakter olmalı', () {
      expect(nedenKontrol('kısa'), isNotNull);
      expect(nedenKontrol('Flutter öğrenmek istiyorum çünkü'), null);
    });

    test('Telefon 05 ile başlayan 11 hane olmalı', () {
      expect(telefonKontrol('0555 123 45 67'), null);
      expect(telefonKontrol('12345'), isNotNull);
    });

    test('Tarih ve saat yazısı DateTime değerine çevrilir', () {
      expect(tarihVeSaatiCevir('28.11.2026', '14:00'), DateTime(2026, 11, 28, 14, 0));
      expect(tarihVeSaatiCevir('31.02.2026', '14:00'), null); // olmayan tarih
      expect(tarihVeSaatiCevir('28-11-2026', '14:00'), null); // yanlış biçim
      expect(tarihVeSaatiCevir('28.11.2026', '25:00'), null); // yanlış saat
    });
  });

  group('Duyuru türleri', () {
    test('Uygulama duyuruları ayrı bölümde, resmî ve kulüp duyuruları kendi bölümünde', () {
      expect(duyuruTuru(duyurular.firstWhere((d) => d.uygulama)), 'UYGULAMA');
      expect(duyuruTuru(duyurular.firstWhere((d) => d.resmi)), 'RESMİ');
      expect(duyuruTuru(duyurular.firstWhere((d) => !d.resmi && !d.uygulama)), 'KULÜP DUYURULARI');
    });
  });

  group('Türkçe yardımcılar', () {
    test('Türkçe büyük harf i → İ yapar', () {
      expect(turkceBuyukHarf('Yazılım ve Mobil Kulübü'), 'YAZILIM VE MOBİL KULÜBÜ');
    });

    test('Arama büyük/küçük harf ayırmaz', () {
      expect(aramayaUyuyorMu('Flutter Atölyesi', 'atö'), true);
      expect(aramayaUyuyorMu('İzmir Gezisi', 'izmir'), true);
      expect(aramayaUyuyorMu('Tiyatro Kulübü', 'satranç'), false);
    });
  });
}
