import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/project_store.dart';

// The design screens run on the project's model, not on a default one.
//
// The column screen opened on `BuildingModel()`: a model of five 5 m bays and
// two 6 m bays, whatever he had typed. Changing a span in the project then never
// reached the column numbers, and the screen printed a design of a building that
// was not his - silently, which is worse than a crash. This is the move that
// catches it: change the geometry in the project, and the column design must
// come out different.

void main() {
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
        designLoadKnm2: 12.853,
      );
      await AppState.instance.store.flush(p);
      AppState.instance.project = p;

      final before = convergeColumns(AppState.instance.model).design;
      final beforeAs = before.groups.map((g) => g.asProvidedMm2).toList();
      final beforeB = before.groups.map((g) => g.bMm).toList();

      // The same project with a longer bay: a 9 m span instead of 5 m.
      p.setValue('model', 'xSpans', <double>[9, 5, 5]);
      AppState.instance.project = p;

      final after = convergeColumns(AppState.instance.model).design;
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
}
