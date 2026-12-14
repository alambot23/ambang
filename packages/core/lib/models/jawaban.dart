import 'package:flutter/foundation.dart';

/// Satu baris `attempt_answers`. [label] null berarti kosong.
@immutable
class Jawaban {
  const Jawaban({required this.questionId, this.label, this.ragu = false, this.detik = 0});

  final String questionId;
  final String? label;
  final bool ragu;
  final int detik;
}
