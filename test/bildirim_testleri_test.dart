// BİLDİRİM SİSTEMİ TESTLERİ (Modül C, Faz 11)
// Merkezi servis (idempotent, kendine yok, engel, tercih), takip / beğeni / yorum / yanıt /
// grup katılımı bildirimleri, anonim kimliğin korunması, kişiye özel okundu durumu,
// tercihlerin okuma anında uygulanması ve bildirim ekranı (Sosyal süzgeci, okunmadı yap).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_c_katilim/bildirim_servisi.dart';
import 'package:kampus360/modul_c_katilim/bildirimler_ekrani.dart';
import 'package:kampus360/modul_c_katilim/katilim_verileri.dart';
import 'package:kampus360/modul_e_profil/bildirim_tercihleri_ekrani.dart';
import 'package:kampus360/modul_j_gonderiler/gonderi_verileri.dart';
import 'package:kampus360/modul_j_gonderiler/iliski_verileri.dart';
import 'package:kampus360/modul_l_gruplar/grup_islemleri.dart';
import 'package:kampus360/modul_l_gruplar/grup_verileri.dart';
import 'package:kampus360/ortak/ortak_widgetlar.dart';
import 'package:kampus360/ortak/kullanici.dart';

import 'gonderi_test_ortak.dart';
import 'kulup_test_ortak.dart';

Iterable<Bildirim> kaynakla(Kullanici k, String onEk) => bildirimler.where(
      (b) => (b.kaynak ?? '').startsWith(onEk) && (b.alicilar?.contains(k.eposta) ?? false),
    );

// Tercihi değiştirir; test bitince eski hâline döner
void tercih(Kullanici k, String anahtar, bool acik) {
  bool? eski = k.bildirimTercihleri[anahtar];
  addTearDown(() =>
      eski == null ? k.bildirimTercihleri.remove(anahtar) : k.bildirimTercihleri[anahtar] = eski);
  k.bildirimTercihleri[anahtar] = acik;
}

int _sayac = 0;
Gonderi denizGonderisi({bool anonim = false}) => gonderiPaylas(
      GonderiBilgisi(metin: 'Bildirim deneme ${_sayac++}', anonim: anonim),
      yapan: deniz,
    );

