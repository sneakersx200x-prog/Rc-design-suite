// Times, not adjectives: how long the project operations take on this machine.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('timings', () async {
    final tmp = await Directory.systemTemp.createTemp('astruct-timing');
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = tmp;
    await AppSettings.instance.load();
    AppState.instance.store.dispose();
    final store = ProjectStore(root: tmp);
    AppState.instance.store = store;

    // A project of the size he works with: six modules, a bar schedule.
    final p = await store.create('مشروع قياس');
    // A project of his size: twenty modules, a thousand values, a bar schedule
    // with two thousand rows, and a saved line per span.
    for (var m = 0; m < 20; m++) {
      for (var i = 0; i < 50; i++) {
        p.setValue('module$m', 'k$i', i * 1.5);
      }
    }
    p.setValue(
      'schedule',
      'rows',
      List.generate(2000, (i) => {'m': i, 'd': 16}),
    );
    p.setValue(
      'beams',
      'lines',
      List.generate(
        120,
        (i) => {'name': 'X$i', 'span': 6.0, 'b': 250, 'h': 650, 'as': 1200.0},
      ),
    );
    AppState.instance.project = p;

    final sw = Stopwatch();
    sw.start();
    await store.save(p);
    final saveMs = sw.elapsedMilliseconds;
    sw.reset();

    sw.start();
    await store.rename(p, 'اسم جديد');
    final renameMs = sw.elapsedMilliseconds;
    sw.reset();

    sw.start();
    AppState.instance.setThemeMode('light');
    await AppSettings.instance.settled();
    final themeMs = sw.elapsedMilliseconds;
    sw.reset();

    sw.start();
    final fresh = ProjectStore(root: tmp);
    await fresh.list();
    final openMs = sw.elapsedMilliseconds;
    fresh.dispose();

    // ignore: avoid_print
    print(
      'TIMINGS save=${saveMs}ms rename=${renameMs}ms theme=${themeMs}ms '
      'list=${openMs}ms bytes=${File('${tmp.path}/${p.fileName}').lengthSync()} '
      'modules=${p.modules.length} '
      'values=${p.modules.values.fold<int>(0, (a, m) => a + m.length)}',
    );

    AppState.instance.project = null;
    store.dispose();
    AppSettings.instance.resetForTest();
    await tmp.delete(recursive: true);
  });
}
