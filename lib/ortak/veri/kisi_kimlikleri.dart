// KİŞİ KİMLİKLERİ — e-posta ↔ Firebase kullanıcı kimliği (uid)
//
// Uygulama kişileri e-postayla tanır; veritabanında ise herkes değişmeyen kimliğiyle durur ve
// başkalarının e-postası hiçbir belgede yer almaz. E-postası bilinmeyen kişiye uygulama içinde
// kimliğinden üretilen bir iç adres verilir ("<uid>@uye"); bu adres ekranda gösterilmez.

const String _icAdresEki = '@uye';
const String ornekKisiOneki = 'ornek:'; // hesabı olmayan örnek kişi

final Map<String, String> _kimliktenEposta = {};
final Map<String, String> _epostadanKimlik = {};

void kisiKimligiKaydet(String kimlik, String eposta) {
  String? eski = _kimliktenEposta[kimlik];
  if (eski != null) _epostadanKimlik.remove(eski);
  _kimliktenEposta[kimlik] = eposta;
  _epostadanKimlik[eposta] = kimlik;
}

// Uygulamadaki e-posta → veritabanındaki kimlik
String kimligeCevir(String eposta) {
  if (eposta.isEmpty) return '';
  String? kimlik = _epostadanKimlik[eposta];
  if (kimlik != null) return kimlik;
  if (eposta.endsWith(_icAdresEki)) {
    return eposta.substring(0, eposta.length - _icAdresEki.length);
  }
  return '$ornekKisiOneki$eposta';
}

// Veritabanındaki kimlik → uygulamadaki e-posta
String epostayaCevir(String kimlik) {
  if (kimlik.isEmpty) return '';
  if (kimlik.startsWith(ornekKisiOneki)) return kimlik.substring(ornekKisiOneki.length);
  return _kimliktenEposta[kimlik] ?? '$kimlik$_icAdresEki';
}

bool epostasiBiliniyorMu(String kimlik) => _kimliktenEposta.containsKey(kimlik);

void kisiKimlikleriniTemizle() {
  _kimliktenEposta.clear();
  _epostadanKimlik.clear();
}
