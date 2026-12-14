import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/gen/app_localizations.dart';

/// Layar sementara Tahap 0: membuktikan tema, font, dan lokalisasi terpasang.
/// Diganti beranda sungguhan di Tahap 1 (T-102).
class BerandaSementara extends StatelessWidget {
  const BerandaSementara({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.namaAplikasi)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AmbangJarak.s4),
          children: [
            Text(l10n.berandaJudul, style: tema.textTheme.headlineMedium),
            const SizedBox(height: AmbangJarak.s2),
            Text(
              l10n.riwayatKosong,
              style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: AmbangJarak.s6),
            // Paket belum ada sampai Tahap 1, jadi tombol dinonaktifkan.
            FilledButton(onPressed: null, child: Text(l10n.tombolMulai)),
          ],
        ),
      ),
    );
  }
}
