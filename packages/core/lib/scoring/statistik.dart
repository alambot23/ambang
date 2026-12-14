// Statistik belajar (PRD F-501 sampai F-504). Fungsi murni: data dari database
// diubah menjadi [CatatanSoal] oleh repositori, agregasi dilakukan di sini.

import 'package:flutter/foundation.dart';

import '../models/subtes.dart';

/// Hasil satu soal pada satu sesi yang sudah dikumpulkan.
@immutable
class CatatanSoal {
  const CatatanSoal({
    required this.topik,
    required this.subtes,
    required this.skor,
    required this.skorMaks,
    required this.terjawab,
    this.detik = 0,
  });

  final String topik;
  final Subtes subtes;

  /// Bobot opsi yang dipilih (0 bila kosong).
  final int skor;

  /// Bobot tertinggi pada soal itu: 5 untuk semua subtes dengan poin_benar 5.
  final int skorMaks;
  final bool terjawab;
  final int detik;
}

@immutable
class StatTopik {
  const StatTopik({
    required this.topik,
    required this.subtes,
    required this.jumlah,
    required this.terjawab,
    required this.skor,
    required this.skorMaks,
    required this.detikTotal,
  });

  final String topik;
  final Subtes subtes;

  /// Seluruh soal topik ini yang pernah muncul, termasuk yang dikosongkan.
  final int jumlah;
  final int terjawab;
  final int skor;
  final int skorMaks;
  final int detikTotal;

  /// 0..1. Soal kosong dihitung 0, sama seperti di skor sebenarnya.
  double get akurasi => skorMaks == 0 ? 0 : skor / skorMaks;

  /// Rata-rata detik per soal yang dijawab.
  double get rataDetik => terjawab == 0 ? 0 : detikTotal / terjawab;
}

/// Agregat per topik. Urut dari akurasi terendah; seri diurutkan dari
/// jumlah soal terbanyak lalu nama topik, agar hasilnya stabil.
List<StatTopik> agregatTopik(Iterable<CatatanSoal> catatan) {
  final peta = <String, List<CatatanSoal>>{};
  for (final c in catatan) {
    peta.putIfAbsent(c.topik, () => []).add(c);
  }
  final hasil = [
    for (final e in peta.entries)
      StatTopik(
        topik: e.key,
        subtes: e.value.first.subtes,
        jumlah: e.value.length,
        terjawab: e.value.where((c) => c.terjawab).length,
        skor: e.value.fold(0, (a, c) => a + c.skor),
        skorMaks: e.value.fold(0, (a, c) => a + c.skorMaks),
        detikTotal: e.value.fold(0, (a, c) => a + c.detik),
      ),
  ];
  hasil.sort(_urutLemah);
  return hasil;
}

int _urutLemah(StatTopik a, StatTopik b) {
  final k = a.akurasi.compareTo(b.akurasi);
  if (k != 0) return k;
  final j = b.jumlah.compareTo(a.jumlah);
  return j != 0 ? j : a.topik.compareTo(b.topik);
}

/// Akurasi per subtes dari seluruh catatan.
Map<Subtes, StatTopik> agregatSubtes(Iterable<CatatanSoal> catatan) {
  final hasil = <Subtes, StatTopik>{};
  for (final s in Subtes.values) {
    final dari = catatan.where((c) => c.subtes == s).toList();
    if (dari.isEmpty) continue;
    hasil[s] = StatTopik(
      topik: s.kode,
      subtes: s,
      jumlah: dari.length,
      terjawab: dari.where((c) => c.terjawab).length,
      skor: dari.fold(0, (a, c) => a + c.skor),
      skorMaks: dari.fold(0, (a, c) => a + c.skorMaks),
      detikTotal: dari.fold(0, (a, c) => a + c.detik),
    );
  }
  return hasil;
}

/// Topik dengan akurasi terendah. Topik yang baru muncul kurang dari
/// [minimalSoal] kali dilewati karena terlalu sedikit data untuk disimpulkan.
List<StatTopik> topikTerlemah(
  List<StatTopik> semua, {
  int jumlah = 3,
  int minimalSoal = 2,
}) {
  return semua.where((t) => t.jumlah >= minimalSoal).take(jumlah).toList();
}

/// Nama topik untuk tampilan: "numerik.deret" menjadi "Numerik: deret".
String namaTopik(String id) {
  final bagian = id.split('.').map((s) => s.replaceAll('_', ' ')).toList();
  final depan = bagian.first;
  final kepala = depan.isEmpty ? depan : depan[0].toUpperCase() + depan.substring(1);
  return bagian.length == 1 ? kepala : '$kepala: ${bagian.skip(1).join(' ')}';
}
