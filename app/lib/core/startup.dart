import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/gen/app_localizations.dart';
import 'db/seed_service.dart';
import 'providers.dart';

final seedServiceProvider = Provider(
  (ref) => SeedService(ref.watch(databaseProvider), ref.watch(bankSoalRepositoryProvider)),
);

/// Memuat soal contoh dan konfigurasi dari aset. Pemuatan berikutnya hanya
/// satu query kecil (hash aset tidak berubah).
final startupProvider = FutureProvider<void>((ref) async {
  await ref.read(seedServiceProvider).pastikanSeed(rootBundle);
});

/// Menahan seluruh aplikasi sampai database siap.
class GerbangStartup extends ConsumerWidget {
  const GerbangStartup({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(startupProvider);
    return async.when(
      data: (_) => child,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context).galatStartup,
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                SelectableText('$e', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => ref.invalidate(startupProvider),
                  child: Text(AppLocalizations.of(context).tombolCobaLagi),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
