// Konversi CSV ke bentuk JSON soal (T-203), supaya validasi dan impor memakai
// satu jalur yang sama. Kolom: id, subtes, topik, level, stem, penjelasan,
// sumber, status, opsi_a..opsi_e, bobot_a..bobot_e (urutan bebas, huruf kecil).

const _huruf = ['a', 'b', 'c', 'd', 'e'];

class HasilCsv {
  const HasilCsv({required this.soal, required this.kesalahan});

  final List<Map<String, dynamic>> soal;
  final List<String> kesalahan;
}

/// Memecah teks CSV (RFC 4180): tanda kutip ganda, koma/titik koma di dalam
/// kutip, dan baris baru di dalam kutip. Pemisah dideteksi dari baris pertama.
List<List<String>> uraiCsv(String teks) {
  var t = teks.startsWith('﻿') ? teks.substring(1) : teks;
  final barisPertama = t.split(RegExp(r'\r?\n')).first;
  final pemisah = ';'.allMatches(barisPertama).length > ','.allMatches(barisPertama).length ? ';' : ',';

  final hasil = <List<String>>[];
  var baris = <String>[];
  final sel = StringBuffer();
  var dalamKutip = false;

  void akhiriSel() {
    baris.add(sel.toString());
    sel.clear();
  }

  void akhiriBaris() {
    akhiriSel();
    if (baris.any((s) => s.trim().isNotEmpty)) hasil.add(baris);
    baris = <String>[];
  }

  for (var i = 0; i < t.length; i++) {
    final c = t[i];
    if (dalamKutip) {
      if (c == '"') {
        if (i + 1 < t.length && t[i + 1] == '"') {
          sel.write('"');
          i++;
        } else {
          dalamKutip = false;
        }
      } else {
        sel.write(c);
      }
    } else if (c == '"') {
      dalamKutip = true;
    } else if (c == pemisah) {
      akhiriSel();
    } else if (c == '\n') {
      akhiriBaris();
    } else if (c == '\r') {
      // diabaikan; \n yang mengakhiri baris
    } else {
      sel.write(c);
    }
  }
  if (sel.isNotEmpty || baris.isNotEmpty) akhiriBaris();
  return hasil;
}

HasilCsv csvKeSoal(String teks) {
  final tabel = uraiCsv(teks);
  if (tabel.length < 2) {
    return const HasilCsv(soal: [], kesalahan: ['CSV harus punya baris judul dan minimal satu soal']);
  }
  final judul = [for (final h in tabel.first) h.trim().toLowerCase()];
  final wajib = ['id', 'subtes', 'topik', 'level', 'stem', 'penjelasan'];
  final hilang = [
    for (final k in [...wajib, for (final h in _huruf) 'opsi_$h', for (final h in _huruf) 'bobot_$h'])
      if (!judul.contains(k)) k,
  ];
  if (hilang.isNotEmpty) {
    return HasilCsv(soal: const [], kesalahan: ['Kolom tidak ditemukan: ${hilang.join(', ')}']);
  }

  final kesalahan = <String>[];
  final soal = <Map<String, dynamic>>[];
  for (var r = 1; r < tabel.length; r++) {
    final sel = tabel[r];
    String ambil(String k) {
      final i = judul.indexOf(k);
      return i >= 0 && i < sel.length ? sel[i].trim() : ''; // kolom opsional bisa tidak ada
    }

    final id = ambil('id');
    final opsi = <Map<String, dynamic>>[];
    var bobotRusak = false;
    for (final h in _huruf) {
      final b = int.tryParse(ambil('bobot_$h'));
      if (b == null) {
        kesalahan.add('baris $r ($id): bobot_$h harus berupa angka');
        bobotRusak = true;
        continue;
      }
      opsi.add({'label': h.toUpperCase(), 'teks': ambil('opsi_$h'), 'bobot': b});
    }
    if (bobotRusak) continue;

    final s = <String, dynamic>{
      'id': id,
      'subtes': ambil('subtes').toUpperCase(),
      'topik': ambil('topik'),
      'level': ambil('level').toLowerCase(),
      'stem': ambil('stem'),
      'penjelasan': ambil('penjelasan'),
      'options': opsi,
    };
    final sumber = ambil('sumber');
    final status = ambil('status').toLowerCase();
    if (sumber.isNotEmpty) s['sumber'] = sumber;
    if (status.isNotEmpty) s['status'] = status;
    soal.add(s);
  }
  return HasilCsv(soal: soal, kesalahan: kesalahan);
}
