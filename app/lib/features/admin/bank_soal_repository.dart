import 'dart:convert';
import 'dart:math';

import 'package:ambang_core/ambang_core.dart';
import 'package:drift/drift.dart';

import '../../core/config/app_config.dart';
import '../../core/db/app_database.dart';
import '../../core/db/mapper.dart';

class HasilImpor {
  const HasilImpor({required this.jumlah, required this.kesalahan});

  final int jumlah;

  /// Satu pesan per baris bermasalah. Kosong = berhasil.
  final List<String> kesalahan;

  bool get berhasil => kesalahan.isEmpty && jumlah > 0;
}

/// Bank soal lokal: impor (seeder admin), daftar, status, dan perakit paket.
class BankSoalRepository {
  BankSoalRepository(this._db, {int Function()? sekarang})
      : _sekarang = sekarang ?? sekarangMs;

  final AppDatabase _db;
  final int Function() _sekarang;

  static const _statusSeed = {'draft', 'review', 'published'};
  static const _statusImpor = {'draft', 'review'};

  /// Impor atomik (semua atau tidak sama sekali), aturan sama dengan PRD 12.2.
  /// Menerima CSV (lihat csvKeSoal), array JSON, objek `{"soal": [...]}`, atau satu objek soal.
  /// Soal dengan id yang sudah ada diperbarui dan `versi` naik.
  Future<HasilImpor> imporJson(
    String teks, {
    required String asal,
    String? statusPaksa,
  }) async {
    final Object? data;
    final awal = teks.trimLeft().replaceFirst('\uFEFF', '');
    if (awal.startsWith('[') || awal.startsWith('{')) {
      try {
        data = jsonDecode(awal);
      } on FormatException catch (e) {
        return HasilImpor(jumlah: 0, kesalahan: ['JSON tidak valid: ${e.message}']);
      }
    } else {
      // Selain JSON dianggap CSV (T-203).
      final csv = csvKeSoal(awal);
      if (csv.kesalahan.isNotEmpty) return HasilImpor(jumlah: 0, kesalahan: csv.kesalahan);
      data = csv.soal;
    }

    final List<dynamic> daftar = switch (data) {
      List l => l,
      Map m when m['soal'] is List => m['soal'] as List,
      Map m => [m],
      _ => const [],
    };
    if (daftar.isEmpty) {
      return const HasilImpor(jumlah: 0, kesalahan: ['Berkas tidak berisi soal']);
    }

    final kesalahan = <String>[];
    final ids = <String>{};
    final valid = <Map<String, dynamic>>[];
    for (var i = 0; i < daftar.length; i++) {
      final s = daftar[i];
      if (s is! Map) {
        kesalahan.add('baris ${i + 1}: bukan objek soal');
        continue;
      }
      final soal = Map<String, dynamic>.from(s);
      final err = validasiSoal(
        soal,
        statusDiizinkan: asal == 'seed' ? _statusSeed : _statusImpor,
      );
      final id = soal['id'];
      if (id is String && !ids.add(id)) err.add('id ganda dalam berkas impor');
      if (err.isEmpty) {
        valid.add(soal);
      } else {
        kesalahan.add('baris ${i + 1} (${id ?? '?'}): ${err.join('; ')}');
      }
    }
    if (kesalahan.isNotEmpty) return HasilImpor(jumlah: 0, kesalahan: kesalahan);

    await _db.transaction(() async {
      for (var mulai = 0; mulai < valid.length; mulai += AppConfig.ukuranBatchImpor) {
        final potong = valid.sublist(
          mulai,
          min(mulai + AppConfig.ukuranBatchImpor, valid.length),
        );
        await _simpanPotongan(potong, asal: asal, statusPaksa: statusPaksa);
      }
    });
    return HasilImpor(jumlah: valid.length, kesalahan: const []);
  }

