// The interval a thumb feels, in two parts: the frame that answers the tap, and
// the frame that actually applies the switch.
//
// Not a paint time. A tap that changes nothing visible for a second reads as a
// hang even when the app is working - "it does change, but after a while" - and
// a palette swap that rebuilds every route is the reason the second frame is
// long.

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

final _light = appTheme(Brightness.light);
final _dark = appTheme(Brightness.dark);
final _log = File('/tmp/tap_to_frame.log');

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
      final arabic = AppState.instance.language == 'ar';
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _light,
        darkTheme: _dark,
        themeMode: switch (AppState.instance.themeMode) {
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
        home: home,
      );
    },
  );
}

String visible(WidgetTester tester) {
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .join('|');
  return '${AppState.instance.language}/${AppState.instance.themeMode}/$texts';
}

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-tap');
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

  testWidgets('tap to visible, then the frame that applies the switch', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await AppState.instance.ensureLoaded();
      AppState.instance.project = await AppState.instance.store.create('م');
      AppState.instance.setLanguage('en');
      AppState.instance.setThemeMode('dark');
    });

    await tester.pumpWidget(root(const ColumnScreen()));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(appRoute<void>((_) => const SettingsScreen()));
    await tester.pumpAndSettle();

    Future<void> measure(
      String label,
      String text,
      String Function() applied,
    ) async {
      final finder = find.text(text);
      expect(finder, findsWidgets, reason: label);
      final beforeVisible = visible(tester);
      final beforeApplied = applied();

      var rebuilt = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        rebuilt++;
      };

      final sw = Stopwatch()..start();
      await tester.tap(finder.first, warnIfMissed: false);
      final tapCost = sw.elapsedMicroseconds;

      // Frame 1: what the thumb sees first.
      var f1 = Stopwatch()..start();
      await tester.pump();
      f1.stop();
      final rebuiltAfterFirst = rebuilt;
      final sawChange = visible(tester) != beforeVisible;
      expect(sawChange, isTrue, reason: '$label must answer on its tap frame');

      // Frames 2..n: until the switch has actually been applied.
      var frames = 1;
      var applyCost = 0;
      var applyRebuilt = 0;
      while (frames < 30) {
        final before = rebuilt;
        final f = Stopwatch()..start();
        await tester.pump();
        f.stop();
        frames++;
        if (applied() != beforeApplied) {
          applyCost = f.elapsedMicroseconds;
          applyRebuilt = rebuilt - before;
          break;
        }
      }
      sw.stop();
      debugOnRebuildDirtyWidget = null;
      expect(applied(), isNot(beforeApplied), reason: label);

      _say(
        '$label tap_ms=${(tapCost / 1000).toStringAsFixed(1)}'
        ' first_frame_ms=${(f1.elapsedMicroseconds / 1000).toStringAsFixed(1)}'
        ' first_frame_rebuilt=$rebuiltAfterFirst'
        ' visible_on_first=$sawChange'
        ' frames_to_apply=$frames'
        ' apply_frame_ms=${(applyCost / 1000).toStringAsFixed(1)}'
        ' apply_rebuilt=$applyRebuilt'
        ' total_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
      await tester.pumpAndSettle();
    }

    await measure(
      'language en->ar',
      'English',
      () => AppState.instance.language,
    );
    await measure(
      'theme dark->light',
      'غامق',
      () => AppState.instance.themeMode,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    _say('end');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
