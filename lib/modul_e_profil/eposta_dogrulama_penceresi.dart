import 'package:flutter/material.dart';

import '../ortak/kimlik_servisi.dart';
import '../ortak/kullanici.dart';
import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';

// E-POSTANI DOĞRULA penceresi (Modül E): Profil → E-postanı doğrula
// Kişi gelen kutusundaki bağlantıya dokunur, sonra "Doğruladım" der. Bağlantı
// gelmediyse yeniden gönderilebilir. İşlemler: ortak/kimlik_servisi.dart
Future<void> epostaDogrulamaPenceresiAc(BuildContext context) => showDialog<void>(
      context: context,
      builder: (context) => const _EpostaDogrulamaPenceresi(),
    );

class _EpostaDogrulamaPenceresi extends StatefulWidget {
  const _EpostaDogrulamaPenceresi();

  @override
  State<_EpostaDogrulamaPenceresi> createState() => _EpostaDogrulamaPenceresiState();
}

class _EpostaDogrulamaPenceresiState extends State<_EpostaDogrulamaPenceresi> {
  bool _bekliyor = false;
  String? _bilgi;
  bool _hataMi = false;

  // İşlem sürerken düğmeler kapanır; sonuç pencerede yazar
  Future<bool> _calistir(Future<KimlikSonucu> Function() islem, String basariMesaji) async {
    setState(() {
      _bekliyor = true;
      _bilgi = null;
    });
    KimlikSonucu sonuc = await islem();
    if (!mounted) return false;
    setState(() {
      _bekliyor = false;
      _hataMi = !sonuc.basariliMi;
      _bilgi = sonuc.basariliMi ? basariMesaji : '${sonuc.hata}. ${sonuc.aciklama}'.trim();
    });
    return sonuc.basariliMi;
  }

  Future<void> _dogruladim() async {
    bool tamam = await _calistir(epostaDogrulamasiniKontrolEt, 'E-postan doğrulandı');
    if (!tamam || !mounted) return;
    mesajGoster(context, 'E-postan doğrulandı');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Renkler.zemin,
      title: const Text('E-postanı doğrula'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${aktifKullanici?.eposta ?? ''} adresine gelen bağlantıya dokun, sonra buraya dönüp '
            '"Doğruladım" de. Bağlantı gelmediyse gereksiz klasörüne bak ya da yeniden gönder.',
          ),
          if (_bilgi != null) ...[
            const SizedBox(height: Olculer.boslukM),
            Text(
              _bilgi!,
              style: TextStyle(
                color: _hataMi ? Theme.of(context).colorScheme.error : Renkler.siyah,
                fontWeight: YaziAgirligi.altBaslik,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _bekliyor
              ? null
              : () => _calistir(epostaDogrulamasiGonder, 'Bağlantı yeniden gönderildi'),
          child: const Text('Yeniden gönder'),
        ),
        FilledButton(
          onPressed: _bekliyor ? null : _dogruladim,
          child: Text(_bekliyor ? 'Bekle…' : 'Doğruladım'),
        ),
      ],
    );
  }
}
