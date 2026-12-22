import 'dart:math';

// Kayıt numaraları. Örnek veri modunda sıradan bir sayaçtır; veritabanı bağlıyken iki cihaz
// aynı numarayı üretmesin diye zamandan türetilir (JavaScript'in tam sayı sınırına sığar).
bool genelNumara = false; // veritabaniniBagla() açar

int _son = 0;
final Random _rastgele = Random();

int kayitNo(int yerelNo) {
  if (!genelNumara) return yerelNo;
  int no = DateTime.now().millisecondsSinceEpoch * 1000 + _rastgele.nextInt(1000);
  _son = no > _son ? no : _son + 1;
  return _son;
}
