import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';
import '../../core/db/mapper.dart';

const alasanLaporan = ['kunci_salah', 'ambigu', 'typo', 'lainnya'];

typedef LaporanItem = ({ReportRow laporan, QuestionRow soal});

class LaporanRepository {
  LaporanRepository(this._db, {int Function()? sekarang})
      : _sekarang = sekarang ?? sekarangMs;

  final AppDatabase _db;
  final int Function() _sekarang;

  /// Satu pengguna hanya punya satu laporan terbuka per soal; mengirim lagi
  /// memperbarui alasan dan catatannya.
  Future<void> kirim({
    required String userId,
    required String questionId,
    required String alasan,
    String? catatan,
  }) async {
    if (!alasanLaporan.contains(alasan)) throw ArgumentError.value(alasan, 'alasan');
    final isi = (catatan?.trim().isEmpty ?? true) ? null : catatan!.trim();
    await _db.transaction(() async {
      final ada = await (_db.select(_db.soalReports)
            ..where((r) =>
                r.userId.equals(userId) &
                r.questionId.equals(questionId) &
                r.status.equals('baru')))
          .getSingleOrNull();
      if (ada != null) {
        await (_db.update(_db.soalReports)..where((r) => r.id.equals(ada.id))).write(
          SoalReportsCompanion(
            alasan: Value(alasan),
            catatan: Value(isi),
            createdAt: Value(_sekarang()),
          ),
        );
      } else {
        await _db.into(_db.soalReports).insert(SoalReportsCompanion.insert(
              id: idBaru('lap'),
              questionId: questionId,
              userId: userId,
              alasan: alasan,
              catatan: Value(isi),
              createdAt: _sekarang(),
            ));
      }
    });
  }

  /// Antrean admin: laporan baru, terlama dulu.
  Stream<List<LaporanItem>> antrean() {
    final q = _db.select(_db.soalReports).join([
      innerJoin(_db.questions, _db.questions.id.equalsExp(_db.soalReports.questionId)),
    ])
      ..where(_db.soalReports.status.equals('baru'))
      ..orderBy([OrderingTerm.asc(_db.soalReports.createdAt)]);
    return q.watch().map((baris) => [
          for (final r in baris)
            (laporan: r.readTable(_db.soalReports), soal: r.readTable(_db.questions)),
        ]);
  }

  Future<void> selesai(String idLaporan) =>
      (_db.update(_db.soalReports)..where((r) => r.id.equals(idLaporan)))
          .write(const SoalReportsCompanion(status: Value('selesai')));
}
