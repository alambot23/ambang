import 'dart:convert';
import 'dart:math';

import 'package:ambang_core/ambang_core.dart';
import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';
import '../../core/db/mapper.dart';

class SoalUjian {
  const SoalUjian({required this.soal, required this.opsi});

  final QuestionRow soal;

  /// Urut label A sampai E.
  final List<OptionRow> opsi;

  Subtes get subtes => Subtes.dariKode(soal.subtes);

  /// Label opsi berbobot tertinggi. Untuk TWK/TIU inilah kunci jawaban.
  String get labelTerbaik =>
      (opsi.toList()..sort((a, b) => b.bobot.compareTo(a.bobot))).first.label;
}

class MuatanUjian {
  const MuatanUjian({
    required this.attempt,
    required this.paket,
    required this.config,
    required this.soal,
    required this.jawaban,
  });

  final AttemptRow attempt;
  final PackageRow paket;
  final ExamConfig config;
  final List<SoalUjian> soal;

  /// questionId -> jawaban tersimpan.
  final Map<String, AnswerRow> jawaban;

  bool get berjalan => attempt.status == 'in_progress';
  bool get modeLatihan => attempt.mode == 'latihan';
}

typedef HasilUjian = ({AttemptRow attempt, PackageRow paket, ScoreRow skor});

/// Seluruh akses data ujian. Semua tulisan langsung ke SQLite (R5).
class UjianRepository {
  UjianRepository(this._db, {int Function()? sekarang})
      : _sekarang = sekarang ?? sekarangMs;

  final AppDatabase _db;
  final int Function() _sekarang;

  static const _urutSubtes = [Subtes.twk, Subtes.tiu, Subtes.tkp];

  /// Memulai sesi baru, atau mengembalikan sesi berjalan milik pengguna pada
  /// paket yang sama (F-301).
  Future<String> mulai({
    required String userId,
    required String paketId,
    required String mode,
    Random? rng,
  }) {
    return _db.transaction(() async {
      final aktif = await (_db.select(_db.attempts)
            ..where((a) =>
                a.userId.equals(userId) &
                a.packageId.equals(paketId) &
                a.status.equals('in_progress')))
          .getSingleOrNull();
      if (aktif != null) return aktif.id;

      final paket = await (_db.select(_db.packages)..where((p) => p.id.equals(paketId))).getSingle();
      final config =
          await (_db.select(_db.examConfigs)..where((c) => c.id.equals(paket.configId))).getSingle();

      final id = idBaru('ujian');
      final acak = rng ?? Random(id.hashCode);
      final urutan = paketId.startsWith(prefiksPaketAcak)
          ? await _soalAcak(userId, paketId, acak)
          : await _soalTetap(paketId, acak);
      if (urutan.isEmpty) throw StateError('Paket $paketId tidak berisi soal');

      final sekarang = _sekarang();
      final menit = paket.durasiMenit ?? config.durasiMenit;
      await _db.into(_db.attempts).insert(AttemptsCompanion.insert(
            id: id,
            userId: userId,
            packageId: paketId,
            configId: config.id,
            mode: mode,
            startedAt: sekarang,
            expiresAt: sekarang + menit * 60 * 1000,
            lastSeenAt: sekarang,
            urutan: jsonEncode(urutan),
          ));
      return id;
    });
  }

  /// Paket tetap: isi dari package_questions, diacak dalam subtes (F-312).
  Future<List<String>> _soalTetap(String paketId, Random acak) async {
    final gabung = await (_db.select(_db.packageQuestions).join([
      innerJoin(_db.questions, _db.questions.id.equalsExp(_db.packageQuestions.questionId)),
    ])
          ..where(_db.packageQuestions.packageId.equals(paketId))
          ..orderBy([OrderingTerm.asc(_db.packageQuestions.urutan)]))
        .get();
    final urutan = <String>[];
    for (final s in _urutSubtes) {
      final ids = [
        for (final r in gabung)
          if (r.readTable(_db.questions).subtes == s.kode) r.readTable(_db.questions).id,
      ]..shuffle(acak);
      urutan.addAll(ids);
    }
    return urutan;
  }