  Future<void> _simpanPotongan(
    List<Map<String, dynamic>> potong, {
    required String asal,
    String? statusPaksa,
  }) async {
    final idPotong = [for (final s in potong) s['id'] as String];
    final lama = await (_db.select(_db.questions)..where((q) => q.id.isIn(idPotong))).get();
    final versiLama = {for (final q in lama) q.id: q.versi};
    final sekarang = _sekarang();

    final soalBaru = [
      for (final s in potong)
        QuestionsCompanion.insert(
          id: s['id'] as String,
          subtes: s['subtes'] as String,
          topik: s['topik'] as String,
          level: s['level'] as String,
          stem: s['stem'] as String,
          penjelasan: s['penjelasan'] as String,
          updatedAt: sekarang,
          stemMedia: Value(s['stem_media'] as String?),
          sumber: Value((s['sumber'] as String?) ?? 'original'),
          status: Value(statusPaksa ?? (s['status'] as String?) ?? 'draft'),
          versi: Value((versiLama[s['id']] ?? 0) + 1),
          asal: Value(asal),
        ),
    ];
    final opsiBaru = [
      for (final s in potong)
        for (final o in (s['options'] as List).cast<Map>())
          QuestionOptionsCompanion.insert(
            questionId: s['id'] as String,
            label: o['label'] as String,
            teks: o['teks'] as String,
            bobot: o['bobot'] as int,
            media: Value(o['media'] as String?),
          ),
    ];

    await _db.batch((b) {
      b.insertAllOnConflictUpdate(_db.questions, soalBaru);
      b.deleteWhere(_db.questionOptions, (t) => t.questionId.isIn(idPotong));
      b.insertAll(_db.questionOptions, opsiBaru);
    });
  }

  // ---- Bacaan untuk layar admin ----

  Stream<List<QuestionRow>> pantau({String? subtes}) {
    final q = _db.select(_db.questions)
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    if (subtes != null) q.where((t) => t.subtes.equals(subtes));
    return q.watch();
  }

  Future<List<OptionRow>> opsiSoal(String idSoal) =>
      (_db.select(_db.questionOptions)
            ..where((t) => t.questionId.equals(idSoal))
            ..orderBy([(t) => OrderingTerm.asc(t.label)]))
          .get();

  Future<void> ubahStatus(String idSoal, String status) =>
      (_db.update(_db.questions)..where((t) => t.id.equals(idSoal))).write(
        QuestionsCompanion(status: Value(status), updatedAt: Value(_sekarang())),
      );

  Future<List<SoalRingkas>> poolTerbit() async {
    final baris = await (_db.select(_db.questions)
          ..where((t) => t.status.equals('published')))
        .get();
    return [
      for (final q in baris)
        SoalRingkas(id: q.id, subtes: Subtes.dariKode(q.subtes), topik: q.topik),
    ];
  }

  Future<List<ConfigRow>> daftarConfig() => _db.select(_db.examConfigs).get();

  // ---- Perakit paket ----

  /// Merakit dan menyimpan paket dari soal berstatus terbit.
  /// [jenis]: 'simulasi_penuh' | 'per_subtes' | 'per_topik'.
  Future<HasilRakit> rakitPaket({
    required String judul,
    required String jenis,
    required ExamConfig config,
    Subtes? subtes,
    String? topik,
    int? maks,
    Random? rng,
  }) async {
    final acak = rng ?? Random();
    final pool = await poolTerbit();

    final HasilRakit hasil;
    switch (jenis) {
      case 'simulasi_penuh':
        hasil = rakitSimulasiPenuh(pool: pool, config: config, rng: acak);
      case 'per_subtes':
      case 'per_topik':
        final ids = rakitFilter(
          pool: pool,
          cocok: jenis == 'per_subtes'
              ? (p) => p.subtes == subtes
              : (p) => p.topik == topik,
          maks: maks,
          rng: acak,
        );
        final subtesGagal = subtes ??
            Subtes.dariKode(kDaftarTopik[topik] ?? 'TWK');
        hasil = ids.isEmpty
            ? RakitGagal(subtes: subtesGagal, butuh: 1, tersedia: 0)
            : RakitBerhasil(ids);
      default:
        throw ArgumentError.value(jenis, 'jenis');
    }

    if (hasil case RakitBerhasil(idSoal: final idSoalTerpilih)) {
      final id = idBaru('pkt');
      final n = idSoalTerpilih.length;
      await _db.transaction(() async {
        await _db.into(_db.packages).insert(PackagesCompanion.insert(
              id: id,
              judul: judul,
              jenis: jenis,
              configId: config.id,
              createdAt: _sekarang(),
              durasiMenit: Value(
                jenis == 'simulasi_penuh' ? null : durasiProporsional(config, n),
              ),
            ));
        await _db.batch((b) {
          b.insertAll(_db.packageQuestions, [
            for (var i = 0; i < n; i++)
              PackageQuestionsCompanion.insert(
                packageId: id,
                questionId: idSoalTerpilih[i],
                urutan: i + 1,
              ),
          ]);
        });
      });
    }
    return hasil;
  }

