// Aturan validasi impor soal (PRD 12.2). Aturan yang sama ditegakkan di
// server oleh internal.validasi_soal() di migrasi; dua-duanya harus sejalan.

import '../content/daftar_topik.dart';

const _label = ['A', 'B', 'C', 'D', 'E'];
final _polaId = RegExp(r'^(twk|tiu|tkp)-[0-9]{4,}$');

/// Mengembalikan daftar pesan kesalahan berbahasa Indonesia. Kosong = valid.
///
/// [statusDiizinkan]: impor hanya menerima draft dan review; penerbitan
/// lewat alur review (T-204).
List<String> validasiSoal(
  Map<String, dynamic> s, {
  Map<String, String> daftarTopik = kDaftarTopik,
  Set<String> statusDiizinkan = const {'draft', 'review'},
}) {
  final e = <String>[];
  final id = s['id'];
  final subtes = s['subtes'];

  if (id is! String || !_polaId.hasMatch(id)) {
    e.add('id harus berformat twk-0001, tiu-0001, atau tkp-0001');
  }
  if (subtes is! String || !const {'TWK', 'TIU', 'TKP'}.contains(subtes)) {
    e.add('subtes harus TWK, TIU, atau TKP');
  } else if (id is String && !id.startsWith('${subtes.toLowerCase()}-')) {
    e.add('awalan id tidak sesuai subtes $subtes');
  }
  if (!const {'mudah', 'sedang', 'sulit'}.contains(s['level'])) {
    e.add('level harus mudah, sedang, atau sulit');
  }
  if (!_terisi(s['stem'])) e.add('stem wajib diisi');
  if (!_terisi(s['penjelasan'])) e.add('penjelasan wajib diisi');

  final topik = s['topik'];
  if (topik is! String || !daftarTopik.containsKey(topik)) {
    e.add('topik "$topik" tidak ada di daftar topik');
  } else if (subtes is String && daftarTopik[topik] != subtes) {
    e.add('topik "$topik" milik ${daftarTopik[topik]}, bukan $subtes');
  }

  final status = s['status'] ?? 'draft';
  if (!statusDiizinkan.contains(status)) {
    e.add('status "$status" tidak boleh diimpor; gunakan ${statusDiizinkan.join(' atau ')}');
  }

  final opsi = s['options'];
  if (opsi is! List || opsi.length != 5) {
    e.add('harus tepat 5 opsi');
    return e;
  }

  final label = <String>[];
  final bobot = <int>[];
  for (final o in opsi) {
    if (o is! Map) {
      e.add('format opsi tidak valid');
      return e;
    }
    label.add('${o['label']}');
    if (!_terisi(o['teks'])) e.add('teks opsi ${o['label']} wajib diisi');
    final b = o['bobot'];
    if (b is! int) {
      e.add('bobot opsi ${o['label']} harus bilangan bulat');
    } else {
      bobot.add(b);
    }
  }

  if ((List.of(label)..sort()).join() != _label.join()) {
    e.add('label opsi harus A sampai E tanpa duplikat');
  }

  if (bobot.length == 5 && subtes is String) {
    final urut = List.of(bobot)..sort();
    if (subtes == 'TKP') {
      if (urut.join(',') != '1,2,3,4,5') {
        e.add('bobot TKP harus 1, 2, 3, 4, 5 tanpa duplikat');
      }
    } else if (urut.join(',') != '0,0,0,0,5') {
      e.add('$subtes harus punya tepat satu opsi bernilai 5 dan sisanya 0');
    }
  }

  return e;
}

bool _terisi(Object? v) => v is String && v.trim().isNotEmpty;
