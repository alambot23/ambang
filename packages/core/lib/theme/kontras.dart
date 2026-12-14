import 'dart:math' as math;
import 'dart:ui' show Color;

/// Rasio kontras WCAG 2.x antara dua warna opak (1 sampai 21).
double rasioKontras(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final terang = math.max(la, lb);
  final gelap = math.min(la, lb);
  return (terang + 0.05) / (gelap + 0.05);
}