  /// Paket acak: dipilih dari seluruh soal terbit; soal yang belum pernah
  /// dijawab pengguna ini didahulukan sehingga tiap orang mendapat susunan beda.
  Future<List<String>> _soalAcak(String userId, String paketId, Random acak) async {
    final spek = kPaketAcak[paketId];
    if (spek == null) return const [];
    final soal = await (_db.select(_db.questions)..where((q) => q.status.equals('published'))).get();
    final dilihat = await _db.customSelect(
      'SELECT DISTINCT aa.question_id AS qid FROM attempt_answers aa '
      'JOIN attempts a ON a.id = aa.attempt_id '
      "WHERE a.user_id = ? AND aa.label IS NOT NULL",
      variables: [Variable.withString(userId)],
      readsFrom: {_db.attemptAnswers, _db.attempts},
    ).get();
    return pilihSoalAcak(
      pool: [
        for (final q in soal)
          SoalRingkas(id: q.id, subtes: Subtes.values.firstWhere((s) => s.kode == q.subtes), topik: q.topik),
      ],
      spek: spek,
      sudahDilihat: {for (final r in dilihat) r.read<String>('qid')},
      rng: acak,
    );
  }

  Future<MuatanUjian> muat(String attemptId) async {
    final a = await (_db.select(_db.attempts)..where((t) => t.id.equals(attemptId))).getSingle();
    final paket = await (_db.select(_db.packages)..where((t) => t.id.equals(a.packageId))).getSingle();
    final cfg = await (_db.select(_db.examConfigs)..where((t) => t.id.equals(a.configId))).getSingle();
    final ids = (jsonDecode(a.urutan) as List).cast<String>();

    final soal = await (_db.select(_db.questions)..where((t) => t.id.isIn(ids))).get();
    final opsi = await (_db.select(_db.questionOptions)
          ..where((t) => t.questionId.isIn(ids))
          ..orderBy([(t) => OrderingTerm.asc(t.label)]))
        .get();
    final jawaban = await (_db.select(_db.attemptAnswers)
          ..where((t) => t.attemptId.equals(attemptId)))
        .get();

    final soalMap = {for (final q in soal) q.id: q};
    final opsiMap = <String, List<OptionRow>>{};
    for (final o in opsi) {
      opsiMap.putIfAbsent(o.questionId, () => []).add(o);
    }

    return MuatanUjian(
      attempt: a,
      paket: paket,
      config: configDariRow(cfg),
      soal: [
        for (final id in ids)
          if (soalMap[id] != null) SoalUjian(soal: soalMap[id]!, opsi: opsiMap[id] ?? const []),
      ],
      jawaban: {for (final j in jawaban) j.questionId: j},
    );
  }

  /// Satu upsert kecil per perubahan; kolom `detik` tidak tersentuh.
  Future<void> simpanJawaban({
    required String attemptId,
    required String questionId,
    required String? label,
    required bool ragu,
  }) async {
    await _db.into(_db.attemptAnswers).insertOnConflictUpdate(AttemptAnswersCompanion(
          attemptId: Value(attemptId),
          questionId: Value(questionId),
          label: Value(label),
          ragu: Value(ragu),
          updatedAt: Value(_sekarang()),
        ));
  }

  /// Menambah waktu per soal dalam satu transaksi kecil.
  Future<void> tambahDetik(String attemptId, Map<String, int> tambahan, {required int terlihatMs}) async {
    await _db.transaction(() async {
      final sekarang = _sekarang();
      for (final e in tambahan.entries) {
        if (e.value <= 0) continue;
        await _db.customStatement(
          'INSERT INTO attempt_answers (attempt_id, question_id, detik, updated_at) '
          'VALUES (?, ?, ?, ?) '
          'ON CONFLICT(attempt_id, question_id) DO UPDATE SET detik = detik + excluded.detik',
          [attemptId, e.key, e.value, sekarang],
        );
      }
      await catatTerlihat(attemptId, terlihatMs);
    });
  }

  /// Menyimpan waktu terakhir yang terlihat (untuk JamAman). Tidak pernah mundur.
  Future<void> catatTerlihat(String attemptId, int ms) => _db.customStatement(
        'UPDATE attempts SET last_seen_at = MAX(last_seen_at, ?) WHERE id = ?',
        [ms, attemptId],
      );