void main() {
  gonderiVerisiniKoru();
  setUp(() => aktifKullanici = deniz);

  group('Servis', () {
    Bildirim? gonder({String alici = '', String? yapan, String kaynak = 'deneme:1'}) =>
        bildirimGonder(
          alici: alici.isEmpty ? deniz.eposta : alici,
          olay: olayTakip,
          baslik: 'Deneme',
          aciklama: 'Deneme',
          ikon: Icons.info,
          kaynak: kaynak,
          yapan: yapan,
        );

    test('aynı olay iki kez çalışsa da tek bildirim oluşur (idempotent)', () {
      Bildirim? ilk = gonder(yapan: mert.eposta);
      Bildirim? ikinci = gonder(yapan: mert.eposta);
      expect(ilk, isNotNull);
      expect(identical(ilk, ikinci), isTrue);
      expect(kaynakla(deniz, 'deneme:1'), hasLength(1));
    });

    test('kayıt kişiye özeldir: yalnızca alıcı görür', () {
      Bildirim b = gonder(yapan: mert.eposta)!;
      expect(b.alicilar, {deniz.eposta});
      expect(bildirimBanaMi(b, deniz), isTrue);
      expect(bildirimBanaMi(b, mert), isFalse);
    });

    test('kendi eylemine, engelliye ve bilinmeyen kişiye bildirim gitmez', () {
      expect(gonder(yapan: deniz.eposta), isNull);
      expect(gonder(alici: 'yok@kampus360.edu.tr', yapan: mert.eposta), isNull);
      kullaniciyiEngelle(mert.eposta, yapan: deniz);
      expect(gonder(yapan: mert.eposta, kaynak: 'deneme:2'), isNull);
    });

    test('kapatılan türde bildirim oluşturulmaz', () {
      tercih(deniz, bildirimTakip, false);
      expect(gonder(yapan: mert.eposta), isNull);
    });

    test('olay türleri doğru tercihe bağlı', () {
      expect(olayTercihi(olayYanit), bildirimYorum);
      expect(olayTercihi(olayGrupKatilimi), bildirimGrup);
      expect(olayTercihi(olayEtkinlikHatirlatma), bildirimEtkinlik);
      expect(olayTercihi(olayUniversiteDuyurusu), bildirimUniversite);
      expect(olayTercihi(null), isNull); // eski bildirimler kapatılamaz
    });

    test('yeni kullanıcılarda sosyal tercihler açık başlar', () {
      Kullanici k = Kullanici(
          adSoyad: 'Yeni',
          ogrenciNo: '1',
          eposta: 'yeni@x.edu.tr',
          sifre: '123456',
          rol: rolOgrenci);
      for (String a in [bildirimTakip, bildirimBegeni, bildirimYorum, bildirimMesaj]) {
        expect(k.bildirimTercihleri[a], isTrue, reason: a);
      }
    });
  });

  group('Sosyal olaylar', () {
    test('takip: bildirim gider, takipten çıkıp yeniden takip ikinci bildirim üretmez', () {
      if (takipEdiyorMu(mert.eposta, deniz.eposta)) takiptenCik(deniz.eposta, yapan: mert);
      int once = kaynakla(deniz, 'takip:${mert.eposta}').length;
      takipEt(deniz.eposta, yapan: mert);
      takiptenCik(deniz.eposta, yapan: mert);
      takipEt(deniz.eposta, yapan: mert);
      Iterable<Bildirim> liste = kaynakla(deniz, 'takip:${mert.eposta}');
      expect(liste.length, once == 0 ? 1 : once);
      expect(liste.first.aciklama, contains(mert.adSoyad));
      expect(liste.first.olay, olayTakip);
    });

    test('beğeni: sahibine gider; geri alınınca okunmamış bildirim kalkar', () {
      Gonderi g = denizGonderisi();
      expect(begeniyiDegistir(g, yapan: mert), isTrue);
      expect(kaynakla(deniz, 'begeni:${g.id}'), hasLength(1));
      expect(begeniyiDegistir(g, yapan: mert), isFalse);
      expect(kaynakla(deniz, 'begeni:${g.id}'), isEmpty);
    });

    test('beğeni: okunmuş bildirim geri almayla silinmez, tekrar beğeni çoğaltmaz', () {
      Gonderi g = denizGonderisi();
      begeniyiDegistir(g, yapan: mert);
      bildirimiOkunduYap(kaynakla(deniz, 'begeni:${g.id}').single, deniz);
      begeniyiDegistir(g, yapan: mert);
      begeniyiDegistir(g, yapan: mert);
      expect(kaynakla(deniz, 'begeni:${g.id}'), hasLength(1));
    });

    test('kendi gönderisini beğenen bildirim almaz', () {
      Gonderi g = denizGonderisi();
      begeniyiDegistir(g, yapan: deniz);
      expect(kaynakla(deniz, 'begeni:${g.id}'), isEmpty);
    });

    test('tercih kapalıysa beğeni bildirimi oluşmaz', () {
      tercih(deniz, bildirimBegeni, false);
      Gonderi g = denizGonderisi();
      begeniyiDegistir(g, yapan: mert);
      expect(kaynakla(deniz, 'begeni:${g.id}'), isEmpty);
    });

    test('yorum sahibine, yanıt yorumun sahibine gider (aynı kişiye ikisi birden gitmez)', () {
      Gonderi g = denizGonderisi();
      GonderiYorumu y = yorumYap(g, 'Güzel olmuş', yapan: mert);
      expect(kaynakla(deniz, 'yorum:${y.id}').single.olay, olayYorum);

      GonderiYorumu yanit = yorumYap(g, 'Teşekkürler', cevaplanan: y, yapan: deniz);
      Bildirim b = kaynakla(mert, 'yanit:${yanit.id}').single;
      expect(b.olay, olayYanit);
      expect(b.aciklama, contains(deniz.adSoyad));
      expect(kaynakla(deniz, 'yorum:${yanit.id}'), isEmpty); // kendi gönderisi

      // Mert kendi yorumuna yanıt yazarsa kimseye "yanıt" gitmez, sahibe "yorum" gider
      GonderiYorumu ek = yorumYap(g, 'Rica ederim', cevaplanan: y, yapan: mert);
      expect(kaynakla(mert, 'yanit:${ek.id}'), isEmpty);
      expect(kaynakla(deniz, 'yorum:${ek.id}'), hasLength(1));
    });

    test('anonim gönderide sahibin adı bildirimde açıklanmaz', () {
      Gonderi g = denizGonderisi(anonim: true);
      begeniyiDegistir(g, yapan: mert);
      expect(kaynakla(deniz, 'begeni:${g.id}').single.aciklama, contains('anonim'));

      GonderiYorumu y = yorumYap(g, 'Katılıyorum', yapan: mert);
      expect(kaynakla(deniz, 'yorum:${y.id}'), hasLength(1));
      GonderiYorumu yanit = yorumYap(g, 'Sağ ol', cevaplanan: y, yapan: deniz);
      Bildirim b = kaynakla(mert, 'yanit:${yanit.id}').single;
      expect(b.aciklama, contains('Gönderinin yazarı'));
      expect(b.aciklama, isNot(contains(deniz.adSoyad)));
    });

    test('açık gruba katılan için sahip ve moderatörlere tek bildirim', () {
      Grup grup = grupBul(1)!; // açık · sahip Mert
      elif
        ..universiteDogrulama = dogrulamaOnayli
        ..universiteId = 'kampus360-universitesi'
        ..universiteEpostasi = 'elif@ogr.kampus360.edu.tr';
      grubaKatil(grup, yapan: elif);
      Bildirim b = kaynakla(mert, 'grupkatilim:1:${elif.eposta}').single;
      expect(b.olay, olayGrupKatilimi);
      expect(kaynakla(deniz, 'grupkatilim:1:'), isEmpty); // sıradan üye bildirim almaz
    });
  });

  group('Okundu ve tercih', () {
    test('herkese giden bildirimde okundu bilgisi kişiye özeldir', () {
      Bildirim b =
          Bildirim(baslik: 'Duyuru', aciklama: '', zaman: 'şimdi', ikon: Icons.info, tur: 'genel');
      bildirimler.insert(0, b);
      bildirimiOkunduYap(b, deniz);
      expect(bildirimOkunduMu(b, deniz), isTrue);
      expect(bildirimOkunduMu(b, mert), isFalse);
      expect(b.okundu, isFalse);
      bildirimiOkunmadiYap(b, deniz);
      expect(bildirimOkunduMu(b, deniz), isFalse);
    });

    test('tümünü okundu say yalnızca o kişinin bildirimlerini etkiler', () {
      Bildirim genel =
          Bildirim(baslik: 'Genel', aciklama: '', zaman: 'şimdi', ikon: Icons.info, tur: 'genel');
      Bildirim mertinki = Bildirim(
          baslik: 'Özel',
          aciklama: '',
          zaman: 'şimdi',
          ikon: Icons.info,
          tur: 'sosyal',
          alicilar: {mert.eposta});
      bildirimler.insertAll(0, [genel, mertinki]);
      tumBildirimleriOkunduYap(deniz);
      expect(bildirimOkunduMu(genel, deniz), isTrue);
      expect(bildirimOkunduMu(genel, mert), isFalse);
      expect(mertinki.okundu, isFalse);
    });

    test('kapatılan tür okuma anında da gizlenir ve rozete sayılmaz', () {
      Bildirim kulup = Bildirim(
          baslik: 'Kulüp',
          aciklama: '',
          zaman: 'şimdi',
          ikon: Icons.info,
          tur: 'genel',
          olay: olayKulupDuyurusu);
      bildirimler.insert(0, kulup);
      int once = okunmamisBildirimSayisi();
      expect(bildirimBanaMi(kulup, deniz), isTrue);
      tercih(deniz, bildirimKulup, false);
      expect(bildirimBanaMi(kulup, deniz), isFalse);
      expect(okunmamisBildirimSayisi(), once - 1);
    });

    test('mesaj tercihi kapalıysa mesaj bildirimi oluşmaz', () {
      expect(olayTercihi(olayMesaj), bildirimMesaj);
      tercih(mert, bildirimMesaj, false);
      expect(bildirimTercihiAcikMi(mert, olayMesaj), isFalse);
      expect(bildirimTercihiAcikMi(mert, olayTakip), isTrue);
    });
  });

  group('Ekran', () {
    testWidgets('Sosyal süzgeci sosyal bildirimleri gösterir; dokununca okundu olur',
        (tester) async {
      buyukEkran(tester);
      Gonderi g = denizGonderisi();
      begeniyiDegistir(g, yapan: mert);
      Bildirim b = kaynakla(deniz, 'begeni:${g.id}').single;

      await tester.pumpWidget(uygulamaIcinde(const BildirimlerSayfasi(key: ValueKey('s'))));
      await tester
          .tap(find.descendant(of: find.byType(KompaktSegment), matching: find.text('Sosyal')));
      await tester.pumpAndSettle();
      expect(find.text('Bugün'), findsOneWidget);
      expect(find.text('${mert.adSoyad} gönderini beğendi'), findsOneWidget);

      await tester.tap(find.text('${mert.adSoyad} gönderini beğendi'));
      await tester.pumpAndSettle();
      expect(bildirimOkunduMu(b, deniz), isTrue);
    });

    testWidgets('uzun basınca okundu ↔ okunmadı', (tester) async {
      buyukEkran(tester);
      Gonderi g = denizGonderisi();
      begeniyiDegistir(g, yapan: mert);
      Bildirim b = kaynakla(deniz, 'begeni:${g.id}').single;
      await tester.pumpWidget(uygulamaIcinde(const BildirimlerSayfasi(key: ValueKey('u'))));
      await tester
          .tap(find.descendant(of: find.byType(KompaktSegment), matching: find.text('Sosyal')));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('${mert.adSoyad} gönderini beğendi'));
      await tester.pump();
      expect(bildirimOkunduMu(b, deniz), isTrue);
      expect(find.text('Okundu olarak işaretlendi'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await tester.longPress(find.text('${mert.adSoyad} gönderini beğendi'));
      await tester.pump();
      expect(bildirimOkunduMu(b, deniz), isFalse);
    });

    testWidgets('tercih ekranında sosyal anahtarlar var ve tercihi değiştirir', (tester) async {
      buyukEkran(tester);
      bool? eski = deniz.bildirimTercihleri[bildirimBegeni];
      addTearDown(() => deniz.bildirimTercihleri[bildirimBegeni] = eski ?? true);
      await tester.pumpWidget(uygulamaIcinde(const BildirimTercihleriEkrani()));
      expect(find.text('Sosyal'), findsWidgets);
      await tester.tap(find.text('Beğeniler'));
      await tester.pump();
      expect(deniz.bildirimTercihleri[bildirimBegeni], isFalse);
    });
  });
}
