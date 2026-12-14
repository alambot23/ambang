import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [
  ExamConfigs,
  Questions,
  QuestionOptions,
  Packages,
  PackageQuestions,
  Attempts,
  AttemptAnswers,
  Scores,
  AppMeta,
  SoalReports,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// Database aplikasi di penyimpanan perangkat. Di web (Chrome) disimpan di
  /// penyimpanan browser dan butuh `sqlite3.wasm` + `drift_worker.js` di
  /// `app/web/` (lihat tool/siapkan_web.*).
  factory AppDatabase.terbuka() => AppDatabase(driftDatabase(
        name: 'ambang',
        web: DriftWebOptions(
          sqlite3Wasm: Uri.parse('sqlite3.wasm'),
          driftWorker: Uri.parse('drift_worker.js'),
        ),
      ));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, dari, ke) async {
          if (dari < 2) await m.createTable(soalReports); // T-206
        },
        beforeOpen: (details) async {
          // Wajib agar ON DELETE CASCADE berjalan.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
