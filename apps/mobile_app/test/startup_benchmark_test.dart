import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/design/start_screen.dart';
import 'package:astruct/main.dart';
import 'package:astruct/project_store.dart';

import 'app_frame.dart';

/// What the app costs before it shows him anything.
///
/// `main()` waits for `ensureLoaded()` before `runApp`, so every millisecond
/// spent there is a splash that does not move, and the first frame of the app is
/// the first thing he sees. Measured twice: the start screen on its own, with
/// nothing else running, and the app root as it actually launches - which asks
/// the network for the newest release in a post-frame callback. The difference
/// between the two is what the launch check costs the first frame.
///
/// The numbers go to `/tmp/startup_bench.log` as they are measured.
final _log = File('/tmp/startup_bench.log');

void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

void main() {
  testWidgets('launch: what happens before the first frame', (tester) async {
    late Directory tmp;
    await tester.runAsync(() async {
      tmp = await Directory.systemTemp.createTemp('astruct-startup');
      AppSettings.instance.resetForTest();
      AppSettings.instance.overrideDir = tmp;
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);

      final settings = Stopwatch()..start();
      await AppSettings.instance.load();
      settings.stop();

      final load = Stopwatch()..start();
      await AppState.instance.ensureLoaded();
      load.stop();

      _say(
        'settings_ms=${(settings.elapsedMicroseconds / 1000).toStringAsFixed(1)}'
        '\tensureLoaded_ms=${(load.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
      );
    });

    // The screen on its own: no update check, no app root.
    final alone = Stopwatch()..start();
    await tester.pumpWidget(appFrame(const StartScreen(playIntro: false)));
    alone.stop();
    _say(
      'start_screen_alone_ms=${(alone.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
    );

    // The same screen with the opening film running.
    await tester.pumpWidget(const SizedBox.shrink());
    final intro = Stopwatch()..start();
    await tester.pumpWidget(appFrame(const StartScreen()));
    intro.stop();
    _say(
      'start_screen_with_intro_ms=${(intro.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
    );

    // The app root as it launches, launch check included.
    await tester.pumpWidget(const SizedBox.shrink());
    final root = Stopwatch()..start();
    await tester.pumpWidget(const RcDesignSuiteApp());
    root.stop();
    _say(
      'app_root_first_frame_ms=${(root.elapsedMicroseconds / 1000).toStringAsFixed(1)}',
    );

    // Let the launch check and the warm-up land, then let go of everything.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));

    await tester.runAsync(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
