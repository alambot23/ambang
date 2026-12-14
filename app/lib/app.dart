import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/gen/app_localizations.dart';
import 'core/router.dart';
import 'core/startup.dart';

class AmbangApp extends ConsumerWidget {
  const AmbangApp({super.key, this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).namaAplikasi,
      debugShowCheckedModeBanner: false,
      theme: AmbangTema.terang(),
      darkTheme: AmbangTema.gelap(),
      themeMode: themeMode,
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => GerbangStartup(child: child ?? const SizedBox.shrink()),
    );
  }
}
