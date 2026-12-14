import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

CatatanSoal c(String topik, Subtes s, int skor, {int maks = 5, bool? jawab, int detik = 0}) =>
    CatatanSoal(
      topik: topik,
      subtes: s,
      skor: skor,
      skorMaks: maks,
      terjawab: jawab ?? skor > 0,
      detik: detik,
    );

void main() {
  ujiNama();
  final data = [
    c('numerik.deret', Subtes.tiu, 5, detik: 40),
    c('numerik.deret', Subtes.tiu, 0, jawab: true, detik: 80), // salah, dijawab
    c('numerik.deret', Subtes.tiu, 0, jawab: false), // kosong
    c('verbal.antonim', Subtes.tiu, 5, detik: 10),
    c('verbal.antonim', Subtes.tiu, 5, detik: 20),
    c('pelayanan_publik', Subtes.tkp, 3, detik: 30),
    c('pelayanan_publik', Subtes.tkp, 4, detik: 50),
    c('pilar_negara.uud1945', Subtes.twk, 0, jawab: true, detik: 15),
  ];

  test('agregat topik: akurasi menghitung soal kosong sebagai 0', () {
    final a = {for (final t in agregatTopik(data)) t.topik: t};
    final deret = a['numerik.deret']!;
    expect((deret.jumlah, deret.terjawab, deret.skor, deret.skorMaks), (3, 2, 5, 15));
    expect(deret.akurasi, closeTo(1 / 3, 1e-9));
    expect(deret.rataDetik, closeTo(60, 1e-9)); // (40 + 80) / 2 yang dijawab
    expect(a['verbal.antonim']!.akurasi, 1);
    expect(a['pelayanan_publik']!.akurasi, closeTo(0.7, 1e-9)); // TKP: (3+4)/10
  });

  test('urutan dari terlemah; seri dipecah oleh jumlah soal lalu nama', () {
    final urut = agregatTopik(data).map((t) => t.topik).toList();
    expect(urut, [
      'pilar_negara.uud1945', // 0
      'numerik.deret', // 0,33
      'pelayanan_publik', // 0,7
      'verbal.antonim', // 1
    ]);
    final seri = agregatTopik([
      c('b', Subtes.twk, 5),
      c('a', Subtes.twk, 5),
      c('c', Subtes.twk, 5),
      c('c', Subtes.twk, 5),
    ]).map((t) => t.topik).toList();
    expect(seri, ['c', 'a', 'b']);
  });

  test('topik terlemah melewati topik dengan data terlalu sedikit', () {
    final semua = agregatTopik(data);
    final lemah = topikTerlemah(semua, jumlah: 2, minimalSoal: 2);
    // uud1945 hanya satu soal sehingga dilewati.
    expect(lemah.map((t) => t.topik), ['numerik.deret', 'pelayanan_publik']);
    expect(topikTerlemah(semua, jumlah: 1, minimalSoal: 1).single.topik, 'pilar_negara.uud1945');
  });

  test('tanpa data: tidak ada topik, tidak ada pembagian nol', () {
    expect(agregatTopik(const []), isEmpty);
    expect(agregatSubtes(const []), isEmpty);
    expect(topikTerlemah(const []), isEmpty);
    const nol = StatTopik(
      topik: 'x', subtes: Subtes.twk, jumlah: 0, terjawab: 0, skor: 0, skorMaks: 0, detikTotal: 0,
    );
    expect((nol.akurasi, nol.rataDetik), (0, 0));
  });

  test('agregat subtes', () {
    final s = agregatSubtes(data);
    expect(s.keys, [Subtes.twk, Subtes.tiu, Subtes.tkp]);
    expect(s[Subtes.tiu]!.jumlah, 5);
    expect(s[Subtes.tiu]!.skor, 15);
    expect(s[Subtes.tkp]!.akurasi, closeTo(0.7, 1e-9));
  });
}

void ujiNama() {
  test('namaTopik', () {
    expect(namaTopik('numerik.deret'), 'Numerik: deret');
    expect(namaTopik('pelayanan_publik'), 'Pelayanan publik');
    expect(namaTopik('pilar_negara.bhinneka_tunggal_ika'), 'Pilar negara: bhinneka tunggal ika');
  });
}
