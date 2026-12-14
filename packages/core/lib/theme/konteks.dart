import 'package:flutter/widgets.dart';
import 'package:flutter/material.dart' show Theme;

import 'ambang_theme.dart';
import 'tokens.dart';

/// Jalan pintas ke token lewat BuildContext, supaya widget tidak menulis
/// warna sendiri (R7).
extension AmbangKonteks on BuildContext {
  AmbangPalet get palet => Theme.of(this).extension<AmbangWarna>()!.palet;
  AmbangTeks get teksAmbang => Theme.of(this).extension<AmbangTeks>()!;
}
