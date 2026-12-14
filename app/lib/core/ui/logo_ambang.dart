import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';

/// Logo aplikasi (sama dengan ikon peluncur), dengan sudut membulat.
class LogoAmbang extends StatelessWidget {
  const LogoAmbang({super.key, this.ukuran = 40});

  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Ambang',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ukuran * 0.24),
        child: Image.asset(
          'assets/ikon/logo.png',
          width: ukuran,
          height: ukuran,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
