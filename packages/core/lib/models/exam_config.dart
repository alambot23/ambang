import 'package:flutter/foundation.dart';

import 'subtes.dart';

/// Baris tabel `exam_config` (R3: aturan SKD tidak ditulis di kode).
@immutable
class ExamConfig {
  const ExamConfig({
    required this.id,
    required this.nama,
    required this.durasiMenit,
    required this.jumlahTwk,
    required this.jumlahTiu,
    required this.jumlahTkp,
    required this.poinBenar,
    required this.pgTwk,
    required this.pgTiu,
    required this.pgTkp,
    this.toleransiSimpanDetik = 10,
    this.sumber,
    this.berlakuTahun,
  });

  factory ExamConfig.fromJson(Map<String, dynamic> j) => ExamConfig(
        id: j['id'] as String,
        nama: j['nama'] as String,
        durasiMenit: j['durasi_menit'] as int,
        jumlahTwk: j['jumlah_twk'] as int,
        jumlahTiu: j['jumlah_tiu'] as int,
        jumlahTkp: j['jumlah_tkp'] as int,
        poinBenar: j['poin_benar'] as int,
        pgTwk: j['pg_twk'] as int,
        pgTiu: j['pg_tiu'] as int,
        pgTkp: j['pg_tkp'] as int,
        toleransiSimpanDetik: (j['toleransi_simpan_detik'] as int?) ?? 10,
        sumber: j['sumber'] as String?,
        berlakuTahun: j['berlaku_tahun'] as int?,
      );

  final String id;
  final String nama;
  final int durasiMenit;
  final int jumlahTwk;
  final int jumlahTiu;
  final int jumlahTkp;

  /// Poin opsi benar TWK dan TIU.
  final int poinBenar;
  final int pgTwk;
  final int pgTiu;
  final int pgTkp;
  final int toleransiSimpanDetik;
  final String? sumber;
  final int? berlakuTahun;

  int get jumlahSoal => jumlahTwk + jumlahTiu + jumlahTkp;

  int jumlah(Subtes s) => switch (s) {
        Subtes.twk => jumlahTwk,
        Subtes.tiu => jumlahTiu,
        Subtes.tkp => jumlahTkp,
      };

  int passingGrade(Subtes s) => switch (s) {
        Subtes.twk => pgTwk,
        Subtes.tiu => pgTiu,
        Subtes.tkp => pgTkp,
      };

  /// TKP: bobot tertinggi 5 per soal. TWK/TIU: poinBenar per soal.
  int nilaiMaksimal(Subtes s) =>
      jumlah(s) * (s == Subtes.tkp ? 5 : poinBenar);

  int get nilaiMaksimalTotal => Subtes.values.map(nilaiMaksimal).reduce((a, b) => a + b);
}
