import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';

/// Batang nilai satu subtes dengan garis tegak di posisi ambang (PRD 9.4).
/// Panjang batang proporsional terhadap nilai maksimal.
/// [progres] 0..1 dipakai untuk animasi isi satu kali.
class BatangAmbang extends StatelessWidget {
  const BatangAmbang({super.key, required this.selisih, this.progres = 1});

  final SelisihAmbang selisih;
  final double progres;

  static const double tinggiTotal = 32;

  @override
  Widget build(BuildContext context) {
    final p = context.palet;
    return ExcludeSemantics(
      child: SizedBox(
        height: tinggiTotal,
        width: double.infinity,
        child: CustomPaint(
          painter: _PelukisBatang(
            rasioNilai: selisih.rasioNilai * progres,
            rasioBatas: selisih.rasioBatas,
            warnaIsi: selisih.memenuhi ? p.terjawab : p.gugur,
            warnaLintasan: p.garis,
            warnaBatas: p.tinta,
          ),
        ),
      ),
    );
  }
}

class _PelukisBatang extends CustomPainter {
  const _PelukisBatang({
    required this.rasioNilai,
    required this.rasioBatas,
    required this.warnaIsi,
    required this.warnaLintasan,
    required this.warnaBatas,
  });

  final double rasioNilai;
  final double rasioBatas;
  final Color warnaIsi;
  final Color warnaLintasan;
  final Color warnaBatas;

  static const double _tinggiBatang = 16;
  static const double _tebalBatas = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final atas = (size.height - _tinggiBatang) / 2;
    final lintasan = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, atas, size.width, _tinggiBatang),
      const Radius.circular(4),
    );
    canvas.drawRRect(lintasan, Paint()..color = warnaLintasan);

    if (rasioNilai > 0) {
      final isi = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, atas, size.width * rasioNilai, _tinggiBatang),
        const Radius.circular(4),
      );
      canvas.drawRRect(isi, Paint()..color = warnaIsi);
    }

    // Garis ambang menembus batang supaya terlihat di atas isi maupun lintasan.
    final x = (size.width * rasioBatas).clamp(_tebalBatas / 2, size.width - _tebalBatas / 2);
    canvas.drawRect(
      Rect.fromLTWH(x - _tebalBatas / 2, 0, _tebalBatas, size.height),
      Paint()..color = warnaBatas,
    );
  }

  @override
  bool shouldRepaint(_PelukisBatang o) =>
      o.rasioNilai != rasioNilai ||
      o.rasioBatas != rasioBatas ||
      o.warnaIsi != warnaIsi ||
      o.warnaLintasan != warnaLintasan ||
      o.warnaBatas != warnaBatas;
}
