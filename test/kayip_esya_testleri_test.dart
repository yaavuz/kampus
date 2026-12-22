// KAYIP EŞYA MODÜLÜ TESTLERİ (Modül F): liste filtreleri, duyuru verme,
// duyuru sahibinin işlemleri ve diğer öğrencilerin iletişim akışı.
// Çalıştırmak için: flutter test test/kayip_esya_testleri_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_detay_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_formu_ekrani.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_karti.dart';
import 'package:kampus360/modul_f_kayip_esya/kayip_esya_verileri.dart';
import 'package:kampus360/ortak/ana_ekran.dart';
import 'package:kampus360/ortak/kullanici.dart';
import 'package:kampus360/ortak/tema.dart';

Widget uygulamaIcinde(Widget ekran) => MaterialApp(theme: uygulamaTemasi(), home: ekran);

// Ekranı bir "önceki sayfa" üstüne açar; böylece pop gerçekten geri döner
Widget ustundeAc(Widget ekran) {
  return MaterialApp(
    theme: uygulamaTemasi(),
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ekran)),
            child: const Text('AÇ'),
          ),
        ),
      ),
    ),
  );
}

// Her test büyük ekranda, öğrenci hesabıyla ve örnek verinin kopyasıyla başlar
void hazirla(WidgetTester tester, {int kullanici = 0}) {
  tester.view.physicalSize = const Size(412, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  List<KayipEsya> yedek = List.of(kayipEsyalar);
  addTearDown(() => kayipEsyalar = yedek);
  aktifKullanici = kullanicilar[kullanici];
}

void main() {
  testWidgets('Akış: Kampüs servisleri kartı kayıp eşya listesini açar', (tester) async {
    hazirla(tester);
    await tester.pumpWidget(uygulamaIcinde(const AnaEkran()));
    await tester.tap(find.text('Kampüs')); // Akış'ın kampüs görünümü
    await tester.pumpAndSettle();
    expect(find.text('Kampüs servisleri'), findsOneWidget);
    expect(find.text('${aktifKayipEsyaSayisi()} aktif duyuru'), findsOneWidget);

    await tester.tap(find.text('Kayıp eşya'));
    await tester.pumpAndSettle();
    expect(find.byType(KayipEsyaEkrani), findsOneWidget);
  });

  testWidgets('Liste: tür, kategori, tarih filtreleri ve arama', (tester) async {
    hazirla(tester);
    await tester.pumpWidget(uygulamaIcinde(const KayipEsyaEkrani()));
    expect(find.byType(KayipEsyaKarti), findsNWidgets(kayipEsyalar.length));

    // Sahibine ulaşan duyuru listenin en altında
    KayipEsyaKarti son = tester.widgetList<KayipEsyaKarti>(find.byType(KayipEsyaKarti)).last;
    expect(son.esya.cozuldu, isTrue);

    await tester.tap(find.text('Bulunan'));
    await tester.pump();
    int bulunan = kayipEsyalar.where((e) => e.tur == turBulundu).length;
    expect(find.byType(KayipEsyaKarti), findsNWidgets(bulunan));

    await tester.ensureVisible(find.text('Kimlik/Kart'));
    await tester.tap(find.text('Kimlik/Kart'));
    await tester.pump();
    expect(find.byType(KayipEsyaKarti), findsOneWidget);
    expect(find.text('Öğrenci kartı bulundu'), findsOneWidget);

    // Filtreleri sıfırla, tarihe göre süz
    await tester.tap(find.text('Tümü'));
    await tester.ensureVisible(find.text('Tüm kategoriler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm kategoriler'));
    await tester.tap(find.text(tarihSon7));
    await tester.pump();
    int son7 = kayipEsyalar.where((e) => tarihFiltresineUyuyor(e.tarih, tarihSon7)).length;
    expect(find.byType(KayipEsyaKarti), findsNWidgets(son7));

    // Arama: konuma göre de bulur; sonuç yoksa boş durum
    await tester.tap(find.text(tarihHerZaman));
    await tester.enterText(find.byType(TextField), 'kütüphane');
    await tester.pump();
    expect(find.byType(KayipEsyaKarti), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('Bu filtrelere uyan duyuru yok'), findsOneWidget);
  });

  testWidgets('Duyuru ver: doğrulama, yayımlama ve Duyurularım filtresi', (tester) async {
    hazirla(tester);
    int onceki = kayipEsyalar.length;
    await tester.pumpWidget(uygulamaIcinde(const KayipEsyaEkrani()));
    await tester.tap(find.text('Duyuru ver'));
    await tester.pumpAndSettle();
    expect(find.byType(KayipEsyaFormuEkrani), findsOneWidget);

    // Boş form gönderilemez
    await tester.tap(find.text('Duyuruyu yayımla'));
    await tester.pump();
    expect(find.text('Eşyayı biraz daha anlat (en az 10 karakter)'), findsOneWidget);
    expect(kayipEsyalar.length, onceki);

    await tester.tap(find.text('Buldum'));
    await tester.ensureVisible(find.text('Çanta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çanta'));
    await tester.enterText(find.byType(TextFormField).at(0), 'Siyah bez çanta');
    await tester.enterText(find.byType(TextFormField).at(1), 'İçinde bir kitap ve kalemlik var.');
    await tester.ensureVisible(find.text('Yemekhane'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yemekhane')); // hazır konum alana yazılır
    await tester.tap(find.text('Dün'));
    await tester.pump();
    TextFormField konum = tester.widget<TextFormField>(find.byType(TextFormField).at(2));
    expect(konum.controller!.text, 'Yemekhane');

    await tester.tap(find.text('Duyuruyu yayımla'));
    await tester.pumpAndSettle();
    expect(kayipEsyalar.length, onceki + 1);
    KayipEsya yeni = kayipEsyalar.first;
    expect(yeni.tur, turBulundu);
    expect(yeni.kategori, 'Çanta');
    expect(yeni.konum, 'Yemekhane');
    expect(yeni.paylasanEposta, aktifKullanici!.eposta);
    expect(find.text('Siyah bez çanta'), findsOneWidget); // listede görünür

    await tester.ensureVisible(find.text('Duyurularım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duyurularım'));
    await tester.pump();
    int benim = kayipEsyalar.where((e) => e.paylasanEposta == aktifKullanici!.eposta).length;
    expect(find.byType(KayipEsyaKarti), findsNWidgets(benim));
  });

  testWidgets('Detay (sahibi): sahibine ulaştı, düzenle ve onayla sil', (tester) async {
    hazirla(tester);
    KayipEsya esya = kayipEsyalar.firstWhere(
      (e) => e.paylasanEposta == aktifKullanici!.eposta && !e.cozuldu,
    );
    await tester.pumpWidget(ustundeAc(KayipEsyaDetayEkrani(esya: esya)));
    await tester.tap(find.text('AÇ'));
    await tester.pumpAndSettle();
    expect(find.text('İletişime geç'), findsNothing); // kendi duyurusu

    await tester.tap(find.text('Sahibine ulaştı'));
    await tester.pump();
    expect(esya.cozuldu, isTrue);
    expect(find.text('Yeniden yayına al'), findsOneWidget);

    // Düzenle: başlık değişir, detayda yeni başlık görünür
    await tester.tap(find.text('Duyuruyu düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Ev anahtarı (mavi)');
    await tester.tap(find.text('Değişiklikleri kaydet'));
    await tester.pumpAndSettle();
    expect(esya.baslik, 'Ev anahtarı (mavi)');
    expect(find.text('Ev anahtarı (mavi)'), findsOneWidget);

    // Sil: önce onay, vazgeçince kalır; onaylayınca listeden çıkar
    await tester.ensureVisible(find.text('Duyuruyu sil'));
    await tester.tap(find.text('Duyuruyu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(kayipEsyalar.contains(esya), isTrue);

    await tester.tap(find.text('Duyuruyu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duyuruyu sil').last);
    await tester.pumpAndSettle();
    expect(kayipEsyalar.contains(esya), isFalse);
    expect(find.byType(KayipEsyaDetayEkrani), findsNothing);
  });

  testWidgets('Detay (başkası): güvenli teslim uyarısı ve iletişim seçenekleri', (tester) async {
    hazirla(tester);
    KayipEsya esya = kayipEsyalar.firstWhere(
      (e) => e.paylasanEposta != aktifKullanici!.eposta && !e.cozuldu,
    );
    await tester.pumpWidget(uygulamaIcinde(KayipEsyaDetayEkrani(esya: esya)));
    expect(find.text('Güvenli teslim'), findsOneWidget);
    expect(find.text('Duyuruyu düzenle'), findsNothing);

    await tester.tap(find.text('İletişime geç'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta gönder'), findsOneWidget);
    await tester.tap(find.text('E-posta gönder'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta uygulaması açılıyor…'), findsOneWidget);
  });
}
