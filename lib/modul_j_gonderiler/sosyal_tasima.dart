// MODÜL J — Sosyal veriler e-posta değişince yeni adrese taşınır
//
// Gönderi, yorum, beğeni, kaydedilenler, takip, engel, şikâyet, anonim sahiplik, eşleşme ve
// sohbet kayıtları kişiye e-postasıyla bağlıdır. Profilde e-posta değişirse hepsi birlikte taşınmalıdır;
// yoksa kişi kendi gönderilerini, takipçilerini ve engellerini kaybeder (veya başkasının
// adına yazılmış sayılır). Firebase'de belgeler sabit kimlikle (uid) bağlanacağı için
// bu taşıma gerekmeyecek.

import '../modul_b_etkinlikler/etkinlik_sosyal.dart';
import '../modul_h_mesajlar/mesaj_verileri.dart';
import '../modul_k_kisiler/eslesme_verileri.dart';
import '../modul_l_gruplar/grup_islemleri.dart';
import '../modul_m_pazar/pazar_verileri.dart';
import '../modul_n_ders_arkadasi/ders_verileri.dart';
import 'anonim_sahipler.dart';
import 'gonderi_verileri.dart';
import 'iliski_verileri.dart';
import 'sikayet_verileri.dart';

void sosyalVerileriTasi(String eskiEposta, String yeniEposta) {
  if (eskiEposta == yeniEposta) return;
  gonderiEpostasiniTasi(eskiEposta, yeniEposta);
  iliskiEpostasiniTasi(eskiEposta, yeniEposta);
  sikayetEpostasiniTasi(eskiEposta, yeniEposta);
  anonimEpostayiTasi(eskiEposta, yeniEposta);
  eslesmeEpostasiniTasi(eskiEposta, yeniEposta);
  mesajEpostasiniTasi(eskiEposta, yeniEposta);
  grupEpostasiniTasi(eskiEposta, yeniEposta);
  etkinlikEpostasiniTasi(eskiEposta, yeniEposta);
  pazarEpostasiniTasi(eskiEposta, yeniEposta);
  dersEpostasiniTasi(eskiEposta, yeniEposta);
}
