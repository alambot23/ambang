import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'core/db/app_database.dart';
import 'core/providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id');

  // Firebase hanya untuk login. Bila belum dikonfigurasi, aplikasi tetap
  // berjalan dan menawarkan masuk sebagai tamu (pengembangan).
  var firebaseSiap = false;
  String? galatFirebase;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseSiap = true;
  } catch (e) {
    debugPrint('Firebase tidak aktif: $e');
    galatFirebase = '$e';
  }

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((ref) {
          final db = AppDatabase.terbuka();
          ref.onDispose(db.close);
          return db;
        }),
        firebaseSiapProvider.overrideWithValue(firebaseSiap),
        galatFirebaseProvider.overrideWithValue(galatFirebase),
      ],
      child: const AmbangApp(),
    ),
  );
}
