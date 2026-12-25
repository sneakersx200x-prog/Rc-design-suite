// The interval a thumb feels: pointer up to the first frame that looks different.
//
// Not a paint time. A tap that changes nothing visible for a second reads as a
// hang even when the app is working, and that is what he describes: "it does
// change, but after a while".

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

/// Everything visible, as one string: what the reader can tell apart.
String visible(WidgetTester tester) {
  final texts = tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => t.data ?? '')
      .join('|');
  // The brightness the tree is actually painting in: a theme tap changes no
  // words, so the words alone would never show it.
  final brightness = find.byType(SettingsScreen).evaluate().isEmpty
      ? ''
      : Theme.of(tester.element(find.byType(SettingsScreen).first))
            .brightness
            .name;
  return '${AppState.instance.language}/$brightness/$texts';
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

  testWidgets('tap to first different frame, language and theme', (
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

    Future<void> measure(String label, String text) async {
      final finder = find.text(text);
      if (finder.evaluate().isEmpty) {
        _say('MISSING $label ($text)');
        return;
      }
      final before = visible(tester);

      var rebuilt = 0;
      final kinds = <String, int>{};
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        rebuilt++;
        final name = element.widget.runtimeType.toString();
        kinds[name] = (kinds[name] ?? 0) + 1;
      };

      final sw = Stopwatch()..start();
      await tester.tap(finder.first, warnIfMissed: false);
      final tapCost = sw.elapsedMicroseconds;
      var frames = 0;
      final frameCosts = <int>[];
      while (frames < 60) {
        final f = Stopwatch()..start();
        await tester.pump();
        f.stop();
        frameCosts.add(f.elapsedMicroseconds);
        frames++;
        if (visible(tester) != before) break;
      }
      sw.stop();
      debugOnRebuildDirtyWidget = null;

      _say(
        '$label tap_ms=${(tapCost / 1000).toStringAsFixed(1)}'
        ' frames_to_visible=$frames'
        ' total_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}'
        ' widgets_rebuilt=$rebuilt'
        ' frame_costs=${frameCosts.map((f) => (f / 1000).toStringAsFixed(0)).join(",")}',
      );
      await tester.pumpAndSettle();
    }

    await measure('language en->ar', 'English');
    await measure('theme dark->light', 'غامق');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    _say('end');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
