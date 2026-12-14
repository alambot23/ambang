import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/exam_config.dart';
import '../models/subtes.dart';
import 'daftar_topik.dart';

/// Soal yang boleh dipilih perakit (hanya yang berstatus terbit).
@immutable
class SoalRingkas {
  const SoalRingkas({required this.id, required this.subtes, required this.topik});

  final String id;
  final Subtes subtes;
  final String topik;
}

sealed class HasilRakit {
  const HasilRakit();
}

class RakitBerhasil extends HasilRakit {
  const RakitBerhasil(this.idSoal);

  /// Berurutan TWK, TIU, TKP.
  final List<String> idSoal;
}

/// Soal terbit tidak cukup. UI yang menyusun kalimatnya (R6).
class RakitGagal extends HasilRakit {
  const RakitGagal({required this.subtes, required this.butuh, required this.tersedia});

  final Subtes subtes;
  final int butuh;
  final int tersedia;
}

/// Simulasi penuh: jumlah soal per subtes mengikuti [config]. Topik disebar
/// merata antar kelompok (pilar_negara, numerik, dan seterusnya) dengan
/// pengambilan bergiliran, sebagai pendekatan blueprint PRD 12.3.
HasilRakit rakitSimulasiPenuh({
  required List<SoalRingkas> pool,
  required ExamConfig config,
  required Random rng,
}) {
  final hasil = <String>[];
  for (final s in Subtes.values) {
    final butuh = config.jumlah(s);
    final kandidat = pool.where((p) => p.subtes == s).toList();
    if (kandidat.length < butuh) {
      return RakitGagal(subtes: s, butuh: butuh, tersedia: kandidat.length);
    }
    hasil.addAll(_sebarBergiliran(kandidat, butuh, rng));
  }
  return RakitBerhasil(hasil);
}

/// Paket per subtes atau per topik: ambil semua yang cocok, diacak, paling
/// banyak [maks] soal. Hasil diurutkan menurut subtes.
List<String> rakitFilter({
  required List<SoalRingkas> pool,
  required bool Function(SoalRingkas) cocok,
  int? maks,
  required Random rng,
}) {
  final kandidat = pool.where(cocok).toList()..shuffle(rng);
  final dipilih = maks == null ? kandidat : kandidat.take(maks).toList();
  dipilih.sort((a, b) => a.subtes.index.compareTo(b.subtes.index));
  return [for (final p in dipilih) p.id];
}

/// Durasi paket parsial, sebanding dengan jumlah soal (minimal 1 menit).
int durasiProporsional(ExamConfig config, int jumlahSoal) {
  if (config.jumlahSoal == 0) return config.durasiMenit;
  return max(1, (config.durasiMenit * jumlahSoal / config.jumlahSoal).ceil());
}

List<String> _sebarBergiliran(List<SoalRingkas> kandidat, int n, Random rng) {
  final kelompok = <String, List<SoalRingkas>>{};
  for (final k in kandidat) {
    kelompok.putIfAbsent(kelompokTopik(k.topik), () => []).add(k);
  }
  final antrean = kelompok.values.map((l) => l..shuffle(rng)).toList()..shuffle(rng);
  final hasil = <String>[];
  var i = 0;
  while (hasil.length < n) {
    final grup = antrean[i % antrean.length];
    if (grup.isNotEmpty) hasil.add(grup.removeLast().id);
    i++;
  }
  return hasil;
}

// ---------------------------------------------------------------------------
// Paket acak: soal dipilih ulang tiap sesi, berbeda untuk tiap pengguna.
// ---------------------------------------------------------------------------

/// Awalan id paket yang isinya dipilih saat sesi dimulai.
const prefiksPaketAcak = 'acak.';

@immutable
class SpesifikasiAcak {
  const SpesifikasiAcak({
    required this.judul,
    required this.jenis,
    this.twk = 0,
    this.tiu = 0,
    this.tkp = 0,
    this.katalog = true,
  });

  final String judul;

  /// 'simulasi_penuh' | 'per_subtes' | 'per_topik'.
  final String jenis;
  final int twk;
  final int tiu;
  final int tkp;

  /// false = tidak tampil di katalog (dipakai tombol Latihan cepat).
  final bool katalog;

  int jumlah(Subtes s) => switch (s) {
        Subtes.twk => twk,
        Subtes.tiu => tiu,
        Subtes.tkp => tkp,
      };

  int get total => twk + tiu + tkp;
}

/// Paket acak bawaan, urutan = urutan tampil.
const Map<String, SpesifikasiAcak> kPaketAcak = {
  'acak.simulasi': SpesifikasiAcak(
    judul: 'Simulasi SKD lengkap',
    jenis: 'simulasi_penuh',
    twk: 30,
    tiu: 35,
    tkp: 45,
  ),
  'acak.twk': SpesifikasiAcak(judul: 'Latihan TWK', jenis: 'per_subtes', twk: 30),
  'acak.tiu': SpesifikasiAcak(judul: 'Latihan TIU', jenis: 'per_subtes', tiu: 35),
  'acak.tkp': SpesifikasiAcak(judul: 'Latihan TKP', jenis: 'per_subtes', tkp: 45),
  'acak.cepat': SpesifikasiAcak(
    judul: 'Latihan cepat',
    jenis: 'per_topik',
    twk: 3,
    tiu: 3,
    tkp: 4,
    katalog: false,
  ),
};

/// Memilih soal untuk satu sesi: tiap subtes diambil bergiliran dari kelompok
/// topik (agar tersebar), dan soal yang BELUM pernah dijawab pengguna
/// didahulukan. Hasil berurutan TWK, TIU, TKP dan diacak dalam subtes.
/// Bila soal tersedia kurang dari yang diminta, jumlahnya mengikuti yang ada.
List<String> pilihSoalAcak({
  required List<SoalRingkas> pool,
  required SpesifikasiAcak spek,
  required Set<String> sudahDilihat,
  required Random rng,
}) {
  final hasil = <String>[];
  for (final s in Subtes.values) {
    final n = spek.jumlah(s);
    if (n == 0) continue;
    final kelompok = <String, List<SoalRingkas>>{};
    for (final p in pool) {
      if (p.subtes == s) kelompok.putIfAbsent(kelompokTopik(p.topik), () => []).add(p);
    }
    // Di tiap kelompok: yang sudah dilihat di depan, yang baru di belakang;
    // removeLast() mengambil yang baru lebih dulu.
    final antrean = [
      for (final l in kelompok.values)
        [
          ...l.where((p) => sudahDilihat.contains(p.id)).toList()..shuffle(rng),
          ...l.where((p) => !sudahDilihat.contains(p.id)).toList()..shuffle(rng),
        ],
    ]..shuffle(rng);

    final dipilih = <String>[];
    var i = 0;
    while (dipilih.length < n && antrean.any((l) => l.isNotEmpty)) {
      final grup = antrean[i % antrean.length];
      if (grup.isNotEmpty) dipilih.add(grup.removeLast().id);
      i++;
    }
    hasil.addAll(dipilih..shuffle(rng)); // F-312: urutan acak dalam subtes
  }
  return hasil;
}
