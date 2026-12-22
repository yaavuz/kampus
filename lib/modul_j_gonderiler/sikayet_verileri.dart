// MODÜL J — Şikâyetler
// Gönderi, yorum ve kullanıcı şikâyetleri. Yönetim bunları inceler (admin ekranı sonraki
// fazda); bir gönderi yeterince şikâyet alırsa inceleme bitene kadar akıştan çıkar.
//
// Veritabanı bağlantısı modul_o_yonetim/sikayet_esitlemesi.dart dosyasındadır.

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_m_pazar/pazar_verileri.dart';
import '../modul_n_ders_arkadasi/ders_verileri.dart';
import '../modul_p_hikayeler/hikaye_verileri.dart';
import '../modul_q_su_an/su_an_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/veri/numara.dart';
import 'gonderi_verileri.dart';

const String hedefGonderi = 'gonderi';
const String hedefYorum = 'yorum';
const String hedefKullanici = 'kullanici';
const String hedefSohbet = 'sohbet';
const String hedefIlan = 'ilan'; // öğrenci pazarı ilanı
const String hedefDersIlani = 'dersIlani'; // ders arkadaşı ilanı

const String hedefHikaye = 'hikaye';
const String hedefSuAn = 'suAn'; // "Kampüste şu an" paylaşımı

const List<String> sikayetNedenleri = [
  'Spam veya reklam',
  'Taciz veya hakaret',
  'Uygunsuz içerik',
  'Yanlış bilgi',
  'Diğer',
];

const String sikayetBekliyor = 'Bekliyor';
const String sikayetIncelendi = 'İncelendi';
const int enFazlaSikayetAciklamasi = 300;

class Sikayet {
  final int no;
  final String hedefTuru; // hedefGonderi / hedefYorum / hedefKullanici / hedefSohbet
  final String hedefId; // gönderi, yorum ya da sohbet kimliği; kullanıcı için e-posta
  // Sohbet, hikâye ve "şu an" şikâyetinde şikâyet edilen kişi
  final String? hedefKisi;
  final String bildirenEposta;
  final String neden;
  final String aciklama;
  final DateTime zaman;
  // Sohbet şikâyetinde: şikâyet edilen kişinin son mesajlarının kopyası. Sohbetleri yalnızca
  // katılımcılar okuyabilir; yönetim yalnızca şikâyetle birlikte gelen bu kopyayı görür.
  // Hikâye ve "şu an"da: içeriğin kopyası (süresi dolunca kaybolur, inceleme sonra olabilir).
  final List<String> kanit;
  String durum;

  Sikayet({
    required this.no,
    required this.hedefTuru,
    required this.hedefId,
    this.hedefKisi,
    required this.bildirenEposta,
    required this.neden,
    required this.aciklama,
    required this.zaman,
    this.kanit = const [],
    this.durum = sikayetBekliyor,
  });
}

List<Sikayet> sikayetler = [];

// Veritabanı bağlıyken: kaç kişinin şikâyet ettiğini sunucu sayar (sikayet_esitlemesi.dart)
void Function(Sikayet sikayet)? sikayetSonrasi;
void Function(String hedefTuru, String hedefId)? sikayetSonuclaninca;

// Profilde e-posta değişince şikâyet eden ve (kullanıcı şikâyetlerinde) hedef adres taşınır
void sikayetEpostasiniTasi(String eski, String yeni) {
  List<Sikayet> yeniler = [
    for (Sikayet s in sikayetler)
      (s.bildirenEposta == eski ||
              s.hedefKisi == eski ||
              (s.hedefTuru == hedefKullanici && s.hedefId == eski))
          ? Sikayet(
              no: s.no,
              hedefTuru: s.hedefTuru,
              hedefId: (s.hedefTuru == hedefKullanici && s.hedefId == eski) ? yeni : s.hedefId,
              hedefKisi: s.hedefKisi == eski ? yeni : s.hedefKisi,
              bildirenEposta: s.bildirenEposta == eski ? yeni : s.bildirenEposta,
              neden: s.neden,
              aciklama: s.aciklama,
              zaman: s.zaman,
              kanit: s.kanit,
              durum: s.durum,
            )
          : s,
  ];
  sikayetler
    ..clear()
    ..addAll(yeniler);
}

