import 'package:flutter/material.dart';

import 'tokens.dart';

/// Akses palet lewat `Theme.of(context).extension<AmbangWarna>()!.palet`
/// untuk warna status (terjawab, penanda, gugur, garis) yang tidak punya
/// padanan di ColorScheme.
@immutable
class AmbangWarna extends ThemeExtension<AmbangWarna> {
  const AmbangWarna(this.palet);

  final AmbangPalet palet;

  @override
  AmbangWarna copyWith({AmbangPalet? palet}) => AmbangWarna(palet ?? this.palet);

  @override
  AmbangWarna lerp(covariant AmbangWarna? other, double t) =>
      (other == null || t < 0.5) ? this : other;
}

/// Gaya teks khusus yang bukan bagian dari TextTheme Material.
@immutable
class AmbangTeks extends ThemeExtension<AmbangTeks> {
  const AmbangTeks({required this.soal, required this.angka});

  /// Teks soal dan pembahasan: Source Serif 4, 17 / 1,6.
  final TextStyle soal;

  /// Angka timer dan skor: angka tabular. Ukuran diatur dengan copyWith.
  final TextStyle angka;

  @override
  AmbangTeks copyWith({TextStyle? soal, TextStyle? angka}) =>
      AmbangTeks(soal: soal ?? this.soal, angka: angka ?? this.angka);

  @override
  AmbangTeks lerp(covariant AmbangTeks? other, double t) {
    if (other == null) return this;
    return AmbangTeks(
      soal: TextStyle.lerp(soal, other.soal, t)!,
      angka: TextStyle.lerp(angka, other.angka, t)!,
    );
  }
}

abstract final class AmbangTema {
  static ThemeData terang() => _bangun(AmbangPalet.terang, Brightness.light);
  static ThemeData gelap() => _bangun(AmbangPalet.gelap, Brightness.dark);

  /// Font variabel: bobot harus diteruskan juga sebagai FontVariation.
  static TextStyle _ui(double ukuran, FontWeight bobot, Color warna,
      {double tinggi = 1.4}) {
    assert(AmbangFont.skala.contains(ukuran), 'Ukuran $ukuran di luar skala');
    return TextStyle(
      fontFamily: AmbangFont.ui,
      fontSize: ukuran,
      fontWeight: bobot,
      fontVariations: [FontVariation.weight(bobot.value.toDouble())],
      height: tinggi,
      color: warna,
      letterSpacing: 0,
    );
  }

  static TextTheme _teks(AmbangPalet p) {
    const w4 = FontWeight.w400;
    const w5 = FontWeight.w500;
    const w7 = FontWeight.w700;
    final t = p.tinta;
    return TextTheme(
      displayLarge: _ui(32, w7, t, tinggi: 1.25),
      displayMedium: _ui(32, w7, t, tinggi: 1.25),
      displaySmall: _ui(32, w7, t, tinggi: 1.25),
      headlineLarge: _ui(32, w7, t, tinggi: 1.25),
      headlineMedium: _ui(24, w7, t, tinggi: 1.3),
      headlineSmall: _ui(24, w5, t, tinggi: 1.3),
      titleLarge: _ui(20, w7, t, tinggi: 1.3),
      titleMedium: _ui(16, w7, t),
      titleSmall: _ui(14, w5, t),
      bodyLarge: _ui(16, w4, t, tinggi: 1.5),
      bodyMedium: _ui(14, w4, t, tinggi: 1.5),
      bodySmall: _ui(12, w4, p.tintaPudar, tinggi: 1.5),
      labelLarge: _ui(16, w7, t),
      labelMedium: _ui(14, w5, t),
      labelSmall: _ui(12, w5, p.tintaPudar),
    );
  }

