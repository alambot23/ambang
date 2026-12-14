import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

class HasilPulih {
  const HasilPulih({required this.sesi, required this.dilewati});

  /// Sesi yang berhasil dipulihkan (baru).
  final int sesi;

  /// Sesi yang dilewati: sudah ada, atau paketnya/soalnya tidak ada di perangkat ini.
  final int dilewati;
}

/// Cadangan riwayat pengguna (usulan di ASSUMPTIONS: perlu saat ganti ponsel).
/// Isi: sesi, jawaban, skor, serta paket yang dipakai sesi itu. Bank soal tidak
/// ikut; pulihkan setelah bank soal di perangkat baru dimuat (seed/impor).
class CadanganRepository {
  CadanganRepository(this._db);

  final AppDatabase _db;

  static const format = 'ambang-cadangan';
  static const versi = 1;

  Future<String> ekspor(String userId) async {
    final sesi = await (_db.select(_db.attempts)..where((a) => a.userId.equals(userId))).get();
    final idSesi = sesi.map((a) => a.id).toList();
    final idPaket = {for (final a in sesi) a.packageId}.toList();

    final jawaban = idSesi.isEmpty
        ? <AnswerRow>[]
        : await (_db.select(_db.attemptAnswers)..where((t) => t.attemptId.isIn(idSesi))).get();
    final skor = idSesi.isEmpty
        ? <ScoreRow>[]
        : await (_db.select(_db.scores)..where((t) => t.attemptId.isIn(idSesi))).get();
    final paket = idPaket.isEmpty
        ? <PackageRow>[]
        : await (_db.select(_db.packages)..where((t) => t.id.isIn(idPaket))).get();
    final isiPaket = idPaket.isEmpty
        ? <PackageQuestionRow>[]
        : await (_db.select(_db.packageQuestions)..where((t) => t.packageId.isIn(idPaket))).get();

    return jsonEncode({
      'format': format,
      'versi': versi,
      'attempts': [for (final r in sesi) r.toJson()],
      'answers': [for (final r in jawaban) r.toJson()],
      'scores': [for (final r in skor) r.toJson()],
      'packages': [for (final r in paket) r.toJson()],
      'package_questions': [for (final r in isiPaket) r.toJson()],
    });
  }

  /// Memulihkan cadangan untuk [userId] (uid pada berkas diabaikan, sehingga
  /// cadangan bisa dipindah ke akun lain). Tidak menimpa data yang sudah ada.
  /// Melempar [FormatException] bila berkas bukan cadangan Ambang.
  Future<HasilPulih> pulihkan(String userId, String teks) async {
    final Object? data;
    try {
      data = jsonDecode(teks);
    } on FormatException {
      throw const FormatException('Berkas bukan JSON');
    }
    if (data is! Map || data['format'] != format) {
      throw const FormatException('Berkas bukan cadangan Ambang');
    }
    final isi = data; // Map hasil promosi tipe; closure di bawah tidak mewarisi promosi
    if ((isi['versi'] as int? ?? 0) > versi) {
      throw const FormatException('Cadangan dibuat oleh versi aplikasi yang lebih baru');
    }
    List<Map<String, dynamic>> daftar(String k) =>
        [for (final e in (isi[k] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];

    var sesiBaru = 0;
    var lewat = 0;
    await _db.transaction(() async {
      final config = {for (final c in await _db.select(_db.examConfigs).get()) c.id};
      final soalAda = {for (final q in await _db.select(_db.questions).get()) q.id};
      final paketAda = {for (final p in await _db.select(_db.packages).get()) p.id};

      for (final j in daftar('packages')) {
        final p = PackageRow.fromJson(j);
        if (paketAda.contains(p.id) || !config.contains(p.configId)) continue;
        await _db.into(_db.packages).insert(p);
        paketAda.add(p.id);
        for (final pq in daftar('package_questions')) {
          final r = PackageQuestionRow.fromJson(pq);
          if (r.packageId == p.id && soalAda.contains(r.questionId)) {
            await _db.into(_db.packageQuestions).insertOnConflictUpdate(r);
          }
        }
      }

      final skorPer = {
        for (final j in daftar('scores')) j['attemptId'] as String: ScoreRow.fromJson(j),
      };
      final jawabPer = <String, List<AnswerRow>>{};
      for (final j in daftar('answers')) {
        final r = AnswerRow.fromJson(j);
        (jawabPer[r.attemptId] ??= []).add(r);
      }

      final sudah = {for (final a in await _db.select(_db.attempts).get()) a.id};
      for (final j in daftar('attempts')) {
        final a = AttemptRow.fromJson(j).copyWith(userId: userId);
        // Hanya sesi selesai yang punya skor; sesi berjalan tidak dipindahkan.
        if (sudah.contains(a.id) || !paketAda.contains(a.packageId) || !config.contains(a.configId) || !skorPer.containsKey(a.id)) {
          lewat++;
          continue;
        }
        await _db.into(_db.attempts).insert(a);
        for (final r in jawabPer[a.id] ?? const <AnswerRow>[]) {
          if (soalAda.contains(r.questionId)) {
            await _db.into(_db.attemptAnswers).insertOnConflictUpdate(r);
          }
        }
        await _db.into(_db.scores).insertOnConflictUpdate(skorPer[a.id]!);
        sesiBaru++;
      }
    });
    return HasilPulih(sesi: sesiBaru, dilewati: lewat);
  }
}
