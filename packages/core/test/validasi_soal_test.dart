import 'dart:convert';
import 'dart:io';

import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> soalTwk() => {
      'id': 'twk-9001',
      'subtes': 'TWK',
      'topik': 'pilar_negara.pancasila',
      'level': 'mudah',
      'stem': 'Contoh soal',
      'options': [
        for (final (l, b) in [('A', 5), ('B', 0), ('C', 0), ('D', 0), ('E', 0)])
          {'label': l, 'teks': 'Opsi $l', 'bobot': b},
      ],
      'penjelasan': 'Contoh pembahasan',
      'sumber': 'original',
      'status': 'review',
    };

Map<String, dynamic> soalTkp() => {
      ...soalTwk(),
      'id': 'tkp-9001',
      'subtes': 'TKP',
      'topik': 'pelayanan_publik',
      'options': [
        for (final (l, b) in [('A', 3), ('B', 1), ('C', 5), ('D', 2), ('E', 4)])
          {'label': l, 'teks': 'Opsi $l', 'bobot': b},
      ],
    };

void main() {
  test('bank soal seed (24 soal) seluruhnya valid', () {
    final file = File('../../app/assets/soal_seed.json');
    final data = (jsonDecode(file.readAsStringSync()) as List).cast<Map<String, dynamic>>();
    expect(data, hasLength(24));
    final ids = <String>{};
    for (final s in data) {
      expect(validasiSoal(s), isEmpty, reason: s['id'] as String);
      expect(ids.add(s['id'] as String), isTrue, reason: 'id ganda ${s['id']}');
    }
    final perSubtes = <String, int>{};
    for (final s in data) {
      perSubtes.update(s['subtes'] as String, (n) => n + 1, ifAbsent: () => 1);
    }
    expect(perSubtes, {'TWK': 8, 'TIU': 10, 'TKP': 6});
  });

  test('soal contoh valid', () {
    expect(validasiSoal(soalTwk()), isEmpty);
    expect(validasiSoal(soalTkp()), isEmpty);
  });

  test('TWK dengan dua opsi bernilai 5 ditolak', () {
    final s = soalTwk();
    (s['options'] as List)[1]['bobot'] = 5;
    expect(validasiSoal(s), contains(contains('tepat satu opsi bernilai 5')));
  });

  test('TKP dengan bobot duplikat ditolak', () {
    final s = soalTkp();
    (s['options'] as List)[0]['bobot'] = 5;
    expect(validasiSoal(s), contains(contains('tanpa duplikat')));
  });

  test('kurang dari 5 opsi ditolak', () {
    final s = soalTwk();
    (s['options'] as List).removeLast();
    expect(validasiSoal(s), contains('harus tepat 5 opsi'));
  });

  test('label ganda ditolak', () {
    final s = soalTwk();
    (s['options'] as List)[4]['label'] = 'A';
    expect(validasiSoal(s), contains(contains('label opsi')));
  });

  test('penjelasan kosong ditolak', () {
    final s = soalTwk()..['penjelasan'] = '  ';
    expect(validasiSoal(s), contains('penjelasan wajib diisi'));
  });

  test('topik tidak dikenal atau beda subtes ditolak', () {
    expect(validasiSoal(soalTwk()..['topik'] = 'astrologi'), contains(contains('tidak ada')));
    expect(validasiSoal(soalTwk()..['topik'] = 'numerik.deret'), contains(contains('milik TIU')));
  });

  test('impor langsung berstatus published ditolak', () {
    expect(validasiSoal(soalTwk()..['status'] = 'published'), contains(contains('tidak boleh diimpor')));
  });

  test('awalan id harus sesuai subtes', () {
    expect(validasiSoal(soalTwk()..['id'] = 'tiu-9001'), contains(contains('awalan id')));
  });
}
