import 'dart:convert';

import 'package:ambang_core/ambang_core.dart';
import 'package:drift/drift.dart';

import '../../core/db/app_database.dart';

/// Pengaturan pengingat harian: aktif atau tidak, dan jam tampilnya.
class PengaturanPengingat {
  const PengaturanPengingat({this.aktif = true, this.jam = 19, this.menit = 0});

  final bool aktif;
  final int jam;
  final int menit;

  PengaturanPengingat salin({bool? aktif, int? jam, int? menit}) =>
      PengaturanPengingat(aktif: aktif ?? this.aktif, jam: jam ?? this.jam, menit: menit ?? this.menit);
}

class ProfilPengguna {
  const ProfilPengguna({
    this.nama = '',
    this.formasi = '',
    this.tanggalUjian,
    this.targetHarian = 10,
  });

  final String nama;
  final String formasi;
  final DateTime? tanggalUjian;

  /// Target jumlah soal yang dijawab per hari.
  final int targetHarian;
}

class SoalHarian {
  const SoalHarian({required this.soal, required this.opsi, this.labelDijawab});

  final QuestionRow soal;
  final List<OptionRow> opsi;
  final String? labelDijawab;

  String get kunci => (opsi.toList()..sort((a, b) => b.bobot.compareTo(a.bobot))).first.label;
}

class RingkasanKebiasaan {
  const RingkasanKebiasaan({
    required this.profil,
    required this.hariMenuju,
    required this.streak,
    required this.soalHariIni,
    required this.soalHarian,
    required this.hariAktif,
    required this.terpanjang,
  });

  final ProfilPengguna profil;
  final int? hariMenuju;
  final int streak;

  /// Soal yang dijawab hari ini (sesi ujian + soal harian).
  final int soalHariIni;
  final SoalHarian? soalHarian;

  /// Kunci hari aktif (400 hari terakhir).
  final Set<String> hariAktif;
  final int terpanjang;

  /// Hari ini sudah menjaga api (menjawab minimal satu soal).
  bool get apiMenyala => soalHariIni > 0;

  bool get targetTercapai => soalHariIni >= profil.targetHarian;
}

/// Profil, target, streak, dan soal harian. Disimpan di `app_meta` per uid
/// (tanpa tabel baru). Aktivitas dihitung dari jawaban yang sudah tercatat.
class KebiasaanRepository {
  KebiasaanRepository(this._db, {DateTime Function()? sekarang})
      : _sekarang = sekarang ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _sekarang;

  static const targetMin = 1;
  static const targetMaks = 200;

  String _k(String uid, String nama) => 'u.$uid.$nama';

  Future<String?> _baca(String kunci) async {
    final r = await (_db.select(_db.appMeta)..where((m) => m.kunci.equals(kunci))).getSingleOrNull();
    return r?.nilai;
  }

  Future<void> _tulis(String kunci, String nilai) => _db
      .into(_db.appMeta)
      .insertOnConflictUpdate(AppMetaCompanion.insert(kunci: kunci, nilai: nilai));

  Future<PengaturanPengingat> pengingat(String uid) async {
    final v = await _baca('u.$uid.pengingat');
    final b = v?.split('|');
    if (b == null || b.length != 3) return const PengaturanPengingat();
    final jam = int.tryParse(b[1]);
    final menit = int.tryParse(b[2]);
    if (jam == null || menit == null || jam < 0 || jam > 23 || menit < 0 || menit > 59) {
      return const PengaturanPengingat();
    }
    return PengaturanPengingat(aktif: b[0] == '1', jam: jam, menit: menit);
  }

  Future<void> simpanPengingat(String uid, PengaturanPengingat p) =>
      _tulis('u.$uid.pengingat', '${p.aktif ? 1 : 0}|${p.jam}|${p.menit}');

  Future<ProfilPengguna> profil(String uid) async => ProfilPengguna(
        nama: await _baca(_k(uid, 'nama')) ?? '',
        formasi: await _baca(_k(uid, 'formasi')) ?? '',
        tanggalUjian: urai(await _baca(_k(uid, 'tanggal_ujian'))),
        targetHarian: (int.tryParse(await _baca(_k(uid, 'target')) ?? '') ?? 10)
            .clamp(targetMin, targetMaks),
      );

  Future<void> simpanProfil(String uid, ProfilPengguna p) async {
    await _db.transaction(() async {
      await _tulis(_k(uid, 'nama'), p.nama.trim());
      await _tulis(_k(uid, 'formasi'), p.formasi.trim());
      await _tulis(
        _k(uid, 'tanggal_ujian'),
        p.tanggalUjian == null ? '' : kunciHari(p.tanggalUjian!),
      );
      await _tulis(_k(uid, 'target'), p.targetHarian.clamp(targetMin, targetMaks).toString());
    });
  }

