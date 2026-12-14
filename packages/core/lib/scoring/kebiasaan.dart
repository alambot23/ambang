// Kebiasaan belajar: hitung mundur ujian, streak, dan soal harian
// (PRD F-104, F-601, F-602). Fungsi murni, waktu dikirim dari luar.

/// Kunci hari 'yyyy-MM-dd' menurut tanggal kalender lokal pada [d].
String kunciHari(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime? urai(String? kunci) {
  if (kunci == null) return null;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(kunci);
  if (m == null) return null;
  return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

/// Selisih hari kalender dari [sekarang] ke [ujian]. 0 = hari ini, negatif =
/// sudah lewat. Dihitung dari tanggal saja (aman dari perubahan jam musim).
int? hariMenuju(DateTime? ujian, DateTime sekarang) {
  if (ujian == null) return null;
  final a = DateTime.utc(sekarang.year, sekarang.month, sekarang.day);
  final b = DateTime.utc(ujian.year, ujian.month, ujian.day);
  return b.difference(a).inDays;
}

/// Jumlah hari berturut-turut yang aktif, berakhir hari ini. Bila hari ini
/// belum aktif, hitungan berakhir kemarin (streak baru putus saat hari lewat).
int hitungStreak(Set<String> hariAktif, DateTime hariIni) {
  var hari = DateTime(hariIni.year, hariIni.month, hariIni.day);
  if (!hariAktif.contains(kunciHari(hari))) {
    hari = DateTime(hari.year, hari.month, hari.day - 1);
  }
  var n = 0;
  while (hariAktif.contains(kunciHari(hari))) {
    n++;
    hari = DateTime(hari.year, hari.month, hari.day - 1);
  }
  return n;
}

/// Soal harian: pilihan tetap untuk satu pengguna pada satu hari (hash FNV-1a
/// dari uid + tanggal), tidak berubah selama hari itu walau aplikasi dibuka
/// ulang. Null bila tidak ada soal.
String? pilihSoalHarian(Iterable<String> idSoal, DateTime hari, String uid) {
  final urut = idSoal.toList()..sort();
  if (urut.isEmpty) return null;
  var h = 0x811c9dc5;
  for (final c in '$uid|${kunciHari(hari)}'.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
  }
  return urut[h % urut.length];
}

/// Streak terpanjang yang pernah dicapai dari kumpulan hari aktif.
int streakTerpanjang(Set<String> hariAktif) {
  final hari = hariAktif.map(urai).whereType<DateTime>().toList()..sort();
  var terbaik = 0;
  var sekarang = 0;
  DateTime? sebelum;
  for (final h in hari) {
    if (sebelum != null && DateTime(sebelum.year, sebelum.month, sebelum.day + 1) == h) {
      sekarang++;
    } else {
      sekarang = 1;
    }
    if (sekarang > terbaik) terbaik = sekarang;
    sebelum = h;
  }
  return terbaik;
}

/// Satu hari pada baris pekan di kartu streak.
class HariPekan {
  const HariPekan({required this.tanggal, required this.aktif, required this.hariIni, required this.depan});

  final DateTime tanggal;
  final bool aktif;
  final bool hariIni;

  /// true bila hari ini belum tiba.
  final bool depan;
}

/// Senin sampai Minggu pada pekan yang memuat [hariIni].
List<HariPekan> pekanIni(Set<String> hariAktif, DateTime hariIni) {
  final h = DateTime(hariIni.year, hariIni.month, hariIni.day);
  final senin = DateTime(h.year, h.month, h.day - (h.weekday - DateTime.monday));
  return [
    for (var i = 0; i < 7; i++)
      () {
        final t = DateTime(senin.year, senin.month, senin.day + i);
        return HariPekan(
          tanggal: t,
          aktif: hariAktif.contains(kunciHari(t)),
          hariIni: t == h,
          depan: t.isAfter(h),
        );
      }(),
  ];
}
