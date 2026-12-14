// Design tokens Ambang (PRD Bagian 9.2).
//
// R7: warna, font, dan jarak di aplikasi dan admin HANYA diambil dari file ini.
// Jangan menulis Color(0x...) atau angka jarak lepas di widget.

import 'dart:ui' show Color;

/// Palet warna bergaya Duolingo: hijau cerah sebagai warna utama, api oranye
/// untuk streak, biru untuk informasi, dengan latar putih/gelap kebiruan.
/// Semua warna teks dan ikon diuji kontrasnya di test/tema_test.dart; hijau dan
/// oranye terang Duolingo asli (#58CC02, #FF9600) terlalu pucat di atas putih,
/// jadi mode terang memakai versi lebih tua (lihat ASSUMPTIONS A-05).
final class AmbangPalet {
  const AmbangPalet({
    required this.utama,
    required this.utamaLatar,
    required this.kertas,
    required this.permukaan,
    required this.tinta,
    required this.tintaPudar,
    required this.garis,
    required this.terjawab,
    required this.penanda,
    required this.gugur,
    required this.api,
    required this.apiLatar,
    required this.biru,
  });

  /// Tombol utama, judul, gelembung terisi, tab aktif.
  final Color utama;

  /// Latar lembut untuk pilihan terpilih dan kartu sorotan.
  final Color utamaLatar;

  /// Latar layar.
  final Color kertas;

  /// Latar lembar bawah, kotak ringkasan, dan bilah navigasi.
  final Color permukaan;

  /// Teks utama.
  final Color tinta;

  /// Teks sekunder. Juga dipakai sebagai garis komponen interaktif
  /// (gelembung kosong, kolom input) agar kontras non-teks >= 3:1 (A-06).
  final Color tintaPudar;

  /// Garis struktur dan pemisah. Bukan untuk batas komponen interaktif.
  final Color garis;

  /// Status terjawab, batang memenuhi ambang.
  final Color terjawab;

  /// Status ragu-ragu (seperti stabilo). Selalu disertai ikon.
  final Color penanda;

  /// Batang di bawah ambang, kesalahan.
  final Color gugur;

  /// Api streak.
  final Color api;

  /// Latar lembut di belakang api streak.
  final Color apiLatar;

  /// Informasi dan aksen sekunder.
  final Color biru;

  static const terang = AmbangPalet(
    utama: Color(0xFF467A4C),
    utamaLatar: Color(0xFFE8F0E7),
    kertas: Color(0xFFFFFFFF),
    permukaan: Color(0xFFF6F7F6),
    tinta: Color(0xFF2F3437),
    tintaPudar: Color(0xFF667073),
    garis: Color(0xFFE3E6E3),
    terjawab: Color(0xFF467A4C),
    penanda: Color(0xFFE0B64A),
    gugur: Color(0xFFB04A44),
    api: Color(0xFF9C6129),
    apiLatar: Color(0xFFF6ECE0),
    biru: Color(0xFF3F6E94),
  );

  static const gelap = AmbangPalet(
    utama: Color(0xFF58CC02),
    utamaLatar: Color(0xFF20361A),
    kertas: Color(0xFF131F24),
    permukaan: Color(0xFF1F2C33),
    tinta: Color(0xFFF1F7FB),
    tintaPudar: Color(0xFF9FB0BA),
    garis: Color(0xFF37464F),
    terjawab: Color(0xFF58CC02),
    penanda: Color(0xFFFFC800),
    gugur: Color(0xFFFF6B6B),
    api: Color(0xFFFF9600),
    apiLatar: Color(0xFF3A2A12),
    biru: Color(0xFF49C0F8),
  );
}

/// Satuan jarak 4.
abstract final class AmbangJarak {
  static const double satuan = 4;
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s12 = 48;

  /// Area sentuh minimal (PRD 9.3 dan 9.7).
  static const double areaSentuhMin = 48;
}

/// Radius berbeda menurut peran. Gelembung jawaban selalu lingkaran penuh.
abstract final class AmbangRadius {
  static const double tombol = 16;
  static const double kartu = 16;
  static const double lembarBawah = 24;
  static const double input = 12;
}

/// Struktur dibentuk oleh garis, bukan kartu bertumpuk.
abstract final class AmbangGaris {
  static const double tebal = 2;
}

abstract final class AmbangFont {
  static const String paket = 'ambang_core';

  /// UI, judul, tombol, angka. Dirancang di Indonesia.
  static const String ui = 'packages/$paket/PlusJakartaSans';

  /// Teks soal dan pembahasan.
  static const String soal = 'packages/$paket/SourceSerif4';

  /// Skala ukuran UI yang diizinkan.
  static const List<double> skala = [12, 14, 16, 20, 24, 32];

  static const double ukuranSoal = 17;
  static const double tinggiBarisSoal = 1.6;

  /// Sekitar 65 karakter Source Serif 4 pada 17 px.
  static const double lebarSoalMaks = 560;
}
