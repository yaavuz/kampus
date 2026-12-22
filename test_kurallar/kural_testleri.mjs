// Firestore güvenlik kuralları testleri (firestore.rules)
//
// Gerçek veritabanına dokunmaz: bilgisayarda çalışan Firestore emülatörünü kullanır.
// Çalıştırma (Node 20+ ve Java 21+ gerekir):
//   firebase emulators:exec --only firestore --project demo-kampus360 "node --test test_kurallar/kural_testleri.mjs"
//
// Emülatör imzasız jeton kabul eder; bu yüzden ek paket ya da gerçek hesap gerekmez.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { before, beforeEach, test } from 'node:test';

const PROJE = 'demo-kampus360'; // "demo-" öneki: gerçek projeye bağlanamaz
const ADRES = `http://${process.env.FIRESTORE_EMULATOR_HOST ?? '127.0.0.1:8085'}`;
const KOK = `projects/${PROJE}/databases/(default)/documents`;

// ---------------- YARDIMCILAR ----------------

const b64 = (nesne) => Buffer.from(JSON.stringify(nesne)).toString('base64url');

function hesap(uid, eposta, ad, dogrulandi = true) {
  const simdi = Math.floor(Date.now() / 1000);
  return `${b64({ alg: 'none', typ: 'JWT' })}.${b64({
    sub: uid, user_id: uid, email: eposta, name: ad, email_verified: dogrulandi,
    iat: simdi, exp: simdi + 3600, auth_time: simdi, aud: PROJE,
    iss: `https://securetoken.google.com/${PROJE}`,
    firebase: { identities: {}, sign_in_provider: 'password' },
  })}.`;
}

function deger(x) {
  if (x === null) return { nullValue: null };
  if (x instanceof Uint8Array) return { bytesValue: Buffer.from(x).toString('base64') };
  if (x instanceof Date) return { timestampValue: x.toISOString() };
  if (typeof x === 'string') return { stringValue: x };
  if (typeof x === 'boolean') return { booleanValue: x };
  if (typeof x === 'number') return { integerValue: String(x) };
  if (Array.isArray(x)) return { arrayValue: { values: x.map(deger) } };
  return { mapValue: { fields: alanlar(x) } };
}
const alanlar = (o) => Object.fromEntries(Object.entries(o).map(([k, v]) => [k, deger(v)]));

async function istek(jeton, yontem, yol, govde) {
  const yanit = await fetch(`${ADRES}/v1/${KOK}${yol}`, {
    method: yontem,
    headers: jeton ? { Authorization: `Bearer ${jeton}`, 'Content-Type': 'application/json' } : {},
    body: govde && JSON.stringify(govde),
  });
  return yanit.status;
}
const oku = (jeton, yol) => istek(jeton, 'GET', `/${yol}`);
const sil = (jeton, yol) => istek(jeton, 'DELETE', `/${yol}`);
const yaz = (jeton, yol, veri) => istek(jeton, 'PATCH', `/${yol}`, { fields: alanlar(veri) });
const degistir = (jeton, yol, veri) => istek(jeton, 'PATCH',
  `/${yol}?${Object.keys(veri).map((a) => `updateMask.fieldPaths=${a}`).join('&')}`,
  { fields: alanlar(veri) });
// Birden çok belgeyi tek seferde değiştirir (uygulamadaki WriteBatch gibi)
const toplu = (jeton, yazmalar) => istek(jeton, 'POST', ':commit', {
  writes: yazmalar.map(([yol, veri]) => ({
    update: { name: `${KOK}/${yol}`, fields: alanlar(veri) },
    updateMask: { fieldPaths: Object.keys(veri) },
  })),
});
// Belgedeki alanla eşleşen kayıtları listeler
const sorgula = (jeton, ust, koleksiyon, alan, aranan) => istek(jeton, 'POST', `${ust && '/'}${ust}:runQuery`, {
  structuredQuery: {
    from: [{ collectionId: koleksiyon }],
    where: alan && { fieldFilter: { field: { fieldPath: alan }, op: 'EQUAL', value: deger(aranan) } },
  },
});

const adi = (jeton) => JSON.parse(Buffer.from(jeton.split('.')[1], 'base64url')).name;

const izinli = async (sonuc, aciklama) => assert.equal(await sonuc, 200, `izin verilmeliydi: ${aciklama}`);
const yasak = async (sonuc, aciklama) => assert.equal(await sonuc, 403, `reddedilmeliydi: ${aciklama}`);

// ---------------- ÖRNEK VERİ ----------------

const admin = hesap('u-admin', 'yonetim@x.tr', 'Yönetim');
const baskan = hesap('u-baskan', 'baskan@x.tr', 'Başkan');
const onayci = hesap('u-onayci', 'onayci@x.tr', 'Onaycı'); // approve_members
const cikarici = hesap('u-cikarici', 'cikarici@x.tr', 'Çıkarıcı'); // remove_members
const gorevci = hesap('u-gorevci', 'gorevci@x.tr', 'Görevci'); // manage_members
const askici = hesap('u-askici', 'askici@x.tr', 'Askıcı'); // suspend_members
const profilci = hesap('u-profilci', 'profilci@x.tr', 'Profilci'); // manage_club_profile
const uye = hesap('u-uye', 'uye@x.tr', 'Üye Kişi');
const yabanci = hesap('u-yabanci', 'yabanci@x.tr', 'Yabancı');
const dogrulanmamis = hesap('u-yeni', 'yeni@x.tr', 'Yeni Kişi', false);

const uyeler = {
  'u-baskan': 'Başkan', 'u-onayci': 'Onaycı', 'u-cikarici': 'Çıkarıcı', 'u-gorevci': 'Görevci',
  'u-askici': 'Askıcı', 'u-profilci': 'Profilci', 'u-uye': 'Üye Kişi',
  'ad:Zeynep Arslan': 'Zeynep Arslan',
};
const kulupVerisi = {
  ad: 'Satranç Kulübü', kategori: 'Teknoloji', uyeSayisi: 20, toplanti: '', yer: '',
  aciklama: 'Turnuva', gorsel: null, dogrulandi: true, uyeler,
  uyeGorevleri: { 'u-uye': 'Sayman' }, uyeAskilari: {},
  baskanEposta: 'baskan@x.tr', baskanKimlik: 'u-baskan', yonetimEkibi: [],
  yetkiHaritasi: {
    'u-onayci': ['approve_members'], 'u-cikarici': ['remove_members'],
    'u-gorevci': ['manage_members'], 'u-askici': ['suspend_members'],
    'u-profilci': ['manage_club_profile'],
  },
  uyelikAcik: true, otomatikOnay: false, eposta: '', instagram: '',
  logoKaynagi: null, kapakKaynagi: null,
};
const K = 'kulupler/satranc';
const haric = (nesne, ...anahtarlar) =>
  Object.fromEntries(Object.entries(nesne).filter(([k]) => !anahtarlar.includes(k)));
const davet = (eposta, durum = 'Bekliyor') =>
  ({ kulupId: 'satranc', eposta, davetEden: 'Başkan', tarih: new Date(), durum });
const basvuru = (uid, eposta, ad, durum = 'BEKLEMEDE') => ({
  kulupId: 'satranc', kulupAdi: 'Satranç Kulübü', adSoyad: ad, ogrenciNo: '1', bolum: 'Fizik',
  neden: 'Öğrenmek istiyorum', durum, tarih: '1 Ocak', basvuranEposta: eposta,
  basvuranKimlik: uid, yoneticiNotu: '',
});
const profil = (eposta, ad) => ({ adSoyad: ad, ogrenciNo: '1', eposta, olusturma: new Date(0) });
const kur = (yol, veri) => yaz('owner', yol, veri); // "owner": emülatörde kuralları atlar

before(async () => {
  const yanit = await fetch(`${ADRES}/emulator/v1/projects/${PROJE}:securityRules`, {
    method: 'PUT',
    body: JSON.stringify({ rules: { files: [{ name: 'firestore.rules',
      content: readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8') }] } }),
  });
  assert.equal(yanit.status, 200, await yanit.text());
});

beforeEach(async () => {
  await fetch(`${ADRES}/emulator/v1/${KOK}`, { method: 'DELETE' });
  await kur(K, kulupVerisi);
  await kur('yoneticiler/u-admin', { rol: 'Admin' });
});

// ---------------- HESAP VE PROFİL ----------------

test('giriş yapmayan hiçbir şey okuyamaz', async () => {
  await yasak(oku(null, K), 'kulüp');
  await yasak(oku(null, 'kullanicilar/u-uye'), 'profil');
});

test('profil yalnızca sahibine açık; rol eklenemez, öğrenci no ve e-posta değiştirilemez', async () => {
  await izinli(yaz(uye, 'kullanicilar/u-uye', profil('uye@x.tr', 'Üye Kişi')), 'kendi profili');
  await izinli(oku(uye, 'kullanicilar/u-uye'), 'kendi profilini okuma');
  await izinli(degistir(uye, 'kullanicilar/u-uye', { biyografi: 'Selam' }), 'biyografi');
  await izinli(degistir(uye, 'kullanicilar/u-uye', { fotograf: 'foto:' + 'a'.repeat(20) }), 'fotoğraf');
  await izinli(degistir(uye, 'kullanicilar/u-uye', { fotograf: null }), 'fotoğrafı kaldırma');
  await yasak(degistir(uye, 'kullanicilar/u-uye', { fotograf: 'https://x.com/a.jpg' }), 'dış adres');
  await yasak(oku(yabanci, 'kullanicilar/u-uye'), 'başkasının profili');
  await yasak(degistir(yabanci, 'kullanicilar/u-uye', { biyografi: 'x' }), 'başkasının profili');
  await yasak(degistir(uye, 'kullanicilar/u-uye', { rol: 'Admin' }), 'rol alanı');
  await yasak(degistir(uye, 'kullanicilar/u-uye', { ogrenciNo: '2' }), 'öğrenci no');
  await yasak(degistir(uye, 'kullanicilar/u-uye', { eposta: 'baska@x.tr' }), 'başka e-posta');
});

test('kimse kendine yönetici rolü veremez ya da askısını kaldıramaz', async () => {
  await yasak(yaz(uye, 'yoneticiler/u-uye', { rol: 'Admin' }), 'rol');
  await kur('askidakiler/u-uye', { neden: 'spam' });
  await yasak(sil(uye, 'askidakiler/u-uye'), 'kendi askısı');
  await izinli(oku(uye, 'askidakiler/u-uye'), 'askı gerekçesini görme');
  await izinli(sil(admin, 'askidakiler/u-uye'), 'admin askıyı kaldırır');
});

test('yönetim rolünü yalnızca başka bir yönetici verir ve alır', async () => {
  await izinli(yaz(admin, 'yoneticiler/u-uye', { rol: 'Admin' }), 'yönetime alma');
  await yasak(sil(admin, 'yoneticiler/u-admin'), 'kendini çıkarma');
  await izinli(sil(uye, 'yoneticiler/u-admin'), 'yeni yönetici öncekini çıkarır');
  await yasak(yaz(admin, 'yoneticiler/u-yabanci', { rol: 'Admin' }), 'çıkarılan artık yetkisiz');
  await yasak(yaz(uye, 'yoneticiler/u-yabanci', { rol: 'Süper' }), 'tanımsız rol');
  await yasak(yaz(baskan, 'yoneticiler/u-yabanci', { rol: 'Admin' }), 'kulüp başkanı');
  await kur('askidakiler/u-yabanci', { neden: 'spam' });
  await yasak(yaz(uye, 'yoneticiler/u-yabanci', { rol: 'Admin' }), 'askıdaki hesap');
});

test('askıyı yalnızca yönetim koyar; yönetim hesabı askıya alınamaz, gerekçe zorunlu', async () => {
  await izinli(yaz(admin, 'askidakiler/u-uye', { neden: 'Tekrarlayan spam' }), 'askı');
  await yasak(oku(uye, K), 'askıdaki okuyamaz');
  await yasak(yaz(admin, 'askidakiler/u-admin', { neden: 'deneme' }), 'yönetim hesabı');
  await yasak(yaz(admin, 'askidakiler/u-yabanci', { neden: '' }), 'gerekçesiz');
  await yasak(yaz(admin, 'askidakiler/u-yabanci', { neden: 'deneme', ek: 'x' }), 'fazla alan');
  await yasak(yaz(baskan, 'askidakiler/u-yabanci', { neden: 'deneme' }), 'kulüp başkanı');
});

test('profilleri ve rol listesini yalnızca yönetim topluca okur', async () => {
  await kur('kullanicilar/u-uye', profil('uye@x.tr', 'Üye Kişi'));
  for (const koleksiyon of ['kullanicilar', 'yoneticiler', 'askidakiler']) {
    await izinli(oku(admin, koleksiyon), `yönetim ${koleksiyon}`);
    await yasak(oku(baskan, koleksiyon), `başkan ${koleksiyon}`);
  }
  await yasak(degistir(admin, 'kullanicilar/u-uye', { biyografi: 'x' }), 'yönetim profil yazamaz');
});

// ---------------- ORTAK VERİLER VE ETKİNLİKLER ----------------

const yarin = (gun = 1) => new Date(Date.now() + gun * 86400000);
const kisi = (ad, ek = {}) => ({
  adSoyad: ad, acik: true, kesfedilebilir: true, akademikBilgiGoster: true,
  takipListesiniGoster: true, denemeHesabi: '', fakulte: '', bolum: '', sinif: '',
  biyografi: '', ilgiAlanlari: [], ...ek,
});
const etkinlik = (ek = {}) => ({
  ad: 'Deneme etkinliği', tur: 'Etkinlik', tarih: yarin(3), yer: 'Amfi 1', kontenjan: 2,
  aciklama: 'Uzun bir açıklama', kulupId: K.split('/')[1], duzenleyen: '', olusturan: '',
  kategori: 'Workshop', universiteId: 'uni-a', gorsel: null, ikon: 'event', renk: 1, ikonRengi: 1,
  onayDurumu: 'Yayında', redNedeni: '', bekleyenDegisiklik: null, iptalEdildi: false,
  iptalNedeni: '', katilimOnayli: false, afisKaynagi: null, sonrasiPaylasim: null,
  sonrasiFotograf: null, katilanlar: [], yedekler: [], bekleyenler: [], reddedilenler: [],
  adlar: {}, ornekKatilimci: 0, ...ek,
});

test('açık profili yalnızca sahibi, kendi adıyla yazar', async () => {
  await izinli(yaz(uye, 'kisiler/u-uye', kisi('Üye Kişi')), 'kendi profili');
  await izinli(oku(yabanci, 'kisiler/u-uye'), 'herkes okur');
  await yasak(yaz(uye, 'kisiler/u-baskan', kisi('Üye Kişi')), 'başkasının profili');
  await izinli(yaz(uye, 'kisiler/u-uye', kisi('Üye Kişi', { fotograf: 'assets/images/kapaklar/kamp_atesi.jpg' })), 'fotoğraf');
  await yasak(yaz(uye, 'kisiler/u-uye', kisi('Üye Kişi', { fotograf: 'foto:kisa' })), 'uygunsuz fotoğraf');
  await yasak(yaz(uye, 'kisiler/u-uye', kisi('Başkan')), 'başkasının adı');
  await yasak(yaz(uye, 'kisiler/u-uye', kisi('Üye Kişi', { telefon: '0555' })), 'gizli alan');
  await yasak(yaz(uye, 'kisiler/u-uye', kisi('Üye Kişi', { denemeHesabi: 'admin@kampus360.edu.tr' })), 'sahte deneme hesabı');
});

test('üniversite yalnızca doğrulanmış adresin alan adıyla ya da yönetimce onaylanır', async () => {
  await kur('universiteler/uni-a', { ad: 'A', sehir: '', alanAdlari: ['x.tr'], aktif: true });
  await kur('universiteler/uni-b', { ad: 'B', sehir: '', alanAdlari: ['b.tr'], aktif: true });
  const d = (u) => ({ universiteId: u, tarih: new Date() });
  await yasak(yaz(uye, 'dogrulamalar/u-uye', d('uni-b')), 'alan adı tutmuyor');
  await yasak(yaz(hesap('u-uye', 'uye@x.tr', 'Üye Kişi', false), 'dogrulamalar/u-uye', d('uni-a')), 'e-posta doğrulanmamış');
  await izinli(yaz(uye, 'dogrulamalar/u-uye', d('uni-a')), 'kendi alan adı');
  await yasak(yaz(uye, 'dogrulamalar/u-uye', d('uni-b')), 'sonradan değiştirme');
  await izinli(yaz(admin, 'dogrulamalar/u-yabanci', d('uni-b')), 'yönetim onayı');
  await yasak(yaz(baskan, 'dogrulamalar/u-yabanci', d('uni-a')), 'kulüp başkanı');
});

test('kontenjan aşılamaz: yer varsa katılımcı, yoksa yedek listenin sonu', async () => {
  await kur('etkinlikler/e1', etkinlik({ kontenjan: 1 }));
  await yasak(degistir(uye, 'etkinlikler/e1', { yedekler: ['u-uye'], adlar: { 'u-uye': 'Üye Kişi' } }), 'yer varken yedek');
  await yasak(degistir(uye, 'etkinlikler/e1', { katilanlar: ['u-baskan'], adlar: { 'u-baskan': 'Üye Kişi' } }), 'başkası adına');
  await izinli(degistir(uye, 'etkinlikler/e1', { katilanlar: ['u-uye'], adlar: { 'u-uye': 'Üye Kişi' } }), 'katılma');
  const iki = { 'u-uye': 'Üye Kişi', 'u-yabanci': adi(yabanci) };
  await yasak(degistir(yabanci, 'etkinlikler/e1', { katilanlar: ['u-uye', 'u-yabanci'], adlar: iki }), 'dolu');
  await izinli(degistir(yabanci, 'etkinlikler/e1', { yedekler: ['u-yabanci'], adlar: iki }), 'yedek');
  await yasak(degistir(yabanci, 'etkinlikler/e1', { katilanlar: ['u-yabanci'], yedekler: [], adlar: { 'u-yabanci': adi(yabanci) } }), 'birini atıp yerine geçme');
  await yasak(degistir(uye, 'etkinlikler/e1', { katilanlar: ['u-baskan'], yedekler: ['u-yabanci'], adlar: { 'u-yabanci': adi(yabanci) } }), 'yeri başkasına verme');
  await izinli(degistir(uye, 'etkinlikler/e1', { katilanlar: ['u-yabanci'], yedekler: [], adlar: { 'u-yabanci': adi(yabanci) } }), 'vazgeçme, sıradaki geçer');
});

test('iptal edilmiş, geçmiş ve yayımlanmamış etkinliğe katılınamaz', async () => {
  const katil = { katilanlar: ['u-uye'], adlar: { 'u-uye': 'Üye Kişi' } };
  for (const [id, ek] of [['i', { iptalEdildi: true }], ['g', { tarih: yarin(-1) }], ['b', { onayDurumu: 'Onay bekliyor' }]]) {
    await kur(`etkinlikler/${id}`, etkinlik(ek));
    await yasak(degistir(uye, `etkinlikler/${id}`, katil), id);
  }
  await yasak(oku(yabanci, 'etkinlikler/b'), 'onay bekleyeni göremez');
  await izinli(oku(baskan, 'etkinlikler/b'), 'başkan görür');
});

test('kulüp etkinliği onaysız yayımlanamaz ve yayındaki bilgisi doğrudan değişmez', async () => {
  await yasak(yaz(baskan, 'etkinlikler/y', etkinlik()), 'doğrudan yayımlama');
  await yasak(yaz(yabanci, 'etkinlikler/y', etkinlik({ onayDurumu: 'Onay bekliyor' })), 'yetkisiz kişi');
  await izinli(yaz(baskan, 'etkinlikler/y', etkinlik({ onayDurumu: 'Onay bekliyor' })), 'talep');
  await yasak(degistir(baskan, 'etkinlikler/y', { onayDurumu: 'Yayında' }), 'kendi onayı');
  await izinli(degistir(admin, 'etkinlikler/y', { onayDurumu: 'Yayında' }), 'yönetim onayı');
  await yasak(degistir(baskan, 'etkinlikler/y', { yer: 'Başka yer' }), 'onaysız değişiklik');
  await izinli(degistir(baskan, 'etkinlikler/y', { bekleyenDegisiklik: { yer: 'Başka yer' } }), 'değişiklik talebi');
  await yasak(degistir(baskan, 'etkinlikler/y', { ornekKatilimci: 50 }), 'katılımcı şişirme');
  await izinli(degistir(baskan, 'etkinlikler/y', { iptalEdildi: true, iptalNedeni: 'Salon yok', bekleyenDegisiklik: null }), 'iptal');
});

test('katılım kararı: yalnızca yetkili, yalnızca bekleyen kişi', async () => {
  await kur('etkinlikler/k', etkinlik({ katilimOnayli: true }));
  await yasak(degistir(uye, 'etkinlikler/k', { katilanlar: ['u-uye'], adlar: { 'u-uye': 'Üye Kişi' } }), 'onayı atlama');
  await izinli(degistir(uye, 'etkinlikler/k', { bekleyenler: ['u-uye'], adlar: { 'u-uye': 'Üye Kişi' } }), 'başvuru');
  await yasak(degistir(uye, 'etkinlikler/k', { bekleyenler: [], katilanlar: ['u-uye'] }), 'kendini onaylama');
  await yasak(degistir(baskan, 'etkinlikler/k', { bekleyenler: [], katilanlar: ['u-yabanci'] }), 'başvurmayanı ekleme');
  await izinli(degistir(baskan, 'etkinlikler/k', { bekleyenler: [], katilanlar: ['u-uye'] }), 'kabul');
});

test('öğrenci etkinliği: yalnızca doğrulanmış öğrenci, küçük sosyal etkinlik onaysız', async () => {
  const o = (ek = {}) => etkinlik({ kulupId: '', olusturan: 'u-uye', duzenleyen: 'Üye Kişi', kategori: 'Spor', kontenjan: 10, ...ek });
  await yasak(yaz(uye, 'etkinlikler/o', o()), 'doğrulanmamış');
  await kur('dogrulamalar/u-uye', { universiteId: 'uni-a', tarih: new Date() });
  await yasak(yaz(uye, 'etkinlikler/o2', o({ kontenjan: 200 })), 'kalabalık onaysız');
  await yasak(yaz(uye, 'etkinlikler/o2', o({ universiteId: 'uni-b' })), 'başka üniversite');
  await yasak(yaz(uye, 'etkinlikler/o2', o({ kategori: 'Konser' })), 'resmî kategori');
  await izinli(yaz(uye, 'etkinlikler/o', o()), 'küçük spor etkinliği');
  await yasak(oku(yabanci, 'etkinlikler/o'), 'başka üniversite göremez');
  await yasak(degistir(uye, 'etkinlikler/o', { kontenjan: 300 }), 'yayındakini onaysız büyütme');
});

test('kontenjan artınca yedeklerin yalnızca başındakiler, yer kadar geçer', async () => {
  await kur('dogrulamalar/u-uye', { universiteId: 'uni-a', tarih: new Date() });
  await kur('etkinlikler/o', etkinlik({
    kulupId: '', olusturan: 'u-uye', duzenleyen: 'Üye Kişi', kategori: 'Spor', kontenjan: 1,
    katilanlar: ['a'], yedekler: ['b', 'c', 'd'], adlar: { a: 'A', b: 'B', c: 'C', d: 'D' },
  }));
  const y = (kontenjan, katilanlar, yedekler) => degistir(uye, 'etkinlikler/o', { kontenjan, katilanlar, yedekler });
  await yasak(y(2, ['a', 'c'], ['b', 'd']), 'sırayı atlama');
  await yasak(y(2, ['a', 'b', 'c'], ['d']), 'kontenjanı aşma');
  await yasak(y(3, ['a', 'b', 'x'], ['c', 'd']), 'listede olmayanı ekleme');
  await yasak(y(3, ['b', 'c'], ['d']), 'katılanı çıkarma');
  await yasak(y(2, ['a'], ['c', 'd']), 'yedeği silme');
  await izinli(y(3, ['a', 'b', 'c'], ['d']), 'ilk iki yedek geçer');
  await izinli(degistir(uye, 'etkinlikler/o', { yer: 'Yeni yer' }), 'listeye dokunmadan düzenleme');
});

test('katılımcının telefonunu yalnızca kendisi ve etkinlik yöneticisi görür', async () => {
  await kur('etkinlikler/e2', etkinlik());
  const k = (ek = {}) => ({ etkinlikId: 'e2', kulupId: K.split('/')[1], kisi: 'u-uye', adSoyad: 'Üye Kişi', ogrenciNo: '1', telefon: '05550000000', kod: 'ABC234', geldi: false, ...ek });
  await yasak(yaz(uye, 'katilimlar/e2_u-uye', k({ geldi: true })), 'kendi yoklaması');
  await izinli(yaz(uye, 'katilimlar/e2_u-uye', k()), 'katılım bilgisi');
  await yasak(oku(yabanci, 'katilimlar/e2_u-uye'), 'yabancı okuyamaz');
  await izinli(oku(baskan, 'katilimlar/e2_u-uye'), 'başkan okur');
  await yasak(degistir(uye, 'katilimlar/e2_u-uye', { geldi: true }), 'kendini geldi yapma');
  await izinli(degistir(baskan, 'katilimlar/e2_u-uye', { geldi: true }), 'yoklama');
});

const duyuru = (ek = {}) => ({
  baslik: 'Duyuru', ozet: 'Özet', metin: 'Metin', kulupId: K.split('/')[1], birim: '', tarih: '1 Ocak',
  an: new Date(), resmi: false, uygulama: false, ikon: 'campaign', renk: 1, ikonRengi: 1, gorsel: null,
  yorumlaraAcik: true, duzenlendi: false, anketSoru: 'Soru?', anketSecenekler: ['a', 'b'],
  anketKapali: false, oylar: {}, ...ek,
});

test('duyuru: yayımlama yetkisi, resmî duyuru yalnızca yönetimin, tek oy', async () => {
  await yasak(yaz(uye, 'duyurular/d', duyuru()), 'yetkisiz üye');
  await yasak(yaz(baskan, 'duyurular/d', duyuru({ resmi: true })), 'kulüp resmî duyuru yayımlayamaz');
  await yasak(yaz(baskan, 'duyurular/d', duyuru({ oylar: { 'u-uye': 1 } })), 'hazır oyla yayımlama');
  await izinli(yaz(baskan, 'duyurular/d', duyuru()), 'başkan');
  await izinli(yaz(admin, 'duyurular/r', duyuru({ resmi: true, kulupId: '', birim: 'Rektörlük' })), 'yönetim');
  await yasak(degistir(uye, 'duyurular/d', { oylar: { 'u-baskan': 1 } }), 'başkası adına oy');
  await yasak(degistir(uye, 'duyurular/d', { oylar: { 'u-uye': 7 } }), 'olmayan seçenek');
  await izinli(degistir(uye, 'duyurular/d', { oylar: { 'u-uye': 1 } }), 'oy');
  await yasak(degistir(uye, 'duyurular/d', { oylar: { 'u-uye': 0 } }), 'oyu değiştirme');
  await yasak(degistir(uye, 'duyurular/d', { metin: 'x' }), 'metni değiştirme');
});

test('duyuru süresi: geçmiş tarih verilemez, dolunca oy ve yorum kapanır, eski kayıt süresizdir', async () => {
  const dun = new Date(Date.now() - 864e5);
  await yasak(yaz(baskan, 'duyurular/s', duyuru({ bitis: dun })), 'süresi dolmuş yayımlama');
  await yasak(yaz(baskan, 'duyurular/s', duyuru({ bitis: 'yarın' })), 'tarih olmayan bitiş');
  await izinli(yaz(baskan, 'duyurular/s', duyuru({ bitis: yarin(1) })), 'süreli duyuru');
  await yasak(degistir(baskan, 'duyurular/s', { bitis: dun }), 'geçmişe çekme');
  await yasak(degistir(uye, 'duyurular/s', { bitis: yarin(9) }), 'yetkisiz uzatma');
  await izinli(degistir(uye, 'duyurular/s', { oylar: { 'u-uye': 1 } }), 'süresi varken oy');

  await kur('duyurular/d', duyuru({ bitis: dun }));
  await yasak(degistir(uye, 'duyurular/d', { oylar: { 'u-uye': 1 } }), 'süresi dolunca oy');
  const y = { duyuruId: 'd', yazar: 'u-uye', yazarAd: 'Üye Kişi', metin: 'Güzel', an: new Date(), kaldirildi: false };
  await yasak(yaz(uye, 'duyuruYorumlari/z', y), 'süresi dolunca yorum');
  await izinli(degistir(baskan, 'duyurular/d', { metin: 'Düzeltildi' }), 'yazıyı düzeltme');

  await kur('duyurular/eski', duyuru());
  await izinli(degistir(uye, 'duyurular/eski', { oylar: { 'u-uye': 1 } }), 'eski kayda oy');
  await izinli(degistir(baskan, 'duyurular/eski', { bitis: yarin(3000) }), 'eksik alanı tamamlama');
});

test('duyuru süzgecinin işaretini herkes okur, yalnızca yönetim koyar', async () => {
  await yasak(yaz(baskan, 'kurulum/duyuruBitis', { tarih: new Date() }), 'başkan koyamaz');
  await izinli(yaz(admin, 'kurulum/duyuruBitis', { tarih: new Date() }), 'yönetim koyar');
  await izinli(oku(uye, 'kurulum/duyuruBitis'), 'herkes okur');
  await yasak(oku(uye, 'kurulum/etkinlikler'), 'öteki işaretler gizli');
});

test('duyuru yorumu: kendi adıyla yazılır, denetleyici kaldırır', async () => {
  await kur('duyurular/d', duyuru());
  await kur('duyurular/k', duyuru({ yorumlaraAcik: false }));
  const y = (ek = {}) => ({ duyuruId: 'd', yazar: 'u-uye', yazarAd: 'Üye Kişi', metin: 'Güzel', an: new Date(), kaldirildi: false, ...ek });
  await yasak(yaz(uye, 'duyuruYorumlari/y', y({ yazarAd: 'Başkan' })), 'sahte ad');
  await yasak(yaz(uye, 'duyuruYorumlari/y', y({ duyuruId: 'k' })), 'yorumlara kapalı');
  await izinli(yaz(uye, 'duyuruYorumlari/y', y()), 'yorum');
  await yasak(degistir(yabanci, 'duyuruYorumlari/y', { kaldirildi: true }), 'yetkisiz kaldırma');
  await izinli(degistir(baskan, 'duyuruYorumlari/y', { kaldirildi: true }), 'başkan kaldırır');
});

test('bildirim: kendi adına, herkese yalnızca yetkili, yalnızca alıcısı okur', async () => {
  const b = (ek = {}) => ({ baslik: 'B', aciklama: 'A', an: new Date(), ikon: '', tur: 'genel', olay: '', kaynak: '', herkese: false, alicilar: ['u-baskan'], gonderen: 'u-uye', kulupId: '', okuyanlar: [], ...ek });
  await yasak(yaz(uye, 'bildirimler/h', b({ herkese: true, alicilar: [] })), 'öğrenci herkese gönderemez');
  await yasak(yaz(uye, 'bildirimler/h', b({ gonderen: 'u-baskan' })), 'başkası adına');
  await izinli(yaz(baskan, 'bildirimler/h', b({ gonderen: 'u-baskan', herkese: true, alicilar: [], kulupId: K.split('/')[1] })), 'kulüp başkanı herkese');
  await izinli(yaz(uye, 'bildirimler/b', b()), 'tek kişiye');
  await yasak(oku(yabanci, 'bildirimler/b'), 'başkasının bildirimi');
  await yasak(degistir(baskan, 'bildirimler/b', { baslik: 'x' }), 'alıcı metni değiştiremez');
  await izinli(degistir(baskan, 'bildirimler/b', { okuyanlar: ['u-baskan'] }), 'okundu');
  await kur('engellemeler/u-baskan_u-uye', { engelleyen: 'u-baskan', engellenen: 'u-uye', zaman: new Date() });
  await yasak(yaz(uye, 'bildirimler/b2', b()), 'engelleyene bildirim');
});

test('takip ve engel: kendi adına; engel varken takip edilemez', async () => {
  const t = (eden, edilen) => ({ eden, edilen, zaman: new Date() });
  await yasak(yaz(uye, 'takipler/u-baskan_u-uye', t('u-baskan', 'u-uye')), 'başkası adına');
  await yasak(yaz(uye, 'takipler/u-uye_u-yabanci', t('u-uye', 'u-baskan')), 'kimlik tutmuyor');
  await izinli(yaz(uye, 'takipler/u-uye_u-baskan', t('u-uye', 'u-baskan')), 'takip');
  await izinli(yaz(baskan, 'engellemeler/u-baskan_u-uye', { engelleyen: 'u-baskan', engellenen: 'u-uye', zaman: new Date() }), 'engel');
  await izinli(sil(baskan, 'takipler/u-uye_u-baskan'), 'engelleyen takibi kaldırır');
  await yasak(yaz(uye, 'takipler/u-uye_u-baskan', t('u-uye', 'u-baskan')), 'engelliyken takip');
  await yasak(sil(uye, 'engellemeler/u-baskan_u-uye'), 'engeli kendi kaldıramaz');
  await yasak(yaz(uye, 'engellemeler/u-uye_u-admin', { engelleyen: 'u-uye', engellenen: 'u-admin', zaman: new Date() }), 'yönetim engellenemez');
});

test('eşleşme ancak karşılıklı beğeniyle olur ve beğeni gizli kalır', async () => {
  await kur('dogrulamalar/u-uye', { universiteId: 'uni-a', tarih: new Date() });
  await kur('dogrulamalar/u-baskan', { universiteId: 'uni-a', tarih: new Date() });
  const t = (kim, kime, ek = {}) => ({ kim, kime, tur: 'begen', zaman: new Date(), ...ek });
  const e = () => ({ no: 1, kisiler: ['u-baskan', 'u-uye'], zaman: new Date(), aktif: true, bitis: null });
  await izinli(yaz(uye, 'tepkiler/u-uye_u-baskan', t('u-uye', 'u-baskan')), 'beğeni');
  await yasak(oku(baskan, 'tepkiler/u-uye_u-baskan'), 'beğenilen kişi göremez');
  await yasak(yaz(uye, 'eslesmeler/u-baskan_u-uye', e()), 'tek taraflı eşleşme');
  await izinli(yaz(baskan, 'tepkiler/u-baskan_u-uye', t('u-baskan', 'u-uye')), 'karşı beğeni');
  await izinli(yaz(baskan, 'eslesmeler/u-baskan_u-uye', e()), 'eşleşme');
  await yasak(oku(yabanci, 'eslesmeler/u-baskan_u-uye'), 'üçüncü kişi');
  await izinli(degistir(uye, 'eslesmeler/u-baskan_u-uye', { aktif: false, bitis: new Date() }), 'sonlandırma');
  await izinli(yaz(baskan, 'tepkiler/u-baskan_u-uye', t('u-baskan', 'u-uye')), 'yeniden beğeni');
  await yasak(yaz(baskan, 'eslesmeler/u-baskan_u-uye', e()), 'eski beğeniyle yeniden eşleşme');
});

// ---------------- GRUPLAR VE GÖNDERİLER ----------------

const uniler = async (...uidler) => {
  for (const u of uidler) await kur(`dogrulamalar/${u}`, { universiteId: 'uni-a', tarih: new Date() });
};
const grup = (ek = {}) => ({
  no: 7, ad: 'Deneme grubu', aciklama: '', kategori: 'Spor', tur: 'acik', universiteId: 'uni-a',
  olusturma: new Date(), durum: 'aktif', kapatmaNedeni: '', sahip: 'u-baskan', moderatorler: [],
  uyeler: { 'u-baskan': new Date(0) }, uyeKimlikleri: ['u-baskan'], istekler: {}, davetler: {},
  davetliler: [], yasaklilar: [], sabitGonderiler: [], ...ek,
});
const uyeli = (...uidler) => ({
  uyeler: Object.fromEntries(['u-baskan', ...uidler].map((u) => [u, new Date(0)])),
  uyeKimlikleri: ['u-baskan', ...uidler],
});
const gonderi = (ek = {}) => ({
  no: 1, yazar: 'u-uye', takmaAd: '', avatar: '', universiteId: 'uni-a', metin: 'Merhaba',
  medya: [], kategori: 'Genel', gorunurluk: 'herkes', olusturma: new Date(), guncelleme: null,
  durum: 'aktif', begenenler: [], grupNo: 0, grupDuyurusu: false, ...ek,
});
const anonim = (ek = {}) => gonderi({ yazar: '', takmaAd: 'Bilge Kedi', avatar: 'k', gorunurluk: 'universite', ...ek });
const yorum = (ek = {}) => ({
  no: 1, gonderiId: 'g1', yazar: 'u-baskan', takmaAd: '', avatar: '', metin: 'Yorum',
  zaman: new Date(), ustYorumId: null, durum: 'aktif', universiteId: 'uni-a',
  gorunurluk: 'herkes', grupNo: 0, ...ek,
});

test('grup: kuran sahibi olur; kişi yalnızca kendini ekler, rol ve sahiplik alamaz', async () => {
  await uniler('u-baskan', 'u-uye');
  await yasak(yaz(yabanci, 'gruplar/7', grup({ sahip: 'u-yabanci', uyeler: { 'u-yabanci': new Date() }, uyeKimlikleri: ['u-yabanci'] })), 'doğrulanmamış');
  await yasak(yaz(baskan, 'gruplar/7', grup(uyeli('u-uye'))), 'başkasını üye yaparak kurma');
  await izinli(yaz(baskan, 'gruplar/7', grup()), 'kurma');
  await yasak(degistir(uye, 'gruplar/7', { ...uyeli('u-uye'), sahip: 'u-uye' }), 'sahiplik');
  await yasak(degistir(uye, 'gruplar/7', { ...uyeli('u-uye'), moderatorler: ['u-uye'] }), 'moderatörlük');
  await yasak(degistir(uye, 'gruplar/7', { uyeler: uyeli('u-uye').uyeler }), 'liste tutmuyor');
  await yasak(degistir(uye, 'gruplar/7', uyeli('u-uye', 'u-yabanci')), 'başkasını ekleme');
  await izinli(degistir(uye, 'gruplar/7', uyeli('u-uye')), 'katılma');
  await yasak(degistir(uye, 'gruplar/7', { ad: 'Yeni ad' }), 'üye adı değiştiremez');
  await izinli(degistir(uye, 'gruplar/7', uyeli()), 'ayrılma');
  await yasak(degistir(baskan, 'gruplar/7', { uyeler: {}, uyeKimlikleri: [] }), 'sahip ayrılamaz');
});

test('onaylı grup: başvurmadan üye olunamaz; yasaklı ve başka üniversiteden kişi giremez', async () => {
  await uniler('u-baskan', 'u-uye', 'u-onayci');
  await kur('gruplar/7', grup({ tur: 'onayli', moderatorler: ['u-onayci'], ...uyeli('u-onayci') }));
  await yasak(degistir(uye, 'gruplar/7', uyeli('u-onayci', 'u-uye')), 'doğrudan katılma');
  await yasak(degistir(baskan, 'gruplar/7', uyeli('u-onayci', 'u-uye')), 'başvurmayanı ekleme');
  await yasak(degistir(yabanci, 'gruplar/7', { istekler: { 'u-yabanci': new Date() } }), 'başka üniversite');
  await izinli(degistir(uye, 'gruplar/7', { istekler: { 'u-uye': new Date() } }), 'başvuru');
  await yasak(degistir(onayci, 'gruplar/7', { tur: 'acik' }), 'moderatör tür değiştiremez');
  await izinli(degistir(onayci, 'gruplar/7', { ...uyeli('u-onayci', 'u-uye'), istekler: {} }), 'moderatör onayı');
  await izinli(degistir(onayci, 'gruplar/7', { ...uyeli('u-onayci'), yasaklilar: ['u-uye'] }), 'yasaklama');
  await yasak(degistir(uye, 'gruplar/7', { istekler: { 'u-uye': new Date() } }), 'yasaklı başvuramaz');
  await izinli(degistir(admin, 'gruplar/7', { durum: 'kapali', kapatmaNedeni: 'Kural ihlali' }), 'yönetim kapatır');
  await yasak(degistir(baskan, 'gruplar/7', { durum: 'aktif' }), 'kapanan açılmaz');
});

test('özel grup ve gönderileri yalnızca üyelerine görünür', async () => {
  await uniler('u-baskan', 'u-uye');
  await kur('gruplar/7', grup({ tur: 'ozel' }));
  await kur('gonderiler/g1', gonderi({ yazar: 'u-baskan', gorunurluk: 'universite', grupNo: 7 }));
  await yasak(oku(uye, 'gruplar/7'), 'grup');
  await yasak(oku(uye, 'gonderiler/g1'), 'gönderi');
  await yasak(sorgula(uye, '', 'gonderiler', 'grupNo', 7), 'sorgu');
  await yasak(degistir(uye, 'gonderiler/g1', { begenenler: ['u-uye'] }), 'beğeni');
  await yasak(yaz(uye, 'gonderiler/g2', gonderi({ no: 2, gorunurluk: 'universite', grupNo: 7 })), 'üye olmadan paylaşım');
  await izinli(degistir(baskan, 'gruplar/7', { davetler: { 'u-uye': { davetEden: 'u-baskan', zaman: new Date() } }, davetliler: ['u-uye'] }), 'davet');
  await izinli(oku(uye, 'gruplar/7'), 'davetli grubu görür');
  await yasak(oku(uye, 'gonderiler/g1'), 'davetli gönderiyi görmez');
  await izinli(degistir(uye, 'gruplar/7', { ...uyeli('u-uye'), davetler: {}, davetliler: [] }), 'daveti kabul');
  await izinli(oku(uye, 'gonderiler/g1'), 'üye görür');
  await izinli(yaz(uye, 'gonderiler/g2', gonderi({ no: 2, gorunurluk: 'universite', grupNo: 7 })), 'üye paylaşır');
  await yasak(yaz(uye, 'gonderiler/g3', gonderi({ no: 3, gorunurluk: 'universite', grupNo: 7, grupDuyurusu: true })), 'üye duyuru yayımlayamaz');
  await izinli(degistir(baskan, 'gonderiler/g2', { durum: 'silindi' }), 'grup sahibi kaldırır');
});

test('gönderi: kendi adına; başkası yalnızca kendi beğenisini ekler', async () => {
  await uniler('u-uye', 'u-baskan');
  await yasak(yaz(uye, 'gonderiler/g1', gonderi({ yazar: 'u-baskan' })), 'başkası adına');
  await yasak(yaz(yabanci, 'gonderiler/g1', gonderi({ yazar: 'u-yabanci' })), 'doğrulanmamış');
  await yasak(yaz(uye, 'gonderiler/g1', gonderi({ begenenler: ['u-baskan'] })), 'hazır beğeni');
  await izinli(yaz(uye, 'gonderiler/g1', gonderi()), 'paylaşım');
  await izinli(degistir(baskan, 'gonderiler/g1', { begenenler: ['u-baskan'] }), 'beğeni');
  await yasak(degistir(yabanci, 'gonderiler/g1', { begenenler: ['u-baskan', 'u-uye'] }), 'başkası adına beğeni');
  await yasak(degistir(yabanci, 'gonderiler/g1', { begenenler: [] }), 'başkasının beğenisini silme');
  await yasak(degistir(baskan, 'gonderiler/g1', { metin: 'x' }), 'başkasının metni');
  await izinli(degistir(uye, 'gonderiler/g1', { metin: 'Yeni', guncelleme: new Date() }), 'düzenleme');
  await kur('engellemeler/u-uye_u-yabanci', { engelleyen: 'u-uye', engellenen: 'u-yabanci', zaman: new Date() });
  await yasak(degistir(yabanci, 'gonderiler/g1', { begenenler: ['u-baskan', 'u-yabanci'] }), 'engelli beğeni');
  await yasak(degistir(baskan, 'gonderiler/g1', { durum: 'silindi' }), 'başkası silemez');
  await izinli(degistir(uye, 'gonderiler/g1', { durum: 'silindi' }), 'sahibi siler');
  await yasak(oku(baskan, 'gonderiler/g1'), 'silinen görünmez');
});

test('üniversiteye özel gönderi başka üniversiteye kapalı', async () => {
  await uniler('u-uye');
  await kur('gonderiler/g1', gonderi({ yazar: 'u-baskan', gorunurluk: 'universite' }));
  await izinli(oku(uye, 'gonderiler/g1'), 'aynı üniversite');
  await yasak(oku(yabanci, 'gonderiler/g1'), 'başka üniversite');
});

test('anonim gönderinin sahibini yalnızca kendisi ve yönetim öğrenebilir', async () => {
  await uniler('u-uye', 'u-baskan');
  await yasak(yaz(uye, 'gonderiler/g1', anonim()), 'sahip kaydı olmadan');
  await yasak(yaz(uye, 'anonimSahipler/g1', { sahip: 'u-baskan' }), 'başkasının üstüne atma');
  await izinli(yaz(uye, 'anonimSahipler/g1', { sahip: 'u-uye' }), 'sahip kaydı');
  await yasak(yaz(baskan, 'gonderiler/g1', anonim()), 'başkasının kaydıyla');
  await yasak(yaz(uye, 'gonderiler/g1', anonim({ gorunurluk: 'herkes' })), 'herkese anonim');
  await izinli(yaz(uye, 'gonderiler/g1', anonim()), 'anonim paylaşım');
  await yasak(oku(baskan, 'anonimSahipler/g1'), 'başkası sahibi okuyamaz');
  await yasak(sorgula(baskan, '', 'anonimSahipler', 'sahip', 'u-uye'), 'sahibe göre sorgu');
  await yasak(yaz(baskan, 'anonimSahipler/g1', { sahip: 'u-baskan' }), 'sahipliği çalma');
  await izinli(oku(admin, 'anonimSahipler/g1'), 'yönetim');
  await yasak(degistir(uye, 'gonderiler/g1', { begenenler: ['u-uye'] }), 'kendi anonimini beğenme');
  await izinli(degistir(baskan, 'gonderiler/g1', { begenenler: ['u-baskan'] }), 'başkası beğenir');
  await yasak(degistir(baskan, 'gonderiler/g1', { durum: 'silindi' }), 'başkası silemez');
  await kur('anonimYasaklar/u-uye', { kisi: 'u-uye', bitis: yarin(2) });
  await izinli(yaz(uye, 'anonimSahipler/g2', { sahip: 'u-uye' }), 'ikinci kayıt');
  await yasak(yaz(uye, 'gonderiler/g2', anonim({ no: 2 })), 'anonim yasağı varken');
  await yasak(sil(uye, 'anonimYasaklar/u-uye'), 'yasağını kaldırma');
  await izinli(degistir(uye, 'gonderiler/g1', { durum: 'silindi' }), 'sahibi siler');
});

test('yorum: kendi adına; anonim yorumu yalnızca gönderinin sahibi yazar', async () => {
  await uniler('u-uye', 'u-baskan', 'u-onayci');
  await kur('anonimSahipler/g1', { sahip: 'u-uye' });
  await kur('gonderiler/g1', anonim());
  const u = { gorunurluk: 'universite' };
  await yasak(yaz(baskan, 'gonderiYorumlari/y1', yorum()), 'görünürlük tutmuyor');
  await yasak(yaz(onayci, 'gonderiYorumlari/y1', yorum(u)), 'başkası adına');
  await izinli(yaz(baskan, 'gonderiYorumlari/y1', yorum(u)), 'yorum');
  await izinli(yaz(baskan, 'anonimSahipler/y2', { sahip: 'u-baskan' }), 'kendi kaydı');
  await yasak(yaz(baskan, 'gonderiYorumlari/y2', yorum({ ...u, no: 2, yazar: '', takmaAd: 'Bilge Kedi', avatar: 'k' })), 'anonim yazar taklidi');
  await izinli(yaz(uye, 'anonimSahipler/y3', { sahip: 'u-uye' }), 'sahibin kaydı');
  await izinli(yaz(uye, 'gonderiYorumlari/y3', yorum({ ...u, no: 3, yazar: '', takmaAd: 'Bilge Kedi', avatar: 'k' })), 'anonim yanıt');
  await yasak(oku(yabanci, 'gonderiYorumlari/y1'), 'başka üniversite');
  await yasak(degistir(onayci, 'gonderiYorumlari/y1', { durum: 'silindi' }), 'üçüncü kişi silemez');
  await izinli(degistir(uye, 'gonderiYorumlari/y1', { durum: 'silindi' }), 'gönderi sahibi kaldırır');
});

test('kaydedilenler ve anonim engeller yalnızca sahibine açık', async () => {
  await izinli(yaz(uye, 'kaydedilenler/u-uye', { kisi: 'u-uye', gonderiler: ['g1'] }), 'kaydetme');
  await yasak(oku(baskan, 'kaydedilenler/u-uye'), 'başkası okuyamaz');
  await yasak(yaz(baskan, 'kaydedilenler/u-uye', { kisi: 'u-uye', gonderiler: [] }), 'başkası yazamaz');
  const e = { no: 5, engelleyen: 'u-uye', hedef: 'icerik:g1', takmaAd: 'Bilge Kedi', avatar: 'k', zaman: new Date() };
  await izinli(yaz(uye, 'anonimEngeller/u-uye_5', e), 'engel');
  await yasak(oku(baskan, 'anonimEngeller/u-uye_5'), 'engeli başkası göremez');
  await izinli(sil(uye, 'anonimEngeller/u-uye_5'), 'kaldırma');
});

// ---------------- MESAJ, HİKÂYE, PAZAR, DERS, ŞİKÂYET ----------------

const sohbet = (ek = {}) => ({
  no: 5, kisiler: ['u-baskan', 'u-uye'], baslatan: 'u-uye', olusturma: new Date(),
  okunan: { 'u-uye': 1 }, yaziyor: {}, ...ek,
});
const mesaj = (ek = {}) => ({
  sohbetId: 'u-baskan_u-uye', kisiler: ['u-baskan', 'u-uye'], gonderen: 'u-uye', metin: 'Selam',
  gorsel: null, zaman: new Date(), ...ek,
});

test('sohbeti yalnızca iki kişisi okur; kimse başkası adına yazamaz', async () => {
  await kur('kisiler/u-baskan', kisi('Başkan'));
  await kur('kisiler/u-uye', kisi('Üye'));
  const S = 'sohbetler/u-baskan_u-uye';
  await yasak(yaz(uye, 'mesajlar/m0', mesaj()), 'sohbet açılmadan');
  await yasak(yaz(yabanci, S, sohbet()), 'dışarıdan sohbet açma');
  await yasak(yaz(uye, S, sohbet({ okunan: { 'u-uye': 1, 'u-baskan': 1 } })), 'karşı tarafın okuduğu');
  await izinli(yaz(uye, S, sohbet()), 'sohbet');
  await izinli(yaz(uye, 'mesajlar/m1', mesaj()), 'mesaj');
  for (const k of [yabanci, admin]) {
    await yasak(oku(k, S), 'başkası sohbeti');
    await yasak(oku(k, 'mesajlar/m1'), 'başkası mesajı');
  }
  await yasak(yaz(yabanci, 'mesajlar/m2', mesaj({ gonderen: 'u-yabanci' })), 'araya girme');
  await yasak(yaz(yabanci, 'mesajlar/m2', mesaj({ gonderen: 'u-yabanci', kisiler: ['u-uye', 'u-yabanci'] })), 'uydurma kişi listesi');
  await yasak(yaz(uye, 'mesajlar/m2', mesaj({ gonderen: 'u-baskan' })), 'karşı taraf adına');
  await yasak(yaz(uye, 'mesajlar/m2', mesaj({ metin: 'x'.repeat(1001) })), 'uzun mesaj');
  await yasak(yaz(uye, 'mesajlar/m2', mesaj({ gorsel: 'https://kotu.site/a.png' })), 'dış bağlantı');
  await izinli(yaz(uye, 'mesajlar/m4', mesaj({ metin: '', gorsel: 'foto:' + 'a'.repeat(20) })), 'fotoğraf mesajı');
  await izinli(oku(baskan, 'mesajlar/m1'), 'alıcı');
  await izinli(degistir(baskan, S, { okunan: { 'u-uye': 1, 'u-baskan': 1 } }), 'okudum');
  await yasak(degistir(baskan, S, { okunan: { 'u-uye': 9, 'u-baskan': 1 } }), 'karşı tarafın okuduğu');
  await yasak(degistir(baskan, 'mesajlar/m1', { metin: 'x' }), 'mesajı değiştirme');
  await yasak(sil(uye, 'mesajlar/m1'), 'mesajı silme');
  await kur('engellemeler/u-baskan_u-uye', { engelleyen: 'u-baskan', engellenen: 'u-uye', zaman: new Date() });
  await yasak(yaz(uye, 'mesajlar/m3', mesaj()), 'engelliyken');
});

test('yalnızca üniversitesine açık kişiye dışarıdan mesaj atılamaz', async () => {
  await kur('kisiler/u-baskan', kisi('Başkan', { acik: false }));
  await uniler('u-baskan');
  await yasak(yaz(uye, 'sohbetler/u-baskan_u-uye', sohbet()), 'başka üniversite');
  await uniler('u-uye');
  await izinli(yaz(uye, 'sohbetler/u-baskan_u-uye', sohbet()), 'aynı üniversite');
  await izinli(yaz(uye, 'mesajlar/m1', mesaj()), 'mesaj');
  const y = { kisiler: ['u-admin', 'u-uye'] };
  await kur('kisiler/u-admin', kisi('Yönetim', { acik: false }));
  await izinli(yaz(uye, 'sohbetler/u-admin_u-uye', sohbet(y)), 'yönetime yazma');
  await izinli(yaz(uye, 'mesajlar/m2', mesaj({ ...y, sohbetId: 'u-admin_u-uye' })), 'yönetime mesaj');
  await izinli(yaz(admin, 'mesajlar/m3', mesaj({ ...y, gonderen: 'u-admin', sohbetId: 'u-admin_u-uye' })), 'yönetimin yanıtı');
});

test('hikâye: kendi adına, 24 saat; görenleri yalnızca sahibi görür', async () => {
  const z = new Date();
  const h = (ek = {}) => ({ no: 3, yazar: 'u-uye', tur: 'yazi', gorsel: null, metin: 'Selam', zemin: 1, olusturma: z, bitis: new Date(z.getTime() + 86400000), ...ek });
  const g = (ek = {}) => ({ hikayeNo: 3, sahip: 'u-uye', kisi: 'u-baskan', emoji: '', gun: '2026-12-22', ...ek });
  await yasak(yaz(baskan, 'hikayeler/3', h()), 'başkası adına');
  await yasak(yaz(uye, 'hikayeler/3', h({ bitis: yarin(30) })), 'uzun ömür');
  await izinli(yaz(uye, 'hikayeler/3', h()), 'paylaşım');
  await yasak(yaz(uye, 'hikayeGorulmeleri/3_u-baskan', g()), 'başkası adına görme');
  await yasak(yaz(baskan, 'hikayeGorulmeleri/3_u-baskan', g({ sahip: 'u-yabanci' })), 'yanlış sahip');
  await izinli(yaz(baskan, 'hikayeGorulmeleri/3_u-baskan', g()), 'görme');
  await izinli(degistir(baskan, 'hikayeGorulmeleri/3_u-baskan', { emoji: '🔥' }), 'tepki');
  await yasak(degistir(baskan, 'hikayeGorulmeleri/3_u-baskan', { emoji: 'hakaret' }), 'serbest metin');
  await izinli(oku(uye, 'hikayeGorulmeleri/3_u-baskan'), 'sahibi');
  await yasak(oku(yabanci, 'hikayeGorulmeleri/3_u-baskan'), 'üçüncü kişi');
  const y = { hikayeNo: 3, sahip: 'u-uye', kisi: 'u-baskan', metin: 'Güzel', zaman: new Date(), gun: '2026-12-22' };
  await izinli(yaz(baskan, 'hikayeYanitlari/a', y), 'yanıt');
  await yasak(oku(yabanci, 'hikayeYanitlari/a'), 'üçüncü kişi yanıtı');
  await yasak(sil(baskan, 'hikayeler/3'), 'başkası silemez');
  await izinli(sil(uye, 'hikayeler/3'), 'sahibi siler');
});

test('şu an ve kayıp eşya: yalnızca sahibi yönetir, kişi yalnızca kendi katılır', async () => {
  const a = { no: 4, yazar: 'u-uye', kategori: 'Diğer', metin: '', konum: 'Yemekhane', gorsel: null, olusturma: new Date(), katilanlar: [] };
  await yasak(yaz(uye, 'aktiviteler/4', { ...a, katilanlar: ['u-baskan'] }), 'hazır katılımcı');
  await izinli(yaz(uye, 'aktiviteler/4', a), 'paylaşım');
  await izinli(degistir(baskan, 'aktiviteler/4', { katilanlar: ['u-baskan'] }), 'katılma');
  await yasak(degistir(yabanci, 'aktiviteler/4', { katilanlar: [] }), 'başkasını çıkarma');
  await yasak(sil(baskan, 'aktiviteler/4'), 'başkası silemez');
  const e = { tur: 'Kayıp', kategori: 'Çanta', baslik: 'Çanta', aciklama: '', konum: 'Yemekhane', tarih: new Date(), fotograf: null, durum: 'Aktif', paylasan: 'u-uye' };
  await yasak(yaz(baskan, 'kayipEsyalar/e', e), 'başkası adına');
  await izinli(yaz(uye, 'kayipEsyalar/e', e), 'duyuru');
  await yasak(degistir(baskan, 'kayipEsyalar/e', { durum: 'Sahibine ulaştı' }), 'başkası değiştiremez');
  await izinli(degistir(uye, 'kayipEsyalar/e', { durum: 'Sahibine ulaştı' }), 'sahibi');
  await izinli(yaz(uye, 'kampanyaKayitlari/u-uye', { kisi: 'u-uye', kampanyalar: ['a'] }), 'kampanya');
  await yasak(oku(baskan, 'kampanyaKayitlari/u-uye'), 'başkasının kayıtları');
});

// Uygulamadaki gibi süzgeçli sorgu; [kosullar]: [alan, işlem, değer]. Gelen belgelerin kimlikleri
// ya da ret durumunda HTTP kodu döner.
async function suz(jeton, koleksiyon, ...kosullar) {
  const yanit = await fetch(`${ADRES}/v1/${KOK}:runQuery`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${jeton}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ structuredQuery: {
      from: [{ collectionId: koleksiyon }],
      where: { compositeFilter: { op: 'AND', filters: kosullar.map(([alan, op, v]) =>
        ({ fieldFilter: { field: { fieldPath: alan }, op, value: deger(v) } })) } },
    } }),
  });
  if (yanit.status !== 200) return yanit.status;
  return (await yanit.json()).filter((x) => x.document).map((x) => x.document.name.split('/').pop()).sort();
}
const engel = (a, b) => ({ engelleyen: a, engellenen: b, zaman: new Date() });
const liste = (uid, ...kisiler) => [`engelListeleri/${uid}`, { kisi: uid, kisiler }];
const suAn = (ek = {}) => ({ no: 4, yazar: 'u-uye', kategori: 'Diğer', metin: '', konum: 'Yemekhane', gorsel: null, olusturma: new Date(), katilanlar: [], ...ek });

test('engel listesi: yalnızca gerçek engelle değişir, kimse kendini listeden çıkaramaz', async () => {
  await yasak(yaz(uye, ...liste('u-uye', 'u-baskan')), 'engel yokken ekleme');
  await izinli(toplu(baskan, [['engellemeler/u-baskan_u-uye', engel('u-baskan', 'u-uye')],
    liste('u-baskan', 'u-uye'), liste('u-uye', 'u-baskan')]), 'engel ve iki liste birlikte');
  await izinli(sorgula(uye, '', 'engelListeleri', 'kisi', 'u-uye'), 'kendi listesi');
  await yasak(sorgula(yabanci, '', 'engelListeleri', 'kisi', 'u-uye'), 'başkasının listesi');
  await yasak(yaz(uye, ...liste('u-uye')), 'engellenen, listesinden engelleyeni çıkaramaz');
  await yasak(sil(uye, 'engelListeleri/u-uye'), 'listeyi silme');
  await yasak(yaz(uye, ...liste('u-uye', 'u-baskan', 'u-yabanci')), 'ilgisiz kişi ekleme');
  await yasak(yaz(yabanci, ...liste('u-uye')), 'üçüncü kişi');
  await izinli(yaz(uye, ...liste('u-uye', 'u-baskan')), 'değişiklik yoksa kabul');
  await yasak(toplu(baskan, [liste('u-baskan'), liste('u-uye')]), 'engel sürerken kaldırılamaz');
  await izinli(sil(baskan, 'engellemeler/u-baskan_u-uye'), 'engeli kaldırma');
  await izinli(toplu(baskan, [liste('u-baskan'), liste('u-uye')]), 'iki listeden çıkarma');
});

test('engellenen içerik sunucudan gelmez: doğrudan okuma ve sorgu, iki yönde', async () => {
  await uniler('u-uye', 'u-baskan', 'u-onayci');
  const z = yarin();
  await kur('gonderiler/g1', gonderi());
  await kur('gonderiler/g2', gonderi({ no: 2, yazar: 'u-onayci' }));
  await kur('gonderiYorumlari/y1', yorum({ yazar: 'u-uye', gonderiId: 'g2' }));
  await kur('hikayeler/3', { no: 3, yazar: 'u-uye', tur: 'yazi', gorsel: null, metin: 'Selam', zemin: 1, olusturma: new Date(), bitis: z });
  await kur('aktiviteler/4', suAn());
  await kur('pazarIlanlari/ilan-9', ilan());
  await kur('dersIlanlari/ders-7', { no: 7, sahip: 'u-uye', universiteId: 'uni-a', aktif: true, katilimcilar: [] });
  const icerik = ['gonderiler/g1', 'gonderiYorumlari/y1', 'hikayeler/3', 'aktiviteler/4', 'pazarIlanlari/ilan-9', 'dersIlanlari/ders-7'];
  const akis = [['durum', 'EQUAL', 'aktif'], ['grupNo', 'EQUAL', 0], ['gorunurluk', 'EQUAL', 'herkes']];
  for (const yol of icerik) await izinli(oku(baskan, yol), `engelden önce ${yol}`);
  assert.deepEqual(await suz(baskan, 'gonderiler', ...akis), ['g1', 'g2']);

  await kur('engellemeler/u-baskan_u-uye', engel('u-baskan', 'u-uye'));
  await kur(...liste('u-baskan', 'u-uye'));
  await kur(...liste('u-uye', 'u-baskan'));
  for (const yol of icerik) {
    await yasak(oku(baskan, yol), `engelleyen ${yol}`);
    await izinli(oku(uye, yol), `sahibi ${yol}`);
    await izinli(oku(onayci, yol), `üçüncü kişi ${yol}`);
    await izinli(oku(admin, yol), `yönetim ${yol}`);
  }
  await kur('gonderiler/g5', gonderi({ no: 5, yazar: 'u-baskan' }));
  await yasak(oku(uye, 'gonderiler/g5'), 'engellenen de engelleyeni okuyamaz');

  // Süzgeçsiz sorgu tümüyle reddedilir; engellileri dışarıda bırakan sorgu ötekileri getirir
  const haricUye = (alan) => [alan, 'NOT_IN', ['u-uye']];
  assert.equal(await suz(baskan, 'gonderiler', ...akis), 403);
  assert.deepEqual(await suz(baskan, 'gonderiler', ...akis, haricUye('yazar')), ['g2', 'g5']);
  assert.deepEqual(await suz(baskan, 'gonderiYorumlari', ...akis, haricUye('yazar')), []);
  assert.deepEqual(await suz(baskan, 'hikayeler', ['bitis', 'GREATER_THAN', new Date()], haricUye('yazar')), []);
  assert.deepEqual(await suz(baskan, 'aktiviteler', ['olusturma', 'GREATER_THAN', yarin(-1)], haricUye('yazar')), []);
  assert.deepEqual(await suz(baskan, 'pazarIlanlari', ['universiteId', 'EQUAL', 'uni-a'], ['durum', 'EQUAL', 'Satışta'], haricUye('satici')), []);
  assert.deepEqual(await suz(baskan, 'dersIlanlari', ['universiteId', 'EQUAL', 'uni-a'], ['aktif', 'EQUAL', true], haricUye('sahip')), []);

  // Engel kalkınca listesi boşalan kişi yeniden okur (süzgeçsiz sorguyla da)
  await kur(...liste('u-baskan'));
  assert.deepEqual(await suz(baskan, 'gonderiler', ...akis), ['g1', 'g2', 'g5']);
});

test('şu an grup sohbeti: yalnızca sahibi ve katılanlar, süre dolana kadar', async () => {
  const dk = (n) => new Date(Date.now() + n * 60000);
  const m = (gonderen, ek = {}) => ({ aktiviteNo: 4, gonderen, metin: 'Selam', zaman: new Date(), ...ek });
  const no4 = [['aktiviteNo', 'EQUAL', 4]];
  await kur('aktiviteler/4', suAn({ katilanlar: ['u-baskan'] }));
  await izinli(yaz(uye, 'suAnMesajlari/a', m('u-uye')), 'sahibi yazar');
  await izinli(yaz(baskan, 'suAnMesajlari/b', m('u-baskan')), 'katılan yazar');
  await yasak(yaz(yabanci, 'suAnMesajlari/c', m('u-yabanci')), 'katılmayan yazamaz');
  await yasak(yaz(baskan, 'suAnMesajlari/c', m('u-uye')), 'başkası adına');
  await yasak(yaz(baskan, 'suAnMesajlari/c', m('u-baskan', { metin: '' })), 'boş');
  await yasak(yaz(baskan, 'suAnMesajlari/c', m('u-baskan', { metin: 'a'.repeat(501) })), 'uzun');
  await yasak(yaz(baskan, 'suAnMesajlari/c', m('u-baskan', { zaman: dk(-90) })), 'geçmiş tarihli');
  await yasak(yaz(baskan, 'suAnMesajlari/c', m('u-baskan', { aktiviteNo: 99 })), 'olmayan paylaşım');
  await yasak(degistir(uye, 'suAnMesajlari/a', { metin: 'x' }), 'değiştirme');
  await yasak(sil(uye, 'suAnMesajlari/a'), 'silme');
  assert.deepEqual(await suz(baskan, 'suAnMesajlari', ...no4), ['a', 'b']);
  assert.equal(await suz(yabanci, 'suAnMesajlari', ...no4), 403);
  assert.equal(await suz(admin, 'suAnMesajlari', ...no4), 403); // yönetim de okuyamaz
  assert.equal(await suz(baskan, 'suAnMesajlari', ['gonderen', 'EQUAL', 'u-uye']), 403);
  // Sahibiyle arasında engel olan, katılmış olsa da okuyamaz
  await kur('engellemeler/u-baskan_u-uye', engel('u-baskan', 'u-uye'));
  await kur(...liste('u-baskan', 'u-uye'));
  assert.equal(await suz(baskan, 'suAnMesajlari', ...no4), 403);
  await kur(...liste('u-baskan'));
  // Vazgeçen okuyamaz
  await kur('aktiviteler/4', suAn({ katilanlar: ['u-onayci'] }));
  assert.equal(await suz(baskan, 'suAnMesajlari', ...no4), 403);
  assert.deepEqual(await suz(onayci, 'suAnMesajlari', ...no4), ['a', 'b']);
  // Dört saat dolunca yazılamaz, kısa süre sonra okunamaz
  await kur('aktiviteler/4', suAn({ katilanlar: ['u-onayci'], olusturma: dk(-245) }));
  await yasak(yaz(uye, 'suAnMesajlari/d', m('u-uye')), 'süresi dolmuş');
  await kur('aktiviteler/4', suAn({ katilanlar: ['u-onayci'], olusturma: dk(-260) }));
  assert.equal(await suz(uye, 'suAnMesajlari', ...no4), 403);
});

test('kayıt: her e-posta adresi olur, üniversite adı yazılabilir', async () => {
  for (const [i, adres] of ['a@gmail.com', 'a@hotmail.com', 'a@outlook.com.tr', 'a@okul.edu.tr'].entries()) {
    const k = hesap('u-kayit' + i, adres, 'Yeni Kişi');
    const p = profil(adres, 'Yeni Kişi');
    await yasak(yaz(k, 'kullanicilar/u-kayit' + i, { ...p, universiteAdi: 'x'.repeat(101) }), 'uzun ad');
    await yasak(yaz(k, 'kullanicilar/u-kayit' + i, { ...p, universiteAdi: 5 }), 'yazı değil');
    await izinli(yaz(k, 'kullanicilar/u-kayit' + i, { ...p, universiteAdi: 'Örnek Üniversitesi' }), adres);
  }
});

test('fotoğraflar: kişi kendi adına yükler, mesaj fotoğrafını yalnızca iki taraf açar', async () => {
  const no = (h) => h.repeat(20);
  const yukle = (jeton, id, veri, saat = 'REQUEST_TIME') => istek(jeton, 'POST', ':commit', { writes: [{
    update: { name: `${KOK}/fotograflar/${id}`, fields: alanlar(veri) },
    updateTransforms: [{ fieldPath: 'olusturma', setToServerValue: saat }],
    currentDocument: { exists: false },
  }] });
  const f = { sahip: 'u-uye', veri: new Uint8Array(1000) };
  await yasak(yukle(null, no('a'), f), 'girişsiz');
  await yasak(yukle(baskan, no('a'), f), 'başkası adına');
  await yasak(yukle(uye, 'kisa', f), 'uygunsuz numara');
  await yasak(yukle(uye, no('a'), { ...f, veri: 'yazı' }), 'fotoğraf değil');
  await yasak(yukle(uye, no('a'), { ...f, veri: new Uint8Array(0) }), 'boş');
  await yasak(yukle(uye, no('a'), { ...f, veri: new Uint8Array(900001) }), 'çok büyük');
  await yasak(yukle(uye, no('a'), { ...f, not: 'x' }), 'fazla alan');
  await yasak(yaz(uye, `fotograflar/${no('a')}`, { ...f, olusturma: yarin(-3) }), 'uydurma tarih');
  await yasak(yukle(uye, no('a'), { ...f, kisiler: ['u-baskan', 'u-admin'] }), 'kendisi yok');
  await izinli(yukle(uye, no('a'), { ...f, veri: new Uint8Array(900000) }), 'yükleme');
  await izinli(oku(baskan, `fotograflar/${no('a')}`), 'adresini bilen');
  await yasak(oku(null, `fotograflar/${no('a')}`), 'girişsiz okuma');
  await yasak(oku(baskan, 'fotograflar'), 'liste');
  await yasak(degistir(uye, `fotograflar/${no('a')}`, { veri: new Uint8Array(5) }), 'değiştirme');
  await yasak(sil(baskan, `fotograflar/${no('a')}`), 'başkası silemez');
  await izinli(sil(uye, `fotograflar/${no('a')}`), 'sahibi siler');
  await izinli(yukle(uye, no('b'), { ...f, kisiler: ['u-uye', 'u-baskan'] }), 'mesaj fotoğrafı');
  await izinli(oku(uye, `fotograflar/${no('b')}`), 'gönderen');
  await izinli(oku(baskan, `fotograflar/${no('b')}`), 'alıcı');
  await yasak(oku(admin, `fotograflar/${no('b')}`), 'üçüncü kişi');
});

test('üniversite doğrulama talebi e-postası doğrulanmış hesap ister', async () => {
  const t = (kisi, adSoyad) => ({ kisi, adSoyad, universiteEpostasi: 'a@uni.edu.tr', universiteId: 'uni-a',
    tarih: new Date(), durum: 'KOD GÖNDERİLDİ', neden: '' });
  await yasak(yaz(dogrulanmamis, 'dogrulamaTalepleri/u-yeni', t('u-yeni', 'Yeni Kişi')), 'doğrulanmamış');
  await izinli(yaz(uye, 'dogrulamaTalepleri/u-uye', t('u-uye', 'Üye Kişi')), 'doğrulanmış');
});

test('hikâye ve şu an şikâyet edilebilir, yönetim kaldırır', async () => {
  await kur('hikayeler/3', { no: 3, yazar: 'u-uye', bitis: yarin() });
  await kur('aktiviteler/4', suAn());
  for (const [tur, id] of [['hikaye', 'hikaye-3'], ['suAn', 'aktivite-4']]) {
    const s = { ...sikayet('u-baskan', tur, id), hedefKisi: 'u-uye', kanit: ['Selam'] };
    await izinli(yaz(baskan, `sikayetler/${tur}_${id}_u-baskan`, s), tur);
    await yasak(yaz(uye, `sikayetler/${tur}_${id}_u-uye`, { ...s, bildiren: 'u-uye' }), 'kendi içeriği');
    await yasak(oku(uye, `sikayetler/${tur}_${id}_u-baskan`), 'şikâyet edeni görme');
    await izinli(oku(admin, `sikayetler/${tur}_${id}_u-baskan`), 'yönetim');
  }
  await yasak(yaz(baskan, 'sikayetler/uydurma_1_u-baskan', sikayet('u-baskan', 'uydurma', '1')), 'tanımsız tür');
  await izinli(sil(admin, 'hikayeler/3'), 'yönetim hikâyeyi kaldırır');
  await izinli(sil(admin, 'aktiviteler/4'), 'yönetim paylaşımı kaldırır');
});

test('anonim gönderinin ve yorumun yanıtında yazar kimliği hiç geçmez', async () => {
  await uniler('u-uye', 'u-baskan');
  await kur('anonimSahipler/g1', { sahip: 'u-uye' });
  await izinli(yaz(uye, 'gonderiler/g1', anonim()), 'paylaşım');
  await kur('anonimSahipler/y1', { sahip: 'u-uye' });
  await izinli(yaz(uye, 'gonderiYorumlari/y1', yorum({ gorunurluk: 'universite', yazar: '', takmaAd: 'Bilge Kedi', avatar: 'k' })), 'yorum');
  for (const yol of ['gonderiler/g1', 'gonderiYorumlari/y1']) {
    const yanit = await fetch(`${ADRES}/v1/${KOK}/${yol}`, { headers: { Authorization: `Bearer ${baskan}` } });
    assert.equal(yanit.status, 200);
    const govde = await yanit.text();
    for (const iz of ['u-uye', 'uye@x.tr', 'Üye Kişi']) assert.ok(!govde.includes(iz), `${yol}: ${iz}`);
  }
  // Kimliğini yanlışlıkla ekleyen anonim gönderiyi sunucu kabul etmez
  await kur('anonimSahipler/g2', { sahip: 'u-uye' });
  await yasak(yaz(uye, 'gonderiler/g2', anonim({ no: 2, yazar: 'u-uye' })), 'takma adla gerçek kimlik');
  await yasak(yaz(uye, 'gonderiler/g2', { ...anonim({ no: 2 }), sahip: 'u-uye' }), 'ek kimlik alanı');
  await yasak(oku(baskan, 'anonimSahipler'), 'sahip listesinin tamamı');
});

const ilan = (ek = {}) => ({
  no: 9, baslik: 'Kitap', aciklama: 'Temiz kullanılmış', kategori: 'Kitap', fiyat: 50, teslimYeri: '',
  fotograf: null, durum: 'Satışta', satici: 'u-uye', universiteId: 'uni-a', olusturma: new Date(),
  guncelleme: new Date(), incelemeOncesiDurum: null, ...ek,
});
const sikayet = (kim, tur, id) => ({
  no: 1, hedefTuru: tur, hedefId: id, hedefKisi: '', bildiren: kim, neden: 'Diğer', aciklama: '',
  zaman: new Date(), kanit: [], durum: 'Bekliyor',
});

test('pazar: ilan kendi üniversitesinde görünür, yalnızca sahibi değiştirir', async () => {
  await uniler('u-uye', 'u-baskan');
  await yasak(yaz(baskan, 'pazarIlanlari/ilan-9', ilan()), 'başkası adına');
  await yasak(yaz(uye, 'pazarIlanlari/ilan-9', ilan({ universiteId: 'uni-b' })), 'başka üniversiteye');
  await izinli(yaz(uye, 'pazarIlanlari/ilan-9', ilan()), 'ilan');
  await izinli(oku(baskan, 'pazarIlanlari/ilan-9'), 'aynı üniversite');
  await yasak(oku(yabanci, 'pazarIlanlari/ilan-9'), 'başka üniversite');
  await yasak(degistir(baskan, 'pazarIlanlari/ilan-9', { fiyat: 1 }), 'başkası fiyatı');
  await izinli(degistir(uye, 'pazarIlanlari/ilan-9', { durum: 'Kaldırıldı' }), 'kaldırma');
  await yasak(degistir(uye, 'pazarIlanlari/ilan-9', { durum: 'Satışta' }), 'kaldırılanı geri açma');
  await yasak(oku(baskan, 'pazarIlanlari/ilan-9'), 'kaldırılan görünmez');
});

test('içerik ancak üç gerçek şikâyetle incelemeye alınır; sayıyı öğrenciler göremez', async () => {
  await uniler('u-uye', 'u-baskan', 'u-onayci', 'u-cikarici');
  await kur('pazarIlanlari/ilan-9', ilan());
  await kur('gonderiler/g1', gonderi());
  const gizle = { durum: 'İncelemede', incelemeOncesiDurum: 'Satışta' };
  await yasak(yaz(baskan, 'sikayetSayilari/ilan_ilan-9', { kisiler: ['u-baskan'] }), 'şikâyet etmeden sayma');
  await yasak(yaz(uye, 'sikayetler/ilan_ilan-9_u-baskan', sikayet('u-baskan', 'ilan', 'ilan-9')), 'başkası adına');
  let sayi = [];
  for (const [h, uid] of [[baskan, 'u-baskan'], [onayci, 'u-onayci'], [cikarici, 'u-cikarici']]) {
    await yasak(degistir(h, 'pazarIlanlari/ilan-9', gizle), 'erken gizleme');
    for (const [tur, id] of [['ilan', 'ilan-9'], ['gonderi', 'g1']]) {
      await izinli(yaz(h, `sikayetler/${tur}_${id}_${uid}`, sikayet(uid, tur, id)), 'şikâyet');
      await yasak(yaz(h, `sikayetSayilari/${tur}_${id}`, { kisiler: ['a', 'b', uid] }), 'sahte sayı');
      await izinli(yaz(h, `sikayetSayilari/${tur}_${id}`, { kisiler: [...sayi, uid] }), 'sayaç');
    }
    sayi.push(uid);
  }
  await yasak(oku(uye, 'sikayetSayilari/ilan_ilan-9'), 'sayıyı görme');
  await yasak(oku(uye, 'sikayetler/ilan_ilan-9_u-baskan'), 'şikâyet edeni görme');
  await izinli(degistir(cikarici, 'pazarIlanlari/ilan-9', gizle), 'üç şikâyetle inceleme');
  await yasak(degistir(cikarici, 'gonderiler/g1', { durum: 'silindi' }), 'şikâyetle silme');
  await izinli(degistir(cikarici, 'gonderiler/g1', { durum: 'gizli' }), 'gönderi incelemede');
  await izinli(degistir(admin, 'gonderiler/g1', { durum: 'aktif' }), 'yönetim geri açar');
  await izinli(degistir(admin, 'sikayetler/ilan_ilan-9_u-baskan', { durum: 'İncelendi' }), 'yönetim kararı');
});

test('ders ilanı: katılımcı ancak istek gönderdiyse eklenir', async () => {
  await uniler('u-uye', 'u-baskan');
  const d = { no: 2, sahip: 'u-uye', universiteId: 'uni-a', fakulte: 'F', bolum: 'B', dersAdi: 'Cebir', dersKodu: 'MAT101', sinif: '1. sınıf', calismaTercihi: 'Yüz yüze', aciklama: '', kontenjan: 3, katilimcilar: [], grupNo: null, aktif: true, olusturma: new Date() };
  await izinli(yaz(uye, 'dersIlanlari/ders-2', d), 'ilan');
  await yasak(degistir(uye, 'dersIlanlari/ders-2', { katilimcilar: ['u-baskan'] }), 'isteksiz ekleme');
  await yasak(degistir(baskan, 'dersIlanlari/ders-2', { katilimcilar: ['u-baskan'] }), 'kendini ekleme');
  const i = { dersNo: 2, sahip: 'u-uye', kisi: 'u-baskan', mesaj: 'Merhaba', zaman: new Date() };
  await yasak(yaz(yabanci, 'dersIstekleri/2_u-yabanci', { ...i, kisi: 'u-yabanci' }), 'başka üniversite');
  await izinli(yaz(baskan, 'dersIstekleri/2_u-baskan', i), 'istek');
  await yasak(oku(yabanci, 'dersIstekleri/2_u-baskan'), 'isteği başkası göremez');
  await izinli(degistir(uye, 'dersIlanlari/ders-2', { katilimcilar: ['u-baskan'] }), 'kabul');
  await izinli(sil(uye, 'dersIstekleri/2_u-baskan'), 'istek kapanır');
  await izinli(degistir(baskan, 'dersIlanlari/ders-2', { katilimcilar: [] }), 'ayrılma');
  await izinli(degistir(admin, 'dersIlanlari/ders-2', { aktif: false }), 'yönetim kapatır');
  await yasak(degistir(uye, 'dersIlanlari/ders-2', { aktif: true }), 'kapanan açılmaz');
});

test('yönetim kayıtları: herkes kendi adına yazar, yalnızca yönetim okur, kimse silemez', async () => {
  const k = { alan: 'Şikâyetler', yapan: '', yapanAd: 'Giriş yapılmamış', islem: 'x', ayrinti: 'y', tarih: new Date() };
  await izinli(yaz(uye, 'yonetimKayitlari/k', k), 'kayıt');
  await yasak(yaz(uye, 'yonetimKayitlari/k2', { ...k, yapan: 'u-admin', yapanAd: 'Yönetim' }), 'başkası adına');
  await yasak(oku(uye, 'yonetimKayitlari/k'), 'öğrenci okuyamaz');
  await izinli(oku(admin, 'yonetimKayitlari/k'), 'yönetim');
  await yasak(sil(admin, 'yonetimKayitlari/k'), 'silinemez');
});

test('örnek kayıtlar yalnızca kurulumda yüklenir', async () => {
  const t = { eden: 'u-uye', edilen: 'u-baskan', zaman: new Date() };
  await izinli(yaz(admin, 'takipler/u-uye_u-baskan', t), 'kurulum');
  await izinli(yaz(admin, 'kurulum/takipler', { tarih: new Date() }), 'işaret');
  await yasak(yaz(admin, 'takipler/u-uye_u-cikarici', { ...t, edilen: 'u-cikarici' }), 'kurulumdan sonra başkası adına');
});

test('askıdaki hesap sunucuda da durdurulur (başkan bile olsa)', async () => {
  await kur('askidakiler/u-baskan', { neden: 'inceleme' });
  await kur('kullanicilar/u-baskan', profil('baskan@x.tr', 'Başkan'));
  await yasak(oku(baskan, K), 'kulüp okuma');
  await yasak(degistir(baskan, K, { aciklama: 'x' }), 'kulüp değiştirme');
  await yasak(degistir(baskan, 'kullanicilar/u-baskan', { biyografi: 'x' }), 'profil');
});

// ---------------- KULÜP: SIRADAN KULLANICI ----------------

test('sıradan üye kulübü okur ama değiştiremez', async () => {
  await izinli(oku(uye, K), 'okuma');
  await yasak(degistir(uye, K, { aciklama: 'x' }), 'açıklama');
  await yasak(degistir(uye, K, { baskanKimlik: 'u-uye' }), 'kendini başkan yapma');
  await yasak(degistir(uye, K, { yetkiHaritasi: { 'u-uye': ['manage_members'] } }), 'yetki alma');
  await yasak(degistir(uye, K, { uyeAskilari: {}, uyeGorevleri: { 'u-uye': 'Başkan' } }), 'görev');
  await yasak(degistir(uye, K, { uyeler: haric(uyeler, 'u-onayci'), uyeSayisi: 19 }), 'üye çıkarma');
  await yasak(sil(uye, K), 'silme');
});

test('yetki e-postaya değil hesaba bağlı: aynı e-postalı başka hesap yetki alamaz', async () => {
  const taklit = hesap('u-taklit', 'baskan@x.tr', 'Başkan', false);
  await yasak(degistir(taklit, K, { aciklama: 'x' }), 'başkanın e-postası');
  await yasak(oku(taklit, `${K}/basvurular/yok`), 'başvurular');
});

test('ad değiştirerek başkasının üyeliği alınamaz', async () => {
  const taklit = hesap('u-taklit', 'taklit@x.tr', 'Zeynep Arslan');
  await yasak(degistir(taklit, K,
    { uyeler: { ...haric(uyeler, 'ad:Zeynep Arslan'), 'u-taklit': 'Zeynep Arslan' } }), 'sahiplenme');
});

test('üye yalnızca kendi adını, hesabındaki adla güncelleyebilir', async () => {
  const yeniAdli = hesap('u-uye', 'uye@x.tr', 'Yeni Ad');
  await yasak(degistir(yeniAdli, K, { uyeler: { ...uyeler, 'u-uye': 'Uydurma' } }), 'hesaptakinden farklı ad');
  await yasak(degistir(yeniAdli, K, { uyeler: { ...uyeler, 'u-baskan': 'Yeni Ad' } }), 'başkasının adı');
  await izinli(degistir(yeniAdli, K, { uyeler: { ...uyeler, 'u-uye': 'Yeni Ad' } }), 'kendi adı');
});

test('otomatik onay açıksa kişi yalnızca kendini ekler, sayı bir artar', async () => {
  const katil = { uyeler: { ...uyeler, 'u-yabanci': 'Yabancı' }, uyeSayisi: 21 };
  await yasak(degistir(yabanci, K, katil), 'otomatik onay kapalı');
  await kur(K, { ...kulupVerisi, otomatikOnay: true });
  await yasak(degistir(yabanci, K, { ...katil, uyeSayisi: 99 }), 'uydurma sayı');
  await yasak(degistir(yabanci, K,
    { uyeler: { ...uyeler, 'u-baska': 'Başkası' }, uyeSayisi: 21 }), 'başkasını ekleme');
  await izinli(degistir(yabanci, K, katil), 'katılma');
});

// ---------------- DAVET ----------------

test('davet tek kullanımlık: katılma ve kabul birlikte yazılır, çıkarılan geri giremez', async () => {
  const D = `${K}/davetler/yabanci@x.tr`;
  const katil = { uyeler: { ...uyeler, 'u-yabanci': 'Yabancı' }, uyeSayisi: 21 };
  await kur(D, davet('yabanci@x.tr'));
  await yasak(degistir(yabanci, K, katil), 'daveti kullanmadan katılma');
  await izinli(toplu(yabanci, [[D, { durum: 'Kabul edildi' }], [K, katil]]), 'kabul ve katılma');
  await kur(K, kulupVerisi); // yönetici kulüpten çıkardı
  await yasak(degistir(yabanci, K, katil), 'kullanılmış davetle dönme');
  await yasak(toplu(yabanci, [[D, { durum: 'Kabul edildi' }], [K, katil]]), 'daveti tekrar kabul');
  await yasak(degistir(yabanci, D, { durum: 'Bekliyor' }), 'daveti yeniden açma');
});

test('daveti yalnızca üye yönetme yetkisi olan gönderir, yalnızca davetli yanıtlar', async () => {
  const D = `${K}/davetler/yabanci@x.tr`;
  await yasak(yaz(yabanci, D, davet('yabanci@x.tr')), 'kendini davet');
  await yasak(yaz(onayci, D, davet('yabanci@x.tr')), 'yetkisiz yönetici');
  await izinli(yaz(gorevci, D, davet('yabanci@x.tr')), 'yetkili yönetici');
  await yasak(degistir(uye, D, { durum: 'Reddedildi' }), 'başkasının daveti');
  await izinli(degistir(yabanci, D, { durum: 'Reddedildi' }), 'davetli');
  await izinli(yaz(gorevci, D, davet('yabanci@x.tr')), 'yeniden davet');
});

// ---------------- BAŞVURU ----------------

test('başvuru: yalnızca kendi adına, doğrulanmış e-postayla ve beklemede açılır', async () => {
  const B = `${K}/basvurular`;
  await yasak(yaz(dogrulanmamis, `${B}/1`, basvuru('u-yeni', 'yeni@x.tr', 'Yeni Kişi')), 'doğrulanmamış');
  await yasak(yaz(yabanci, `${B}/1`, basvuru('u-uye', 'uye@x.tr', 'Üye Kişi')), 'başkası adına');
  await yasak(yaz(yabanci, `${B}/1`, basvuru('u-yabanci', 'yabanci@x.tr', 'Başkan')), 'sahte ad');
  await yasak(yaz(yabanci, `${B}/1`, basvuru('u-yabanci', 'yabanci@x.tr', 'Yabancı', 'KABUL EDİLDİ')), 'kendini kabul');
  await izinli(yaz(yabanci, `${B}/1`, basvuru('u-yabanci', 'yabanci@x.tr', 'Yabancı')), 'geçerli başvuru');
  await yasak(degistir(yabanci, `${B}/1`, { durum: 'KABUL EDİLDİ' }), 'sonradan kendini kabul');
  await kur(K, { ...kulupVerisi, uyelikAcik: false });
  await yasak(yaz(yabanci, `${B}/2`, basvuru('u-yabanci', 'yabanci@x.tr', 'Yabancı')), 'alım kapalı');
});

test('deneme hesapları doğrulama e-postası alamadığı için ayrıca tanınır', async () => {
  const can = hesap('u-can', 'can@kampus360.edu.tr', 'Can Demir', false);
  await izinli(yaz(can, `${K}/basvurular/1`, basvuru('u-can', 'can@kampus360.edu.tr', 'Can Demir')), 'deneme hesabı');
});

test('başvuruları başvuran ve yöneticiler görür; karar bir kez verilir', async () => {
  const B = `${K}/basvurular/1`;
  await kur(B, basvuru('u-yabanci', 'yabanci@x.tr', 'Yabancı'));
  await izinli(oku(yabanci, B), 'kendi başvurusu');
  await izinli(sorgula(yabanci, K, 'basvurular', 'basvuranKimlik', 'u-yabanci'), 'kendi listesi');
  await yasak(oku(uye, B), 'başkasının başvurusu');
  await yasak(sorgula(uye, K, 'basvurular'), 'bütün liste');
  await izinli(sorgula(onayci, K, 'basvurular'), 'yöneticinin listesi');
  await yasak(degistir(profilci, B, { durum: 'KABUL EDİLDİ' }), 'yetkisiz yönetici');
  await yasak(degistir(onayci, B, { neden: 'x' }), 'başvuru metnini değiştirme');
  await izinli(degistir(onayci, B, { durum: 'REDDEDİLDİ', yoneticiNotu: 'Kontenjan' }), 'ret');
  await yasak(degistir(onayci, B, { durum: 'KABUL EDİLDİ' }), 'sonuçlanmış başvuru');
});

// ---------------- YÖNETİCİ YETKİLERİ ----------------

test('her yetki yalnızca kendi bölümünü açar', async () => {
  const ekle = { uyeler: { ...uyeler, 'u-yabanci': 'Yabancı' }, uyeSayisi: 21 };
  const cikar = { uyeler: haric(uyeler, 'u-uye'), uyeSayisi: 19, uyeGorevleri: {} };
  const gorev = { uyeGorevleri: { 'u-uye': 'Yazman' } };
  const aski = { uyeAskilari: { 'u-uye': { bitis: new Date(), neden: 'x' } } };
  const metin = { aciklama: 'Yeni açıklama' };
  const beklenen = [
    ['onaycı', onayci, ekle], ['çıkarıcı', cikarici, cikar], ['görevci', gorevci, gorev],
    ['askıcı', askici, aski], ['profilci', profilci, metin],
  ];
  for (const [ad, jeton, kendiIsi] of beklenen) {
    for (const degisiklik of [ekle, cikar, gorev, aski, metin]) {
      await kur(K, kulupVerisi);
      const alan = `${ad} → ${Object.keys(degisiklik)}`;
      if (degisiklik === kendiIsi) await izinli(degistir(jeton, K, degisiklik), alan);
      else await yasak(degistir(jeton, K, degisiklik), alan);
    }
  }
});

test('yönetici başkanı ya da başka yöneticiyi çıkaramaz, askıya alamaz, ad ve sayı uyduramaz', async () => {
  await yasak(degistir(cikarici, K, { uyeler: haric(uyeler, 'u-baskan'), uyeSayisi: 19 }), 'başkanı çıkarma');
  await yasak(degistir(cikarici, K, { uyeler: haric(uyeler, 'u-onayci'), uyeSayisi: 19 }), 'yöneticiyi çıkarma');
  await yasak(degistir(cikarici, K, { uyeler: {}, uyeSayisi: 0 }), 'herkesi çıkarma');
  await yasak(degistir(askici, K, { uyeAskilari: { 'u-baskan': { bitis: new Date(), neden: 'x' } } }), 'başkanı askıya alma');
  await yasak(degistir(onayci, K, { uyeler: { ...uyeler, 'u-uye': 'Başka Ad' } }), 'üyenin adı');
  await yasak(degistir(onayci, K, { uyeSayisi: 500 }), 'uydurma sayı');
  await yasak(degistir(onayci, K, { yetkiHaritasi: { 'u-onayci': ['manage_club_profile'] } }), 'kendine yetki');
});

test('başkan ekibi yönetir ama başkanlığı ve doğrulamayı değiştiremez', async () => {
  await izinli(degistir(baskan, K, { aciklama: 'Yeni' }), 'açıklama');
  await izinli(degistir(baskan, K, { yetkiHaritasi: { 'u-uye': ['approve_members'] } }), 'ekip');
  await yasak(degistir(baskan, K, { baskanKimlik: 'u-uye', baskanEposta: 'uye@x.tr' }), 'devir');
  await yasak(degistir(baskan, K, { dogrulandi: false }), 'doğrulama');
  await yasak(degistir(baskan, K, { rol: 'x' }), 'bilinmeyen alan');
  await yasak(sil(baskan, K), 'silme');
  await izinli(degistir(admin, K, { baskanKimlik: 'u-uye', baskanEposta: 'uye@x.tr' }), 'admin devri');
});

test('başkanlık talebini başkan açar, admin sonuçlandırır', async () => {
  const T = `${K}/baskanlikTalepleri/1`;
  const talep = { kulupId: 'satranc', mevcutBaskanEposta: 'baskan@x.tr', yeniBaskanEposta: 'uye@x.tr',
    gerekce: 'Mezun oluyorum', tarih: new Date(), durum: 'Onay bekliyor' };
  await yasak(yaz(uye, T, talep), 'üye');
  await yasak(yaz(baskan, T, { ...talep, durum: 'Onaylandı' }), 'kendisi onaylama');
  await izinli(yaz(baskan, T, talep), 'başkan');
  await yasak(degistir(baskan, T, { durum: 'Onaylandı' }), 'başkan onayı');
  await izinli(degistir(admin, T, { durum: 'Onaylandı' }), 'admin onayı');
});

test('işlem geçmişi yalnızca kendi adına eklenir, değiştirilemez ve silinemez', async () => {
  const I = `${K}/islemler/1`;
  const kayit = { yapanEposta: 'uye@x.tr', yapanAd: 'Üye Kişi', islem: 'Davet yanıtlandı', ayrinti: 'x', tarih: new Date() };
  await yasak(yaz(yabanci, I, kayit), 'başkası adına');
  await yasak(yaz(uye, I, { ...kayit, yapanAd: 'Başkan' }), 'sahte ad');
  await izinli(yaz(uye, I, kayit), 'kendi adına');
  await yasak(degistir(baskan, I, { ayrinti: 'y' }), 'değiştirme');
  await yasak(sil(admin, I), 'silme');
  await yasak(oku(uye, I), 'üyenin okuması');
  await izinli(oku(onayci, I), 'yöneticinin okuması');
});
