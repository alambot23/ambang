import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

const judul =
    'id,subtes,topik,level,stem,penjelasan,opsi_a,opsi_b,opsi_c,opsi_d,opsi_e,bobot_a,bobot_b,bobot_c,bobot_d,bobot_e';

void main() {
  test('uraiCsv: kutip, koma, baris baru, kutip ganda, BOM, CRLF', () {
    final t = uraiCsv('﻿a,b\r\n"x, y","baris1\nbaris2"\r\n"ia bilang ""ya""",z\r\n');
    expect(t, [
      ['a', 'b'],
      ['x, y', 'baris1\nbaris2'],
      ['ia bilang "ya"', 'z'],
    ]);
  });

  test('pemisah titik koma terdeteksi (Excel Indonesia)', () {
    expect(uraiCsv('a;b\n1;2'), [['a', 'b'], ['1', '2']]);
  });

  test('csvKeSoal menghasilkan soal yang lolos validasiSoal', () {
    final h = csvKeSoal(
      '$judul\n'
      'twk-0101,twk,pilar_negara.pancasila,Mudah,"Sila ke-1, bunyinya?",Karena sila pertama.,A1,B1,C1,D1,E1,5,0,0,0,0\n',
    );
    expect(h.kesalahan, isEmpty);
    final s = h.soal.single;
    expect((s['subtes'], s['level']), ('TWK', 'mudah')); // dinormalkan
    expect(s['stem'], 'Sila ke-1, bunyinya?');
    expect((s['options'] as List), hasLength(5));
    expect(validasiSoal(s), isEmpty);
  });

  test('kolom hilang dan bobot bukan angka dilaporkan', () {
    expect(csvKeSoal('id,subtes\nx,TWK').kesalahan.single, contains('Kolom tidak ditemukan'));
    final h = csvKeSoal(
      '$judul\ntwk-0102,TWK,pilar_negara.pancasila,mudah,s,p,a,b,c,d,e,5,x,0,0,0\n',
    );
    expect(h.soal, isEmpty);
    expect(h.kesalahan.single, contains('bobot_b'));
  });

  test('CSV kosong ditolak', () {
    expect(csvKeSoal('').kesalahan, isNotEmpty);
    expect(csvKeSoal(judul).kesalahan, isNotEmpty);
  });
}
