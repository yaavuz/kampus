// MODÜL L — Grup işlemleri: kurallar burada, "sunucu" gibi denetlenir
//
// Ekranlar yalnızca bu fonksiyonları çağırır; yetki, sınır ve durum denetimi burada yapılır.
// Kurallar istemciye güvenmez: rol, üyelik ve üniversite her çağrıda grup kaydından okunur.
// Firebase bağlanınca bu fonksiyonlar Cloud Functions'a, aynı kurallar Security Rules'a taşınır.
//
// Rol hiyerarşisi:
//   sahip      : her şeyi yapar; grubu kapatır, sahipliği devreder, moderatör atar
//   moderatör  : başvuruları sonuçlandırır, üye davet eder, sıradan üyeleri çıkarır/yasaklar,
//                üyelerin içeriğini kaldırır, duyuru yayımlar ve gönderi sabitler
//   üye        : paylaşır, yorum yapar, beğenir, gruptan ayrılır
// Sahip gruptan ayrılamaz (önce devreder ya da grubu kapatır): grup sahipsiz kalmaz.

import 'package:flutter/material.dart' show Icons;

import '../modul_a_kulupler/kulup_yetkileri.dart';
import '../modul_c_katilim/bildirim_servisi.dart';
import '../modul_c_katilim/katilim_verileri.dart';
import '../modul_i_universite/universite_verileri.dart';
import '../modul_j_gonderiler/gonderi_verileri.dart';
import '../modul_j_gonderiler/iliski_verileri.dart';
import '../ortak/kullanici.dart';
import '../ortak/yardimcilar.dart';
import 'grup_verileri.dart';

const int enFazlaModerator = 5;
const int enFazlaBekleyenDavet = 30;

Kullanici _giris(Kullanici? yapan) {
  Kullanici? kisi = yapan ?? aktifKullanici;
  if (kisi == null) throw const YetkiHatasi('Bu işlem için giriş yapmalısın.');
  return kisi;
}

Kullanici? _kisiBul(String eposta) {
  for (Kullanici k in kullanicilar) {
    if (k.eposta == eposta) return k;
  }
  return null;
}

// Grup işlemlerini yapacak kişi: üniversitesi doğrulanmış öğrenci (yönetim hesabı grup kullanmaz)
Universite _ogrenciUniversitesi(Kullanici kisi) {
  if (kisi.rol == rolAdmin) {
    throw const YetkiHatasi('Üniversite yönetimi hesabı gruplara katılamaz.');
  }
  Universite? universite = kullaniciUniversitesi(kisi);
  if (universite == null) {
    throw const YetkiHatasi('Gruplar için önce üniversiteni doğrulamalısın.');
  }
  return universite;
}

// Her "yok / göremezsin" durumunda aynı hata: grubun varlığı, türü ya da yasağı sızmasın
const YetkiHatasi _grubaUlasilamiyor = YetkiHatasi('Bu gruba ulaşamıyorsun.');

Grup _gorunenGrup(Grup grup, Kullanici kisi) {
  if (!grupGorunurMu(grup, kisi)) throw _grubaUlasilamiyor;
  return grup;
}

Grup _yoneticiGrubu(Grup grup, Kullanici kisi, String islem, {bool yalnizcaSahip = false}) {
  bool yetkili = yalnizcaSahip ? grupSahibiMi(grup, kisi) : grupYoneticisiMi(grup, kisi);
  if (!yetkili || !grup.aktif) {
    // Üye olmayan biri grubun yönetim işlemlerini deniyorsa kayda geçer
    yonetimIslemiKaydet(alanGrupModerasyonu, kisi, islemYetkisizDeneme, '${grup.ad} · $islem');
    throw YetkiHatasi(
      yalnizcaSahip
          ? 'Bu işlemi yalnızca grup sahibi yapabilir.'
          : 'Bu işlemi yalnızca grup sahibi ve moderatörler yapabilir.',
    );
  }
  return grup;
}