  // ---- Latihan topik (T-303) ----

  static const maksSoalLatihan = 15;

  /// Id paket latihan untuk satu topik. Status 'latihan' menjaga paket ini
  /// tidak muncul di katalog, tetapi sesinya tetap tercatat di riwayat.
  static String idPaketLatihan(String topik) => 'latihan.$topik';

  /// Menyiapkan (atau menyusun ulang) paket latihan untuk [topik] dan
  /// mengembalikan id-nya; null bila tidak ada soal terbit untuk topik itu.
  /// Paket disusun ulang tiap dipanggil agar soalnya bervariasi, kecuali
  /// pengguna masih punya sesi berjalan pada paket itu.
  Future<String?> siapkanLatihanTopik({
    required String userId,
    required String topik,
    required ExamConfig config,
    Random? rng,
  }) async {
    final id = idPaketLatihan(topik);
    final aktif = await (_db.select(_db.attempts)
          ..where((a) =>
              a.userId.equals(userId) &
              a.packageId.equals(id) &
              a.status.equals('in_progress')))
        .getSingleOrNull();
    if (aktif != null) return id;

    final ids = rakitFilter(
      pool: await poolTerbit(),
      cocok: (p) => p.topik == topik,
      maks: maksSoalLatihan,
      rng: rng ?? Random(),
    );
    if (ids.isEmpty) return null;

    await _db.transaction(() async {
      await _db.into(_db.packages).insertOnConflictUpdate(PackagesCompanion.insert(
            id: id,
            judul: 'Latihan: ${namaTopik(topik)}',
            jenis: 'per_topik',
            configId: config.id,
            createdAt: _sekarang(),
            durasiMenit: Value(durasiProporsional(config, ids.length)),
            status: const Value('latihan'),
          ));
      await (_db.delete(_db.packageQuestions)..where((t) => t.packageId.equals(id))).go();
      await _db.batch((b) {
        b.insertAll(_db.packageQuestions, [
          for (var i = 0; i < ids.length; i++)
            PackageQuestionsCompanion.insert(
              packageId: id,
              questionId: ids[i],
              urutan: i + 1,
            ),
        ]);
      });
    });
    return id;
  }

  // ---- Editor per butir (T-202) ----

  static const _statusEditor = {'draft', 'review', 'published', 'retired'};

  Future<({QuestionRow soal, List<OptionRow> opsi})?> ambilSoal(String id) async {
    final q = await (_db.select(_db.questions)..where((t) => t.id.equals(id))).getSingleOrNull();
    if (q == null) return null;
    return (soal: q, opsi: await opsiSoal(id));
  }

  /// Id berikutnya untuk subtes, mis. 'twk-0025' (nomor tertinggi + 1).
  Future<String> idBerikutnya(Subtes subtes) async {
    final awalan = '${subtes.kode.toLowerCase()}-';
    final baris = await (_db.select(_db.questions)..where((t) => t.id.like('$awalan%'))).get();
    var maks = 0;
    for (final q in baris) {
      final n = int.tryParse(q.id.substring(awalan.length)) ?? 0;
      if (n > maks) maks = n;
    }
    return '$awalan${(maks + 1).toString().padLeft(4, '0')}';
  }

  /// Menyimpan satu soal dari editor dengan validasi yang sama seperti impor.
  /// Mengembalikan daftar kesalahan; kosong = tersimpan. Menyimpan soal yang
  /// sudah ada menaikkan `versi`.
  Future<List<String>> simpanSoal(Map<String, dynamic> soal) async {
    final err = validasiSoal(soal, statusDiizinkan: _statusEditor);
    if (err.isNotEmpty) return err;
    await _db.transaction(() => _simpanPotongan([soal], asal: 'admin'));
    return const [];
  }
}
