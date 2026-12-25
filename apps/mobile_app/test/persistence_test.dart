import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_settings.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/project_store.dart';

// The app has one source of truth: the project on disk. These hold the whole
// chain he tested by hand: create two projects, see both, edit, leave, reopen,
// and find the value still there.

void main() {
  late Directory dir;
  late ProjectStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('astruct-test');
    store = ProjectStore(root: dir);
    AppState.instance.store = store;
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    AppState.instance.project = null;
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('two projects in a row, both on disk and both listed', () async {
    final a = await store.createWithGeometry(
      name: 'first',
      xSpans: [5, 5, 5],
      ySpans: [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
    );
    final b = await store.createWithGeometry(
      name: 'second',
      xSpans: [4, 4],
      ySpans: [7],
      floors: 3,
      storeyHeightM: 3.0,
    );
    final list = await store.list();
    expect(list.map((p) => p.name), containsAll(<String>['first', 'second']));
    // And the second is the active one, with its own geometry.
    expect(store.active?.name, 'second');
    expect(b.numbers('model', 'xSpans', const []), [4.0, 4.0]);
    expect(a.numbers('model', 'xSpans', const []), [5.0, 5.0, 5.0]);
  });

  test(
    'an edit is written through and read back by a new store instance',
    () async {
      final p = await store.createWithGeometry(
        name: 'his building',
        xSpans: [5, 5, 5],
        ySpans: [6, 6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      AppState.instance.project = p;
      // The kind of edit a screen makes.
      AppState.instance.touch('cover', 'column', 45);
      AppState.instance.touch('columns', 'C8-G1:b', 550);
      AppState.instance.touch('columns', 'C8-G1:h', 600);
      AppState.instance.touch('columns', 'C8-G1:pu', 2800);
      await AppState.instance.flush();

      // A fresh store, as a restart would make: same folder, nothing in memory.
      final reopened = await ProjectStore(root: dir).list();
      final again = reopened.firstWhere((x) => x.name == 'his building');
      expect(again.number('cover', 'column', 0), 45);
      expect(again.number('columns', 'C8-G1:b', 0), 550);
      expect(again.number('columns', 'C8-G1:h', 0), 600);
      expect(again.number('columns', 'C8-G1:pu', 0), 2800);
    },
  );

  test('the design follows the section and load he set', () {
    final design = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(fcu: 30, fy: 400),
      const {'C8-G1:b': 550, 'C8-G1:h': 600, 'C8-G1:pu': 2800},
    );
    final c8 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    expect(c8.bMm, 550);
    expect(c8.hMm, 600);
    expect(c8.puKN, 2800);
    // And the checks were made on those, not on the engine's own.
    final plain = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(fcu: 30, fy: 400),
    ).groups.firstWhere((g) => g.code == 'C8-G1');
    expect(c8.axialUtil, isNot(closeTo(plain.axialUtil, 1e-9)));
  });

  // The language and the theme are the app's, not the project's.
  //
  // The language used to be written into the open project, which made it a
  // property of the building he happened to have open: a language tap encoded
  // the whole project and queued a write of it on the frame the words changed,
  // and the app opened on whichever project was modified last. Both settings
  // now live in the small settings file, and a tap on either writes that file
  // and nothing else - the project is not touched, so nothing of his building
  // moves when the words or the colours do.
  test('a language tap writes the setting, not the project', () async {
    final settingsDir = await Directory.systemTemp.createTemp(
      'astruct-settings',
    );
    addTearDown(() async {
      AppSettings.instance.resetForTest();
      if (await settingsDir.exists()) await settingsDir.delete(recursive: true);
    });
    AppSettings.instance.resetForTest();
    AppSettings.instance.overrideDir = settingsDir;
    await AppSettings.instance.load();

    final p = await store.createWithGeometry(
      name: 'settings',
      xSpans: [5],
      ySpans: [5],
      floors: 2,
      storeyHeightM: 3.0,
    );
    AppState.instance.project = p;

    AppState.instance.setLanguage('ar');
    AppState.instance.setThemeMode('light');
    await AppSettings.instance.settled();
    await AppState.instance.flush();

    // The choice is in the app's settings file, where the next launch reads it.
    expect(AppSettings.instance['language'], 'ar');
    expect(AppSettings.instance['theme'], 'light');
    // And nothing of it reached the building: the project on disk carries
    // neither, so a project carried to another phone does not bring its words
    // or its colours with it.
    final again = (await ProjectStore(
      root: dir,
    ).list()).firstWhere((x) => x.name == 'settings');
    expect(again.value<String>('app', 'language'), isNull);
    expect(again.value<String>('app', 'theme'), isNull);
  });
}
