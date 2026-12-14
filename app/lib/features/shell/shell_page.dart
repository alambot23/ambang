import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/notif/pengingat.dart';
import '../catalog/beranda_page.dart';
import '../habit/kebiasaan_page.dart';
import '../stats/statistik_page.dart';

/// Kerangka tiga tab: Beranda, Statistik, Profil.
class ShellPage extends ConsumerWidget {
  const ShellPage({super.key, required this.cangkang});

  final StatefulNavigationShell cangkang;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Jadwal pengingat disusun ulang tiap ringkasan kebiasaan berubah.
    ref.listen(ringkasanProvider, (_, next) {
      final r = next.valueOrNull;
      if (r != null) terapkanPengingat(ref, l10n, r);
    });
    return Scaffold(
      body: cangkang,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor, width: 2),
          ),
        ),
        child: NavigationBar(
          selectedIndex: cangkang.currentIndex,
          onDestinationSelected: (i) {
            // Data tab lain bisa basi setelah ujian; muat ulang saat berpindah.
            ref.invalidate(berandaProvider);
            ref.invalidate(ringkasanProvider);
            ref.invalidate(statistikProvider);
            cangkang.goBranch(i, initialLocation: i == cangkang.currentIndex);
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: l10n.navBeranda,
            ),
            NavigationDestination(
              icon: const Icon(Icons.insights_outlined),
              selectedIcon: const Icon(Icons.insights),
              label: l10n.navStatistik,
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: l10n.navProfil,
            ),
          ],
        ),
      ),
    );
  }
}
