import 'dart:convert';

import 'package:ambang_core/ambang_core.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';

import '../../features/admin/bank_soal_repository.dart';
import '../config/app_config.dart';
import 'app_database.dart';
import 'mapper.dart';

/// Memuat aset ke database lokal. Dilewati bila isi aset tidak berubah sejak
/// pemuatan terakhir (hash tersimpan), sehingga start-up berikutnya hanya satu
/// query kecil.
class SeedService {
  SeedService(this._db, this._bank);

  final AppDatabase _db;
  final BankSoalRepository _bank;

  static const _kunciHash = 'seed_hash';

  /// Mengembalikan true bila ada yang dimuat.
  Future<bool> pastikanSeed(AssetBundle bundle, {bool paksa = false}) async {
    final soalTeks = await bundle.loadString('assets/soal_seed.json');
    final configTeks = await bundle.loadString('assets/exam_config.json');
    final hash = _fnv1a('$configTeks\u0000$soalTeks').toString();

    if (!paksa) {
      final lama = await (_db.select(_db.appMeta)..where((m) => m.kunci.equals(_kunciHash)))
          .getSingleOrNull();
      if (lama?.nilai == hash) return false;
    }

    final configs = (jsonDecode(configTeks) as List)
        .cast<Map<String, dynamic>>()
        .map(ExamConfig.fromJson)
        .toList();
    await _db.batch((b) {
      b.insertAllOnConflictUpdate(_db.examConfigs, [
        for (final c in configs)
          ExamConfigsCompanion.insert(
            id: c.id,
            nama: c.nama,
            durasiMenit: c.durasiMenit,
            jumlahTwk: c.jumlahTwk,
            jumlahTiu: c.jumlahTiu,
            jumlahTkp: c.jumlahTkp,
            poinBenar: c.poinBenar,
            pgTwk: c.pgTwk,
            pgTiu: c.pgTiu,
            pgTkp: c.pgTkp,
            toleransiDetik: Value(c.toleransiSimpanDetik),
            sumber: Value(c.sumber),
            berlakuTahun: Value(c.berlakuTahun),
          ),
      ]);
    });

    final hasil = await _bank.imporJson(
      soalTeks,
      asal: 'seed',
      statusPaksa: AppConfig.terbitkanSeed ? 'published' : null,
    );
    if (!hasil.berhasil) {
      throw StateError('Seed soal tidak valid:\n${hasil.kesalahan.join('\n')}');
    }

    await _pastikanPaketAcak();
    await _db.into(_db.appMeta).insertOnConflictUpdate(
          AppMetaCompanion.insert(kunci: _kunciHash, nilai: hash),
        );
    return true;
  }

  /// Paket acak bawaan. Isinya dipilih saat sesi dimulai (lihat UjianRepository),
  /// jadi tidak ada baris package_questions. Paket lama "paket_mini" diarsipkan.
  Future<void> _pastikanPaketAcak() async {
    final cfg = (await (_db.select(_db.examConfigs)..where((c) => c.id.equals('skd_cpns_2026_umum')))
            .getSingleOrNull());
    if (cfg == null) return;
    final dasar = ExamConfig(
      id: cfg.id,
      nama: cfg.nama,
      durasiMenit: cfg.durasiMenit,
      jumlahTwk: cfg.jumlahTwk,
      jumlahTiu: cfg.jumlahTiu,
      jumlahTkp: cfg.jumlahTkp,
      poinBenar: cfg.poinBenar,
      pgTwk: cfg.pgTwk,
      pgTiu: cfg.pgTiu,
      pgTkp: cfg.pgTkp,
    );
    var i = 0;
    for (final e in kPaketAcak.entries) {
      i++;
      await _db.into(_db.packages).insert(
            PackagesCompanion.insert(
              id: e.key,
              judul: e.value.judul,
              jenis: e.value.jenis,
              configId: cfg.id,
              durasiMenit: Value(e.value.jenis == 'simulasi_penuh'
                  ? null
                  : durasiProporsional(dasar, e.value.total)),
              status: Value(e.value.katalog ? 'published' : 'tersembunyi'),
              createdAt: i,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    await (_db.update(_db.packages)..where((p) => p.id.equals('paket_mini')))
        .write(const PackagesCompanion(status: Value('archived')));
  }

  static int _fnv1a(String s) {
    var h = 0x811c9dc5;
    for (final c in s.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return h;
  }
}
