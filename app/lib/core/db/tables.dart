import 'package:drift/drift.dart';

// Skema lokal (ADR-001). Kolom waktu disimpan sebagai milidetik epoch UTC.
// Nama kolom SQL = snake_case dari nama getter (packageId -> package_id).

@DataClassName('ConfigRow')
class ExamConfigs extends Table {
  TextColumn get id => text()();
  TextColumn get nama => text()();
  IntColumn get durasiMenit => integer()();
  IntColumn get jumlahTwk => integer()();
  IntColumn get jumlahTiu => integer()();
  IntColumn get jumlahTkp => integer()();
  IntColumn get poinBenar => integer()();
  IntColumn get pgTwk => integer()();
  IntColumn get pgTiu => integer()();
  IntColumn get pgTkp => integer()();
  IntColumn get toleransiDetik => integer().withDefault(const Constant(10))();
  TextColumn get sumber => text().nullable()();
  IntColumn get berlakuTahun => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('QuestionRow')
@TableIndex(name: 'questions_filter_idx', columns: {#subtes, #topik, #status})
class Questions extends Table {
  TextColumn get id => text()();
  TextColumn get subtes => text()();
  TextColumn get topik => text()();
  TextColumn get level => text()();
  TextColumn get stem => text()();
  TextColumn get stemMedia => text().nullable()();
  TextColumn get penjelasan => text()();
  TextColumn get sumber => text().withDefault(const Constant('original'))();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  IntColumn get versi => integer().withDefault(const Constant(1))();

  /// 'seed' (dari aset) atau 'admin' (impor lewat seeder admin).
  TextColumn get asal => text().withDefault(const Constant('admin'))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Opsi beserta bobotnya. Kunci jawaban = bobot tertinggi (ADR-001: tidak lagi
/// dipisah dari opsi karena tidak ada batas klien-server).
@DataClassName('OptionRow')
class QuestionOptions extends Table {
  TextColumn get questionId =>
      text().references(Questions, #id, onDelete: KeyAction.cascade)();
  TextColumn get label => text().withLength(min: 1, max: 1)();
  TextColumn get teks => text()();
  TextColumn get media => text().nullable()();
  IntColumn get bobot => integer()();

  @override
  Set<Column> get primaryKey => {questionId, label};
}

@DataClassName('PackageRow')
class Packages extends Table {
  TextColumn get id => text()();
  TextColumn get judul => text()();

  /// 'simulasi_penuh' | 'per_subtes' | 'per_topik'
  TextColumn get jenis => text()();
  TextColumn get configId => text().references(ExamConfigs, #id)();

  /// Menimpa durasi config (paket parsial memakai durasi proporsional).
  IntColumn get durasiMenit => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('published'))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PackageQuestionRow')
class PackageQuestions extends Table {
  TextColumn get packageId =>
      text().references(Packages, #id, onDelete: KeyAction.cascade)();
  TextColumn get questionId => text().references(Questions, #id)();
  IntColumn get urutan => integer()();

  @override
  Set<Column> get primaryKey => {packageId, questionId};
}

@DataClassName('AttemptRow')
@TableIndex(name: 'attempts_user_status_idx', columns: {#userId, #status})
@TableIndex(name: 'attempts_user_mulai_idx', columns: {#userId, #startedAt})
class Attempts extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get packageId => text().references(Packages, #id)();
  TextColumn get configId => text().references(ExamConfigs, #id)();

  /// 'simulasi' | 'latihan'
  TextColumn get mode => text()();

  /// 'in_progress' | 'submitted' | 'auto_submitted'
  TextColumn get status => text().withDefault(const Constant('in_progress'))();
  IntColumn get startedAt => integer()();
  IntColumn get expiresAt => integer()();

  /// Untuk JamAman: waktu terakhir yang pernah terlihat.
  IntColumn get lastSeenAt => integer()();
  IntColumn get submittedAt => integer().nullable()();

  /// JSON array id soal menurut urutan sesi ini (F-312).
  TextColumn get urutan => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('AnswerRow')
class AttemptAnswers extends Table {
  TextColumn get attemptId =>
      text().references(Attempts, #id, onDelete: KeyAction.cascade)();
  TextColumn get questionId => text().references(Questions, #id)();
  TextColumn get label => text().nullable()();
  BoolColumn get ragu => boolean().withDefault(const Constant(false))();
  IntColumn get detik => integer().withDefault(const Constant(0))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {attemptId, questionId};
}

/// Skor beserta salinan aturan saat itu, supaya riwayat tidak berubah bila
/// exam_config diperbarui.
@DataClassName('ScoreRow')
class Scores extends Table {
  TextColumn get attemptId =>
      text().references(Attempts, #id, onDelete: KeyAction.cascade)();
  IntColumn get twk => integer()();
  IntColumn get tiu => integer()();
  IntColumn get tkp => integer()();
  IntColumn get total => integer()();
  BoolColumn get lulusAmbang => boolean()();
  IntColumn get benarTwk => integer()();
  IntColumn get benarTiu => integer()();
  IntColumn get kosong => integer()();
  IntColumn get jumlahTwk => integer()();
  IntColumn get jumlahTiu => integer()();
  IntColumn get jumlahTkp => integer()();
  IntColumn get poinBenar => integer()();
  IntColumn get pgTwk => integer()();
  IntColumn get pgTiu => integer()();
  IntColumn get pgTkp => integer()();
  IntColumn get dihitungAt => integer()();

  @override
  Set<Column> get primaryKey => {attemptId};
}

@DataClassName('MetaRow')
class AppMeta extends Table {
  TextColumn get kunci => text()();
  TextColumn get nilai => text()();

  @override
  Set<Column> get primaryKey => {kunci};
}

/// Laporan soal bermasalah dari pengguna (T-206).
@DataClassName('ReportRow')
@TableIndex(name: 'reports_status_idx', columns: {#status, #createdAt})
class SoalReports extends Table {
  TextColumn get id => text()();
  TextColumn get questionId =>
      text().references(Questions, #id, onDelete: KeyAction.cascade)();
  TextColumn get userId => text()();

  /// 'kunci_salah' | 'ambigu' | 'typo' | 'lainnya'
  TextColumn get alasan => text()();
  TextColumn get catatan => text().nullable()();

  /// 'baru' | 'selesai'
  TextColumn get status => text().withDefault(const Constant('baru'))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}
