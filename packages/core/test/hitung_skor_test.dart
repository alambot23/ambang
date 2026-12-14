import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Profil skd_cpns_2026_umum seperti di migrasi.
const config = ExamConfig(
  id: 'skd_cpns_2026_umum',
  nama: 'SKD CPNS 2026, formasi umum',
  durasiMenit: 100,
  jumlahTwk: 30,
  jumlahTiu: 35,
  jumlahTkp: 45,
  poinBenar: 5,
  pgTwk: 65,
  pgTiu: 80,
  pgTkp: 166,
);

/// Paket sintetis 110 soal. TWK/TIU: kunci A (5), lainnya 0.
/// TKP: bobot A=1, B=2, C=3, D=4, E=5.
class Paket {
  Paket() {
    for (var i = 0; i < config.jumlahTwk; i++) {
      _tambah('twk-$i', Subtes.twk, {'A': 5, 'B': 0, 'C': 0, 'D': 0, 'E': 0});
    }
    for (var i = 0; i < config.jumlahTiu; i++) {
      _tambah('tiu-$i', Subtes.tiu, {'A': 5, 'B': 0, 'C': 0, 'D': 0, 'E': 0});
    }
    for (var i = 0; i < config.jumlahTkp; i++) {
      _tambah('tkp-$i', Subtes.tkp, {'A': 1, 'B': 2, 'C': 3, 'D': 4, 'E': 5});
    }
  }

  final kunci = <String, Map<String, int>>{};
  final subtesSoal = <String, Subtes>{};

  void _tambah(String id, Subtes s, Map<String, int> k) {
    kunci[id] = k;
    subtesSoal[id] = s;
  }

  static const _labelTkp = {1: 'A', 2: 'B', 3: 'C', 4: 'D', 5: 'E'};

  /// [benarTwk] soal TWK dijawab benar, sisanya dijawab salah (bukan kosong).
  /// [bobotTkp] daftar bobot yang dipilih untuk tiap soal TKP, panjang 45.
  List<Jawaban> jawab({
    required int benarTwk,
    required int benarTiu,
    required List<int> bobotTkp,
  }) {
    assert(bobotTkp.length == config.jumlahTkp);
    return [
      for (var i = 0; i < config.jumlahTwk; i++)
        Jawaban(questionId: 'twk-$i', label: i < benarTwk ? 'A' : 'B'),
      for (var i = 0; i < config.jumlahTiu; i++)
        Jawaban(questionId: 'tiu-$i', label: i < benarTiu ? 'A' : 'C'),
      for (var i = 0; i < config.jumlahTkp; i++)
        Jawaban(questionId: 'tkp-$i', label: _labelTkp[bobotTkp[i]]),
    ];
  }

  ScoreResult skor(List<Jawaban> j) =>
      hitungSkor(jawaban: j, kunci: kunci, subtesSoal: subtesSoal, c: config);
}

List<int> tkp(Map<int, int> jumlahPerBobot) {
  final hasil = [for (final e in jumlahPerBobot.entries) ...List.filled(e.value, e.key)];
  assert(hasil.length == 45, 'TKP harus 45 jawaban, dapat ${hasil.length}');
  return hasil;
}

void main() {
  final p = Paket();

  test('config: total 110 soal, nilai maksimal 550', () {
    expect(config.jumlahSoal, 110);
    expect(config.nilaiMaksimal(Subtes.twk), 150);
    expect(config.nilaiMaksimal(Subtes.tiu), 175);
    expect(config.nilaiMaksimal(Subtes.tkp), 225);
    expect(config.nilaiMaksimalTotal, 550);
  });

  group('test vector wajib PRD Bagian 8', () {
    test('semua kosong', () {
      final r = p.skor(const []);
      expect((r.twk, r.tiu, r.tkp, r.total, r.lulusAmbang), (0, 0, 0, 0, false));
      expect(r.kosong, 110);
    });

    test('semua kosong dengan label null eksplisit', () {
      final r = p.skor([for (final id in p.subtesSoal.keys) Jawaban(questionId: id)]);
      expect((r.total, r.lulusAmbang, r.kosong), (0, false, 110));
    });

    test('tepat di batas: lulus', () {
      // TKP 166 = 31 x 4 + 14 x 3
      final r = p.skor(p.jawab(benarTwk: 13, benarTiu: 16, bobotTkp: tkp({4: 31, 3: 14})));
      expect((r.twk, r.tiu, r.tkp, r.total, r.lulusAmbang), (65, 80, 166, 311, true));
      expect((r.benarTwk, r.benarTiu, r.kosong), (13, 16, 0));
    });

    test('satu poin kurang di TKP: tidak lulus', () {
      // TKP 165 = 30 x 4 + 15 x 3
      final r = p.skor(p.jawab(benarTwk: 13, benarTiu: 16, bobotTkp: tkp({4: 30, 3: 15})));
      expect((r.twk, r.tiu, r.tkp, r.total, r.lulusAmbang), (65, 80, 165, 310, false));
    });

    test('total tinggi, TWK kurang: tidak lulus', () {
      final r = p.skor(p.jawab(benarTwk: 12, benarTiu: 35, bobotTkp: tkp({5: 45})));
      expect((r.twk, r.tiu, r.tkp, r.total, r.lulusAmbang), (60, 175, 225, 460, false));
    });

    test('semua sempurna', () {
      final r = p.skor(p.jawab(benarTwk: 30, benarTiu: 35, bobotTkp: tkp({5: 45})));
      expect((r.twk, r.tiu, r.tkp, r.total, r.lulusAmbang), (150, 175, 225, 550, true));
    });

    test('TKP semua bobot 3', () {
      final r = p.skor(p.jawab(benarTwk: 13, benarTiu: 16, bobotTkp: tkp({3: 45})));
      expect((r.twk, r.tiu, r.tkp, r.total, r.lulusAmbang), (65, 80, 135, 280, false));
    });
  });

  group('kasus tepi', () {
    test('jawaban salah TWK/TIU bernilai 0, bukan negatif', () {
      final r = p.skor(p.jawab(benarTwk: 0, benarTiu: 0, bobotTkp: tkp({1: 45})));
      expect((r.twk, r.tiu, r.tkp), (0, 0, 45));
      expect(r.kosong, 0);
    });

    test('jawaban ganda untuk soal sama hanya dihitung sekali', () {
      final r = p.skor(const [
        Jawaban(questionId: 'twk-0', label: 'A'),
        Jawaban(questionId: 'twk-0', label: 'A'),
      ]);
      expect(r.twk, 5);
      expect(r.kosong, 109);
    });

    test('soal di luar paket diabaikan', () {
      final r = p.skor(const [Jawaban(questionId: 'asing-1', label: 'A')]);
      expect(r.total, 0);
    });

    test('ambang dibaca dari config, bukan konstanta', () {
      const ketat = ExamConfig(
        id: 'uji',
        nama: 'uji',
        durasiMenit: 100,
        jumlahTwk: 30,
        jumlahTiu: 35,
        jumlahTkp: 45,
        poinBenar: 5,
        pgTwk: 70,
        pgTiu: 80,
        pgTkp: 166,
      );
      final r = hitungSkor(
        jawaban: p.jawab(benarTwk: 13, benarTiu: 16, bobotTkp: tkp({4: 31, 3: 14})),
        kunci: p.kunci,
        subtesSoal: p.subtesSoal,
        c: ketat,
      );
      expect(r.lulusAmbang, isFalse);
    });
  });
}
