// MODÜL I — Üniversite doğrulaması (veritabanı bağlıyken)
//
// Kod göndermek sunucu ister; ücretsiz planda sunucu yok. Bu yüzden iki gerçek yol var:
//   1. Giriş e-postası üniversitenin alan adındaysa ve kişi o adresi doğruladıysa (Firebase'in
//      gönderdiği bağlantı) üniversitesi hemen onaylanır. Sunucu alan adını jetondan denetler.
//   2. Değilse kişi talep gönderir; üniversite yönetimi inceleyip onaylar ya da reddeder.
// Veritabanı yokken (testler, çevrimdışı) universite_dogrulama.dart'taki kodlu akış kullanılır.

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'universite_dogrulama.dart';
import 'universite_verileri.dart';

bool gercekUniversiteDogrulamasi = false; // main.dart, veritabanı bağlıysa açar

const String talepReddedildi = 'Reddedildi';
const String islemDogrulamaReddedildi = 'Üniversite talebi reddedildi';

class DogrulamaTalebi {
  final String eposta; // başvuranın giriş e-postası
  final String adSoyad;
  final String universiteEpostasi;
  final String universiteId;
  final DateTime tarih;
  String durum; // dogrulamaBekliyor, dogrulamaOnayli veya talepReddedildi
  String neden;

  DogrulamaTalebi({
    required this.eposta,
    required this.adSoyad,
    required this.universiteEpostasi,
    required this.universiteId,
    required this.tarih,
    this.durum = dogrulamaBekliyor,
    this.neden = '',
  });
}

List<DogrulamaTalebi> dogrulamaTalepleri = [];

DogrulamaTalebi? dogrulamaTalebim([Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return dogrulamaTalepleri.where((t) => t.eposta == kisi?.eposta).firstOrNull;
}

List<DogrulamaTalebi> bekleyenDogrulamaTalepleri() =>
    dogrulamaTalepleri.where((t) => t.durum == dogrulamaBekliyor).toList();

Kullanici _kisi(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  if (kisi.universiteDogrulama == dogrulamaOnayli) {
    throw const YetkiHatasi('Üniversiten zaten doğrulanmış.');
  }
  return kisi;
}

void _onayla(Kullanici kisi, Universite universite, String eposta) {
  kisi
    ..universiteDogrulama = dogrulamaOnayli
    ..universiteId = universite.id
    ..universiteEpostasi = eposta
    ..dogrulamaTarihi = dogrulamaSaati();
}

// Giriş e-postasıyla doğrudan doğrulanabilecek üniversite (yoksa null)
Universite? girisEpostasiUniversitesi([Kullanici? kisi]) {
  kisi ??= aktifKullanici;
  return kisi == null ? null : epostaUniversitesi(kisi.eposta);
}

void girisEpostasiylaDogrula({Kullanici? yapan}) {
  Kullanici kisi = _kisi(yapan);
  Universite? universite = girisEpostasiUniversitesi(kisi);
  if (universite == null) {
    throw const YetkiHatasi('Giriş e-postan kayıtlı bir üniversiteye ait değil.');
  }
  if (!kisi.epostaDogrulandi) {
    throw const YetkiHatasi('Önce Profil → E-postanı doğrula adımını tamamla.');
  }
  _onayla(kisi, universite, kisi.eposta);
  dogrulamaTalepleri.removeWhere((t) => t.eposta == kisi.eposta);
}

void dogrulamaTalebiGonder(String universiteEpostasi, {Kullanici? yapan}) {
  Kullanici kisi = _kisi(yapan);
  if (!kisi.epostaDogrulandi) {
    throw const YetkiHatasi('Önce Profil → E-postanı doğrula adımını tamamla.');
  }
  String eposta = universiteEpostasi.trim().toLowerCase();
  if (epostaKontrol(eposta) != null || eposta.contains(' ')) {
    throw const YetkiHatasi('Geçerli bir e-posta yaz.');
  }
  Universite? universite = epostaUniversitesi(eposta);
  if (universite == null) {
    throw YetkiHatasi('"${alanAdi(eposta)}" kayıtlı bir üniversitenin alan adı değil. '
        'Üniversitenin verdiği öğrenci e-postanı yaz.');
  }
  if (dogrulamaTalebim(kisi)?.durum == dogrulamaBekliyor) {
    throw const YetkiHatasi('Bekleyen bir talebin var.');
  }
  dogrulamaTalepleri
    ..removeWhere((t) => t.eposta == kisi.eposta)
    ..add(DogrulamaTalebi(
      eposta: kisi.eposta,
      adSoyad: kisi.adSoyad,
      universiteEpostasi: eposta,
      universiteId: universite.id,
      tarih: dogrulamaSaati(),
    ));
}

void dogrulamaTalebiniGeriCek({Kullanici? yapan}) {
  Kullanici kisi = _kisi(yapan);
  dogrulamaTalepleri.removeWhere((t) => t.eposta == kisi.eposta);
}

// Yalnızca üniversite yönetimi
void dogrulamaTalebiniSonuclandir(DogrulamaTalebi talep, bool onay,
    {String neden = '', Kullanici? yapan}) {
  yapan ??= aktifKullanici;
  if (yapan?.rol != rolAdmin) {
    yonetimIslemiKaydet(
        alanUniversiteYonetimi, yapan, islemYetkisizDeneme, islemDogrulamaOnaylandi);
    throw const YetkiHatasi('Bu işlemi yalnızca üniversite yönetimi yapabilir.');
  }
  if (talep.durum != dogrulamaBekliyor) throw const YetkiHatasi('Talep zaten sonuçlanmış.');
  Universite? universite = universiteBul(talep.universiteId);
  Kullanici? kisi = kullaniciBul(talep.eposta);
  if (onay) {
    if (universite == null || kisi == null) throw const YetkiHatasi('Hesap bulunamadı.');
    bool kullanilmis = dogrulamaTalepleri.any((t) =>
        !identical(t, talep) &&
        t.durum == dogrulamaOnayli &&
        t.universiteEpostasi == talep.universiteEpostasi);
    if (kullanilmis) {
      throw const YetkiHatasi('Bu üniversite e-postası başka bir hesapta doğrulanmış.');
    }
    _onayla(kisi, universite, talep.universiteEpostasi);
    talep.durum = dogrulamaOnayli;
  } else {
    if (neden.trim().length < 5) throw const YetkiHatasi('Gerekçe en az 5 karakter olmalı.');
    talep
      ..durum = talepReddedildi
      ..neden = neden.trim();
  }
  yonetimIslemiKaydet(
      alanUniversiteYonetimi,
      yapan,
      onay ? islemDogrulamaOnaylandi : islemDogrulamaReddedildi,
      '${talep.adSoyad} · ${universite?.ad ?? '-'}');
}
