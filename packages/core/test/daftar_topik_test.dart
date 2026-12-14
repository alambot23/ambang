import 'package:ambang_core/ambang_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kelompokTopik mengambil segmen pertama', () {
    expect(kelompokTopik('pilar_negara.pancasila'), 'pilar_negara');
    expect(kelompokTopik('tik'), 'tik');
  });

  test('setiap topik terdaftar milik salah satu subtes', () {
    expect(kDaftarTopik.values.toSet(), {'TWK', 'TIU', 'TKP'});
  });
}
