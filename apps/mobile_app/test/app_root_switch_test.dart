// The app root itself: what one language switch costs before anything else runs.
//
// Pumps the real `RcDesignSuiteApp` - the widget `main()` runs - and times the
// switch. No harness that imitates the root: this is the root.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/main.dart';
import 'package:astruct/project_store.dart';

final _log = File('/tmp/app_root_switch.log');

void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

void main() {
  testWidgets('a language switch on the app root', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      tmp = await Directory.systemTemp.createTemp('astruct-root');
      AppSettings.instance.resetForTest();
      AppSettings.instance.overrideDir = tmp;
      await AppSettings.instance.load();
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      await AppState.instance.ensureLoaded();
    });

    await tester.pumpWidget(const RcDesignSuiteApp());
    await tester.pumpAndSettle();
    _say('root open');

    for (final code in ['ar', 'en', 'ar']) {
      final sw = Stopwatch()..start();
      AppState.instance.setLanguage(code);
      await tester.pump();
      final frame = sw.elapsedMicroseconds;
      await tester.pumpAndSettle();
      _say(
        'language -> $code tap_frame_ms=${(frame / 1000).toStringAsFixed(1)}'
        '\tsettled_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
    }
    for (final mode in ['light', 'dark']) {
      final sw = Stopwatch()..start();
      AppState.instance.setThemeMode(mode);
      await tester.pump();
      final frame = sw.elapsedMicroseconds;
      await tester.pumpAndSettle();
      _say(
        'theme -> $mode tap_frame_ms=${(frame / 1000).toStringAsFixed(1)}'
        '\tsettled_ms=${(sw.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
    await tester.runAsync(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
