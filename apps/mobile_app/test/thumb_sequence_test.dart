// The sequence a thumb does, on the screens he does it on.
//
// "Changing the language and the dark mode still hangs." This is not a widget
// test that calls a setter: it builds the app root the way `main.dart` builds
// it, opens a real sheet with a form and a table on it (the columns screen),
// opens Settings over it, taps the language chip, the theme chip and the theme
// chip again, and goes back. Every frame is timed.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_route.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/column_screen.dart';
import 'package:astruct/design/language_scope.dart';
import 'package:astruct/design/tokens.dart' as sheet;
import 'package:astruct/project_store.dart';
import 'package:astruct/settings_screen.dart';

import 'app_frame.dart';

final _light = appTheme(Brightness.light);
final _dark = appTheme(Brightness.dark);

final _log = File('/tmp/thumb_sequence.log');

void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

Widget root(Widget home) {
  return ValueListenableBuilder<int>(
    valueListenable: AppState.instance.revision,
    builder: (context, _, child) {
      final mode = AppState.instance.themeMode;
      final arabic = AppState.instance.language == 'ar';
      return MaterialApp(
        title: 'ASTRUCT',
        debugShowCheckedModeBanner: false,
        theme: _light,
        darkTheme: _dark,
        themeMode: switch (mode) {
          'light' => ThemeMode.light,
          'system' => ThemeMode.system,
          _ => ThemeMode.dark,
        },
        builder: (context, child) {
          final inForce = Theme.of(context).brightness == Brightness.light
              ? sheet.SheetPalette.light
              : sheet.SheetPalette.dark;
          return LanguageScope(
            code: arabic ? 'ar' : 'en',
            child: Directionality(
              textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
              child: sheet.SheetScope(
                palette: inForce,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
        home: LanguageRebuild(child: home),
      );
    },
  );
}

void main() {
  // The screen designs only with its inputs: a test that asserts a figure
  // on a project with no loads is asserting the refusal.
  setUp(enterDesignInputs);

  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-thumb');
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

  testWidgets('the same sequence with nothing underneath', (tester) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      final p = await AppState.instance.store.create('مشروع');
      AppState.instance.project = p;
    });

    await tester.pumpWidget(root(const SizedBox.shrink()));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    Future<void> tapAndTime(String label, String what) async {
      final finder = find.text(label);
      if (finder.evaluate().isEmpty) {
        _say('empty MISSING $what');
        return;
      }
      final sw = Stopwatch()..start();
      await tester.tap(finder.first);
      await tester.pump();
      final frame = sw.elapsedMicroseconds;
      await tester.pumpAndSettle();
      _say(
        'empty $what tap_frame_ms=${(frame / 1000).toStringAsFixed(1)}'
        '\tsettled_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
    }

    nav.push(appRoute<void>((_) => const SettingsScreen()));
    await tester.pumpAndSettle();
    await tapAndTime('English', 'language -> ar');
    await tapAndTime('غامق', 'theme -> light');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    _say('empty end');
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('language, dark mode, back - on the columns sheet', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      final p = await AppState.instance.store.create('مشروع');
      AppState.instance.project = p;
    });

    await tester.pumpWidget(root(const ColumnScreen()));
    await tester.pumpAndSettle();
    _say('columns sheet open');

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    Future<void> tapAndTime(String label, String what) async {
      final finder = find.text(label);
      if (finder.evaluate().isEmpty) {
        _say('MISSING $what ($label)');
        return;
      }
      final sw = Stopwatch()..start();
      await tester.tap(finder.first);
      await tester.pump();
      final frame = sw.elapsedMicroseconds;
      await tester.pumpAndSettle();
      final settle = sw.elapsedMicroseconds;
      _say(
        '$what tap_frame_ms=${(frame / 1000).toStringAsFixed(1)}'
        '\tsettled_ms=${(settle / 1000).toStringAsFixed(1)}',
      );
    }

    // Open Settings over the sheet, the way the drawer does.
    nav.push(appRoute<void>((_) => const SettingsScreen()));
    await tester.pumpAndSettle();
    _say('settings open over the columns sheet');

    // The thumb: language, then the theme, then the theme again, then back.
    await tapAndTime('English', 'language -> ar');
    await tapAndTime('غامق', 'theme -> light');
    await tapAndTime('فاتح', 'theme -> system');
    await tapAndTime('حسب النظام', 'theme -> dark');

    final back = Stopwatch()..start();
    nav.pop();
    await tester.pump();
    final backFrame = back.elapsedMicroseconds;
    await tester.pumpAndSettle();
    _say(
      'back to the columns sheet tap_frame_ms='
      '${(backFrame / 1000).toStringAsFixed(1)}'
      '\tsettled_ms=${(back.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
    );

    // And the other direction, on the sheet itself.
    await tapAndTime('العربية', 'language -> en (on the sheet)');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    _say('end');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
