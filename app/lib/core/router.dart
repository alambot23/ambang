import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/admin_page.dart';
import '../features/admin/editor_soal_page.dart';
import '../features/auth/login_page.dart';
import '../features/catalog/beranda_page.dart';
import '../features/catalog/paket_detail_page.dart';
import '../features/exam/ujian_page.dart';
import '../features/habit/kebiasaan_page.dart';
import '../features/history/riwayat_page.dart';
import '../features/shell/shell_page.dart';
import '../features/stats/statistik_page.dart';
import '../features/result/hasil_page.dart';
import '../features/review/pembahasan_page.dart';
import 'providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Router dibuat sekali; perubahan status masuk hanya memicu redirect ulang.
  final segarkan = ValueNotifier<int>(0);
  ref.listen(akunProvider, (_, __) => segarkan.value++);
  ref.onDispose(segarkan.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: segarkan,
    redirect: (context, state) {
      final masuk = ref.read(akunProvider).valueOrNull != null;
      final diLogin = state.matchedLocation == '/masuk';
      if (!masuk) return diLogin ? null : '/masuk';
      if (diLogin) return '/';
      // Menu admin dijaga juga di router, bukan hanya disembunyikan.
      if (state.matchedLocation.startsWith('/admin') && !ref.read(adminProvider)) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/masuk', builder: (_, __) => const LoginPage()),
      StatefulShellRoute.indexedStack(
        builder: (_, __, cangkang) => ShellPage(cangkang: cangkang),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/', builder: (_, __) => const BerandaPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/statistik', builder: (_, __) => const StatistikPage()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profil', builder: (_, __) => const ProfilPage()),
          ]),
        ],
      ),
      GoRoute(
        path: '/paket/:id',
        builder: (_, s) => PaketDetailPage(paketId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/ujian/:id',
        builder: (_, s) => UjianPage(attemptId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/hasil/:id',
        builder: (_, s) => HasilPage(
          attemptId: s.pathParameters['id']!,
          waktuHabis: s.uri.queryParameters['habis'] == '1',
        ),
      ),
      GoRoute(
        path: '/pembahasan/:id',
        builder: (_, s) => PembahasanPage(attemptId: s.pathParameters['id']!),
      ),
      GoRoute(path: '/riwayat', builder: (_, __) => const RiwayatPage()),
      GoRoute(path: '/harian', builder: (_, __) => const SoalHarianPage()),
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminPage(),
        routes: [
          GoRoute(
            path: 'soal',
            builder: (_, state) => EditorSoalPage(idSoal: state.uri.queryParameters['id']),
          ),
        ],
      ),
    ],
  );
});
