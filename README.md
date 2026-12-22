# Kampüs360

**Kampüs360**, üniversite kulüplerini, etkinlikleri ve resmî duyuruları tek bir mobil akışta toplayan bir Flutter uygulamasıdır.
KBU207 Mobil Uygulama Geliştirme dersi (2026–2027 Güz) dört kişilik grup projesidir.

Öğrenci kulüpleri keşfeder, üyelik başvurusu yapar ve etkinliklere katılım bildirir. Kulüp yöneticisi başvuruları, üyeleri ve katılımcıları uygulama içinden yönetir. Üniversite de resmî duyurularını aynı yerden yayımlar. Öğrenciler ayrıca gönderi paylaşır, birbirini takip eder ve mesajlaşır.

## Ekip ve modüller

| Öğrenci | Modül | Ekranlar |
|---|---|---|
| Grup birlikte | Ortak Çekirdek | Giriş, Kayıt, Kampüs Akışı, alt menü |
| Azra Sağman | Modül A – Kulüpler ve Üyelik | Kulüpler, Kulüp Detayı, Üyelik Başvurusu ve Durum, Başvuru Değerlendirme |
| Eda Nur Çevik | Modül B – Etkinlik ve Gezi | Etkinlikler, Etkinlik Detayı, Etkinlik/Gezi Oluştur, Afiş Kaynağı Seç |
| Yunus Emre Koçak | Modül C – Katılım ve Bildirimler | Bildirimler, Katılım Bildirim Formu, Katılımcı Listesi |
| Yavuz Akkoç | Modül D – Resmî Duyurular ve Yönetim | Duyurular/Yönetim (resmî, kulüp ve uygulama duyuruları), Duyuru Detayı, Duyuru Yayımla, Kulüp Doğrulama, Rol Yönetimi |

## Ekran görüntüleri

| Giriş | Kampüs Akışı | Kulüpler | Etkinlik Detayı | Bildirimler | Duyurular |
|---|---|---|---|---|---|
| ![](docs/ekran_goruntuleri/01_giris.png) | ![](docs/ekran_goruntuleri/03_kampus_akisi.png) | ![](docs/ekran_goruntuleri/04_kulupler.png) | ![](docs/ekran_goruntuleri/09_etkinlik_detay.png) | ![](docs/ekran_goruntuleri/12_bildirimler.png) | ![](docs/ekran_goruntuleri/15_duyurular.png) |

Önemli ekranların görüntüleri `docs/ekran_goruntuleri` klasöründe. Görüntüler örnek verilerle çekildi.

## Kurulum ve çalıştırma

**Gerekenler:** Flutter SDK (test edilen sürüm 3.50.3), Android Studio ve Flutter/Dart eklentileri, bir Android emülatörü veya telefon.

1. Projeyi indir ve klasöre gir:
   ```bash
   git clone https://github.com/yaavuz/kampus.git
   cd kampus
   ```
2. Paketleri yükle:
   ```bash
   flutter pub get
   ```
3. Firebase ayar dosyalarını ekle. Güvenlik nedeniyle bu iki dosya depoda yoktur; onlar olmadan proje derlenmez:
   - `lib/firebase_options.dart`
   - `android/app/google-services.json`

   Dosyalar ekipten alınabilir ya da kendi Firebase projen için `flutterfire configure` komutuyla oluşturulabilir.
4. Emülatörü aç ve uygulamayı çalıştır:
   ```bash
   flutter run
   ```
   Android Studio ile: **File → Open** ile proje klasörünü aç, üstten emülatörü seç ve yeşil **Run** (▶) butonuna bas.

Emülatör yoksa tarayıcıda da açılabilir: `flutter run -d chrome`.

> **Önemli (Windows):** Projeyi yolunda Türkçe karakter (ü, ş, ğ, ı…) veya “–” işareti olan bir klasörde çalıştırma. Flutter'ın Android derlemesi bu durumda “Unable to read file … app.dill” hatası verir. Projeyi örneğin `C:\projeler\kampus360` gibi bir klasöre kopyalayıp oradan aç.

**Eski bir Flutter sürümünde Android derleme hatası alınırsa:** proje klasöründe `flutter create --platforms android .` komutunu çalıştır. Bu komut `lib` klasörüne dokunmaz, sadece Android ayarlarını bilgisayardaki Flutter sürümüne göre yeniden oluşturur.

## Hesaplar

Kayıt ekranından öğrenci hesabı açılabilir. Kulüp yöneticisi ve yönetim hesaplarının bilgileri burada yazmaz, gerekirse ekip tarafından ayrıca iletilir.

