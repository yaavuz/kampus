// FOTOĞRAF TESTLERİ: yüklemeden önce gizli bilgilerin silinmesi, boyut sınırı, seçim penceresi
// ve yüklenen fotoğrafın ekranlarda gösterilmesi. Sunucu tarafı: test_kurallar/ ve test_emulator/.
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_a_kulupler/kulup_verileri.dart';
import 'package:kampus360/modul_b_etkinlikler/etkinlik_verileri.dart';
import 'package:kampus360/modul_e_profil/profil_bilesenleri.dart';
import 'package:kampus360/modul_e_profil/profil_duzenle_ekrani.dart';
import 'package:kampus360/modul_p_hikayeler/hikaye_ekle_ekrani.dart';
import 'package:kampus360/ortak/fotograf.dart';
import 'package:kampus360/ortak/fotograf_sec.dart';
import 'package:kampus360/ortak/kimlik_servisi.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';

final Uint8List kapak = File('assets/images/kapaklar/kodlama.jpg').readAsBytesSync();

// Telefonun yaptığı gibi: yön (6) ve konum içeren EXIF ile yorum eklenmiş JPEG
Uint8List konumluFotograf() {
  List<int> exif = [
    0x49, 0x49, 0x2A, 0, 8, 0, 0, 0, // küçük uçlu başlık
    1, 0, 0x12, 0x01, 3, 0, 1, 0, 0, 0, 6, 0, 0, 0, 0, 0, 0, 0,
    ...'GIZLIKONUM'.codeUnits,
  ];
  List<int> yorum = 'GIZLICIHAZ'.codeUnits;
  return Uint8List.fromList([
    0xFF, 0xD8, 0xFF, 0xE1, 0, exif.length + 8, ...'Exif'.codeUnits, 0, 0, ...exif, //
    0xFF, 0xFE, 0, yorum.length + 2, ...yorum,
    ...kapak.skip(2),
  ]);
}

bool icerir(Uint8List v, String yazi) => String.fromCharCodes(v).contains(yazi);

Future<ui.Image> coz(Uint8List v) async =>
    (await (await ui.instantiateImageCodec(v)).getNextFrame()).image;

