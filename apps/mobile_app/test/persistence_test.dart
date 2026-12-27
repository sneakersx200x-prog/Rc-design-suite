import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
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
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      const {'C8-G1:b': 550, 'C8-G1:h': 600, 'C8-G1:pu': 2800},
    );
    final c8 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    expect(c8.bMm, 550);
    expect(c8.hMm, 600);
    expect(c8.puKN, 2800);
    // And the checks were made on those, not on the engine's own.
    final plain = modelColumnDesign(
      BuildingModel(),
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).groups.firstWhere((g) => g.code == 'C8-G1');
    expect(c8.axialUtil, isNot(closeTo(plain.axialUtil, 1e-9)));
  });

  test('the language he picks is the one the next launch opens on', () async {
    // The complaint this covers: the words changed on their own. The language
    // is the app's setting now, and a launch reads it back from there.
    final p = await store.createWithGeometry(
      name: 'settings',
      xSpans: [5],
      ySpans: [5],
      floors: 2,
      storeyHeightM: 3.0,
    );
    AppState.instance.project = p;
    AppState.instance.setLanguage('ar');
    await AppState.instance.flush();

    AppState.instance.project = null;
    AppState.instance.adoptStoredLanguage();
    expect(AppState.instance.language, 'ar');
  });

  test('opening another project does not change the language', () async {
    // A project used to carry the language, so opening one put it back to
    // whatever that file said. It carries no language now, and opening a
    // project asks the setting, which is still his answer.
    final a = await store.createWithGeometry(
      name: 'first',
      xSpans: [5],
      ySpans: [5],
      floors: 2,
      storeyHeightM: 3.0,
    );
    AppState.instance.project = a;
    AppState.instance.setLanguage('ar');
    await AppState.instance.flush();

    final b = await store.createWithGeometry(
      name: 'second',
      xSpans: [6],
      ySpans: [4],
      floors: 3,
      storeyHeightM: 3.0,
    );
    AppState.instance.project = b;
    AppState.instance.adoptStoredLanguage();
    expect(AppState.instance.language, 'ar');
  });
}
