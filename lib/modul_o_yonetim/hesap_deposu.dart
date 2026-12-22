import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../ortak/firebase_baglantisi.dart';
import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/kisi_kimlikleri.dart';
import 'moderasyon_verileri.dart';

// HESAP DEPOSU (Modül O): rol ve askı işlemlerinin Firestore bağlantısı
//
//   yoneticiler/{uid}   { rol: 'Admin' }   varsa kişi üniversite yönetimidir
//   askidakiler/{uid}   { neden: '...' }   varsa hesap askıdadır; sunucu veri vermez
//
// Kurallar (moderasyon_verileri.dart) önce uygulamada denetlenir, sonra buradan yazılır.
// Yazılamazsa değişiklik geri alınır ve kişiye söylenir: yapılmamış bir askı yapılmış
// gibi görünmez. Sunucu aynı kuralları firestore.rules'ta yeniden denetler.
class FirestoreHesapDeposu implements HesapKaydedici {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  // Yönetim için indirilen hesaplar; çıkışta bellekten silinir
  final List<Kullanici> _indirilenler = [];

  Future<void> _sira = Future.value();

  void _yaz(
    Kullanici kisi,
    String ne,
    Future<void> Function(String uid) islem,
    void Function() geriAl,
  ) {
    String? uid = kisi.kimlik;
    _sira = _sira.then((_) async {
      if (uid == null) throw StateError('hesabın veritabanı kimliği yok');
      await islem(uid);
    }).catchError((Object hata) {
      debugPrint('$ne yazılamadı: $hata');
      geriAl();
      arkaPlanHatasiGoster('${kisi.adSoyad}: $ne kaydedilemedi, değişiklik geri alındı.');
    });
  }

  @override
  void aski(Kullanici kisi, {required String? onceki}) {
    String? neden = kisi.askiNedeni;
    _yaz(kisi, 'Askı durumu', (uid) {
      DocumentReference<Map<String, dynamic>> ref = _db.collection(koleksiyonAskidakiler).doc(uid);
      return neden == null ? ref.delete() : ref.set({'neden': neden});
    }, () => kisi.askiNedeni = onceki);
  }

  @override
  void rol(Kullanici kisi, {required String onceki}) {
    bool admin = kisi.rol == rolAdmin;
    _yaz(kisi, 'Rol', (uid) {
      DocumentReference<Map<String, dynamic>> ref = _db.collection(koleksiyonYoneticiler).doc(uid);
      return admin ? ref.set({'rol': rolAdmin}) : ref.delete();
    }, () => kisi.rol = onceki);
  }

  // Yönetim girişinde bütün hesaplar okunur: kullanıcı ve rol listeleri gerçek hesapları
  // göstersin. Öğrenci girişinde hiçbir şey okunmaz (kurallar da izin vermez).
  Future<void> yukle(Kullanici ben) async {
    if (ben.rol != rolAdmin) return;
    List<QuerySnapshot<Map<String, dynamic>>> sonuc = await Future.wait([
      _db.collection(koleksiyonKullanicilar).get(),
      _db.collection(koleksiyonYoneticiler).get(),
      _db.collection(koleksiyonAskidakiler).get(),
    ]);
    Map<String, dynamic> roller = {for (var b in sonuc[1].docs) b.id: b.data()['rol']};
    Map<String, dynamic> askilar = {for (var b in sonuc[2].docs) b.id: b.data()['neden']};
    for (QueryDocumentSnapshot<Map<String, dynamic>> belge in sonuc[0].docs) {
      Object? eposta = belge.data()['eposta'];
      if (eposta is! String || eposta.isEmpty) continue;
      int adet = kullanicilar.length;
      Kullanici kisi = profildenKullanici(
        belge.data(),
        eposta: eposta,
        rol: roller[belge.id] is String ? roller[belge.id] as String : null,
        askiNedeni: askilar[belge.id] is String ? askilar[belge.id] as String : null,
      )..kimlik = belge.id;
      kisiKimligiKaydet(belge.id, eposta);
      if (kisi.rol != rolAdmin) kisi.rol = adminDisiRol(kisi);
      if (kullanicilar.length > adet) _indirilenler.add(kisi);
    }
  }

  // Aynı cihazda sonra giren kişi başkalarının bilgilerini görmesin
  void temizle() {
    kullanicilar.removeWhere(_indirilenler.contains);
    _indirilenler.clear();
  }
}
