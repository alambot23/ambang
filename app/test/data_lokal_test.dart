// Menguji lapisan data lokal pada SQLite memori: seed, sesi, skoring,
// kedaluwarsa, impor admin, dan perakit paket.
//
// Butuh pustaka sqlite3 sistem di mesin pengembangan (Linux/macOS biasanya ada;
// Windows: letakkan sqlite3.dll di PATH atau jalankan test lewat CI).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ambang/core/db/app_database.dart';
import 'package:ambang/core/db/mapper.dart';
import 'package:ambang/core/db/seed_service.dart';
import 'package:ambang/features/admin/bank_soal_repository.dart';
import 'package:ambang/features/backup/cadangan_repository.dart';
import 'package:ambang/features/catalog/paket_repository.dart';
import 'package:ambang/features/admin/laporan_repository.dart';
import 'package:ambang/features/exam/ujian_repository.dart';
import 'package:ambang/features/habit/kebiasaan_repository.dart';
import 'package:ambang/features/stats/statistik_repository.dart';
import 'package:ambang_core/ambang_core.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Soal contoh kecil (24 butir) agar hitungan di tes ini tetap tetap; aset asli
/// berisi ratusan soal. Aturan ujian tetap dibaca dari aset asli.
class _BundleUji extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    if (key == 'assets/soal_seed.json') {
      return File('test/fixtures/soal_seed_mini.json').readAsString();
    }
    return rootBundle.loadString(key, cache: cache);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late BankSoalRepository bank;
  late UjianRepository ujian;
  late PaketRepository paket;
  var jam = DateTime(2026, 12, 7, 10).millisecondsSinceEpoch;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    bank = BankSoalRepository(db, sekarang: () => jam);
    ujian = UjianRepository(db, sekarang: () => jam);
    paket = PaketRepository(db);
    jam = DateTime(2026, 12, 7, 10).millisecondsSinceEpoch;
    await SeedService(db, bank).pastikanSeed(_BundleUji());
    await buatPaketMini();
  });

  tearDown(() => db.close());

  /// Paket tetap berisi seluruh 24 soal contoh (dulu dibuat oleh seed).
  Future<void> buatPaketMini() async {
    final soal = await (db.select(db.questions)..where((q) => q.status.equals('published'))).get();
    const urut = {'TWK': 0, 'TIU': 1, 'TKP': 2};
    soal.sort((a, b) {
      final s = urut[a.subtes]!.compareTo(urut[b.subtes]!);
      return s != 0 ? s : a.id.compareTo(b.id);
    });
    await db.into(db.packages).insert(PackagesCompanion.insert(
          id: 'paket_mini',
          judul: 'Latihan mini',
          jenis: 'simulasi_penuh',
          configId: 'latihan_mini',
          createdAt: 0,
        ));
    await db.batch((b) => b.insertAll(db.packageQuestions, [
          for (var i = 0; i < soal.length; i++)
            PackageQuestionsCompanion.insert(packageId: 'paket_mini', questionId: soal[i].id, urutan: i + 1),
        ]));
  }

  /// Memilih opsi dengan bobot tertentu untuk satu soal.
  Future<String> labelDenganBobot(String idSoal, int bobot) async {
    final o = await (db.select(db.questionOptions)
          ..where((t) => t.questionId.equals(idSoal) & t.bobot.equals(bobot)))
        .get();
    return o.first.label;
  }

  group('seed', () {
    test('memuat 24 soal terbit, 2 profil aturan, dan paket mini', () async {
      expect(await (db.select(db.questions)).get(), hasLength(24));
      expect(
        (await (db.select(db.questions)..where((q) => q.status.equals('published'))).get()).length,
        24,
      );
      expect(await db.select(db.questionOptions).get(), hasLength(120));
      expect(await db.select(db.examConfigs).get(), hasLength(2));
      final p = await paket.daftar('u1');
      expect(p.map((x) => x.paket.id), containsAll(['paket_mini', 'acak.simulasi', 'acak.twk', 'acak.tiu', 'acak.tkp']));
      expect(p.any((x) => x.paket.id == 'acak.cepat'), isFalse); // tersembunyi
      expect(p.firstWhere((x) => x.paket.id == 'paket_mini').jumlahSoal, 24);
      expect(p.firstWhere((x) => x.paket.id == 'acak.simulasi').jumlahSoal, 110);
    });

    test('seed kedua dilewati karena hash sama; paksa memuat ulang dan menaikkan versi', () async {
      final seed = SeedService(db, bank);
      expect(await seed.pastikanSeed(rootBundle), isFalse);
      expect(await seed.pastikanSeed(rootBundle, paksa: true), isTrue);
      final q = await (db.select(db.questions)..where((t) => t.id.equals('twk-0001'))).getSingle();
      expect(q.versi, 2);
      expect(await db.select(db.questionOptions).get(), hasLength(120));
    });
  });

  group('paket acak', () {
    test('sesi acak memilih dari soal terbit, soal yang sudah dijawab menunggu', () async {
      final a = await ujian.mulai(userId: 'u1', paketId: 'acak.cepat', mode: 'latihan', rng: Random(1));
      final m = await ujian.muat(a);
      expect(m.soal, hasLength(10)); // 3 TWK + 3 TIU + 4 TKP (soal contoh cukup)
      final ids = m.soal.map((q) => q.soal.id).toSet();
      expect(ids, hasLength(10));
      // Jawab semua, kumpulkan, lalu sesi berikutnya memakai soal yang belum dilihat.
      for (final q in ids) {
        await ujian.simpanJawaban(attemptId: a, questionId: q, label: 'A', ragu: false);
      }
      await ujian.kumpulkan(a);
      final b = await ujian.muat(await ujian.mulai(userId: 'u1', paketId: 'acak.cepat', mode: 'latihan', rng: Random(2)));
      // TKP contoh hanya 6 butir (4 sudah dilihat), jadi hanya TWK/TIU yang pasti baru.
      final baruTwkTiu = b.soal.where((q) => q.soal.subtes != 'TKP').map((q) => q.soal.id).toSet();
      expect(baruTwkTiu.intersection(ids), isEmpty);
    });
  });

  group('sesi ujian', () {
    test('urutan: TWK 8, TIU 10, TKP 6; sesi aktif kedua mengembalikan sesi yang sama (F-301)', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final m = await ujian.muat(id);
      final subtes = m.soal.map((s) => s.soal.subtes).toList();
      expect(subtes.where((s) => s == 'TWK'), hasLength(8));
      expect(subtes.take(8).every((s) => s == 'TWK'), isTrue);
      expect(subtes.skip(8).take(10).every((s) => s == 'TIU'), isTrue);
      expect(subtes.skip(18).every((s) => s == 'TKP'), isTrue);
      expect(m.attempt.expiresAt - m.attempt.startedAt, 30 * 60 * 1000);

      expect(await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'latihan'), id);
      final lain = await ujian.mulai(userId: 'u2', paketId: 'paket_mini', mode: 'simulasi');
      expect(lain, isNot(id));
    });

    test('jawaban tersimpan langsung dan bisa dimuat ulang (R5, F-306)', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final m = await ujian.muat(id);
      final soal = m.soal.first.soal.id;
      await ujian.simpanJawaban(attemptId: id, questionId: soal, label: 'C', ragu: true);
      await ujian.simpanJawaban(attemptId: id, questionId: soal, label: 'D', ragu: true); // ubah (F-305)
      await ujian.tambahDetik(id, {soal: 7}, terlihatMs: jam + 5000);

      final ulang = await ujian.muat(id);
      final a = ulang.jawaban[soal]!;
      expect((a.label, a.ragu, a.detik), ('D', true, 7));
      expect(ulang.attempt.lastSeenAt, jam + 5000);

      // Menambah detik tidak menimpa jawaban; menyimpan jawaban tidak menimpa detik.
      await ujian.simpanJawaban(attemptId: id, questionId: soal, label: 'A', ragu: false);
      await ujian.tambahDetik(id, {soal: 3}, terlihatMs: jam + 1000); // tidak boleh mundur
      final akhir = (await ujian.muat(id));
      expect((akhir.jawaban[soal]!.label, akhir.jawaban[soal]!.detik), ('A', 10));
      expect(akhir.attempt.lastSeenAt, jam + 5000);
    });

    test('semua kosong: skor 0, tidak lulus, 24 kosong', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final s = await ujian.kumpulkan(id);
      expect((s.twk, s.tiu, s.tkp, s.total, s.lulusAmbang, s.kosong), (0, 0, 0, 0, false, 24));
    });

    test('semua jawaban terbaik: 120 dari 120, lulus', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final m = await ujian.muat(id);
      for (final s in m.soal) {
        await ujian.simpanJawaban(attemptId: id, questionId: s.soal.id, label: s.labelTerbaik, ragu: false);
      }
      final skor = await ujian.kumpulkan(id);
      expect((skor.twk, skor.tiu, skor.tkp, skor.total), (40, 50, 30, 120));
      expect((skor.benarTwk, skor.benarTiu, skor.kosong), (8, 10, 0));
      expect(skor.lulusAmbang, isTrue);
    });

    test('tepat di batas profil mini (20/25/23) lulus, TKP 22 tidak lulus', () async {
      Future<ScoreRow> kerjakan(String user, int tkpTarget) async {
        final id = await ujian.mulai(userId: user, paketId: 'paket_mini', mode: 'simulasi');
        final m = await ujian.muat(id);
        final twk = m.soal.where((s) => s.soal.subtes == 'TWK').toList();
        final tiu = m.soal.where((s) => s.soal.subtes == 'TIU').toList();
        final tkp = m.soal.where((s) => s.soal.subtes == 'TKP').toList();
        // 4 TWK benar (20) dan 5 TIU benar (25); sisanya salah (bobot 0), bukan kosong.
        for (var i = 0; i < twk.length; i++) {
          await ujian.simpanJawaban(
            attemptId: id, questionId: twk[i].soal.id,
            label: await labelDenganBobot(twk[i].soal.id, i < 4 ? 5 : 0), ragu: false,
          );
        }
        for (var i = 0; i < tiu.length; i++) {
          await ujian.simpanJawaban(
            attemptId: id, questionId: tiu[i].soal.id,
            label: await labelDenganBobot(tiu[i].soal.id, i < 5 ? 5 : 0), ragu: false,
          );
        }
        // Bobot TKP 6 soal yang jumlahnya tkpTarget: 5,5,5,5 lalu sisanya.
        final bobot = tkpTarget == 23 ? [5, 5, 5, 5, 2, 1] : [5, 5, 5, 5, 1, 1];
        for (var i = 0; i < tkp.length; i++) {
          await ujian.simpanJawaban(
            attemptId: id, questionId: tkp[i].soal.id,
            label: await labelDenganBobot(tkp[i].soal.id, bobot[i]), ragu: false,
          );
        }
        return ujian.kumpulkan(id);
      }

      final lulus = await kerjakan('a', 23);
      expect((lulus.twk, lulus.tiu, lulus.tkp, lulus.lulusAmbang), (20, 25, 23, true));
      final gagal = await kerjakan('b', 22);
      expect((gagal.tkp, gagal.lulusAmbang), (22, false));
    });

    test('kumpulkan dua kali mengembalikan skor yang sama tanpa menggandakan', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final a = await ujian.kumpulkan(id);
      final b = await ujian.kumpulkan(id, otomatis: true);
      expect(b.dihitungAt, a.dihitungAt);
      expect(await db.select(db.scores).get(), hasLength(1));
      expect((await ujian.ambilHasil(id)).attempt.status, 'submitted');
    });

    test('sesi lewat waktu dikumpulkan otomatis dengan waktu kumpul = expiresAt', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final awal = (await ujian.muat(id)).attempt;

      jam = awal.expiresAt - 1000;
      expect(await ujian.kumpulkanKedaluwarsa('u1'), 0);

      jam = awal.expiresAt + 3 * 60 * 1000; // aplikasi dibuka 3 menit setelah habis
      expect(await ujian.kumpulkanKedaluwarsa('u1'), 1);
      final h = await ujian.ambilHasil(id);
      expect(h.attempt.status, 'auto_submitted');
      expect(h.attempt.submittedAt, awal.expiresAt);
      expect(await ujian.kumpulkanKedaluwarsa('u1'), 0);
    });

    test('jam perangkat dimundurkan: sesi tetap dianggap lewat waktu', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final awal = (await ujian.muat(id)).attempt;
      await ujian.catatTerlihat(id, awal.expiresAt + 1000); // pernah terlihat setelah batas
      jam = awal.startedAt; // jam dimundurkan
      expect(await ujian.kumpulkanKedaluwarsa('u1'), 1);
    });

    test('riwayat dan daftar paket mencerminkan sesi selesai dan berjalan', () async {
      final id1 = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      await ujian.kumpulkan(id1);
      jam += 60000;
      final id2 = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');

      final r = await paket.riwayat('u1');
      expect(r.map((x) => x.attempt.id), [id1]);
      expect(await paket.riwayat('orang-lain'), isEmpty);

      final item = (await paket.daftar('u1')).single;
      expect(item.aktif?.id, id2);
      expect(item.jumlahSelesai, 1);
    });
  });

  group('impor admin', () {
    Map<String, dynamic> soalBaru(String id, {int bobotBenar = 5}) => {
          'id': id,
          'subtes': 'TWK',
          'topik': 'pilar_negara.pancasila',
          'level': 'mudah',
          'stem': 'Soal $id',
          'options': [
            for (final (l, b) in [('A', bobotBenar), ('B', 0), ('C', 0), ('D', 0), ('E', 0)])
              {'label': l, 'teks': 'Opsi $l', 'bobot': b},
          ],
          'penjelasan': 'Pembahasan',
          'status': 'review',
        };

    test('JSON rusak dilaporkan, tidak ada yang tersimpan', () async {
      final h = await bank.imporJson('{bukan json', asal: 'admin');
      expect(h.berhasil, isFalse);
      expect(h.kesalahan.single, startsWith('JSON tidak valid'));
    });

    test('satu soal bermasalah membatalkan seluruh impor (atomik)', () async {
      final rusak = soalBaru('twk-9002', bobotBenar: 3);
      final h = await bank.imporJson(jsonEncode([soalBaru('twk-9001'), rusak]), asal: 'admin');
      expect(h.berhasil, isFalse);
      expect(h.kesalahan.single, contains('baris 2'));
      expect(h.kesalahan.single, contains('twk-9002'));
      expect(await (db.select(db.questions)..where((q) => q.id.equals('twk-9001'))).get(), isEmpty);
    });

    test('impor admin menolak status published dan id ganda', () async {
      final terbit = soalBaru('twk-9003')..['status'] = 'published';
      expect((await bank.imporJson(jsonEncode([terbit]), asal: 'admin')).berhasil, isFalse);
      final ganda = await bank.imporJson(
        jsonEncode([soalBaru('twk-9004'), soalBaru('twk-9004')]),
        asal: 'admin',
      );
      expect(ganda.kesalahan.single, contains('id ganda'));
    });

    test('impor sah menyimpan soal berstatus ditinjau; impor ulang menaikkan versi', () async {
      final h = await bank.imporJson(jsonEncode([soalBaru('twk-9005')]), asal: 'admin');
      expect((h.berhasil, h.jumlah), (true, 1));
      var q = await (db.select(db.questions)..where((t) => t.id.equals('twk-9005'))).getSingle();
      expect((q.status, q.versi, q.asal), ('review', 1, 'admin'));
      expect(await bank.opsiSoal('twk-9005'), hasLength(5));

      await bank.imporJson(jsonEncode({'soal': [soalBaru('twk-9005')]}), asal: 'admin');
      q = await (db.select(db.questions)..where((t) => t.id.equals('twk-9005'))).getSingle();
      expect(q.versi, 2);
      expect(await bank.opsiSoal('twk-9005'), hasLength(5));
    });

    test('ubah status ke published memasukkan soal ke kolam perakit', () async {
      await bank.imporJson(jsonEncode([soalBaru('twk-9006')]), asal: 'admin');
      expect((await bank.poolTerbit()).where((s) => s.id == 'twk-9006'), isEmpty);
      await bank.ubahStatus('twk-9006', 'published');
      expect((await bank.poolTerbit()).where((s) => s.id == 'twk-9006'), hasLength(1));
    });
  });

  group('perakit paket', () {
    test('simulasi penuh umum gagal karena soal belum cukup, dengan rincian', () async {
      final cfg = (await bank.daftarConfig()).firstWhere((c) => c.id == 'skd_cpns_2026_umum');
      final h = await bank.rakitPaket(
        judul: 'Simulasi 1',
        jenis: 'simulasi_penuh',
        config: ExamConfig(
          id: cfg.id, nama: cfg.nama, durasiMenit: cfg.durasiMenit,
          jumlahTwk: cfg.jumlahTwk, jumlahTiu: cfg.jumlahTiu, jumlahTkp: cfg.jumlahTkp,
          poinBenar: cfg.poinBenar, pgTwk: cfg.pgTwk, pgTiu: cfg.pgTiu, pgTkp: cfg.pgTkp,
        ),
        rng: Random(1),
      );
      expect(h, isA<RakitGagal>());
      final g = h as RakitGagal;
      expect((g.subtes, g.butuh, g.tersedia), (Subtes.twk, 30, 8));
    });

    test('per subtes: paket dibuat dengan durasi proporsional dan bisa dikerjakan', () async {
      final cfg = (await bank.daftarConfig()).firstWhere((c) => c.id == 'skd_cpns_2026_umum');
      final h = await bank.rakitPaket(
        judul: 'TWK saja',
        jenis: 'per_subtes',
        subtes: Subtes.twk,
        config: ExamConfig(
          id: cfg.id, nama: cfg.nama, durasiMenit: cfg.durasiMenit,
          jumlahTwk: cfg.jumlahTwk, jumlahTiu: cfg.jumlahTiu, jumlahTkp: cfg.jumlahTkp,
          poinBenar: cfg.poinBenar, pgTwk: cfg.pgTwk, pgTiu: cfg.pgTiu, pgTkp: cfg.pgTkp,
        ),
        rng: Random(1),
      );
      expect((h as RakitBerhasil).idSoal, hasLength(8));

      final baru = (await paket.daftar('u1')).firstWhere((p) => p.paket.judul == 'TWK saja');
      expect(baru.jumlahSoal, 8);
      expect(baru.durasiMenit, durasiProporsional(
        ExamConfig(
          id: 'x', nama: 'x', durasiMenit: 100, jumlahTwk: 30, jumlahTiu: 35, jumlahTkp: 45,
          poinBenar: 5, pgTwk: 65, pgTiu: 80, pgTkp: 166,
        ),
        8,
      ));

      final id = await ujian.mulai(userId: 'u1', paketId: baru.paket.id, mode: 'latihan');
      final m = await ujian.muat(id);
      expect(m.soal, hasLength(8));
      final skor = await ujian.kumpulkan(id);
      expect((skor.jumlahTwk, skor.jumlahTiu, skor.jumlahTkp, skor.kosong), (8, 0, 0, 8));
    });

    test('per topik tanpa soal terbit melaporkan gagal', () async {
      final cfg = (await bank.daftarConfig()).first;
      final h = await bank.rakitPaket(
        judul: 'Kosong',
        jenis: 'per_topik',
        topik: 'figural.serial',
        config: ExamConfig(
          id: cfg.id, nama: cfg.nama, durasiMenit: cfg.durasiMenit,
          jumlahTwk: cfg.jumlahTwk, jumlahTiu: cfg.jumlahTiu, jumlahTkp: cfg.jumlahTkp,
          poinBenar: cfg.poinBenar, pgTwk: cfg.pgTwk, pgTiu: cfg.pgTiu, pgTkp: cfg.pgTkp,
        ),
      );
      expect(h, isA<RakitGagal>());
      expect((h as RakitGagal).subtes, Subtes.tiu);
    });
  });

  group('statistik dan latihan topik', () {
    test('tanpa sesi selesai: statistik kosong', () async {
      final d = await StatistikRepository(db).muat('u1');
      expect(d.kosong, isTrue);
      expect(d.topik, isEmpty);
    });

    test('akurasi per topik dihitung dari jawaban; sesi berjalan diabaikan', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final m = await ujian.muat(id);
      // Jawab benar semua soal 'numerik.deret'; sisanya dikosongkan.
      final deret = m.soal.firstWhere((s) => s.soal.topik == 'numerik.deret').soal.id;
      await ujian.simpanJawaban(
        attemptId: id, questionId: deret, label: await labelDenganBobot(deret, 5), ragu: false,
      );
      final repo = StatistikRepository(db);
      expect((await repo.muat('u1')).kosong, isTrue); // belum dikumpulkan

      await ujian.kumpulkan(id);
      final d = await repo.muat('u1');
      expect(d.jumlahSesi, 1);
      expect(d.topik.fold<int>(0, (a, t) => a + t.jumlah), 24);
      final t = d.topik.firstWhere((t) => t.topik == 'numerik.deret');
      expect((t.jumlah, t.terjawab, t.akurasi), (1, 1, 1.0));
      expect(d.subtes[Subtes.tiu]!.skor, 5);
      expect(d.tren.single.akurasi, closeTo(5 / 120, 1e-9)); // 24 soal x maks 5
      expect((await repo.muat('u2')).kosong, isTrue); // data per pengguna
    });

    test('latihan topik: paket tersembunyi dari katalog, dibangun ulang, aman saat sesi aktif', () async {
      final cfg = configDariRow((await bank.daftarConfig()).first);
      final id = await bank.siapkanLatihanTopik(userId: 'u1', topik: 'pilar_negara.uud1945', config: cfg);
      expect(id, 'latihan.pilar_negara.uud1945');

      final pq = await (db.select(db.packageQuestions)..where((t) => t.packageId.equals(id!))).get();
      expect(pq, hasLength(2)); // seed hanya punya 2 soal uud1945
      expect((await paket.daftar('u1')).any((p) => p.paket.id.startsWith('latihan.')), isFalse);

      expect(await bank.siapkanLatihanTopik(userId: 'u1', topik: 'figural.serial', config: cfg), isNull);

      final sesi = await ujian.mulai(userId: 'u1', paketId: id!, mode: 'latihan');
      expect(await bank.siapkanLatihanTopik(userId: 'u1', topik: 'pilar_negara.uud1945', config: cfg), id);
      await ujian.kumpulkan(sesi);
      // Setelah selesai, sesi muncul di riwayat dan bisa disusun ulang.
      expect((await paket.riwayat('u1')).single.paket.id, id);
      expect(await bank.siapkanLatihanTopik(userId: 'u1', topik: 'pilar_negara.uud1945', config: cfg), id);
    });
  });

  group('CSV dan laporan soal', () {
    const judul =
        'id,subtes,topik,level,stem,penjelasan,opsi_a,opsi_b,opsi_c,opsi_d,opsi_e,bobot_a,bobot_b,bobot_c,bobot_d,bobot_e';

    test('impor CSV masuk berstatus review; CSV bermasalah tidak menyimpan apa pun', () async {
      final ok = await bank.imporJson(
        '$judul\ntwk-0901,TWK,pilar_negara.pancasila,mudah,"Soal, uji?",Pembahasan.,a,b,c,d,e,0,5,0,0,0\n',
        asal: 'admin',
      );
      expect(ok.berhasil, isTrue);
      final q = await (db.select(db.questions)..where((t) => t.id.equals('twk-0901'))).getSingle();
      expect((q.status, q.stem), ('review', 'Soal, uji?'));

      final gagal = await bank.imporJson(
        '$judul\n'
        'twk-0902,TWK,pilar_negara.pancasila,mudah,s,p,a,b,c,d,e,5,0,0,0,0\n'
        'twk-0903,TWK,pilar_negara.pancasila,mudah,s,p,a,b,c,d,e,5,5,0,0,0\n',
        asal: 'admin',
      );
      expect(gagal.berhasil, isFalse);
      expect(await (db.select(db.questions)..where((t) => t.id.equals('twk-0902'))).get(), isEmpty);
    });

    test('laporan: satu laporan terbuka per pengguna dan soal; selesai keluar dari antrean', () async {
      final lap = LaporanRepository(db, sekarang: () => jam);
      await lap.kirim(userId: 'u1', questionId: 'twk-0001', alasan: 'typo');
      await lap.kirim(userId: 'u1', questionId: 'twk-0001', alasan: 'kunci_salah', catatan: '  B salah  ');
      await lap.kirim(userId: 'u2', questionId: 'twk-0001', alasan: 'ambigu');

      var antre = await lap.antrean().first;
      expect(antre, hasLength(2));
      final u1 = antre.firstWhere((x) => x.laporan.userId == 'u1');
      expect((u1.laporan.alasan, u1.laporan.catatan), ('kunci_salah', 'B salah'));

      await lap.selesai(u1.laporan.id);
      expect(await lap.antrean().first, hasLength(1));
      expect(
        () => lap.kirim(userId: 'u1', questionId: 'twk-0001', alasan: 'bebas'),
        throwsArgumentError,
      );
    });
  });

  group('editor soal', () {
    Map<String, dynamic> soalBaru(String id, {int kunci = 1}) => {
          'id': id, 'subtes': 'TWK', 'topik': 'pilar_negara.pancasila', 'level': 'sedang',
          'stem': 'Soal editor?', 'penjelasan': 'Karena.', 'status': 'draft',
          'options': [
            for (var i = 0; i < 5; i++)
              {'label': 'ABCDE'[i], 'teks': 'opsi ${i + 1}', 'bobot': i == kunci ? 5 : 0},
          ],
        };

    test('id berikutnya melanjutkan nomor tertinggi per subtes', () async {
      expect(await bank.idBerikutnya(Subtes.twk), 'twk-0009');
      expect(await bank.idBerikutnya(Subtes.tkp), 'tkp-0007');
    });

    test('simpan baru lalu ubah: versi naik, opsi tidak dobel; soal tak valid ditolak', () async {
      expect(await bank.simpanSoal(soalBaru('twk-0009')), isEmpty);
      var d = (await bank.ambilSoal('twk-0009'))!;
      expect((d.soal.versi, d.soal.status, d.opsi.length), (1, 'draft', 5));

      final ubah = soalBaru('twk-0009', kunci: 3)..['status'] = 'published';
      expect(await bank.simpanSoal(ubah), isEmpty);
      d = (await bank.ambilSoal('twk-0009'))!;
      expect((d.soal.versi, d.soal.status, d.opsi.length), (2, 'published', 5));
      expect(d.opsi.firstWhere((o) => o.bobot == 5).label, 'D');

      final rusak = soalBaru('twk-0010')..['options'] = [for (var i = 0; i < 5; i++) {'label': 'ABCDE'[i], 'teks': 'x', 'bobot': 5}];
      expect(await bank.simpanSoal(rusak), isNotEmpty);
      expect(await bank.ambilSoal('twk-0010'), isNull);
    });
  });

  group('cadangan riwayat', () {
    test('ekspor lalu pulihkan di database baru; tidak ganda; sesi berjalan tidak ikut', () async {
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'simulasi');
      final m = await ujian.muat(id);
      final soal = m.soal.first.soal.id;
      await ujian.simpanJawaban(attemptId: id, questionId: soal, label: 'A', ragu: false);
      await ujian.kumpulkan(id);
      await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'latihan'); // berjalan

      final berkas = await CadanganRepository(db).ekspor('u1');

      final db2 = AppDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      await SeedService(db2, BankSoalRepository(db2)).pastikanSeed(rootBundle);
      final cad2 = CadanganRepository(db2);

      final h = await cad2.pulihkan('u9', berkas); // akun lain: uid diganti
      expect((h.sesi, h.dilewati), (1, 1));
      final riwayat = await PaketRepository(db2).riwayat('u9');
      expect(riwayat, hasLength(1));
      expect(riwayat.single.skor.total, (await PaketRepository(db).riwayat('u1')).single.skor.total);
      expect((await db2.select(db2.attemptAnswers).get()).single.label, 'A');

      final lagi = await cad2.pulihkan('u9', berkas);
      expect(lagi.sesi, 0); // tidak menimpa/menggandakan
      expect(await PaketRepository(db2).riwayat('u9'), hasLength(1));

      expect(() => cad2.pulihkan('u9', '{"format":"lain"}'), throwsFormatException);
      expect(() => cad2.pulihkan('u9', 'bukan json'), throwsFormatException);
    });
  });

  group('kebiasaan belajar', () {
    test('pengaturan pengingat: bawaan 19.00 aktif, tersimpan per pengguna, nilai rusak diabaikan', () async {
      final r = KebiasaanRepository(db);
      expect((await r.pengingat('u1')).aktif, isTrue);
      expect((await r.pengingat('u1')).jam, 19);
      await r.simpanPengingat('u1', const PengaturanPengingat(aktif: false, jam: 6, menit: 30));
      final p = await r.pengingat('u1');
      expect((p.aktif, p.jam, p.menit), (false, 6, 30));
      expect((await r.pengingat('u2')).jam, 19);
      await db.into(db.appMeta).insertOnConflictUpdate(AppMetaCompanion.insert(kunci: 'u.u3.pengingat', nilai: 'x|99|1'));
      expect((await r.pengingat('u3')).jam, 19);
    });

    test('profil tersimpan per pengguna; target dibatasi 1..200', () async {
      final r = KebiasaanRepository(db, sekarang: () => DateTime(2026, 12, 8, 9));
      expect((await r.profil('u1')).targetHarian, 10);
      await r.simpanProfil(
        'u1',
        ProfilPengguna(nama: ' Dewi ', formasi: 'Analis', tanggalUjian: DateTime(2026, 12, 18), targetHarian: 999),
      );
      final p = await r.profil('u1');
      expect((p.nama, p.formasi, p.targetHarian), ('Dewi', 'Analis', 200));
      expect(p.tanggalUjian, DateTime(2026, 12, 18));
      expect((await r.profil('u2')).nama, '');
      expect((await r.ringkasan('u1')).hariMenuju, 10);

      await r.simpanProfil('u1', const ProfilPengguna(targetHarian: 5)); // tanggal dikosongkan
      expect((await r.profil('u1')).tanggalUjian, isNull);
    });

    test('soal harian: stabil sehari, dijawab sekali, masuk streak dan target', () async {
      var kini = DateTime(2026, 12, 8, 9);
      final r = KebiasaanRepository(db, sekarang: () => kini);

      final s1 = (await r.soalHarian('u1'))!;
      expect((await r.soalHarian('u1'))!.soal.id, s1.soal.id);
      expect(s1.labelDijawab, isNull);

      expect(await r.jawabHarian('u1', 'A'), isTrue);
      expect(await r.jawabHarian('u1', 'B'), isFalse); // hanya jawaban pertama
      expect((await r.soalHarian('u1'))!.labelDijawab, 'A');

      var ring = await r.ringkasan('u1');
      expect((ring.streak, ring.soalHariIni), (1, 1));

      kini = DateTime(2026, 12, 9, 9); // hari berikutnya: soal baru, streak berlanjut
      ring = await r.ringkasan('u1');
      expect((ring.streak, ring.soalHariIni), (1, 0)); // belum aktif hari ini, kemarin masih dihitung
      expect(ring.soalHarian!.labelDijawab, isNull);

      kini = DateTime(2026, 12, 12, 9); // bolong: streak putus
      expect((await r.ringkasan('u1')).streak, 0);
    });

    test('jawaban ujian menambah target dan streak hari itu', () async {
      final r = KebiasaanRepository(db, sekarang: () => DateTime.fromMillisecondsSinceEpoch(jam));
      final id = await ujian.mulai(userId: 'u1', paketId: 'paket_mini', mode: 'latihan');
      final m = await ujian.muat(id);
      for (final x in m.soal.take(3)) {
        await ujian.simpanJawaban(attemptId: id, questionId: x.soal.id, label: 'A', ragu: false);
      }
      final ring = await r.ringkasan('u1');
      expect(ring.soalHariIni, 3);
      expect(ring.streak, 1);
      expect((await r.ringkasan('u2')).soalHariIni, 0);
    });
  });
}
