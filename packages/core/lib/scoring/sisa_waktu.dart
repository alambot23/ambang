// Waktu ujian lokal (ADR-001, pengganti R4 versi server).

/// Sumber waktu dalam milidetik sejak epoch. Bisa diganti di test.
typedef SumberWaktu = int Function();

/// Jam yang tidak pernah mundur: hasil [sekarang] adalah maksimum dari jam
/// sistem dan waktu terakhir yang pernah terlihat. Mengubah jam perangkat ke
/// masa lalu tidak menambah sisa waktu ujian.
///
/// Batasan: bila pengguna mundurkan jam saat aplikasi tertutup, ia hanya
/// mendapat selisih antara waktu terakhir tersimpan dan saat aplikasi dibuka.
class JamAman {
  JamAman({SumberWaktu? sumber, int terakhirMs = 0})
      : _sumber = sumber ?? _jamSistem,
        _terakhir = terakhirMs;

  static int _jamSistem() => DateTime.now().millisecondsSinceEpoch;

  final SumberWaktu _sumber;
  int _terakhir;

  int sekarang() {
    final n = _sumber();
    if (n > _terakhir) _terakhir = n;
    return _terakhir;
  }

  /// Waktu terakhir yang terlihat; disimpan ke database agar bertahan saat
  /// aplikasi ditutup.
  int get terakhir => _terakhir;
}

/// Sisa detik (dibulatkan ke atas), tidak pernah negatif.
int sisaDetik({required int kedaluwarsaMs, required int sekarangMs}) {
  final selisih = kedaluwarsaMs - sekarangMs;
  if (selisih <= 0) return 0;
  return (selisih + 999) ~/ 1000;
}
