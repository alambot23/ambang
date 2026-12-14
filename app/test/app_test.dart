import 'package:ambang/core/l10n/gen/app_localizations.dart';
import 'package:ambang/core/providers.dart';
import 'package:ambang/features/auth/login_page.dart';
import 'package:ambang/features/exam/gelembung_opsi.dart';
import 'package:ambang_core/ambang_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _bungkus(Widget anak, {List<Override> overrides = const []}) => ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: AmbangTema.terang(),
        locale: const Locale('id'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: anak,
      ),
    );

void main() {
  testWidgets('layar masuk tanpa Firebase: Google nonaktif, tamu tersedia', (tester) async {
    await tester.pumpWidget(_bungkus(
      const LoginPage(),
      overrides: [firebaseSiapProvider.overrideWithValue(false)],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Masuk dengan Google'), findsOneWidget);
    expect(find.text('Masuk sebagai tamu'), findsOneWidget);
    final tombol = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Masuk dengan Google'));
    expect(tombol.onPressed, isNull);
  });

  testWidgets('layar masuk dengan Firebase: tamu tetap tersedia', (tester) async {
    await tester.pumpWidget(_bungkus(
      const LoginPage(),
      overrides: [firebaseSiapProvider.overrideWithValue(true)],
    ));
    await tester.pump();
    expect(find.text('Masuk sebagai tamu'), findsOneWidget);
  }, skip: true); // FirebaseAuthRepository memanggil FirebaseAuth.instance; butuh mock.

  testWidgets('gelembung opsi: area sentuh >= 48 dp, sentuhan terbaca', (tester) async {
    var ditekan = 0;
    await tester.pumpWidget(_bungkus(
      Scaffold(
        body: GelembungOpsi(label: 'A', teks: 'Pendek', dipilih: false, onTap: () => ditekan++),
      ),
    ));
    final ukuran = tester.getSize(find.byType(GelembungOpsi));
    expect(ukuran.height, greaterThanOrEqualTo(48));

    await tester.tap(find.byType(GelembungOpsi));
    expect(ditekan, 1);
  });

  testWidgets('gelembung opsi: semantik menyebut opsi dan status', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_bungkus(
      const Scaffold(body: GelembungOpsi(label: 'B', teks: 'x', dipilih: true, onTap: null)),
    ));
    expect(find.bySemanticsLabel('Opsi B, dipilih'), findsOneWidget);
    handle.dispose();
  });
}
