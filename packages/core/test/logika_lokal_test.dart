import 'dart:math';

import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _umum = ExamConfig(
  id: 'umum',
  nama: 'umum',
  durasiMenit: 100,
  jumlahTwk: 30,
  jumlahTiu: 35,
  jumlahTkp: 45,
  poinBenar: 5,
  pgTwk: 65,
  pgTiu: 80,
  pgTkp: 166,
);

List<SoalRingkas> _pool(int twk, int tiu, int tkp) => [
      for (var i = 0; i < twk; i++)
        SoalRingkas(
          id: 'twk-$i',
          subtes: Subtes.twk,
          topik: ['pilar_negara.pancasila', 'nasionalisme.sejarah_kemerdekaan', 'integritas.gratifikasi'][i % 3],
        ),
      for (var i = 0; i < tiu; i++)
        SoalRingkas(id: 'tiu-$i', subtes: Subtes.tiu, topik: i.isEven ? 'verbal.antonim' : 'numerik.deret'),
      for (var i = 0; i < tkp; i++)
        SoalRingkas(id: 'tkp-$i', subtes: Subtes.tkp, topik: 'pelayanan_publik'),
    ];

void main() {
  group('JamAman', () {
    test('mengikuti jam sistem yang maju', () {
      var t = 1000;
      final jam = JamAman(sumber: () => t);
      expect(jam.sekarang(), 1000);
      t = 5000;
      expect(jam.sekarang(), 5000);
    });

    test('tidak pernah mundur walau jam perangkat diubah ke masa lalu', () {
      var t = 10000;
      final jam = JamAman(sumber: () => t);
      jam.sekarang();
      t = 2000;
      expect(jam.sekarang(), 10000);
      expect(jam.terakhir, 10000);
    });

    test('memakai waktu terakhir tersimpan saat sesi dilanjutkan', () {
      final jam = JamAman(sumber: () => 3000, terakhirMs: 9000);
      expect(jam.sekarang(), 9000);
    });
  });

  group('sisaDetik', () {
    test('dibulatkan ke atas dan tidak negatif', () {
      expect(sisaDetik(kedaluwarsaMs: 10000, sekarangMs: 9001), 1);
      expect(sisaDetik(kedaluwarsaMs: 10000, sekarangMs: 0), 10);
      expect(sisaDetik(kedaluwarsaMs: 10000, sekarangMs: 10000), 0);
      expect(sisaDetik(kedaluwarsaMs: 10000, sekarangMs: 99999), 0);
    });

    test('setelah di-background 5 menit selisih maksimal 2 detik (F-302)', () {
      const mulai = 1000000;
      final kedaluwarsa = mulai + 100 * 60 * 1000;
      final seharusnya = 95 * 60;
      final nyata = sisaDetik(kedaluwarsaMs: kedaluwarsa, sekarangMs: mulai + 5 * 60 * 1000);
      expect((nyata - seharusnya).abs(), lessThanOrEqualTo(2));
    });
  });

  group('SelisihAmbang (contoh PRD 9.4)', () {
    SelisihAmbang s(Subtes t, int nilai, int batas, int maks) =>
        SelisihAmbang(subtes: t, nilai: nilai, batas: batas, maks: maks, poinBenar: 5);

    test('TWK 60 dari batas 65: kurang 5 poin, setara 1 soal', () {
      final x = s(Subtes.twk, 60, 65, 150);
      expect((x.memenuhi, x.poinKurang, x.soalKurang), (false, 5, 1));
    });

    test('pembulatan ke atas: kurang 6 poin = 2 soal', () {
      expect(s(Subtes.tiu, 74, 80, 175).soalKurang, 2);
    });

    test('memenuhi: tidak ada kekurangan', () {
      final x = s(Subtes.tiu, 100, 80, 175);
      expect((x.memenuhi, x.selisih, x.poinKurang, x.soalKurang), (true, 20, 0, null));
    });

    test('TKP tidak punya padanan soal', () {
      expect(s(Subtes.tkp, 160, 166, 225).soalKurang, isNull);
    });

    test('tepat di batas memenuhi', () {
      expect(s(Subtes.tkp, 166, 166, 225).memenuhi, isTrue);
    });

    test('rasio batang dan jumlah di bawah batas', () {
      final a = s(Subtes.twk, 60, 65, 150);
      expect(a.rasioNilai, closeTo(0.4, 1e-9));
      expect(a.rasioBatas, closeTo(65 / 150, 1e-9));
      expect(jumlahDiBawahBatas([a, s(Subtes.tiu, 100, 80, 175)]), 1);
    });
  });

  group('rakitSimulasiPenuh', () {
    test('menghasilkan 110 soal berurutan TWK, TIU, TKP tanpa duplikat', () {
      final h = rakitSimulasiPenuh(pool: _pool(40, 40, 50), config: _umum, rng: Random(1));
      expect(h, isA<RakitBerhasil>());
      final ids = (h as RakitBerhasil).idSoal;
      expect(ids, hasLength(110));
      expect(ids.toSet(), hasLength(110));
      expect(ids.take(30).every((i) => i.startsWith('twk-')), isTrue);
      expect(ids.skip(30).take(35).every((i) => i.startsWith('tiu-')), isTrue);
      expect(ids.skip(65).every((i) => i.startsWith('tkp-')), isTrue);
    });

    test('gagal dengan rincian bila soal TIU kurang', () {
      final h = rakitSimulasiPenuh(pool: _pool(30, 10, 45), config: _umum, rng: Random(1));
      expect(h, isA<RakitGagal>());
      final g = h as RakitGagal;
      expect((g.subtes, g.butuh, g.tersedia), (Subtes.tiu, 35, 10));
    });

    test('topik tersebar: tiga kelompok TWK sama-sama terwakili pada 6 soal', () {
      const kecil = ExamConfig(
        id: 'k', nama: 'k', durasiMenit: 10, jumlahTwk: 6, jumlahTiu: 0, jumlahTkp: 0,
        poinBenar: 5, pgTwk: 0, pgTiu: 0, pgTkp: 0,
      );
      final h = rakitSimulasiPenuh(pool: _pool(30, 0, 0), config: kecil, rng: Random(7)) as RakitBerhasil;
      final topik = h.idSoal.map((i) => int.parse(i.split('-').last) % 3).toList();
      for (final k in [0, 1, 2]) {
        expect(topik.where((x) => x == k).length, 2);
      }
    });
  });

  group('rakitFilter dan durasi', () {
    test('per subtes dibatasi maks', () {
      final ids = rakitFilter(
        pool: _pool(30, 10, 10),
        cocok: (p) => p.subtes == Subtes.twk,
        maks: 12,
        rng: Random(3),
      );
      expect(ids, hasLength(12));
      expect(ids.every((i) => i.startsWith('twk-')), isTrue);
    });

    test('per topik mengambil semua yang cocok', () {
      final ids = rakitFilter(
        pool: _pool(30, 10, 10),
        cocok: (p) => p.topik == 'verbal.antonim',
        rng: Random(3),
      );
      expect(ids, hasLength(5));
    });

    test('durasi proporsional', () {
      expect(durasiProporsional(_umum, 110), 100);
      expect(durasiProporsional(_umum, 30), 28); // 27,27 dibulatkan ke atas
      expect(durasiProporsional(_umum, 1), 1);
    });
  });
}
