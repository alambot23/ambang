import 'dart:async';
import 'dart:ui' show FontVariation;

import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';

/// Hitung mundur dari waktu kedaluwarsa di database, bukan dari penghitung
/// lokal (R4): setelah aplikasi di-background, tick berikutnya langsung benar.
/// Hanya widget ini yang dibangun ulang tiap detik.
class TimerUjian extends StatefulWidget {
  const TimerUjian({
    super.key,
    required this.jam,
    required this.kedaluwarsaMs,
    required this.onHabis,
  });

  final JamAman jam;
  final int kedaluwarsaMs;
  final VoidCallback onHabis;

  @override
  State<TimerUjian> createState() => _TimerUjianState();
}

class _TimerUjianState extends State<TimerUjian> {
  Timer? _timer;
  late int _sisa;
  bool _sudahHabis = false;

  static const _ambangMerah = 10 * 60;

  int _hitung() =>
      sisaDetik(kedaluwarsaMs: widget.kedaluwarsaMs, sekarangMs: widget.jam.sekarang());

  @override
  void initState() {
    super.initState();
    _sisa = _hitung();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    if (_sisa == 0) WidgetsBinding.instance.addPostFrameCallback((_) => _habis());
  }

  void _tick() {
    final baru = _hitung();
    if (baru != _sisa && mounted) setState(() => _sisa = baru);
    if (baru == 0) _habis();
  }

  void _habis() {
    if (_sudahHabis) return;
    _sudahHabis = true;
    _timer?.cancel();
    widget.onHabis();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _teks {
    final m = (_sisa ~/ 60).toString().padLeft(2, '0');
    final d = (_sisa % 60).toString().padLeft(2, '0');
    return '$m:$d';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mendesak = _sisa < _ambangMerah;
    final dasar = context.teksAmbang.angka;
    // Di bawah 10 menit: warna gugur dan tebal, tanpa kedip.
    final gaya = dasar.copyWith(
      color: mendesak ? context.palet.gugur : context.palet.tinta,
      fontWeight: mendesak ? FontWeight.w700 : FontWeight.w500,
      fontVariations: [FontVariation.weight(mendesak ? 700 : 500)],
    );
    return Semantics(
      label: l10n.sisaWaktuSemantik(_sisa ~/ 60),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AmbangJarak.s2),
        child: Text(l10n.sisaWaktu(_teks), style: gaya),
      ),
    );
  }
}
