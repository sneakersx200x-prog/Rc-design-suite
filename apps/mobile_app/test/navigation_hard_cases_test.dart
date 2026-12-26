// The three things a hand does that a screenshot never shows: turn the phone,
// tap the same door twice before the first one opens, and go back.
//
// Every screen in the catalogue is pushed twice in a row, rotated to landscape
// and back, and popped twice. A failure here is the "the app is stuck" he
// describes: the screen that never came, or the one that never went away.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/module_nav.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

final _log = File('/tmp/navigation_cases.log');

void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

void main() {
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-nav');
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

  testWidgets('every screen survives a double tap, a rotation and back', (
    tester,
  ) async {
    final p = await tester.runAsync(
      () => AppState.instance.store.create('فاضي'),
    );
    AppState.instance.project = p;

    final nav = GlobalKey<NavigatorState>();
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1080, 2400);

    await tester.pumpWidget(
      appFrame(
        Navigator(
          key: nav,
          onGenerateRoute: (_) =>
              MaterialPageRoute<void>(builder: (_) => const SizedBox.shrink()),
        ),
      ),
    );
    await tester.pump();

    // A layout that overflows is a fault too - the striped band is what he
    // sees - so it is collected by screen instead of failing the whole run at
    // the first one.
    final overflows = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final text = details.exceptionAsString();
      if (text.contains('overflowed')) {
        final where = details.library ?? '';
        overflows.add('${where.isEmpty ? '?' : where}: $text');
        return;
      }
      previous?.call(details);
    };
    addTearDown(() => FlutterError.onError = previous);

    final failures = <String>[];
    for (final entry in kNavCatalogue) {
      final builder = entry.builder;
      if (builder == null) continue;
      try {
        // Two taps before the first screen settles: the second push lands while
        // the first route is still animating in.
        nav.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => Builder(builder: builder)),
        );
        await tester.pump(const Duration(milliseconds: 16));
        nav.currentState!.push(
          MaterialPageRoute<void>(builder: (_) => Builder(builder: builder)),
        );
        await tester.pump(const Duration(milliseconds: 16));

        // Turned to landscape, then back, on a screen that is still opening.
        tester.view.physicalSize = const Size(2400, 1080);
        await tester.pump(const Duration(milliseconds: 16));
        tester.view.physicalSize = const Size(1080, 2400);
        await tester.pump(const Duration(milliseconds: 16));

        // Back, twice, the way the system button does it.
        nav.currentState!.maybePop();
        await tester.pump(const Duration(milliseconds: 16));
        nav.currentState!.maybePop();
        await tester.pump(const Duration(milliseconds: 16));
        // A third pop on an empty stack must do nothing, not throw.
        nav.currentState!.maybePop();
        await tester.pump(const Duration(milliseconds: 16));
      } catch (e) {
        failures.add('${entry.id}: ${e.toString().split('\n').first}');
        // Leave the stack as it was, so one failure does not fail the next.
        while (nav.currentState?.canPop() ?? false) {
          nav.currentState!.pop();
          await tester.pump(const Duration(milliseconds: 16));
        }
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
    for (final f in failures) {
      _say('nav $f');
    }
    for (final o in overflows) {
      _say('overflow $o');
    }
    _say('nav done failures=${failures.length}');
    expect(failures, isEmpty, reason: failures.join('\n'));
    expect(overflows, isEmpty, reason: overflows.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