void main() {
  group('Yüklemeye hazırlık', () {
    test('konum ve cihaz bilgisi silinir, fotoğrafın yönü ve görüntüsü kalır', () async {
      Uint8List ham = konumluFotograf();
      expect(icerir(ham, 'GIZLIKONUM') && icerir(ham, 'GIZLICIHAZ'), isTrue);
      Uint8List temiz = await fotografHazirla(ham);
      expect(icerir(temiz, 'GIZLIKONUM'), isFalse);
      expect(icerir(temiz, 'GIZLICIHAZ'), isFalse);
      ui.Image once = await coz(ham), sonra = await coz(temiz), duz = await coz(kapak);
      expect((sonra.width, sonra.height), (once.width, once.height));
      expect((sonra.width, sonra.height), (duz.height, duz.width)); // yön 6: yan çevrilir
    });

    test('dosyanın sonuna eklenmiş gizli veri de atılır', () async {
      Uint8List ekli = Uint8List.fromList([...kapak, ...'EKLENTI'.codeUnits]);
      Uint8List temiz = await fotografHazirla(ekli);
      expect(icerir(temiz, 'EKLENTI'), isFalse);
      expect((await coz(temiz)).width, (await coz(kapak)).width);
    });

    test('büyük PNG sınırın altına küçültülür', () async {
      // Rastgele noktalar: sıkıştırılamayan en kötü durum
      Random r = Random(1);
      ui.ImmutableBuffer tampon = await ui.ImmutableBuffer.fromUint8List(Uint8List.fromList([
        for (int i = 0; i < 1200 * 900; i++) ...[r.nextInt(256), r.nextInt(256), i % 256, 255]
      ]));
      ui.Codec c = await ui.ImageDescriptor.raw(tampon,
              width: 1200, height: 900, pixelFormat: ui.PixelFormat.rgba8888)
          .instantiateCodec();
      ByteData? png =
          await (await c.getNextFrame()).image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List ham = png!.buffer.asUint8List();
      expect(ham.length, greaterThan(fotografEnFazlaBoyut));
      Uint8List kucuk = await fotografHazirla(ham);
      expect(kucuk.length, lessThanOrEqualTo(fotografEnFazlaBoyut));
      ui.Image resim = await coz(kucuk);
      expect(resim.width / resim.height, closeTo(4 / 3, 0.02));
    });

    test('fotoğraf olmayan ya da yarım kalmış dosya reddedilir', () async {
      for (Uint8List kotu in [Uint8List(0), Uint8List.fromList('merhaba'.codeUnits)]) {
        await expectLater(fotografHazirla(kotu), throwsA(isA<FotografHatasi>()));
      }
      expect(gizliBilgileriSil(Uint8List.sublistView(kapak, 0, 40)), isNull);
    });
  });

  test('adres denetimi: yalnızca yüklenen fotoğraf ve hazır görsel gösterilir', () async {
    String yol = await fotografYukle(kapak);
    expect(yuklenenFotografMi(yol), isTrue);
    expect(gorselGosterilirMi(yol), isTrue);
    expect(gorselGosterilirMi('assets/images/kapaklar/kodlama.jpg'), isTrue);
    for (String? kotu in [null, '', 'Kamera', 'Galeri', 'https://x.com/a.jpg', 'foto:a/b']) {
      expect(gorselGosterilirMi(kotu), isFalse, reason: '$kotu');
    }
    fotografSil(yol);
    await expectLater(fotografOku(yol), throwsA(isA<FotografHatasi>()));
  });

  test('yüklenen afiş ve kapak eskisinin yerine geçer; eski kayıtta ilk görsel kalır', () {
    Etkinlik e = etkinlikler.firstWhere((e) => e.gorsel != null);
    Kulup k = kulupler.firstWhere((k) => k.gorsel != null);
    String yol = 'foto:${'a' * 20}';
    addTearDown(() {
      e.afisKaynagi = null;
      k
        ..kapakKaynagi = null
        ..logoKaynagi = null;
    });
    e.afisKaynagi = 'Kamera';
    k
      ..kapakKaynagi = 'Galeri'
      ..logoKaynagi = 'Galeri';
    expect((e.kapak, k.kapak, k.logo), (e.gorsel, k.gorsel, null));
    e.afisKaynagi = yol;
    k
      ..kapakKaynagi = yol
      ..logoKaynagi = yol;
    expect((e.kapak, k.kapak, k.logo), (yol, yol, yol));
  });

  test('profil fotoğrafı belgede saklanır, eski belge mevcut fotoğrafı silmez', () {
    Kullanici k =
        Kullanici(adSoyad: 'A B', ogrenciNo: '1', eposta: 'a@b.c', sifre: '', rol: rolOgrenci)
          ..fotograf = 'foto:${'a' * 20}';
    expect(profilBelgesi(k)['fotograf'], k.fotograf);
    expect(profilAlanlari, contains('fotograf'));
    profiliUygula(k, {'adSoyad': 'A B'});
    expect(k.fotograf, isNotNull);
    profiliUygula(k, {'fotograf': null});
    expect(k.fotograf, isNull);
  });

  group('Seçim', () {
    setUp(() => aktifKullanici = kullanicilar[0]);
    tearDown(() => kullanicilar[0].fotograf = null);
    fotografiTaklitEt();

    testWidgets('profil: çekilen fotoğraf önizlemede görünür, kaldırılınca baş harfler döner',
        (tester) async {
      List<bool> istekler = [];
      fotografAl = ({required bool kamera}) async {
        istekler.add(kamera);
        return kapak;
      };
      await tester.pumpWidget(const MaterialApp(home: ProfilDuzenleEkrani()));
      ProfilFotografi foto() => tester.widget(find.byType(ProfilFotografi).first);
      expect(foto().fotograf, isNull);
      await tester.tap(find.byType(ProfilFotografi).first);
      await tester.pumpAndSettle();
      expect(find.text('Fotoğrafı kaldır'), findsNothing);
      await tester.tap(find.text('Kamerayla çek'));
      await tester.pumpAndSettle();
      expect(istekler, [true]);
      expect(yuklenenFotografMi(foto().fotograf), isTrue);
      expect(find.text('Fotoğraf yükleniyor'), findsNothing);
      await tester.tap(find.byType(ProfilFotografi).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fotoğrafı kaldır'));
      await tester.pumpAndSettle();
      expect(foto().fotograf, isNull);
    });

    testWidgets('vazgeçme, izin verilmemesi ve bozuk dosya: fotoğraf eklenmez, uygulama durmaz',
        (tester) async {
      Object? sonuc = 'yok';
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => sonuc = await fotografSec(context),
              child: const Text('aç'),
            ),
          ),
        ),
      ));
      Future<void> sec(String secenek) async {
        sonuc = 'yok';
        await tester.tap(find.text('aç'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(secenek));
        // Örnek galerinin yükleniyor çarkı testte durmaz: pumpAndSettle kullanılamaz
        for (int i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      fotografAl = ({required bool kamera}) async => null;
      await sec('Galeriden seç');
      expect(sonuc, isNull);

      fotografAl =
          ({required bool kamera}) async => throw PlatformException(code: 'camera_access_denied');
      await sec('Kamerayla çek');
      expect(sonuc, isNull);
      expect(find.textContaining('kamera iznini kontrol et'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 6));

      await sec('Örnek fotoğraflar');
      expect(find.text('Uygulamadaki örnek fotoğraflar'), findsOneWidget);
      await tester.tap(find.byWidgetPredicate((w) => '${w.key}'.contains('galeri-assets')).first);
      await tester.pumpAndSettle();
      expect(sonuc, startsWith('assets/images/kapaklar/'));
    });

    testWidgets('hikâye: kamera ve galeri yalnızca fotoğraf hikâyesinde vardır', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: HikayeEkleEkrani()));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('hikaye-kamera')), findsOneWidget);
      expect(find.byKey(const ValueKey('hikaye-telefon-galerisi')), findsOneWidget);
      await tester.tap(find.text('Video'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const ValueKey('hikaye-kamera')), findsNothing);
    });

    testWidgets('yüklenen fotoğraf gerçekten çizilir', (tester) async {
      await tester.runAsync(() async {
        String yol = await fotografYukle(kapak);
        await tester.pumpWidget(MaterialApp(home: Fotograf(yol: yol)));
        await precacheImage(YuklenenFotograf(yol), tester.element(find.byType(Fotograf)));
      });
      await tester.pump();
      expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    });
  });
}