  /// Menghitung skor di perangkat dan menutup sesi. Aman dipanggil dua kali:
  /// sesi yang sudah ditutup mengembalikan skor yang ada.
  Future<ScoreRow> kumpulkan(String attemptId, {bool otomatis = false}) {
    return _db.transaction(() async {
      final a = await (_db.select(_db.attempts)..where((t) => t.id.equals(attemptId))).getSingle();
      if (a.status != 'in_progress') {
        return (_db.select(_db.scores)..where((t) => t.attemptId.equals(attemptId))).getSingle();
      }

      final cfgRow = await (_db.select(_db.examConfigs)..where((t) => t.id.equals(a.configId))).getSingle();
      final config = configDariRow(cfgRow);
      final ids = (jsonDecode(a.urutan) as List).cast<String>();

      final soal = await (_db.select(_db.questions)..where((t) => t.id.isIn(ids))).get();
      final opsi = await (_db.select(_db.questionOptions)..where((t) => t.questionId.isIn(ids))).get();
      final jawabanRow = await (_db.select(_db.attemptAnswers)
            ..where((t) => t.attemptId.equals(attemptId)))
          .get();

      final subtesSoal = {for (final q in soal) q.id: Subtes.dariKode(q.subtes)};
      final kunci = <String, Map<String, int>>{};
      for (final o in opsi) {
        (kunci[o.questionId] ??= {})[o.label] = o.bobot;
      }

      final hasil = hitungSkor(
        jawaban: [
          for (final j in jawabanRow)
            Jawaban(questionId: j.questionId, label: j.label, ragu: j.ragu, detik: j.detik),
        ],
        kunci: kunci,
        subtesSoal: subtesSoal,
        c: config,
      );

      int jumlah(Subtes s) => subtesSoal.values.where((x) => x == s).length;
      final sekarang = _sekarang();
      final waktuKumpul = otomatis ? min(sekarang, a.expiresAt) : sekarang;

      final skor = ScoresCompanion.insert(
        attemptId: attemptId,
        twk: hasil.twk,
        tiu: hasil.tiu,
        tkp: hasil.tkp,
        total: hasil.total,
        lulusAmbang: hasil.lulusAmbang,
        benarTwk: hasil.benarTwk,
        benarTiu: hasil.benarTiu,
        kosong: hasil.kosong,
        jumlahTwk: jumlah(Subtes.twk),
        jumlahTiu: jumlah(Subtes.tiu),
        jumlahTkp: jumlah(Subtes.tkp),
        poinBenar: config.poinBenar,
        pgTwk: config.pgTwk,
        pgTiu: config.pgTiu,
        pgTkp: config.pgTkp,
        dihitungAt: sekarang,
      );
      await _db.into(_db.scores).insert(skor);
      await (_db.update(_db.attempts)..where((t) => t.id.equals(attemptId))).write(
        AttemptsCompanion(
          status: Value(otomatis ? 'auto_submitted' : 'submitted'),
          submittedAt: Value(waktuKumpul),
        ),
      );
      return (_db.select(_db.scores)..where((t) => t.attemptId.equals(attemptId))).getSingle();
    });
  }

  /// Dipanggil saat aplikasi dibuka: mengumpulkan sesi yang waktunya sudah
  /// lewat (pengganti job server auto_submit_expired, ADR-001).
  Future<int> kumpulkanKedaluwarsa(String userId) async {
    final aktif = await (_db.select(_db.attempts)
          ..where((t) => t.userId.equals(userId) & t.status.equals('in_progress')))
        .get();
    var n = 0;
    for (final a in aktif) {
      final sekarang = max(_sekarang(), a.lastSeenAt);
      if (sekarang >= a.expiresAt) {
        await kumpulkan(a.id, otomatis: true);
        n++;
      }
    }
    return n;
  }

  Future<HasilUjian> ambilHasil(String attemptId) async {
    final a = await (_db.select(_db.attempts)..where((t) => t.id.equals(attemptId))).getSingle();
    final p = await (_db.select(_db.packages)..where((t) => t.id.equals(a.packageId))).getSingle();
    final s = await (_db.select(_db.scores)..where((t) => t.attemptId.equals(attemptId))).getSingle();
    return (attempt: a, paket: p, skor: s);
  }
}