  static ThemeData _bangun(AmbangPalet p, Brightness b) {
    final teks = _teks(p);
    final terang = b == Brightness.light;

    final skema = ColorScheme(
      brightness: b,
      primary: p.utama,
      onPrimary: p.kertas,
      secondary: p.biru,
      onSecondary: p.kertas,
      tertiary: p.api,
      onTertiary: p.kertas,
      error: p.gugur,
      onError: p.kertas,
      surface: p.kertas,
      onSurface: p.tinta,
      onSurfaceVariant: p.tintaPudar,
      surfaceContainerLowest: p.kertas,
      surfaceContainerLow: p.permukaan,
      primaryContainer: p.utamaLatar,
      onPrimaryContainer: p.tinta,
      surfaceContainer: p.permukaan,
      surfaceContainerHigh: p.permukaan,
      surfaceContainerHighest: p.permukaan,
      outline: p.tintaPudar,
      outlineVariant: p.garis,
      surfaceTint: Colors.transparent,
      shadow: const Color(0xFF000000),
      scrim: const Color(0xFF000000),
      inverseSurface: p.tinta,
      onInverseSurface: p.kertas,
      inversePrimary: terang ? AmbangPalet.gelap.utama : AmbangPalet.terang.utama,
    );

    final bentukTombol = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AmbangRadius.tombol),
    );
    const ukuranTombolMin = Size(64, AmbangJarak.areaSentuhMin);
    const paddingTombol = EdgeInsets.symmetric(
      horizontal: AmbangJarak.s5,
      vertical: AmbangJarak.s3,
    );

    OutlineInputBorder bingkaiInput(Color warna, [double tebal = AmbangGaris.tebal]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(AmbangRadius.input),
          borderSide: BorderSide(color: warna, width: tebal),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: skema,
      scaffoldBackgroundColor: p.kertas,
      canvasColor: p.kertas,
      fontFamily: AmbangFont.ui,
      textTheme: teks,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      dividerTheme: DividerThemeData(
        color: p.garis,
        thickness: AmbangGaris.tebal,
        space: AmbangGaris.tebal,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.kertas,
        foregroundColor: p.tinta,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: teks.titleLarge,
        shape: Border(bottom: BorderSide(color: p.garis, width: AmbangGaris.tebal)),
      ),
      // Tidak ada kartu berbayang: struktur dari garis.
      cardTheme: CardThemeData(
        elevation: 0,
        color: p.kertas,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AmbangRadius.kartu),
          side: BorderSide(color: p.garis, width: AmbangGaris.tebal),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.utama,
          foregroundColor: p.kertas,
          minimumSize: ukuranTombolMin,
          padding: paddingTombol,
          shape: bentukTombol,
          textStyle: teks.labelLarge,
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.utama,
          foregroundColor: p.kertas,
          minimumSize: ukuranTombolMin,
          padding: paddingTombol,
          shape: bentukTombol,
          textStyle: teks.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.utama,
          minimumSize: ukuranTombolMin,
          padding: paddingTombol,
          shape: bentukTombol,
          textStyle: teks.labelLarge,
          side: BorderSide(color: p.utama, width: AmbangGaris.tebal),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.utama,
          minimumSize: ukuranTombolMin,
          shape: bentukTombol,
          textStyle: teks.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: bingkaiInput(p.tintaPudar),
        enabledBorder: bingkaiInput(p.tintaPudar),
        focusedBorder: bingkaiInput(p.utama, 2),
        errorBorder: bingkaiInput(p.gugur),
        focusedErrorBorder: bingkaiInput(p.gugur, 2),
        labelStyle: teks.bodyLarge?.copyWith(color: p.tintaPudar),
        hintStyle: teks.bodyLarge?.copyWith(color: p.tintaPudar),
        errorStyle: teks.bodySmall?.copyWith(color: p.gugur),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AmbangJarak.s3,
          vertical: AmbangJarak.s3,
        ),
      ),
      // Satu-satunya bayangan di aplikasi.
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.permukaan,
        modalBackgroundColor: p.permukaan,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        modalElevation: 8,
        shadowColor: const Color(0xFF000000),
        showDragHandle: true,
        dragHandleColor: p.tintaPudar,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AmbangRadius.lembarBawah),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.kertas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: teks.titleLarge,
        contentTextStyle: teks.bodyLarge,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AmbangRadius.tombol),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.tinta,
        contentTextStyle: teks.bodyMedium?.copyWith(color: p.kertas),
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AmbangRadius.input),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.kertas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: p.utamaLatar,
        iconTheme: WidgetStateProperty.resolveWith((st) => IconThemeData(
              color: st.contains(WidgetState.selected) ? p.utama : p.tintaPudar,
              size: 26,
            )),
        labelTextStyle: WidgetStateProperty.resolveWith((st) => teks.labelMedium?.copyWith(
              color: st.contains(WidgetState.selected) ? p.utama : p.tintaPudar,
              fontWeight: FontWeight.w700,
            )),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.utama,
        linearTrackColor: p.garis,
        linearMinHeight: 10,
      ),
      extensions: [
        AmbangWarna(p),
        AmbangTeks(
          soal: TextStyle(
            fontFamily: AmbangFont.soal,
            fontSize: AmbangFont.ukuranSoal,
            height: AmbangFont.tinggiBarisSoal,
            fontWeight: FontWeight.w400,
            fontVariations: [
              FontVariation.weight(400),
              FontVariation.opticalSize(AmbangFont.ukuranSoal),
            ],
            color: p.tinta,
          ),
          angka: _ui(16, FontWeight.w700, p.tinta, tinggi: 1.2).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

