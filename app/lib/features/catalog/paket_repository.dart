import 'package:ambang_core/ambang_core.dart';
import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

class PaketItem {
  const PaketItem({
    required this.paket,
    required this.config,
    required this.jumlahSoal,
    required this.aktif,
    required this.skorTerakhir,
    required this.jumlahSelesai,
  });

  final PackageRow paket;
  final ConfigRow config;
  final int jumlahSoal;

  /// Sesi berjalan milik pengguna pada paket ini (F-301: paling banyak satu).
  final AttemptRow? aktif;
  final ScoreRow? skorTerakhir;
  final int jumlahSelesai;

  int get durasiMenit => paket.durasiMenit ?? config.durasiMenit;
}

typedef RiwayatItem = ({AttemptRow attempt, ScoreRow skor, PackageRow paket});

class PaketRepository {
  PaketRepository(this._db);

  final AppDatabase _db;

  Future<List<PaketItem>> daftar(String userId) async {
    final paket = await (_db.select(_db.packages)
          ..where((p) => p.status.equals('published'))
          ..orderBy([
            (p) => OrderingTerm.asc(p.createdAt),
            (p) => OrderingTerm.asc(p.id),
          ]))
        .get();
    if (paket.isEmpty) return const [];

    final config = {
      for (final c in await _db.select(_db.examConfigs).get()) c.id: c,
    };

    final hitung = await _db.customSelect(
      'SELECT package_id, COUNT(*) AS n FROM package_questions GROUP BY package_id',
      readsFrom: {_db.packageQuestions},
    ).get();
    final jumlah = {
      for (final r in hitung) r.read<String>('package_id'): r.read<int>('n'),
    };

    final aktif = {
      for (final a in await (_db.select(_db.attempts)
            ..where((t) => t.userId.equals(userId) & t.status.equals('in_progress')))
          .get())
        a.packageId: a,
    };

    final riwayatSemua = await riwayat(userId);
    final skorTerakhir = <String, ScoreRow>{};
    final selesai = <String, int>{};
    for (final r in riwayatSemua) {
      // riwayat urut terbaru dulu, jadi yang pertama adalah skor terakhir.
      skorTerakhir.putIfAbsent(r.paket.id, () => r.skor);
      selesai.update(r.paket.id, (n) => n + 1, ifAbsent: () => 1);
    }

    return [
      for (final p in paket)
        if (config[p.configId] != null)
          PaketItem(
            paket: p,
            config: config[p.configId]!,
            jumlahSoal: kPaketAcak[p.id]?.total ?? jumlah[p.id] ?? 0,
            aktif: aktif[p.id],
            skorTerakhir: skorTerakhir[p.id],
            jumlahSelesai: selesai[p.id] ?? 0,
          ),
    ];
  }

  Future<PaketItem?> ambil(String paketId, String userId) async {
    final semua = await daftar(userId);
    for (final p in semua) {
      if (p.paket.id == paketId) return p;
    }
    return null;
  }

  /// Sesi yang sudah dikumpulkan, terbaru dulu.
  Future<List<RiwayatItem>> riwayat(String userId, {String? paketId}) async {
    final kondisi = _db.attempts.userId.equals(userId) &
        (paketId == null
            ? Constant(true)
            : _db.attempts.packageId.equals(paketId));

    final q = _db.select(_db.scores).join([
      innerJoin(_db.attempts, _db.attempts.id.equalsExp(_db.scores.attemptId)),
      innerJoin(_db.packages, _db.packages.id.equalsExp(_db.attempts.packageId)),
    ])
      ..where(kondisi)
      ..orderBy([OrderingTerm.desc(_db.attempts.startedAt)]);

    final baris = await q.get();
    return [
      for (final r in baris)
        (
          attempt: r.readTable(_db.attempts),
          skor: r.readTable(_db.scores),
          paket: r.readTable(_db.packages),
        ),
    ];
  }
}
