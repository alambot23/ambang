import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final hariIni = DateTime(2026, 12, 8, 23, 59);

  test('kunciHari dan urai', () {
    expect(kunciHari(DateTime(2026, 1, 5)), '2026-01-05');
    expect(urai('2026-01-05'), DateTime(2026, 1, 5));
    expect(urai('5/1/2026'), isNull);
    expect(urai(null), isNull);
  });

  test('hariMenuju: dari tanggal kalender, bukan jam', () {
    expect(hariMenuju(null, hariIni), isNull);
    expect(hariMenuju(DateTime(2026, 12, 8), hariIni), 0);
    expect(hariMenuju(DateTime(2026, 12, 9, 0, 1), hariIni), 1);
    expect(hariMenuju(DateTime(2027, 1, 7), hariIni), 30);
    expect(hariMenuju(DateTime(2026, 12, 1), hariIni), -7);
  });

  test('streak: berturut-turut sampai hari ini; hari ini kosong tidak memutus', () {
    final aktif = {'2026-12-08', '2026-12-07', '2026-12-06', '2026-12-04'};
    expect(hitungStreak(aktif, hariIni), 3);
    expect(hitungStreak({'2026-12-07', '2026-12-06'}, hariIni), 2); // hari ini belum
    expect(hitungStreak({'2026-12-06'}, hariIni), 0); // kemarin kosong: putus
    expect(hitungStreak({}, hariIni), 0);
    // Lintas bulan dan tahun.
    expect(hitungStreak({'2027-01-01', '2026-12-31', '2026-12-30'}, DateTime(2027, 1, 1)), 3);
  });

  test('soal harian: stabil per pengguna per hari, bervariasi antar hari', () {
    final ids = ['b', 'a', 'c', 'd', 'e', 'f', 'g'];
    final satu = pilihSoalHarian(ids, hariIni, 'u1');
    expect(pilihSoalHarian(ids.reversed, hariIni, 'u1'), satu); // urutan input tak berpengaruh
    expect(pilihSoalHarian(ids, DateTime(2026, 12, 8, 1), 'u1'), satu); // jam tak berpengaruh
    final hasil = {
      for (var i = 0; i < 20; i++) pilihSoalHarian(ids, DateTime(2026, 12, 1 + i), 'u1'),
    };
    expect(hasil.length, greaterThan(3));
    expect(pilihSoalHarian(const [], hariIni, 'u1'), isNull);
  });

  test('streak terpanjang menemukan rangkaian terbaik, bukan yang terakhir', () {
    final h = {'2026-12-01', '2026-12-02', '2026-12-03', '2026-12-05', '2026-12-06'};
    expect(streakTerpanjang(h), 3);
    expect(streakTerpanjang({}), 0);
    expect(streakTerpanjang({'2026-12-31', '2027-01-01'}), 2); // lintas tahun
  });

  test('pekan ini: Senin sampai Minggu, hari ini dan hari depan ditandai', () {
    final rabu = DateTime(2026, 12, 9);
    final p = pekanIni({'2026-12-07', '2026-12-09'}, rabu);
    expect(p, hasLength(7));
    expect(kunciHari(p.first.tanggal), '2026-12-07'); // Senin
    expect(kunciHari(p.last.tanggal), '2026-12-13');
    expect(p.map((x) => x.aktif), [true, false, true, false, false, false, false]);
    expect(p[2].hariIni, isTrue);
    expect(p.map((x) => x.depan), [false, false, false, true, true, true, true]);
  });
}