// ---------------- LİSTELER ----------------

// Üye olduğum aktif gruplar (sahip olduklarım başta)
List<Grup> gruplarim([Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  if (k == null) return [];
  List<Grup> liste = [
    for (Grup g in gruplar)
      if (g.aktif && grupUyesiMi(g, k)) g,
  ];
  liste.sort((a, b) {
    int sahip = (grupSahibiMi(b, k) ? 1 : 0) - (grupSahibiMi(a, k) ? 1 : 0);
    return sahip != 0 ? sahip : b.olusturma.compareTo(a.olusturma);
  });
  return liste;
}

// Keşfedilebilir gruplar: görebildiğim, üyesi olmadığım açık ve onaylı gruplar.
// Özel gruplar ASLA burada çıkmaz (yalnızca davetle ulaşılır).
List<Grup> kesfedilecekGruplar({String arama = '', String? kategori, Kullanici? izleyen}) {
  Kullanici? k = izleyen ?? aktifKullanici;
  if (k == null) return [];
  List<Grup> liste = [
    for (Grup g in gruplar)
      if (g.aktif &&
          g.tur != grupOzel &&
          !grupUyesiMi(g, k) &&
          grupGorunurMu(g, k) &&
          (kategori == null || g.kategori == kategori) &&
          (arama.trim().isEmpty ||
              aramayaUyuyorMu(g.ad, arama) ||
              aramayaUyuyorMu(g.aciklama, arama)))
        g,
  ];
  liste.sort((a, b) {
    int uye = b.uyeSayisi.compareTo(a.uyeSayisi);
    return uye != 0 ? uye : b.olusturma.compareTo(a.olusturma);
  });
  return liste;
}

// Bana gelen davetler (özel gruplar için tek giriş yolu)
List<Grup> grupDavetlerim([Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  if (k == null) return [];
  return [
    for (Grup g in gruplar)
      if (g.aktif && !grupUyesiMi(g, k) && bekleyenGrupDaveti(g, k) != null) g,
  ];
}

// Başvurum bekleyen gruplar
List<Grup> bekleyenGrupBasvurularim([Kullanici? kisi]) {
  Kullanici? k = kisi ?? aktifKullanici;
  if (k == null) return [];
  return [
    for (Grup g in gruplar)
      if (g.aktif && !grupUyesiMi(g, k) && bekleyenGrupIstegi(g, k) != null) g,
  ];
}

// Grup sayfası: gönderiler (sabitler ve duyurular ayrı verilir), en yeni başta.
// Yalnızca grubun içeriğini görebilen kişi alır; kimse göremediği içeriği isteyemez.
List<Gonderi> grupGonderileri(Grup grup, {Kullanici? izleyen}) {
  Kullanici kisi = _giris(izleyen);
  if (!grupIcerigiGorunurMu(grup.no, kisi)) throw _grubaUlasilamiyor;
  List<Gonderi> liste = [
    for (Gonderi g in gonderiler)
      if (g.grupNo == grup.no && g.durum == gonderiAktif && gonderiGorunurMu(g, kisi)) g,
  ];
  liste.sort((a, b) {
    int zaman = b.olusturma.compareTo(a.olusturma);
    return zaman != 0 ? zaman : b.no.compareTo(a.no);
  });
  return liste;
}

// Sabitlenen gönderiler (görünmeyenler elenir; sıra sabitleme sırasıdır)
List<Gonderi> grupSabitGonderileri(Grup grup, {Kullanici? izleyen}) {
  Kullanici kisi = _giris(izleyen);
  if (!grupIcerigiGorunurMu(grup.no, kisi)) throw _grubaUlasilamiyor;
  return [
    for (String id in grup.sabitGonderiler)
      if (gonderiBul(id) case Gonderi g
          when g.grupNo == grup.no && g.durum == gonderiAktif && gonderiGorunurMu(g, kisi))
        g,
  ];
}

bool gonderiSabitMi(Grup grup, Gonderi gonderi) => grup.sabitGonderiler.contains(gonderi.id);

// Üye listesi yalnızca üyelere (ve yönetime) açıktır; engel olan kişiler listede görünmez.
// Sıra: sahip, moderatörler, üyeler (katılma sırasına göre).
List<GrupUyesi> grupUyeleri(Grup grup, {Kullanici? izleyen}) {
  Kullanici kisi = _giris(izleyen);
  if (kisi.rol != rolAdmin && !grupUyesiMi(grup, kisi)) {
    throw const YetkiHatasi('Üye listesini yalnızca grubun üyeleri görebilir.');
  }
  int sira(String rol) => switch (rol) {
        grupRolSahip => 0,
        grupRolModerator => 1,
        _ => 2,
      };
  List<GrupUyesi> liste = [
    for (GrupUyesi u in grup.uyeler)
      if (u.eposta == kisi.eposta || !engelVarMi(kisi.eposta, u.eposta)) u,
  ];
  liste.sort((a, b) {
    int rol = sira(a.rol).compareTo(sira(b.rol));
    return rol != 0 ? rol : a.katilma.compareTo(b.katilma);
  });
  return liste;
}

// Davet edilebilecek kişiler: aynı üniversitenin doğrulanmış öğrencileri; üye, yasaklı,
// zaten davetli olanlar ve aralarında engel bulunanlar çıkmaz.
List<Kullanici> davetEdilebilirKisiler(Grup grup, {String arama = '', Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Davet listesi');
  return [
    for (Kullanici k in kullanicilar)
      if (k.rol != rolAdmin &&
          kullaniciUniversitesi(k)?.id == grup.universiteId &&
          grupUyeligi(grup, k.eposta) == null &&
          !grup.yasaklilar.contains(k.eposta) &&
          !grup.davetler.any((d) => d.eposta == k.eposta) &&
          !engelVarMi(kisi.eposta, k.eposta) &&
          profiliGorebilirMi(kisi, k) &&
          (arama.trim().isEmpty || aramayaUyuyorMu(k.adSoyad, arama)))
        k,
  ];
}

// ---------------- OLUŞTURMA VE DÜZENLEME ----------------

class GrupBilgisi {
  final String ad;
  final String aciklama;
  final String kategori;
  final String tur;

  const GrupBilgisi({
    required this.ad,
    this.aciklama = '',
    required this.kategori,
    this.tur = grupAcik,
  });
}

void _bilgiyiDenetle(GrupBilgisi bilgi, String universiteId, {Grup? mevcut}) {
  String ad = bilgi.ad.trim();
  if (ad.length < enAzGrupAdi) {
    throw const YetkiHatasi('Grup adı en az $enAzGrupAdi karakter olmalı.');
  }
  if (ad.length > enFazlaGrupAdi) {
    throw const YetkiHatasi('Grup adı en fazla $enFazlaGrupAdi karakter olabilir.');
  }
  if (bilgi.aciklama.trim().length > enFazlaGrupAciklamasi) {
    throw const YetkiHatasi('Açıklama en fazla $enFazlaGrupAciklamasi karakter olabilir.');
  }
  if (!grupKategorileri.contains(bilgi.kategori)) {
    throw const YetkiHatasi('Geçerli bir kategori seç.');
  }
  if (!grupTurleri.contains(bilgi.tur)) {
    throw const YetkiHatasi('Geçerli bir grup türü seç.');
  }
  // Aynı üniversitede aynı ada sahip ikinci aktif grup olmaz (özel gruplar da sayılır:
  // adın varlığı başkalarının seçemeyeceği bir ad olarak sızsa bile içeriği sızmaz)
  String normal = turkceKucukHarf(ad);
  bool ayniAd = gruplar.any(
    (g) =>
        g != mevcut &&
        g.aktif &&
        g.universiteId == universiteId &&
        turkceKucukHarf(g.ad.trim()) == normal,
  );
  if (ayniAd) throw const YetkiHatasi('Bu adda bir grup zaten var. Başka bir ad seç.');
}

Grup grupOlustur(GrupBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  Universite universite = _ogrenciUniversitesi(kisi);
  _bilgiyiDenetle(bilgi, universite.id);

  int sahipOlunan = gruplar.where((g) => g.aktif && grupSahibiMi(g, kisi)).length;
  if (sahipOlunan >= enFazlaSahipOlunanGrup) {
    throw const YetkiHatasi('En fazla $enFazlaSahipOlunanGrup grubun sahibi olabilirsin.');
  }
  _uyelikSiniriniDenetle(kisi);

  DateTime simdi = grupSaati();
  Grup grup = Grup(
    no: yeniGrupNo(),
    ad: bilgi.ad.trim(),
    aciklama: bilgi.aciklama.trim(),
    kategori: bilgi.kategori,
    tur: bilgi.tur,
    universiteId: universite.id, // üniversiteyi istemci seçemez: sahibin onaylı üniversitesi
    olusturma: simdi,
    uyeler: [GrupUyesi(eposta: kisi.eposta, rol: grupRolSahip, katilma: simdi)],
  );
  gruplar.insert(0, grup);
  return grup;
}

void grubuDuzenle(Grup grup, GrupBilgisi bilgi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Grubu düzenleme', yalnizcaSahip: true);
  _bilgiyiDenetle(bilgi, grup.universiteId, mevcut: grup);
  if (bilgi.tur != grup.tur && grup.istekler.isNotEmpty) {
    throw const YetkiHatasi('Türü değiştirmeden önce bekleyen başvuruları sonuçlandır.');
  }
  grup
    ..ad = bilgi.ad.trim()
    ..aciklama = bilgi.aciklama.trim()
    ..kategori = bilgi.kategori;
  if (bilgi.tur != grup.tur) {
    grup.tur = bilgi.tur;
    // Herkese açılan gruba artık davet gerekmez
    if (grup.tur == grupAcik) grup.davetler.clear();
  }
}

// ---------------- KATILMA, AYRILMA, BAŞVURU, DAVET ----------------

enum KatilmaSonucu { katildi, basvuruldu }

void _uyelikSiniriniDenetle(Kullanici kisi) {
  int uye = gruplar.where((g) => g.aktif && grupUyesiMi(g, kisi)).length;
  if (uye >= enFazlaUyeOlunanGrup) {
    throw const YetkiHatasi('En fazla $enFazlaUyeOlunanGrup gruba üye olabilirsin.');
  }
}

void _uyeEkle(Grup grup, Kullanici kisi) {
  if (grup.uyeSayisi >= enFazlaGrupUyesi) {
    throw const YetkiHatasi('Bu grup üye sınırına ulaştı.');
  }
  _uyelikSiniriniDenetle(kisi);
  grup.uyeler.add(GrupUyesi(eposta: kisi.eposta, katilma: grupSaati()));
  grup.istekler.removeWhere((i) => i.eposta == kisi.eposta);
  grup.davetler.removeWhere((d) => d.eposta == kisi.eposta);
}

// Açık gruba doğrudan katılır; onaylı gruba başvurur; özel gruba yalnızca davetle girilir.
KatilmaSonucu grubaKatil(Grup grup, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  Universite universite = _ogrenciUniversitesi(kisi);
  // Görünmeyen grup ile var olmayan grup aynı hatayı verir
  if (!grup.aktif || universite.id != grup.universiteId) throw _grubaUlasilamiyor;
  if (grupUyesiMi(grup, kisi)) throw const YetkiHatasi('Bu grubun zaten üyesisin.');
  _gorunenGrup(grup, kisi);

  bool davetli = bekleyenGrupDaveti(grup, kisi) != null;
  if (grup.tur == grupAcik || davetli) {
    _uyeEkle(grup, kisi);
    // Grup katılımı: sahip ve moderatörlere kişi başına bir bildirim
    for (GrupUyesi u in grup.uyeler) {
      if (u.rol == grupRolUye) continue;
      bildirimGonder(
        alici: u.eposta,
        olay: olayGrupKatilimi,
        baslik: '${grup.ad}: yeni üye',
        aciklama: '${kisi.adSoyad} gruba katıldı.',
        ikon: Icons.group_add_outlined,
        kaynak: 'grupkatilim:${grup.no}:${kisi.eposta}',
        yapan: kisi.eposta,
      );
    }
    return KatilmaSonucu.katildi;
  }
  if (grup.tur == grupOzel) throw _grubaUlasilamiyor;

  // Onaylı grup: başvuru
  if (bekleyenGrupIstegi(grup, kisi) != null) {
    throw const YetkiHatasi('Başvurun zaten inceleniyor.');
  }
  grup.istekler.add(GrupIstegi(eposta: kisi.eposta, zaman: grupSaati()));
  Set<String> yoneticiler = {
    for (GrupUyesi u in grup.uyeler)
      if (u.rol != grupRolUye) u.eposta,
  };
  bildirimler.insert(
    0,
    Bildirim(
      baslik: '${grup.ad}: yeni başvuru',
      aciklama: '${kisi.adSoyad} gruba katılmak istiyor.',
      zaman: 'şimdi',
      ikon: Icons.group_add_outlined,
      tur: 'basvuru',
      alicilar: yoneticiler,
      kaynak: 'grupistek:${grup.no}:${kisi.eposta}',
      olay: olayGrupKatilimi,
    ),
  );
  return KatilmaSonucu.basvuruldu;
}

// Bekleyen başvurumu geri çekerim
void grupBasvurusunuGeriCek(Grup grup, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  int onceki = grup.istekler.length;
  grup.istekler.removeWhere((i) => i.eposta == kisi.eposta);
  if (grup.istekler.length == onceki) throw const YetkiHatasi('Bekleyen başvurun yok.');
  bildirimler.removeWhere((b) => b.kaynak == 'grupistek:${grup.no}:${kisi.eposta}');
}

void grupDavetiniReddet(Grup grup, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  int onceki = grup.davetler.length;
  grup.davetler.removeWhere((d) => d.eposta == kisi.eposta);
  if (grup.davetler.length == onceki) throw const YetkiHatasi('Bekleyen davetin yok.');
}

void gruptanAyril(Grup grup, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  GrupUyesi? uyelik = grupUyeligi(grup, kisi.eposta);
  if (uyelik == null) throw const YetkiHatasi('Bu grubun üyesi değilsin.');
  if (uyelik.rol == grupRolSahip) {
    throw const YetkiHatasi(
      'Grubun sahibisin. Ayrılmadan önce sahipliği başka bir üyeye devret ya da grubu kapat.',
    );
  }
  grup.uyeler.remove(uyelik);
}

// Başvuruyu kabul eder ya da reddeder (sahip/moderatör)
void grupBasvurusunuSonuclandir(Grup grup, String eposta,
    {required bool onayla, Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Başvuru sonuçlandırma');
  GrupIstegi? istek;
  for (GrupIstegi i in grup.istekler) {
    if (i.eposta == eposta) istek = i;
  }
  if (istek == null) throw const YetkiHatasi('Bu başvuru artık yok.');
  Kullanici? basvuran = _kisiBul(eposta);
  if (onayla) {
    if (basvuran == null || kullaniciUniversitesi(basvuran)?.id != grup.universiteId) {
      grup.istekler.remove(istek);
      throw const YetkiHatasi('Başvuran kişi artık bu gruba katılamaz.');
    }
    _uyeEkle(grup, basvuran);
  } else {
    grup.istekler.remove(istek);
  }
  bildirimler.removeWhere((b) => b.kaynak == 'grupistek:${grup.no}:$eposta');
  bildirimler.insert(
    0,
    Bildirim(
      baslik: grup.ad,
      aciklama: onayla
          ? 'Gruba katılma başvurun kabul edildi.'
          : 'Gruba katılma başvurun kabul edilmedi.',
      zaman: 'şimdi',
      ikon: onayla ? Icons.check_circle_outline : Icons.highlight_off,
      tur: 'basvuru',
      alicilar: {eposta},
      kaynak: 'grupsonuc:${grup.no}:$eposta',
      olay: olayGrupKatilimi,
    ),
  );
}

void grupKisiyiDavetEt(Grup grup, String eposta, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Davet');
  Kullanici? hedef = _kisiBul(eposta);
  // Yok, yönetim hesabı, başka üniversite, engelli, profili görünmeyen: hepsi aynı hata
  const YetkiHatasi ulasilamaz = YetkiHatasi('Bu kişiyi davet edemezsin.');
  if (hedef == null ||
      hedef.rol == rolAdmin ||
      kullaniciUniversitesi(hedef)?.id != grup.universiteId ||
      engelVarMi(kisi.eposta, hedef.eposta) ||
      !profiliGorebilirMi(kisi, hedef) ||
      grup.yasaklilar.contains(hedef.eposta)) {
    throw ulasilamaz;
  }
  if (grupUyeligi(grup, hedef.eposta) != null) {
    throw const YetkiHatasi('Bu kişi zaten grubun üyesi.');
  }
  if (grup.davetler.any((d) => d.eposta == hedef.eposta)) {
    throw const YetkiHatasi('Bu kişiye zaten davet gönderildi.');
  }
  if (grup.davetler.length >= enFazlaBekleyenDavet) {
    throw const YetkiHatasi('En fazla $enFazlaBekleyenDavet bekleyen davet olabilir.');
  }
  grup.davetler.add(
    GrupDavet(eposta: hedef.eposta, davetEdenEposta: kisi.eposta, zaman: grupSaati()),
  );
  bildirimler.insert(
    0,
    Bildirim(
      baslik: 'Grup daveti',
      aciklama: '${kisi.adSoyad} seni "${grup.ad}" grubuna davet etti.',
      zaman: 'şimdi',
      ikon: Icons.mail_outline,
      tur: 'davet',
      alicilar: {hedef.eposta},
      kaynak: 'grupdavet:${grup.no}:${hedef.eposta}',
      olay: olayGrupDaveti,
    ),
  );
}

void grupDavetiniGeriAl(Grup grup, String eposta, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Davet geri alma');
  grup.davetler.removeWhere((d) => d.eposta == eposta);
  bildirimler.removeWhere((b) => b.kaynak == 'grupdavet:${grup.no}:$eposta');
}

// ---------------- ÜYE YÖNETİMİ ----------------

// Sahip herkesi, moderatör yalnızca sıradan üyeleri yönetebilir; kimse sahibi çıkaramaz.
void _uyeyiYonetebilir(Grup grup, Kullanici yapan, GrupUyesi hedef, String islem) {
  GrupUyesi? benim = grupUyeligi(grup, yapan.eposta);
  bool sahip = benim?.rol == grupRolSahip;
  bool moderator = benim?.rol == grupRolModerator;
  bool olur = hedef.eposta != yapan.eposta &&
      hedef.rol != grupRolSahip &&
      (sahip || (moderator && hedef.rol == grupRolUye));
  if (!olur) {
    yonetimIslemiKaydet(
      alanGrupModerasyonu,
      yapan,
      islemYetkisizDeneme,
      '${grup.ad} · $islem (${_kisiBul(hedef.eposta)?.adSoyad ?? '-'})',
    );
    throw const YetkiHatasi('Bu üye üzerinde bu işlemi yapamazsın.');
  }
}

GrupUyesi _hedefUye(Grup grup, String eposta) {
  GrupUyesi? uye = grupUyeligi(grup, eposta);
  if (uye == null) throw const YetkiHatasi('Bu kişi artık grubun üyesi değil.');
  return uye;
}

const String islemGrupUyesiCikarildi = 'Grup üyesi çıkarıldı';
const String islemGrupUyesiYasaklandi = 'Grup üyesi yasaklandı';
const String islemGrupYasagiKalkti = 'Grup yasağı kaldırıldı';
const String islemGrupRoluDegisti = 'Grup rolü değiştirildi';
const String islemGrupSahipligiDevredildi = 'Grup sahipliği devredildi';

String _adi(String eposta) => _kisiBul(eposta)?.adSoyad ?? '-';

// Üyeyi gruptan çıkarır; isterse yeniden katılamayacak şekilde yasaklar
void grupUyesiniCikar(Grup grup, String eposta, {bool yasakla = false, Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Üye çıkarma');
  GrupUyesi hedef = _hedefUye(grup, eposta);
  _uyeyiYonetebilir(grup, kisi, hedef, yasakla ? 'Yasaklama' : 'Çıkarma');
  grup.uyeler.remove(hedef);
  if (yasakla) grup.yasaklilar.add(eposta);
  yonetimIslemiKaydet(
    alanGrupModerasyonu,
    kisi,
    yasakla ? islemGrupUyesiYasaklandi : islemGrupUyesiCikarildi,
    '${grup.ad} · ${_adi(eposta)}',
  );
}

void grupYasaginiKaldir(Grup grup, String eposta, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Yasak kaldırma');
  if (!grup.yasaklilar.remove(eposta)) throw const YetkiHatasi('Bu kişi yasaklı değil.');
  yonetimIslemiKaydet(
    alanGrupModerasyonu,
    kisi,
    islemGrupYasagiKalkti,
    '${grup.ad} · ${_adi(eposta)}',
  );
}

// Yasaklı kişilerin adları (yalnızca grup yönetimi görür)
List<Kullanici> grupYasaklilari(Grup grup, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Yasaklı listesi');
  return [
    for (String e in grup.yasaklilar)
      if (_kisiBul(e) case Kullanici k) k,
  ];
}

// Yalnızca sahip: üyeyi moderatör yapar ya da moderatörlüğünü alır
void grupRoluDegistir(Grup grup, String eposta, String yeniRol, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Rol değiştirme', yalnizcaSahip: true);
  if (yeniRol != grupRolModerator && yeniRol != grupRolUye) {
    throw const YetkiHatasi('Geçerli bir rol seç.');
  }
  GrupUyesi hedef = _hedefUye(grup, eposta);
  if (hedef.rol == grupRolSahip) {
    throw const YetkiHatasi('Sahibin rolü değiştirilemez. Sahipliği devretmen gerekir.');
  }
  if (hedef.rol == yeniRol) return;
  if (yeniRol == grupRolModerator &&
      grup.uyeler.where((u) => u.rol == grupRolModerator).length >= enFazlaModerator) {
    throw const YetkiHatasi('En fazla $enFazlaModerator moderatör atanabilir.');
  }
  hedef.rol = yeniRol;
  yonetimIslemiKaydet(
    alanGrupModerasyonu,
    kisi,
    islemGrupRoluDegisti,
    '${grup.ad} · ${_adi(eposta)} → ${grupRolAdi(yeniRol)}',
  );
}

// Yalnızca sahip: sahipliği bir üyeye devreder; eski sahip moderatör olur
void grupSahipliginiDevret(Grup grup, String eposta, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Sahiplik devri', yalnizcaSahip: true);
  GrupUyesi hedef = _hedefUye(grup, eposta);
  if (hedef.rol == grupRolSahip) throw const YetkiHatasi('Zaten grubun sahibisin.');
  Kullanici? yeniSahip = _kisiBul(eposta);
  if (yeniSahip == null || kullaniciUniversitesi(yeniSahip)?.id != grup.universiteId) {
    throw const YetkiHatasi('Bu üyeye sahiplik devredilemez.');
  }
  int sahipOlunan = gruplar.where((g) => g.aktif && grupSahibiMi(g, yeniSahip)).length;
  if (sahipOlunan >= enFazlaSahipOlunanGrup) {
    throw const YetkiHatasi('Bu üye başka gruplara sahip olduğu için devralamaz.');
  }
  GrupUyesi eski = grupUyeligi(grup, kisi.eposta)!;
  eski.rol = grupRolModerator;
  hedef.rol = grupRolSahip;
  yonetimIslemiKaydet(
    alanGrupModerasyonu,
    kisi,
    islemGrupSahipligiDevredildi,
    '${grup.ad} · ${kisi.adSoyad} → ${_adi(eposta)}',
  );
}

// Sahip kendi grubunu, üniversite yönetimi herhangi bir grubu kapatır (gerekçeyle, kayıtlı).
// Kapanan grup ve gönderileri kimseye gösterilmez; yönetim yine de görebilir.
void grubuKapat(Grup grup, {String neden = '', Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  bool yonetim = kisi.rol == rolAdmin;
  if (!yonetim) _yoneticiGrubu(grup, kisi, 'Grubu kapatma', yalnizcaSahip: true);
  if (!grup.aktif) return;
  String gerekce = neden.trim();
  if (yonetim && gerekce.isEmpty) {
    throw const YetkiHatasi('Grubu kapatmak için bir gerekçe yazmalısın.');
  }
  grup
    ..durum = grupKapali
    ..kapatmaNedeni = yonetim ? gerekce : 'Sahibi tarafından kapatıldı'
    ..istekler.clear()
    ..davetler.clear();
  yonetimIslemiKaydet(
    alanGrupModerasyonu,
    kisi,
    islemGrupKapatildi,
    yonetim ? '${grup.ad} · $gerekce' : '${grup.ad} · sahibi kapattı',
  );
}

// ---------------- SABİT GÖNDERİLER ----------------

// Sabitler ya da sabitlemeyi kaldırır; sonucu (artık sabit mi) döndürür
bool gonderiSabitlemeyiDegistir(Grup grup, Gonderi gonderi, {Kullanici? yapan}) {
  Kullanici kisi = _giris(yapan);
  _yoneticiGrubu(grup, kisi, 'Gönderi sabitleme');
  if (gonderi.grupNo != grup.no || gonderi.durum != gonderiAktif) {
    throw const YetkiHatasi('Bu gönderi bu grupta sabitlenemez.');
  }
  if (grup.sabitGonderiler.remove(gonderi.id)) return false;
  if (grup.sabitGonderiler.length >= enFazlaSabitGonderi) {
    throw const YetkiHatasi('En fazla $enFazlaSabitGonderi gönderi sabitlenebilir.');
  }
  grup.sabitGonderiler.insert(0, gonderi.id);
  return true;
}

// ---------------- E-POSTA DEĞİŞİNCE TAŞIMA ----------------

void grupEpostasiniTasi(String eski, String yeni) {
  for (Grup g in gruplar) {
    for (GrupUyesi u in g.uyeler) {
      if (u.eposta == eski) u.eposta = yeni;
    }
    for (GrupIstegi i in g.istekler) {
      if (i.eposta == eski) i.eposta = yeni;
    }
    for (GrupDavet d in g.davetler) {
      if (d.eposta == eski) d.eposta = yeni;
      if (d.davetEdenEposta == eski) d.davetEdenEposta = yeni;
    }
    if (g.yasaklilar.remove(eski)) g.yasaklilar.add(yeni);
  }
}
