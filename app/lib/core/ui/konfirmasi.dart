import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import 'package:ambang_core/ambang_core.dart';

/// Dialog konfirmasi seragam. Mengembalikan true hanya bila pengguna menekan
/// tombol aksi. Menutup dialog lewat luar atau tombol kembali berarti batal.
Future<bool> konfirmasi(
  BuildContext context, {
  required String judul,
  required String isi,
  required String aksi,
  bool bahaya = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final p = context.palet;
  final ya = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.tombolBatal)),
        FilledButton(
          style: bahaya ? FilledButton.styleFrom(backgroundColor: p.gugur, foregroundColor: p.kertas) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(aksi),
        ),
      ],
    ),
  );
  return ya == true;
}
