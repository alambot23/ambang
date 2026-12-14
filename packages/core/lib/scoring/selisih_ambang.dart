import 'package:flutter/foundation.dart';

import '../models/subtes.dart';

/// Posisi satu subtes terhadap ambangnya (PRD F-401 dan F-403).
@immutable
class SelisihAmbang {
  const SelisihAmbang({
    required this.subtes,
    required this.nilai,
    required this.batas,
    required this.maks,
    required this.poinBenar,
  });

  final Subtes subtes;
  final int nilai;
  final int batas;
  final int maks;

  /// Poin satu jawaban benar di TWK/TIU.
  final int poinBenar;

  int get selisih => nilai - batas;
  bool get memenuhi => selisih >= 0;

  /// Poin yang masih kurang; 0 bila sudah memenuhi.
  int get poinKurang => memenuhi ? 0 : -selisih;

  /// Setara berapa soal benar. Hanya bermakna untuk TWK/TIU; TKP bernilai
  /// 1 sampai 5 per soal sehingga tidak ada padanan satu-satu.
  int? get soalKurang => (memenuhi || subtes == Subtes.tkp)
      ? null
      : (poinKurang + poinBenar - 1) ~/ poinBenar;

  /// Panjang batang 0..1 proporsional terhadap nilai maksimal.
  double get rasioNilai => maks <= 0 ? 0 : (nilai / maks).clamp(0.0, 1.0);

  /// Posisi garis ambang 0..1.
  double get rasioBatas => maks <= 0 ? 0 : (batas / maks).clamp(0.0, 1.0);
}

int jumlahDiBawahBatas(Iterable<SelisihAmbang> semua) =>
    semua.where((s) => !s.memenuhi).length;
