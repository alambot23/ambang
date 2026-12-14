import 'dart:math';

import 'package:ambang_core/ambang_core.dart';

import 'app_database.dart';

ExamConfig configDariRow(ConfigRow r) => ExamConfig(
      id: r.id,
      nama: r.nama,
      durasiMenit: r.durasiMenit,
      jumlahTwk: r.jumlahTwk,
      jumlahTiu: r.jumlahTiu,
      jumlahTkp: r.jumlahTkp,
      poinBenar: r.poinBenar,
      pgTwk: r.pgTwk,
      pgTiu: r.pgTiu,
      pgTkp: r.pgTkp,
      toleransiSimpanDetik: r.toleransiDetik,
      sumber: r.sumber,
      berlakuTahun: r.berlakuTahun,
    );

int sekarangMs() => DateTime.now().millisecondsSinceEpoch;

/// Id acak pendek untuk paket dan sesi (cukup unik untuk satu perangkat).
String idBaru(String awalan) {
  final r = Random.secure().nextInt(1 << 30).toRadixString(36);
  return '$awalan-${sekarangMs().toRadixString(36)}$r';
}
