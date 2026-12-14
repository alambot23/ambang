import 'dart:async';

import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/providers.dart';
import 'ujian_repository.dart';

class JawabanUi {
  const JawabanUi({this.label, this.ragu = false});

  final String? label;
  final bool ragu;

  bool get terjawab => label != null;
}

class UjianState {
  const UjianState({
    required this.muatan,
    required this.indeks,
    required this.jawaban,
    this.selesai = false,
  });

  final MuatanUjian muatan;
  final int indeks;

  /// questionId -> jawaban. Soal tanpa entri dianggap kosong.
  final Map<String, JawabanUi> jawaban;
  final bool selesai;

  int get jumlahSoal => muatan.soal.length;
  SoalUjian get soalSaatIni => muatan.soal[indeks];
  JawabanUi jawabanDari(String idSoal) => jawaban[idSoal] ?? const JawabanUi();
  JawabanUi get jawabanSaatIni => jawabanDari(soalSaatIni.soal.id);

  int get jumlahKosong =>
      muatan.soal.where((s) => !jawabanDari(s.soal.id).terjawab).length;
  int get jumlahRagu => muatan.soal.where((s) => jawabanDari(s.soal.id).ragu).length;

  UjianState salin({int? indeks, Map<String, JawabanUi>? jawaban, bool? selesai}) => UjianState(
        muatan: muatan,
        indeks: indeks ?? this.indeks,
        jawaban: jawaban ?? this.jawaban,
        selesai: selesai ?? this.selesai,
      );
}

final ujianControllerProvider = AsyncNotifierProvider.autoDispose
    .family<UjianController, UjianState, String>(UjianController.new);

/// Mengelola satu sesi ujian. Jawaban langsung ditulis ke SQLite (R5);
/// waktu per soal dikumpulkan di memori dan ditulis saat pindah soal,
/// aplikasi di-background, atau layar ditutup.
class UjianController extends AutoDisposeFamilyAsyncNotifier<UjianState, String> {
  late UjianRepository _repo;
  late JamAman jam;
  final Stopwatch _stopwatch = Stopwatch();
  final Map<String, int> _detikTertunda = {};
  bool _mengumpulkan = false;

  int get kedaluwarsaMs => state.requireValue.muatan.attempt.expiresAt;

  @override
  Future<UjianState> build(String arg) async {
    _repo = ref.read(ujianRepositoryProvider);
    final muatan = await _repo.muat(arg);
    jam = JamAman(terakhirMs: muatan.attempt.lastSeenAt);

    var awal = 0;
    final jawaban = <String, JawabanUi>{
      for (final j in muatan.jawaban.values)
        if (j.label != null || j.ragu) j.questionId: JawabanUi(label: j.label, ragu: j.ragu),
    };
    // Lanjutkan dari soal kosong pertama agar sesi yang dibuka ulang terasa bersambung.
    final kosongPertama = muatan.soal.indexWhere((s) => jawaban[s.soal.id]?.terjawab != true);
    if (kosongPertama > 0) awal = kosongPertama;

    _stopwatch.start();
    ref.onDispose(() {
      _stopwatch.stop();
      unawaited(_kuras());
    });
    return UjianState(muatan: muatan, indeks: awal, jawaban: jawaban);
  }

  bool get _habis => jam.sekarang() >= kedaluwarsaMs;

  Future<void> pilih(String label) async {
    final s = state.valueOrNull;
    if (s == null || s.selesai || _habis) return;
    final id = s.soalSaatIni.soal.id;
    final lama = s.jawabanDari(id);
    // Menyentuh opsi yang sedang dipilih mengosongkan jawaban.
    final baru = JawabanUi(label: lama.label == label ? null : label, ragu: lama.ragu);
    state = AsyncData(s.salin(jawaban: {...s.jawaban, id: baru}));
    await _repo.simpanJawaban(attemptId: arg, questionId: id, label: baru.label, ragu: baru.ragu);
  }

  Future<void> tandaiRagu() async {
    final s = state.valueOrNull;
    if (s == null || s.selesai || _habis) return;
    final id = s.soalSaatIni.soal.id;
    final lama = s.jawabanDari(id);
    final baru = JawabanUi(label: lama.label, ragu: !lama.ragu);
    state = AsyncData(s.salin(jawaban: {...s.jawaban, id: baru}));
    await _repo.simpanJawaban(attemptId: arg, questionId: id, label: baru.label, ragu: baru.ragu);
  }

  void ke(int indeks) {
    final s = state.valueOrNull;
    if (s == null || s.selesai) return;
    final tujuan = indeks.clamp(0, s.jumlahSoal - 1);
    if (tujuan == s.indeks) return;
    _catatDetikSoalSaatIni();
    state = AsyncData(s.salin(indeks: tujuan));
    unawaited(_kuras());
  }

  void berikutnya() => ke((state.valueOrNull?.indeks ?? 0) + 1);
  void sebelumnya() => ke((state.valueOrNull?.indeks ?? 0) - 1);

  /// Dipanggil saat aplikasi masuk latar belakang.
  Future<void> jeda() async {
    if (!state.hasValue) return;
    _catatDetikSoalSaatIni();
    _stopwatch.stop();
    await _kuras();
  }

  void lanjutkan() {
    if (state.hasValue && !_stopwatch.isRunning) _stopwatch.start();
  }

  /// Menghitung skor dan menutup sesi. Mengembalikan null bila sedang berjalan
  /// atau sudah ditutup oleh pemanggilan lain.
  Future<ScoreRow?> kumpulkan({bool otomatis = false}) async {
    final s = state.valueOrNull;
    if (s == null || _mengumpulkan) return null;
    _mengumpulkan = true;
    try {
      _catatDetikSoalSaatIni();
      _stopwatch.stop();
      await _kuras();
      final skor = await _repo.kumpulkan(arg, otomatis: otomatis);
      final terbaru = state.valueOrNull;
      if (terbaru != null) state = AsyncData(terbaru.salin(selesai: true));
      return skor;
    } finally {
      _mengumpulkan = false;
    }
  }

  void _catatDetikSoalSaatIni() {
    final s = state.valueOrNull;
    if (s == null) return;
    final detik = (_stopwatch.elapsedMilliseconds / 1000).round();
    _stopwatch
      ..reset()
      ..start();
    if (detik > 0) {
      final id = s.soalSaatIni.soal.id;
      _detikTertunda.update(id, (n) => n + detik, ifAbsent: () => detik);
    }
  }

  Future<void> _kuras() async {
    final salinan = Map<String, int>.of(_detikTertunda);
    _detikTertunda.clear();
    await _repo.tambahDetik(arg, salinan, terlihatMs: jam.sekarang());
  }
}
