import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
import 'package:astruct/app_state.dart';

import 'app_frame.dart';

import 'package:astruct/column_convergence.dart';
import 'package:astruct/project_store.dart';

import 'full_project_fixture.dart';

// The design screens run on the project's model, not on a default one.
//
// The column screen opened on `BuildingModel()`: a model of five 5 m bays and
// two 6 m bays, whatever he had typed. Changing a span in the project then never
// reached the column numbers, and the screen printed a design of a building that
// was not his - silently, which is worse than a crash. This is the move that
// catches it: change the geometry in the project, and the column design must
// come out different.

void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('astruct-design-source');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = null;
  });

  tearDown(() async {
    AppState.instance.store.dispose();
    if (await tmp.exists()) await tmp.delete(recursive: true);
    AppState.instance.store = ProjectStore();
    AppState.instance.project = null;
  });

  test(
    'a longer span in the project gives a different column design',
    () async {
      final p = await AppState.instance.store.createWithGeometry(
        name: 'اختبار',
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      AppState.instance.project = p;
      // The loads are entered on the open project: the design load is their
      // result now, and a project with none designs nothing.
      enterLoads();
      await AppState.instance.store.flush(p);

      final before = convergeColumns(
        AppState.instance.model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design;
      final beforeAs = before.groups.map((g) => g.asProvidedMm2).toList();
      final beforeB = before.groups.map((g) => g.bMm).toList();

      // The same project with a longer bay: a 9 m span instead of 5 m.
      p.setValue('model', 'xSpans', <double>[9, 5, 5]);
      AppState.instance.project = p;

      final after = convergeColumns(
        AppState.instance.model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design;
      final afterAs = after.groups.map((g) => g.asProvidedMm2).toList();
      final afterB = after.groups.map((g) => g.bMm).toList();

      expect(
        afterAs.length,
        beforeAs.length,
        reason: 'the same groups, so the comparison is like for like',
      );
      expect(
        afterAs,
        isNot(equals(beforeAs)),
        reason:
            'the span changed and the column steel did not: the design is not '
            'reading the project geometry',
      );
      expect(
        afterB,
        isNot(equals(beforeB)),
        reason: 'the span changed and no column section moved',
      );
    },
  );

  test(
    'a section he typed reaches every reader, not only the column screen',
    () async {
      final p = await AppState.instance.store.createWithGeometry(
        name: 'اختبار',
        xSpans: const [5, 5, 5],
        ySpans: const [6, 6],
        floors: 5,
        storeyHeightM: 3.1,
      );
      // The two grades are the project's, and the app has no fallback for them:
      // columnOverrides reads its keys off modelColumnDesign(model), which
      // designs nothing without them, so a project with geometry and loads and
      // no grades has no group codes to hold an override against. The same
      // 30/400 the converge call below states, so the two designs are one.
      p.setValue('slab', 'fcu', 30);
      p.setValue('slab', 'fy', 400);
      AppState.instance.project = p;
      enterLoads();
      await AppState.instance.store.flush(p);

      final plain = convergeColumns(
        AppState.instance.model,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design;
      final code = plain.groups.first.code;

      // He types a 300 x 500 section on the first group.
      p.setValue('columns', '$code:b', 300.0);
      p.setValue('columns', '$code:h', 500.0);
      AppState.instance.project = p;

      final overrides = AppState.instance.columnOverrides;
      expect(overrides['$code:b'], 300);
      expect(overrides['$code:h'], 500);

      final withOverride = convergeColumns(
        AppState.instance.model,
        overrides: overrides,
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
      ).design;
      final row = withOverride.groups.firstWhere((g) => g.code == code);
      expect(row.bMm, 300, reason: 'the section he typed was not used');
      expect(row.hMm, 500, reason: 'the section he typed was not used');
    },
  );
}
