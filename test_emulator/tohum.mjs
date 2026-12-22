// Uçtan uca sınamanın hesapları. YALNIZCA yerel emülatöre yazar (gerçek projeye dokunmaz).
// Emülatördeki eski verileri siler, sonra hesapları açar.
const P = 'demo-kampus360';
const AUTH = 'http://127.0.0.1:9099';
const FS = 'http://127.0.0.1:8085';
const BELGE = `${FS}/v1/projects/${P}/databases/(default)/documents/`;
const sahip = { Authorization: 'Bearer owner', 'Content-Type': 'application/json' };
const y = (s) => ({ stringValue: s });

await fetch(`${FS}/emulator/v1/projects/${P}/databases/(default)/documents`, { method: 'DELETE' });
await fetch(`${AUTH}/emulator/v1/projects/${P}/accounts`, { method: 'DELETE', headers: sahip });

const hesaplar = [
  ['admin@kampus360.edu.tr', 'Öğrenci İşleri'],
  ['ogrenci@kampus360.edu.tr', 'Deniz Yaman'],
  ['yonetici@kampus360.edu.tr', 'Mert Aydın'],
  ['elif@kampus360.edu.tr', 'Elif Kaya'],
  ['can@kampus360.edu.tr', 'Can Demir'],
  ['ayse@kampus360.edu.tr', 'Ayşe Tekin'],
  ['gercek@okul.tr', 'Gerçek Öğrenci'],
];
for (const [eposta, ad] of hesaplar) {
  const r = await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/accounts:signUp?key=x`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: eposta, password: 'deneme123', displayName: ad, returnSecureToken: true }),
  });
  const uid = (await r.json()).localId;
  // Gerçek kişi, giriş e-postasını doğrulamış sayılır (deneme hesaplarını kurallar zaten tanır)
  if (eposta.startsWith('gercek')) {
    await fetch(`${AUTH}/identitytoolkit.googleapis.com/v1/projects/${P}/accounts:update`, {
      method: 'POST', headers: sahip, body: JSON.stringify({ localId: uid, emailVerified: true }),
    });
  }
  const yaz = (yol, fields) => fetch(BELGE + yol, { method: 'PATCH', headers: sahip, body: JSON.stringify({ fields }) });
  await yaz(`kullanicilar/${uid}`, {
    adSoyad: y(ad), ogrenciNo: y('20230001'), eposta: y(eposta), telefon: y('05551112233'),
    olusturma: { timestampValue: new Date().toISOString() },
  });
  if (eposta.startsWith('admin')) await yaz(`yoneticiler/${uid}`, { rol: y('Admin') });
}
console.log('hazır:', hesaplar.length, 'hesap');