int _sonSikayetNo = 0;

bool sikayetEttiMi(String hedefTuru, String hedefId, [Kullanici? kisi]) {
  Kullanici? bildiren = kisi ?? aktifKullanici;
  return bildiren != null &&
      sikayetler.any(
        (s) =>
            s.hedefTuru == hedefTuru && s.hedefId == hedefId && s.bildirenEposta == bildiren.eposta,
      );
}

// Şikâyet kaydeder. Herkes yalnızca bir kez, yalnızca görebildiği içeriği ve
// kendisine ait olmayan hedefi şikâyet edebilir.
Sikayet sikayetEt(
  String hedefTuru,
  String hedefId,
  String neden, {
  String aciklama = '',
  Kullanici? yapan,
}) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi içeriği doğrudan kaldırabilir.');
  }
  if (!sikayetNedenleri.contains(neden)) throw const YetkiHatasi('Bir şikâyet nedeni seç.');
  if (aciklama.trim().length > enFazlaSikayetAciklamasi) {
    throw const YetkiHatasi('Açıklama en fazla $enFazlaSikayetAciklamasi karakter olabilir.');
  }

  // Hedef var mı, görünür mü, kişinin kendisine mi ait?
  Gonderi? hedefGonderisi;
  PazarIlani? hedefIlani;
  List<String> kanit = const [];
  String? hedefKisi;
  switch (hedefTuru) {
    case hedefGonderi:
      hedefGonderisi = gonderiBul(hedefId);
      if (hedefGonderisi == null || !gonderiGorunurMu(hedefGonderisi, kisi)) {
        throw const YetkiHatasi('Bu gönderiye ulaşamıyorsun.');
      }
      if (gonderiSahibiMi(hedefGonderisi, kisi)) {
        throw const YetkiHatasi('Kendi gönderini şikâyet edemezsin.');
      }
    case hedefYorum:
      GonderiYorumu? yorum = yorumBul(hedefId);
      Gonderi? ustGonderi = yorum == null ? null : gonderiBul(yorum.gonderiId);
      if (yorum == null ||
          ustGonderi == null ||
          yorum.durum != gonderiAktif ||
          !gonderiGorunurMu(ustGonderi, kisi)) {
        throw const YetkiHatasi('Bu yoruma ulaşamıyorsun.');
      }
      if (yorumSahibiMi(yorum, kisi)) {
        throw const YetkiHatasi('Kendi yorumunu şikâyet edemezsin.');
      }
    case hedefKullanici:
      if (!kullanicilar.any((k) => k.eposta == hedefId)) {
        throw const YetkiHatasi('Bu kullanıcı bulunamadı.');
      }
      if (hedefId == kisi.eposta) throw const YetkiHatasi('Kendini şikâyet edemezsin.');
    case hedefSohbet:
      Sohbet? sohbet = int.tryParse(hedefId) == null ? null : sohbetBul(int.parse(hedefId));
      if (sohbet == null || !sohbet.katilimcilar.contains(kisi.eposta)) {
        throw const YetkiHatasi('Bu sohbete ulaşamıyorsun.');
      }
      Kullanici? karsi = sohbetKarsiTaraf(sohbet, kisi);
      hedefKisi = karsi?.eposta;
      // Kanıt: şikâyet edilen kişinin son 10 mesajı (kendi yazdıklarım rapora eklenmez)
      kanit = [
        if (karsi != null)
          for (Mesaj m in sohbet.mesajlar.where((m) => m.gonderenEposta == karsi.eposta))
            mesajOnizlemesi(m),
      ];
      if (kanit.length > 10) kanit = kanit.sublist(kanit.length - 10);
      if (kanit.isEmpty) throw const YetkiHatasi('Şikâyet edilecek bir mesaj yok.');
    case hedefIlan:
      hedefIlani = ilanBul(hedefId);
      if (hedefIlani == null || !ilanGorunurMu(hedefIlani, kisi)) {
        throw const YetkiHatasi('Bu ilana ulaşamıyorsun.');
      }
      if (ilanSahibiMi(hedefIlani, kisi)) {
        throw const YetkiHatasi('Kendi ilanını şikâyet edemezsin.');
      }
    case hedefDersIlani:
      DersIlani? ders = dersIlaniBul(hedefId);
      if (ders == null || !dersIlaniGorunurMu(ders, kisi)) {
        throw const YetkiHatasi('Bu ilana ulaşamıyorsun.');
      }
      if (dersIlaniSahibiMi(ders, kisi)) {
        throw const YetkiHatasi('Kendi ilanını şikâyet edemezsin.');
      }
    case hedefHikaye:
      Hikaye? hikaye = hikayeBul(hedefId);
      if (hikaye == null || !hikayeGorunurMu(hikaye, kisi)) {
        throw const YetkiHatasi('Bu hikâyeye ulaşamıyorsun.');
      }
      if (hikaye.yazarEposta == kisi.eposta) {
        throw const YetkiHatasi('Kendi hikâyeni şikâyet edemezsin.');
      }
      hedefKisi = hikaye.yazarEposta;
      kanit = [
        hikaye.metin.isNotEmpty
            ? hikaye.metin
            : (hikaye.tur == hikayeVideo ? 'Videolu hikâye' : 'Fotoğraflı hikâye'),
      ];
    case hedefSuAn:
      Aktivite? aktivite = aktiviteBul(hedefId);
      if (aktivite == null || !aktiviteGorunurMu(aktivite, kisi)) {
        throw const YetkiHatasi('Bu paylaşıma ulaşamıyorsun.');
      }
      if (aktivite.yazarEposta == kisi.eposta) {
        throw const YetkiHatasi('Kendi paylaşımını şikâyet edemezsin.');
      }
      hedefKisi = aktivite.yazarEposta;
      kanit = [
        '${aktivite.kategori} · ${aktivite.konum}'
            '${aktivite.metin.isEmpty ? '' : ' · ${aktivite.metin}'}',
      ];
    default:
      throw const YetkiHatasi('Geçersiz şikâyet hedefi.');
  }
  if (sikayetEttiMi(hedefTuru, hedefId, kisi)) {
    throw const YetkiHatasi('Bunu zaten şikâyet ettin. İnceleniyor.');
  }

  Sikayet sikayet = Sikayet(
    no: kayitNo(++_sonSikayetNo),
    hedefTuru: hedefTuru,
    hedefId: hedefId,
    hedefKisi: hedefKisi,
    bildirenEposta: kisi.eposta,
    neden: neden,
    aciklama: aciklama.trim(),
    zaman: gonderiSaati(),
    kanit: kanit,
  );
  sikayetler.add(sikayet);
  sikayetSonrasi?.call(sikayet);

  // Yeterli kişi şikâyet ettiyse gönderi incelemeye alınır
  if (hedefGonderisi != null) {
    int farkliKisi = sikayetler
        .where((s) => s.hedefTuru == hedefGonderi && s.hedefId == hedefId)
        .map((s) => s.bildirenEposta)
        .toSet()
        .length;
    if (farkliKisi >= gizlemeSikayetSayisi) gonderiyiIncelemeyeAl(hedefGonderisi);
  }
  // Pazar ilanı da yeterince şikâyet alınca yönetim inceleyene kadar listeden çıkar
  if (hedefIlani != null) {
    int farkliKisi = sikayetler
        .where((s) => s.hedefTuru == hedefIlan && s.hedefId == hedefId)
        .map((s) => s.bildirenEposta)
        .toSet()
        .length;
    if (farkliKisi >= ilanGizlemeSikayetSayisi) ilaniIncelemeyeAl(hedefIlani);
  }
  return sikayet;
}
