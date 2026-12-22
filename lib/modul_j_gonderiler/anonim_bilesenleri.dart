import 'package:flutter/material.dart';

import '../ortak/ortak_widgetlar.dart';
import '../ortak/tema.dart';
import 'anonim_sahipler.dart' show AnonimKimlik;

// MODÜL J — Anonim içeriklerde gösterilen sistem kimliği
// Gerçek isim, fotoğraf ve profil bağlantısı yerine sistemin verdiği takma ad ve hayvan avatarı.

class AnonimAvatar extends StatelessWidget {
  final AnonimKimlik kimlik;
  final double boyut;

  const AnonimAvatar({super.key, required this.kimlik, this.boyut = 40});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Anonim avatar: ${kimlik.takmaAd}',
      excludeSemantics: true,
      child: Container(
        width: boyut,
        height: boyut,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Renkler.acikGri,
          shape: BoxShape.circle,
          border: Border.all(color: Renkler.gri),
        ),
        child: Text(kimlik.avatar, style: TextStyle(fontSize: boyut * 0.5)),
      ),
    );
  }
}

class AnonimEtiketi extends StatelessWidget {
  const AnonimEtiketi({super.key});

  @override
  Widget build(BuildContext context) {
    return TurEtiketi(
      yazi: 'Anonim',
      ikon: Icons.visibility_off_outlined,
      zemin: Renkler.acikGri,
    );
  }
}
