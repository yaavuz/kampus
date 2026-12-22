import 'package:flutter/material.dart';

import '../modul_b_etkinlikler/etkinlik_detay_ekrani.dart';
import '../ortak/form_bilesenleri.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'kulup_istatistikleri.dart';
import 'kulup_verileri.dart';
import 'kulup_yetkileri.dart';
import 'yonetim_bilesenleri.dart';

// KULÜP İSTATİSTİKLERİ EKRANI (Aşama 5)
// "İstatistikleri görme" yetkisi olan yönetici kendi kulübünün üyelik, etkinlik,
// içerik ve yönetim özetlerini görür. Sayılar kulup_istatistikleri.dart'ta hesaplanır.
class KulupIstatistikEkrani extends StatefulWidget {
  final Kulup kulup;

  const KulupIstatistikEkrani({super.key, required this.kulup});

  @override
  State<KulupIstatistikEkrani> createState() => _KulupIstatistikEkraniState();
}

class _KulupIstatistikEkraniState extends State<KulupIstatistikEkrani> {
  // Yetki ekran açılırken bir kez kontrol edilir (yetkisiz deneme kaydedilir)
  late final KulupIstatistikleri? _veri = _hesapla();

  KulupIstatistikleri? _hesapla() {
    try {
      return kulupIstatistikleri(widget.kulup);
    } on YetkiHatasi {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    KulupIstatistikleri? veri = _veri;
    if (veri == null) {
      return const YetkisizEkran(
        baslik: 'İstatistikleri görme yetkin yok',
        aciklama: 'Kulüp istatistiklerini başkan ve bu yetki verilen yöneticiler görebilir.',
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Olculer.sayfaKenari,
            Olculer.boslukL,
            Olculer.sayfaKenari,
            Olculer.boslukXl,
          ),
          children: [
            FormUstBasligi(baslik: 'İstatistikler', aciklama: widget.kulup.ad),
            const BolumBasligi(yazi: 'Üyelik'),
            _kutular([
              _Kutu(
                '${veri.toplamUye}',
                'Toplam üye',
                '${veri.listelenenUye} kişi uygulamada',
              ),
              _Kutu('${veri.ekipSayisi}', 'Yönetim ekibi', 'Başkan dahil'),
              _Kutu(
                yuzdeYazisi(veri.kabulOrani),
                'Başvuru kabul oranı',
                veri.sonuclananBasvuru == 0
                    ? 'Sonuçlanan başvuru yok'
                    : '${veri.kabulBasvuru} kabul · ${veri.retBasvuru} ret',
              ),
              _Kutu('${veri.bekleyenBasvuru}', 'Bekleyen başvuru', null),
              _Kutu('${veri.askidaUye}', 'Askıdaki üye', null),
            ]),
            const BolumBasligi(yazi: 'Etkinlikler'),
            _kutular([
              _Kutu(
                '${veri.yayindakiEtkinlik}',
                'Yayındaki etkinlik',
                '${veri.yaklasanEtkinlik} yaklaşan · ${veri.tamamlananEtkinlik} tamamlandı',
              ),
              _Kutu('${veri.toplamKatilimci}', 'Toplam katılımcı', null),
              _Kutu(yuzdeYazisi(veri.ortalamaDoluluk), 'Ortalama doluluk', null),
              _Kutu(
                yuzdeYazisi(veri.gelmeOrani),
                'Gelme oranı',
                veri.yoklamaKaydi == 0
                    ? 'Henüz yoklama alınmadı'
                    : '${veri.gelenKisi}/${veri.yoklamaKaydi} kişi geldi',
              ),
              _Kutu('${veri.onayBekleyenEtkinlik}', 'Onay bekleyen', 'Talep ve değişiklik'),
              _Kutu('${veri.iptalEtkinlik}', 'İptal edilen', null),
            ]),
            if (veri.enCokKatilan.isNotEmpty) ...[
              const BolumBasligi(yazi: 'En çok katılım alan'),
              for (EtkinlikDolulugu doluluk in veri.enCokKatilan) _dolulukSatiri(doluluk),
            ],
            const BolumBasligi(yazi: 'İçerik'),
            _kutular([
              _Kutu('${veri.duyuruSayisi}', 'Duyuru', null),
              _Kutu(
                '${veri.yorumSayisi}',
                'Yorum',
                veri.kaldirilanYorum == 0 ? null : '${veri.kaldirilanYorum} kaldırıldı',
              ),
              _Kutu('${veri.anketSayisi}', 'Anket', null),
              _Kutu('${veri.toplamOy}', 'Verilen oy', null),
            ]),
            const BolumBasligi(yazi: 'Yönetim'),
            _kutular([
              _Kutu('${veri.yonetimIslemi}', 'Yönetim işlemi', 'Bu oturumda kaydedilen'),
              _Kutu('${veri.yetkisizDeneme}', 'Yetkisiz deneme', 'Engellenen işlem'),
            ]),
          ],
        ),
      ),
    );
  }

  // İki sütunlu sayı kutuları; aynı satırdaki iki kutu eşit yükseklikte durur
  Widget _kutular(List<_Kutu> kutular) {
    return Column(
      children: [
        for (int i = 0; i < kutular.length; i += 2)
          Padding(
            padding: EdgeInsets.only(bottom: i + 2 < kutular.length ? Olculer.boslukM : 0),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _kutuKarti(kutular[i])),
                  const SizedBox(width: Olculer.boslukM),
                  Expanded(
                    child: i + 1 < kutular.length
                        ? _kutuKarti(kutular[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _kutuKarti(_Kutu kutu) {
    return Kart(
      disBosluk: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              kutu.deger,
              style: TextStyle(
                fontSize: 26,
                height: 1.1,
                fontWeight: YaziAgirligi.altBaslik,
                color: Renkler.siyah,
              ),
            ),
          ),
          const SizedBox(height: Olculer.boslukXs),
          Text(
            kutu.etiket,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: YaziStilleri.kartBasligi.copyWith(fontSize: 13),
          ),
          if (kutu.alt != null) ...[
            const SizedBox(height: 2),
            Text(
              kutu.alt!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: YaziStilleri.bilgi,
            ),
          ],
        ],
      ),
    );
  }

  // Etkinlik adı, doluluk çubuğu ve "katılımcı/kontenjan" yazısı
  Widget _dolulukSatiri(EtkinlikDolulugu doluluk) {
    return Kart(
      disBosluk: const EdgeInsets.only(bottom: Olculer.boslukS),
      tiklandi: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EtkinlikDetayEkrani(etkinlik: doluluk.etkinlik),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  doluluk.etkinlik.ad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: YaziStilleri.kartBasligi.copyWith(fontSize: 14),
                ),
              ),
              const SizedBox(width: Olculer.boslukS),
              Text(
                '${doluluk.katilimci}/${doluluk.kontenjan} · ${yuzdeYazisi(doluluk.oran)}',
                style: YaziStilleri.bilgi,
              ),
            ],
          ),
          const SizedBox(height: Olculer.boslukS),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: doluluk.oran,
              minHeight: 6,
              backgroundColor: Renkler.acikGri,
              color: Renkler.petrolYazi,
            ),
          ),
        ],
      ),
    );
  }
}

// Bir sayı kutusunun içeriği: büyük değer, etiket ve isteğe bağlı açıklama
class _Kutu {
  final String deger;
  final String etiket;
  final String? alt;

  const _Kutu(this.deger, this.etiket, this.alt);
}
