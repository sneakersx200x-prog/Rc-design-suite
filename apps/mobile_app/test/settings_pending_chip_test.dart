// The pending chip, recorded.
//
// The switch answers on the frame of the tap: the chip shows the value it is
// moving to, dimmed, with a small turning mark beside it. That state lasts one
// frame - the switch lands on the next - so nobody can photograph it in a
// running app. A held build (`--dart-define=PENDING_CHOICE=true`) paints the
// answer and stops before the switch, and this records what the thumb sees.
//
// The flag cannot be on in a release build (`!kReleaseMode`), so a phone can
// never be left in a state that never finishes.
//
// Recorded with:
//   flutter test --update-goldens --dart-define=PENDING_CHOICE=true \
//     test/settings_pending_chip_test.dart
//
// Without the flag the same test fails: the switch lands, the chip shows the
// settled value, and there is no mark - which is the proof that the held build
// is what paints the answer.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/language_scope.dart';
import 'package:astruct/design/tokens.dart' as sheet;
import 'package:astruct/project_store.dart';
import 'package:astruct/settings_screen.dart';

final _light = appTheme(Brightness.light);
final _dark = appTheme(Brightness.dark);

Widget _root(Widget home, {required bool arabic, required Brightness b}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: _light,
    darkTheme: _dark,
    themeMode: b == Brightness.light ? ThemeMode.light : ThemeMode.dark,
    builder: (context, child) => LanguageScope(
      code: arabic ? 'ar' : 'en',
      child: Directionality(
        textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
        child: sheet.SheetScope(
          palette: b == Brightness.light
              ? sheet.SheetPalette.light
              : sheet.SheetPalette.dark,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
    home: home,
  );
}

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-pending');
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppSettings.instance.resetForTest();
    AppState.instance.project = null;
    if (await tmp.exists()) await tmp.delete(recursive: true);
  });

  testWidgets(
    'a normal report-language tap settles without changing the palette',
    (tester) async {
      final state = AppState.instance;
      state.setLanguage('en');
      state.setDocumentLanguage('ar');
      await tester.pumpWidget(
        _root(const SettingsScreen(), arabic: false, b: Brightness.dark),
      );
      await tester.pumpAndSettle();
      final row = find
          .ancestor(
            of: find.text('Report language'),
            matching: find.byType(Row),
          )
          .first;
      await tester.tap(
        find.descendant(of: row, matching: find.text('العربية')),
      );
      await tester.pumpAndSettle();
      expect(state.documentLanguage, 'en');
      expect(
        find.descendant(of: row, matching: find.text('English')),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
    },
  );

  testWidgets(
    'the pending language chip, dark, English app',
    (tester) async {
      await tester.runAsync(() async {
        await AppState.instance.ensureLoaded();
        AppState.instance.project = await AppState.instance.store.create('م');
        AppState.instance.setLanguage('en');
        AppState.instance.setThemeMode('dark');
      });

      await tester.pumpWidget(
        _root(const SettingsScreen(), arabic: false, b: Brightness.dark),
      );
      await tester.pumpAndSettle();

      // The tap: the chip answers on this frame with the value it is moving to.
      await tester.tap(find.text('English').first, warnIfMissed: false);
      await tester.pump();
      // The mark is drawn a little way into its turn, the way a reader's eye
      // catches it rather than as the first dot of the arc.
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.byType(CircularProgressIndicator),
        findsOneWidget,
        reason: 'the tap paints a mark beside the value it is moving to',
      );

      await expectLater(
        find.byType(SettingsScreen),
        matchesGoldenFile('goldens/settings_pending_chip.png'),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
    },
    tags: 'golden',
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
