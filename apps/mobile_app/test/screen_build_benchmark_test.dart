import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/design/module_nav.dart';

import 'app_frame.dart';

/// How long each screen takes to build, lay out and paint its first frame.
///
/// The complaint was "the app hangs". A hang is a frame that takes too long,
/// and the only way to know which screen causes it is to time every screen.
/// This test builds each screen in the catalogue through the app's own frame
/// (theme, fonts, palette, direction) and prints the milliseconds.
///
/// It prints a line before and after each screen, so a run that is cut short
/// still names the screen it was stuck on: the last `START` without a `DONE`
/// is the one holding the frame.
///
/// It is a measurement, not a gate: the numbers are printed so the next change
/// can be compared against them. The gate on jank is
/// `test/ui_thread_guard_test.dart`, which fails on the patterns that make a
/// frame long.
final _log = File('/tmp/bench.log');
void _say(String line) {
  _log.writeAsStringSync(
    '${DateTime.now().toIso8601String()} $line\n',
    mode: FileMode.append,
    flush: true,
  );
}

void main() {
  testWidgets('every screen in the catalogue: first-frame cost', (
    tester,
  ) async {
    // Real file IO, so it runs outside the fake clock the tester installs.
    await tester.runAsync(() => AppState.instance.ensureLoaded());
    // ignore: avoid_print
    _say('start screens=${kNavCatalogue.length}');

    for (final entry in kNavCatalogue) {
      final builder = entry.builder;
      if (builder == null) continue;

      // ignore: avoid_print
      _say('START ${entry.id}');
      await tester.pumpWidget(const SizedBox.shrink());

      final first = Stopwatch()..start();
      var note = '';
      try {
        await tester.pumpWidget(appFrame(Builder(builder: builder)));
      } catch (e) {
        note = 'THREW ${e.toString().split('\n').first}';
      }
      first.stop();

      // A second frame: what a rebuild costs when a value changes.
      final second = Stopwatch()..start();
      try {
        await tester.pump();
      } catch (_) {}
      second.stop();

      // A screen that does its work after the first frame leaves a timer
      // behind - the bar schedules count the bars in a Future - and moving to
      // the next screen with it pending fails the run on teardown. The clock
      // is run here, after the measurement, so what is timed is still the
      // first frame and the screen is left settled.
      try {
        await tester.pump(const Duration(milliseconds: 20));
      } catch (_) {}

      // ignore: avoid_print
      _say(
        'DONE ${entry.id}'
        '\tfirst_ms=${(first.elapsedMicroseconds / 1000).toStringAsFixed(1)}'
        '\trebuild_ms=${(second.elapsedMicroseconds / 1000).toStringAsFixed(1)}'
        '${note.isEmpty ? '' : '\t$note'}',
      );
    }
    // ignore: avoid_print
    _say('end');
  }, timeout: const Timeout(Duration(minutes: 20)));
}
