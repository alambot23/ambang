// Algoritma skoring (PRD Bagian 8).
//
// R2: fungsi ini dijalankan di server (fungsi skoring) dan diuji unit di sini.
// Klien tidak memakai hasilnya sebagai sumber kebenaran.

import 'package:flutter/foundation.dart';

import '../models/exam_config.dart';
import '../models/jawaban.dart';
import '../models/subtes.dart';

@immutable
class ScoreResult {
  const ScoreResult({
    required this.twk,
    required this.tiu,
    required this.tkp,
    required this.lulusAmbang,
    this.benarTwk = 0,
    this.benarTiu = 0,
    this.kosong = 0,
  });

  final int twk;
  final int tiu;
  final int tkp;
  final bool lulusAmbang;
  final int benarTwk;
  final int benarTiu;

  /// Soal tanpa jawaban, dihitung dari seluruh soal di [hitungSkor.subtesSoal].
  final int kosong;

  int get total => twk + tiu + tkp;

  int nilai(Subtes s) => switch (s) {
        Subtes.twk => twk,
        Subtes.tiu => tiu,
        Subtes.tkp => tkp,
      };

  @override
  bool operator ==(Object other) =>
      other is ScoreResult &&
      other.twk == twk &&
      other.tiu == tiu &&
      other.tkp == tkp &&
      other.lulusAmbang == lulusAmbang &&
      other.benarTwk == benarTwk &&
      other.benarTiu == benarTiu &&
      other.kosong == kosong;

  @override
  int get hashCode => Object.hash(twk, tiu, tkp, lulusAmbang, benarTwk, benarTiu, kosong);

  @override
  String toString() =>
      'ScoreResult(twk: $twk, tiu: $tiu, tkp: $tkp, total: $total, lulusAmbang: $lulusAmbang, '
      'benarTwk: $benarTwk, benarTiu: $benarTiu, kosong: $kosong)';
}

/// Menghitung skor satu sesi.
///
/// [kunci]: questionId -> label -> bobot. Untuk TWK/TIU opsi benar bernilai
/// `poin_benar` dan opsi lain 0, sehingga satu fungsi melayani ketiga subtes.
/// [subtesSoal] memuat SEMUA soal dalam paket (dipakai juga untuk menghitung kosong).
/// Jawaban untuk soal di luar paket diabaikan.
ScoreResult hitungSkor({
  required List<Jawaban> jawaban,
  required Map<String, Map<String, int>> kunci,
  required Map<String, Subtes> subtesSoal,
  required ExamConfig c,
}) {
  var twk = 0, tiu = 0, tkp = 0, benarTwk = 0, benarTiu = 0;
  final terjawab = <String>{};

  for (final j in jawaban) {
    final label = j.label;
    if (label == null) continue; // kosong = 0
    final subtes = subtesSoal[j.questionId];
    if (subtes == null) continue;
    if (!terjawab.add(j.questionId)) continue; // satu jawaban per soal

    final bobot = kunci[j.questionId]?[label] ?? 0;
    switch (subtes) {
      case Subtes.twk:
        twk += bobot;
        if (bobot == c.poinBenar) benarTwk++;
      case Subtes.tiu:
        tiu += bobot;
        if (bobot == c.poinBenar) benarTiu++;
      case Subtes.tkp:
        tkp += bobot;
    }
  }

  final lulus = twk >= c.pgTwk && tiu >= c.pgTiu && tkp >= c.pgTkp;
  return ScoreResult(
    twk: twk,
    tiu: tiu,
    tkp: tkp,
    lulusAmbang: lulus,
    benarTwk: benarTwk,
    benarTiu: benarTiu,
    kosong: subtesSoal.length - terjawab.length,
  );
}
