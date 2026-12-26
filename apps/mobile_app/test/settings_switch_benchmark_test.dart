import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/app_theme.dart';
import 'package:astruct/design/language_scope.dart';
import 'package:astruct/design/tokens.dart' as sheet;
import 'package:astruct/beams_screen.dart';
import 'package:astruct/settings_screen.dart';

/// What one tap inside Settings costs.
///
/// He said the hang is in Settings. Opening the screen is not the cost - the
/// benchmark put it at 37 ms - so the cost is the tap. This times the three
/// switches the screen offers (language, report language, theme) and the two
/// writes behind them, through a root built the way `main.dart` builds it: the
/// revision notifier above `MaterialApp`, the tree keyed on the language, the
/// palette published above the navigator.
///
/// The numbers go to `/tmp/settings_bench.log` as they are measured, so a run
/// that is cut short still holds what it reached.
final _log = File('/tmp/settings_bench.log');

void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

Widget _root(Widget home) {
  return ValueListenableBuilder<int>(
    valueListenable: AppState.instance.revision,
    builder: (context, _, child) {
      final mode = AppState.instance.themeMode;
      final arabic = AppState.instance.language == 'ar';
      return MaterialApp(
        title: 'ASTRUCT',
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: switch (mode) {
          'light' => ThemeMode.light,
          'system' => ThemeMode.system,
          _ => ThemeMode.dark,
        },
        builder: (context, child) {
          final inForce = Theme.of(context).brightness == Brightness.light
              ? sheet.SheetPalette.light
              : sheet.SheetPalette.dark;
          final tree = LanguageScope(
            code: arabic ? 'ar' : 'en',
            child: Directionality(
              textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            ),
          );
          return sheet.SheetScope(palette: inForce, child: tree);
        },
        home: LanguageRebuild(child: home),
      );
    },
  );
}

void main() {
  testWidgets('settings switches: what one tap costs', (tester) async {
    // A real folder, so a tap that writes the project writes it: a benchmark
    // without storage measures the write as an exception, not as a cost.
    late Directory tmp;
    await tester.runAsync(() async {
      tmp = await Directory.systemTemp.createTemp('astruct-settings-bench');
      AppSettings.instance.resetForTest();
      AppSettings.instance.overrideDir = tmp;
      await AppSettings.instance.load();
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      await AppState.instance.ensureLoaded();
    });
    await tester.pumpWidget(_root(const SettingsScreen()));
    await tester.pumpAndSettle();
    _say('baseline open done');

    Future<void> measure(String name, void Function() tap) async {
      final sw = Stopwatch()..start();
      tap();
      await tester.pump();
      sw.stop();
      final rebuild = Stopwatch()..start();
      await tester.pump();
      rebuild.stop();
      _say(
        '$name\ttap_frame_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}'
        '\tnext_frame_ms=${(rebuild.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
    }

    await measure(
      'theme->light',
      () => AppState.instance.setThemeMode('light'),
    );
    await measure('theme->dark', () => AppState.instance.setThemeMode('dark'));
    await measure(
      'docLanguage->ar',
      () => AppState.instance.setDocumentLanguage('ar'),
    );
    await measure(
      'docLanguage->en',
      () => AppState.instance.setDocumentLanguage('en'),
    );
    // The tap as the Settings screen makes it today: the setter, then the
    // flush the screen calls straight after.
    await measure('language->ar (screen path)', () {
      AppState.instance.setLanguage('ar');
      AppState.instance.flush();
    });
    await measure('language->en (screen path)', () {
      AppState.instance.setLanguage('en');
      AppState.instance.flush();
    });
    await measure('theme->light (screen path)', () {
      AppState.instance.setThemeMode('light');
      AppState.instance.flush();
    });

    _say('end-settings');
    // A screen left mounted keeps its timers pending; the measurement is done.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  }, timeout: const Timeout(Duration(minutes: 10)));

  testWidgets('a switch with a heavy screen underneath', (tester) async {
    await tester.runAsync(() => AppState.instance.ensureLoaded());
    await tester.pumpWidget(_root(const BeamsScreen()));
    await tester.pumpAndSettle();
    _say('heavy baseline open done');

    Future<void> measure(String name, void Function() tap) async {
      final sw = Stopwatch()..start();
      tap();
      await tester.pump();
      sw.stop();
      _say(
        '$name\ttap_frame_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
    }

    await measure('heavy theme->light', () {
      AppState.instance.setThemeMode('light');
    });
    await measure('heavy theme->dark', () {
      AppState.instance.setThemeMode('dark');
    });
    await measure('heavy language->ar', () {
      AppState.instance.setLanguage('ar');
    });
    await measure('heavy language->en', () {
      AppState.instance.setLanguage('en');
    });

    _say('end');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  }, timeout: const Timeout(Duration(minutes: 10)));
  // ignore: unused_element
}
