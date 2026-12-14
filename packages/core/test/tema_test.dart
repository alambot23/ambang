import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('kontras token (PRD 9.7)', () {
    for (final (nama, p) in [('terang', AmbangPalet.terang), ('gelap', AmbangPalet.gelap)]) {
      group(nama, () {
        // Warna yang dipakai sebagai teks di atas latar.
        for (final (token, warna) in [
          ('tinta', p.tinta),
          ('tintaPudar', p.tintaPudar),
          ('utama', p.utama),
          ('api', p.api),
          ('biru', p.biru),
          ('terjawab', p.terjawab),
          ('gugur', p.gugur),
        ]) {
          test('$token di atas kertas >= 4,5:1', () {
            expect(rasioKontras(warna, p.kertas), greaterThanOrEqualTo(4.5));
          });
          test('$token di atas permukaan >= 4,5:1', () {
            expect(rasioKontras(warna, p.permukaan), greaterThanOrEqualTo(4.5));
          });
        }

        test('teks di atas tombol utama >= 4,5:1', () {
          expect(rasioKontras(p.kertas, p.utama), greaterThanOrEqualTo(4.5));
        });

        test('batas komponen interaktif (tintaPudar) >= 3:1', () {
          expect(rasioKontras(p.tintaPudar, p.kertas), greaterThanOrEqualTo(3));
        });

        test('batang ambang terjawab dan gugur terlihat >= 3:1', () {
          expect(rasioKontras(p.terjawab, p.kertas), greaterThanOrEqualTo(3));
          expect(rasioKontras(p.gugur, p.kertas), greaterThanOrEqualTo(3));
        });
      });
    }

    test('ikon penanda (kuning) terlihat di atas kertas gelap dan latar api terbaca', () {
      expect(rasioKontras(AmbangPalet.gelap.penanda, AmbangPalet.gelap.kertas), greaterThanOrEqualTo(3));
      for (final p in [AmbangPalet.terang, AmbangPalet.gelap]) {
        expect(rasioKontras(p.tinta, p.apiLatar), greaterThanOrEqualTo(4.5));
        expect(rasioKontras(p.tinta, p.utamaLatar), greaterThanOrEqualTo(4.5));
        expect(rasioKontras(p.utama, p.utamaLatar), greaterThanOrEqualTo(3));
        expect(rasioKontras(p.api, p.apiLatar), greaterThanOrEqualTo(3));
      }
    });
  });

  group('ThemeData', () {
    for (final (nama, tema, p) in [
      ('terang', AmbangTema.terang(), AmbangPalet.terang),
      ('gelap', AmbangTema.gelap(), AmbangPalet.gelap),
    ]) {
      test('$nama: latar, warna utama, dan ekstensi', () {
        expect(tema.scaffoldBackgroundColor, p.kertas);
        expect(tema.colorScheme.primary, p.utama);
        expect(tema.extension<AmbangWarna>()!.palet, same(p));
        final soal = tema.extension<AmbangTeks>()!.soal;
        expect(soal.fontSize, 17);
        expect(soal.height, 1.6);
        expect(soal.fontFamily, AmbangFont.soal);
      });

      test('$nama: radius menurut peran', () {
        final tombol = tema.filledButtonTheme.style!.shape!.resolve({})! as RoundedRectangleBorder;
        expect(tombol.borderRadius, BorderRadius.circular(16));
        final lembar = tema.bottomSheetTheme.shape! as RoundedRectangleBorder;
        expect(lembar.borderRadius, const BorderRadius.vertical(top: Radius.circular(24)));
        final input = tema.inputDecorationTheme.border! as OutlineInputBorder;
        expect(input.borderRadius, BorderRadius.circular(12));
      });

      test('$nama: bayangan hanya pada lembar bawah', () {
        expect(tema.cardTheme.elevation, 0);
        expect(tema.appBarTheme.elevation, 0);
        expect(tema.dialogTheme.elevation, 0);
        expect(tema.filledButtonTheme.style!.elevation?.resolve({}), 0);
        expect(tema.bottomSheetTheme.modalElevation, greaterThan(0));
      });

      test('$nama: ukuran teks hanya dari skala', () {
        final t = tema.textTheme;
        for (final g in [
          t.displayLarge, t.displayMedium, t.displaySmall, t.headlineLarge, t.headlineMedium,
          t.headlineSmall, t.titleLarge, t.titleMedium, t.titleSmall, t.bodyLarge,
          t.bodyMedium, t.bodySmall, t.labelLarge, t.labelMedium, t.labelSmall,
        ]) {
          expect(AmbangFont.skala, contains(g!.fontSize));
        }
      });

      test('$nama: area sentuh tombol minimal 48', () {
        final min = tema.filledButtonTheme.style!.minimumSize!.resolve({})!;
        expect(min.height, greaterThanOrEqualTo(AmbangJarak.areaSentuhMin));
      });
    }
  });
}
