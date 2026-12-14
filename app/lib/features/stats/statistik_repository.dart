import 'dart:convert';

import 'package:ambang_core/ambang_core.dart';
import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

/// Satu titik tren: akurasi sesi (0..1) pada waktu mulai.
typedef TitikTren = ({int waktu, double akurasi});

class DataStatistik {
  const DataStatistik({
    required this.topik,
    required this.subtes,
    required this.tren,
    required this.jumlahSesi,
  });

  final List<StatTopik> topik;
  final Map<Subtes, StatTopik> subtes;

  /// Kronologis (lama ke baru), paling banyak [StatistikRepository.maksTren].
  final List<TitikTren> tren;
  final int jumlahSesi;

  bool get kosong => jumlahSesi == 0;
}

/// Mengubah sesi yang sudah dikumpulkan menjadi [CatatanSoal], lalu
/// menyerahkan agregasinya ke fungsi murni di ambang_core.
class StatistikRepository {
  StatistikRepository(this._db);

  final AppDatabase _db;

  static const maksTren = 20;
  static const _ukuranChunk = 400; // di bawah batas variabel SQLite

  Future<DataStatistik> muat(String userId) async {
    final sesi = await (_db.select(_db.attempts)
          ..where((a) => a.userId.equals(userId) & a.status.isNotValue('in_progress'))
          ..orderBy([(a) => OrderingTerm.asc(a.startedAt)]))
        .get();
    if (sesi.isEmpty) {
      return const DataStatistik(topik: [], subtes: {}, tren: [], jumlahSesi: 0);
    }

    final urutanSesi = {
      for (final a in sesi) a.id: (jsonDecode(a.urutan) as List).cast<String>(),
    };
    final idSoal = {for (final u in urutanSesi.values) ...u}.toList();

    final soal = <String, QuestionRow>{};
    final bobot = <String, Map<String, int>>{}; // soal -> label -> bobot
    for (var i = 0; i < idSoal.length; i += _ukuranChunk) {
      final bagian = idSoal.sublist(i, (i + _ukuranChunk).clamp(0, idSoal.length));
      for (final q in await (_db.select(_db.questions)..where((t) => t.id.isIn(bagian))).get()) {
        soal[q.id] = q;
      }
      for (final o in await (_db.select(_db.questionOptions)
            ..where((t) => t.questionId.isIn(bagian)))
          .get()) {
        (bobot[o.questionId] ??= {})[o.label] = o.bobot;
      }
    }

    final jawab = <String, Map<String, AnswerRow>>{};
    final idSesi = sesi.map((a) => a.id).toList();
    for (var i = 0; i < idSesi.length; i += _ukuranChunk) {
      final bagian = idSesi.sublist(i, (i + _ukuranChunk).clamp(0, idSesi.length));
      for (final r in await (_db.select(_db.attemptAnswers)
            ..where((t) => t.attemptId.isIn(bagian)))
          .get()) {
        (jawab[r.attemptId] ??= {})[r.questionId] = r;
      }
    }

    final semua = <CatatanSoal>[];
    final tren = <TitikTren>[];
    for (final a in sesi) {
      var skor = 0;
      var maks = 0;
      for (final id in urutanSesi[a.id]!) {
        final q = soal[id];
        final opsi = bobot[id];
        if (q == null || opsi == null || opsi.isEmpty) continue; // soal sudah dihapus
        final j = jawab[a.id]?[id];
        final terjawab = j?.label != null;
        final nilai = terjawab ? (opsi[j!.label] ?? 0) : 0;
        final tertinggi = opsi.values.reduce((x, y) => x > y ? x : y);
        skor += nilai;
        maks += tertinggi;
        semua.add(CatatanSoal(
          topik: q.topik,
          subtes: Subtes.dariKode(q.subtes),
          skor: nilai,
          skorMaks: tertinggi,
          terjawab: terjawab,
          detik: j?.detik ?? 0,
        ));
      }
      if (maks > 0) tren.add((waktu: a.startedAt, akurasi: skor / maks));
    }

    return DataStatistik(
      topik: agregatTopik(semua),
      subtes: agregatSubtes(semua),
      tren: tren.length > maksTren ? tren.sublist(tren.length - maksTren) : tren,
      jumlahSesi: sesi.length,
    );
  }
}