| Rol | Girişte açılan sekme |
|---|---|
| Öğrenci | Akış |
| Kulüp Yöneticisi | Etkinlikler (+ butonu, başvuru değerlendirme, katılımcı listesi) |
| Admin | Duyurular (duyuru yayımlama, kulüp doğrulama, rol yönetimi) |

## Klasör yapısı

```
lib/
├── main.dart                    Uygulamanın başlangıcı
├── ortak/                       Ortak Çekirdek (grup)
│   ├── tema.dart                Renkler ve tema
│   ├── yardimcilar.dart         Türkçe büyük harf, tarih yazısı, form kontrolleri
│   ├── ortak_widgetlar.dart     Butonlar, form alanı, kart parçaları
│   ├── kullanici.dart           Kullanıcı modeli ve örnek kullanıcılar
│   ├── kimlik_servisi.dart      Firebase Authentication ile kayıt ve giriş
│   ├── fotograf_sec.dart        Kamera, galeri ve örnek fotoğraf seçimi
│   ├── veri/                    Firestore eşitlemesinin ortak parçaları
│   ├── giris_ekrani.dart        Ekran 1a
│   ├── kayit_ekrani.dart        Ekran 1b
│   ├── ana_ekran.dart           Alt menülü ana ekran
│   └── kampus_akisi_ekrani.dart Ekran 2
├── modul_a_kulupler/            Modül A – Azra Sağman
├── modul_b_etkinlikler/         Modül B – Eda Nur Çevik
├── modul_c_katilim/             Modül C – Yunus Emre Koçak
├── modul_d_duyurular/           Modül D – Yavuz Akkoç
├── modul_e_profil/              Profil, gizlilik, bildirim tercihleri, görünüm
├── modul_f_kayip_esya/          Kayıp eşya ilanları
├── modul_g_indirimler/          Öğrenci indirimleri
├── modul_h_mesajlar/            Mesajlar ve sohbet
├── modul_i_universite/          Üniversite ve öğrenci doğrulama
├── modul_j_gonderiler/          Gönderiler, yorum, beğeni, takip
├── modul_k_kisiler/             Kişiler ve eşleşme
├── modul_l_gruplar/             Gruplar
├── modul_m_pazar/               Öğrenci pazarı
├── modul_n_ders_arkadasi/       Ders arkadaşı ilanları
├── modul_o_yonetim/             Şikâyet ve hesap yönetimi
├── modul_p_hikayeler/           24 saatlik hikâyeler
└── modul_q_su_an/               "Kampüste şu an" paylaşımları
firestore.rules                  Sunucu tarafındaki yetki kuralları
test/                            Birim ve ekran testleri
test_kurallar/                   Firestore kural testleri
test_emulator/                   Yerel Firebase emülatöründe uçtan uca denemeler
```

## Testler

```bash
flutter analyze   # kod kontrolü
flutter test      # 1337 test

# Firestore kural testleri (Firebase CLI, Java ve Node gerekir), 63 test
firebase emulators:exec --only firestore --project demo-kampus360 "node --test test_kurallar/kural_testleri.mjs"
```

## Kullanılan teknolojiler

| Paket | Ne için kullanıldı |
|---|---|
| `firebase_core`, `firebase_auth` | Kayıt, giriş, e-posta doğrulama, şifre sıfırlama |
| `cloud_firestore` | Verilerin saklanması ve anında güncellenmesi |
| `image_picker` | Kamera ve galeriden fotoğraf |
| `shared_preferences` | Açık/koyu görünüm seçiminin telefonda tutulması |
| `video_player` | Giriş ekranının video arka planı |
| `phosphor_flutter` | Alt menü ikonları |

- Ekran durumu `StatefulWidget` ve `setState` ile yönetilir.
- Kimin neyi okuyup yazabileceği `firestore.rules` ile sunucuda da denetlenir.
- Fotoğraflar küçültülüp Firestore'da saklanır; içindeki konum bilgisi yüklenmeden önce silinir.
- Bildirimler uygulama içindedir; uygulama kapalıyken telefona bildirim gönderilmez.

## Yapay zekâ kullanımı

Kullanım düzeyi: **3 – Orta** (öğretim elemanının güncel yönergesine göre). Yapay zekâ (Claude); ekran kodlarının üretilmesinde, ekran geçişlerinin kurulmasında, testlerin yazılmasında ve belgelerin hazırlanmasında kullanıldı.