  /// Kunci hari-hari ketika pengguna menjawab minimal satu soal.
  Future<Set<String>> _hariAktif(String uid, {DateTime? sejak}) async {
    final batas = sejak?.millisecondsSinceEpoch ?? 0;
    final baris = await _db.customSelect(
      'SELECT a.updated_at AS t FROM attempt_answers a '
      'JOIN attempts s ON s.id = a.attempt_id '
      'WHERE s.user_id = ?1 AND a.label IS NOT NULL AND a.updated_at >= ?2',
      variables: [Variable.withString(uid), Variable.withInt(batas)],
      readsFrom: {_db.attemptAnswers, _db.attempts},
    ).get();
    final hari = {
      for (final r in baris) kunciHari(DateTime.fromMillisecondsSinceEpoch(r.read<int>('t'))),
    };
    final harian = await (_db.select(_db.appMeta)
          ..where((m) => m.kunci.like('h.$uid.%')))
        .get();
    for (final h in harian) {
      hari.add(h.kunci.substring('h.$uid.'.length));
    }
    return hari;
  }

  Future<int> _jawabHariIni(String uid, DateTime sekarang) async {
    final awal = DateTime(sekarang.year, sekarang.month, sekarang.day).millisecondsSinceEpoch;
    final baris = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM attempt_answers a '
      'JOIN attempts s ON s.id = a.attempt_id '
      'WHERE s.user_id = ?1 AND a.label IS NOT NULL AND a.updated_at >= ?2',
      variables: [Variable.withString(uid), Variable.withInt(awal)],
      readsFrom: {_db.attemptAnswers, _db.attempts},
    ).getSingle();
    final harian = await _baca('h.$uid.${kunciHari(sekarang)}');
    return baris.read<int>('n') + (harian == null ? 0 : 1);
  }

  Future<RingkasanKebiasaan> ringkasan(String uid) async {
    final sekarang = _sekarang();
    final p = await profil(uid);
    // Streak dibatasi 400 hari terakhir agar query tetap ringan.
    final aktif = await _hariAktif(uid, sejak: sekarang.subtract(const Duration(days: 400)));
    return RingkasanKebiasaan(
      profil: p,
      hariMenuju: hariMenuju(p.tanggalUjian, sekarang),
      streak: hitungStreak(aktif, sekarang),
      soalHariIni: await _jawabHariIni(uid, sekarang),
      soalHarian: await soalHarian(uid),
      hariAktif: aktif,
      terpanjang: streakTerpanjang(aktif),
    );
  }

  /// Soal harian hari ini; null bila belum ada soal terbit.
  Future<SoalHarian?> soalHarian(String uid) async {
    final sekarang = _sekarang();
    final terbit = await (_db.selectOnly(_db.questions)
          ..addColumns([_db.questions.id])
          ..where(_db.questions.status.equals('published')))
        .map((r) => r.read(_db.questions.id)!)
        .get();
    final id = pilihSoalHarian(terbit, sekarang, uid);
    if (id == null) return null;
    final soal = await (_db.select(_db.questions)..where((q) => q.id.equals(id))).getSingle();
    final opsi = await (_db.select(_db.questionOptions)
          ..where((o) => o.questionId.equals(id))
          ..orderBy([(o) => OrderingTerm.asc(o.label)]))
        .get();
    final tersimpan = await _baca('h.$uid.${kunciHari(sekarang)}');
    String? label;
    if (tersimpan != null) {
      final j = jsonDecode(tersimpan) as Map<String, dynamic>;
      if (j['id'] == id) label = j['label'] as String?;
    }
    return SoalHarian(soal: soal, opsi: opsi, labelDijawab: label);
  }

  /// Menyimpan jawaban soal harian. Hanya jawaban pertama hari itu yang
  /// dihitung (soal harian bukan ujian, tetapi tidak bisa diulang untuk mengejar skor).
  Future<bool> jawabHarian(String uid, String label) async {
    final s = await soalHarian(uid);
    if (s == null || s.labelDijawab != null) return false;
    if (!s.opsi.any((o) => o.label == label)) throw ArgumentError.value(label, 'label');
    await _tulis(
      'h.$uid.${kunciHari(_sekarang())}',
      jsonEncode({'id': s.soal.id, 'label': label}),
    );
    return true;
  }
}
