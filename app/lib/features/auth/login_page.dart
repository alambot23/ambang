import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/gen/app_localizations.dart';
import '../../core/ui/logo_ambang.dart';
import '../../core/providers.dart';
import 'auth_repository.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _proses = false;

  Future<void> _jalankan(Future<void> Function() aksi) async {
    setState(() => _proses = true);
    try {
      await aksi();
    } on MasukDibatalkan {
      // Pengguna menutup jendela Google: bukan kesalahan.
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        final teks = e.toString();
        final sha = teks.contains('ApiException: 10') || teks.contains('sign_in_failed');
        final detail = teks.length > 180 ? teks.substring(0, 180) : teks;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 12),
            content: Text('${l10n.galatMasuk}\n${sha ? '${l10n.galatMasukSha}\n' : ''}$detail'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _proses = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tema = Theme.of(context).textTheme;
    final firebaseSiap = ref.watch(firebaseSiapProvider);
    final repo = ref.watch(authRepositoryProvider);

    final p = context.palet;


    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AmbangJarak.s6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: const LogoAmbang(ukuran: 104),
                  ),
                  const SizedBox(height: AmbangJarak.s5),
                  Text(
                    l10n.namaAplikasi,
                    textAlign: TextAlign.center,
                    style: tema.displayLarge?.copyWith(color: p.utama),
                  ),
                  const SizedBox(height: AmbangJarak.s2),
                  Text(l10n.loginSlogan, textAlign: TextAlign.center, style: tema.titleMedium),
                  const SizedBox(height: AmbangJarak.s8),
                  const SizedBox(height: AmbangJarak.s12),
                  FilledButton(
                    onPressed: (_proses || !firebaseSiap)
                        ? null
                        : () => _jalankan(repo.masukDenganGoogle),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _proses
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: p.kertas),
                              )
                            : const Icon(Icons.login),
                        const SizedBox(width: AmbangJarak.s2),
                        Text(l10n.tombolMasukGoogle),
                      ],
                    ),
                  ),
                  const SizedBox(height: AmbangJarak.s3),
                  OutlinedButton(
                    onPressed: _proses ? null : () => _jalankan(repo.masukSebagaiTamu),
                    child: Text(l10n.tombolMasukTamu),
                  ),
                  const SizedBox(height: AmbangJarak.s3),
                  Text(
                    firebaseSiap ? l10n.tamuKet : '${l10n.firebaseBelumSiap}\n${ref.watch(galatFirebaseProvider) ?? ''}',
                    textAlign: TextAlign.center,
                    style: tema.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
