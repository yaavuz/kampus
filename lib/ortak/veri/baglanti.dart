import '../../modul_a_kulupler/kulup_deposu.dart';
import '../../modul_a_kulupler/kulup_yetkileri.dart';
import '../../modul_b_etkinlikler/etkinlik_esitlemesi.dart';
import '../../modul_c_katilim/bildirim_esitlemesi.dart';
import '../../modul_d_duyurular/duyuru_esitlemesi.dart';
import '../../modul_f_kayip_esya/kayip_esya_esitlemesi.dart';
import '../../modul_g_indirimler/indirim_esitlemesi.dart';
import '../../modul_h_mesajlar/mesaj_esitlemesi.dart';
import '../../modul_i_universite/universite_talepleri.dart';
import '../../modul_j_gonderiler/gonderi_esitlemesi.dart';
import '../../modul_k_kisiler/iliski_esitlemesi.dart';
import '../../modul_l_gruplar/grup_esitlemesi.dart';
import '../../modul_m_pazar/pazar_esitlemesi.dart';
import '../../modul_n_ders_arkadasi/ders_esitlemesi.dart';
import '../../modul_o_yonetim/hesap_deposu.dart';
import '../../modul_o_yonetim/moderasyon_verileri.dart';
import '../../modul_o_yonetim/sikayet_esitlemesi.dart';
import '../../modul_p_hikayeler/hikaye_esitlemesi.dart';
import '../kimlik_servisi.dart';
import '../kullanici.dart';
import 'esitleme.dart';
import 'kisi_esitlemeleri.dart';
import 'kisi_kimlikleri.dart';
import 'numara.dart';
import 'veri_durumu.dart';

// Modülleri veritabanına bağlar. main.dart, Firebase hazırsa bir kez çağırır;
// test_emulator/ altındaki uçtan uca sınama da aynı bağlantıyı kullanır.
void veritabaniniBagla() {
  Set<Kullanici> ornekKisiler = Set.of(kullanicilar);
  FirestoreKulupDeposu kulupDeposu = FirestoreKulupDeposu();
  kulupKaydedici = kulupDeposu;
  // Roller ve askılar: yalnızca üniversite yönetimi okur ve yazar
  FirestoreHesapDeposu hesapDeposu = FirestoreHesapDeposu();
  hesapKaydedici = hesapDeposu;
  // Diğer bütün bölümler: canlı eşitleme (ortak/veri/esitleme.dart)
  gercekUniversiteDogrulamasi = true;
  Esitleyici.hepsi.addAll([
    ...kisiEsitlemeleri(),
    ...etkinlikEsitlemeleri(),
    ...duyuruEsitlemeleri(),
    ...iliskiEsitlemeleri(),
    ...grupEsitlemeleri(),
    ...gonderiEsitlemeleri(), // gruplardan sonra: sorguları grup üyeliğine bağlı
    ...mesajEsitlemeleri(),
    ...hikayeEsitlemeleri(),
    kayipEsyaEsitlemesi(),
    kampanyaKaydiEsitlemesi(),
    pazarEsitlemesi(),
    ...dersEsitlemeleri(),
    ...sikayetEsitlemeleri(),
    ...bildirimEsitlemeleri(),
  ]);
  // Örnek kayıtlar küçük numaralarıyla oluştuktan SONRA açılır (birbirlerine "g2" diye bağlılar)
  genelNumara = true;
  girisVerileriniYukle = (kullanici) async {
    // Okunamayan bölümü üstteki bant söyler, "Tekrar dene" yalnızca onu yeniden okur
    VeriDurumu durum = VeriDurumu.ornek;
    durum
      ..temizle()
      ..girisSuruyor = true;
    try {
      await durum.oku('kulupler', 'Kulüpler', () => kulupDeposu.yukle(kullanici));
      // Rol, kulüp başkanlığına bakar: kulüplerden sonra
      await durum.oku('hesaplar', 'Hesap listesi', () => hesapDeposu.yukle(kullanici));
      await Esitleyici.baslat(Oturum(kullanici.kimlik!, kullanici));
    } finally {
      durum.girisSuruyor = false;
    }
  };
  cikistaTemizle = () async {
    await Esitleyici.bitir();
    VeriDurumu.ornek.temizle();
    hesapDeposu.temizle();
    kisiKimlikleriniTemizle();
    // Çıkan kişinin e-postası ve telefonu bu cihazda sonra girene kalmasın
    kullanicilar.removeWhere((k) => !ornekKisiler.contains(k));
    for (Kullanici k in kullanicilar) {
      k
        ..kimlik = null
        ..telefon = '';
    }
  };
}
