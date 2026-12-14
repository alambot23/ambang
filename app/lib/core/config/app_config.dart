import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  /// Soal dari aset diberi status terbit saat dimuat. Aturan penulis dan
  /// peninjau berbeda (PRD T-204) tidak ditegakkan pada mode lokal satu perangkat.
  static const bool terbitkanSeed = true;

  /// Daftar email admin, dipisah koma:
  /// flutter run --dart-define=ADMIN_EMAILS=saya@gmail.com,rekan@gmail.com
  /// Tulis `tamu` untuk menjadikan akun tamu sebagai admin (APK tanpa Firebase).
  static const String _adminEmail = String.fromEnvironment('ADMIN_EMAILS');

  static Set<String> get adminEmail => _adminEmail
      .split(',')
      .map((e) => e.trim().toLowerCase())
      .where((e) => e.isNotEmpty)
      .toSet();

  /// Menu admin: selalu ada di mode debug, di rilis hanya untuk email terdaftar.
  static bool adalahAdmin(String? email) =>
      kDebugMode || (email != null && adminEmail.contains(email.toLowerCase()));

  /// Jumlah soal per transaksi impor, agar tidak melebihi batas variabel SQLite.
  static const int ukuranBatchImpor = 400;
}
