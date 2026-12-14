import 'dart:math';

import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

List<SoalRingkas> kolam() => [
      for (var i = 0; i < 60; i++)
        SoalRingkas(
          id: 'twk-${i.toString().padLeft(4, '0')}',
          subtes: Subtes.twk,
          topik: i % 3 == 0 ? 'pilar_negara.pancasila' : (i % 3 == 1 ? 'integritas.gratifikasi' : 'nasionalisme.tokoh'),
        ),
      for (var i = 0; i < 40; i++)
        SoalRingkas(id: 'tiu-${i.toString().padLeft(4, '0')}', subtes: Subtes.tiu, topik: i.isEven ? 'numerik.deret' : 'verbal.sinonim'),
      for (var i = 0; i < 50; i++)
        SoalRingkas(id: 'tkp-${i.toString().padLeft(4, '0')}', subtes: Subtes.tkp, topik: 'pelayanan_publik'),
    ];

void main() {
  test('simulasi: jumlah per subtes sesuai spesifikasi, berurutan TWK-TIU-TKP, tanpa ganda', () {
    final ids = pilihSoalAcak(
      pool: kolam(),
      spek: kPaketAcak['acak.simulasi']!,
      sudahDilihat: {},
      rng: Random(1),
    );
    expect(ids, hasLength(110));
    expect(ids.toSet(), hasLength(110));
    expect(ids.take(30).every((i) => i.startsWith('twk')), isTrue);
    expect(ids.skip(30).take(35).every((i) => i.startsWith('tiu')), isTrue);
    expect(ids.skip(65).every((i) => i.startsWith('tkp')), isTrue);
  });

  test('soal yang belum pernah dijawab didahulukan', () {
    final lihat = {for (var i = 0; i < 40; i++) 'twk-${i.toString().padLeft(4, '0')}'};
    final ids = pilihSoalAcak(
      pool: kolam(),
      spek: const SpesifikasiAcak(judul: 'x', jenis: 'per_subtes', twk: 20),
      sudahDilihat: lihat,
      rng: Random(2),
    );
    // Hanya 20 soal TWK belum dilihat (i = 40..59); semuanya harus terpilih.
    expect(ids.every((i) => !lihat.contains(i)), isTrue);
    expect(ids, hasLength(20));
  });

  test('bila soal baru habis, sisanya diisi soal yang sudah pernah dilihat', () {
    final lihat = {for (var i = 0; i < 55; i++) 'twk-${i.toString().padLeft(4, '0')}'};
    final ids = pilihSoalAcak(
      pool: kolam(),
      spek: const SpesifikasiAcak(judul: 'x', jenis: 'per_subtes', twk: 10),
      sudahDilihat: lihat,
      rng: Random(3),
    );
    expect(ids, hasLength(10));
    final baru = ids.where((i) => !lihat.contains(i)).length;
    expect(baru, 5); // hanya 5 yang belum dilihat; semuanya ikut
  });

  test('pengguna berbeda mendapat susunan berbeda; pool kecil tidak menggantung', () {
    final a = pilihSoalAcak(pool: kolam(), spek: kPaketAcak['acak.twk']!, sudahDilihat: {}, rng: Random(10));
    final b = pilihSoalAcak(pool: kolam(), spek: kPaketAcak['acak.twk']!, sudahDilihat: {}, rng: Random(11));
    expect(a, isNot(b));
    final kecil = pilihSoalAcak(
      pool: kolam().where((p) => p.subtes == Subtes.tiu).take(5).toList(),
      spek: kPaketAcak['acak.tiu']!,
      sudahDilihat: {},
      rng: Random(4),
    );
    expect(kecil, hasLength(5));
    expect(pilihSoalAcak(pool: const [], spek: kPaketAcak['acak.tiu']!, sudahDilihat: {}, rng: Random(1)), isEmpty);
  });

  test('topik tersebar: tidak ada kelompok yang mendominasi', () {
    final p = kolam();
    final ids = pilihSoalAcak(
      pool: p,
      spek: const SpesifikasiAcak(judul: 'x', jenis: 'per_subtes', twk: 30),
      sudahDilihat: {},
      rng: Random(5),
    );
    final peta = {for (final s in p) s.id: kelompokTopik(s.topik)};
    final hitung = <String, int>{};
    for (final i in ids) {
      hitung.update(peta[i]!, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(hitung.values.every((n) => n == 10), isTrue); // 3 kelompok, 30 soal
  });
}
