// The walls' grades are the project's.
//
// demoWallConfig was the default of five production call sites: the walls
// screen, the building view, the charts, the DXF set and the report. A wall
// designed on the app's own 30/400 is a wall for another building, and the
// drawing it produced looked finished. This holds the new rule at its source:
// the project's config, or none, and none means no walls designed.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/wall_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('no project: no wall config, and nothing is designed', () {
    AppState.instance.project = null;
    expect(wallConfigFromAppState(), isNull);
    expect(designWalls(const [], null), isEmpty);
  });

  test('a project without grades: no wall config', () async {
    final tmp = await Directory.systemTemp.createTemp('walls-config');
    AppState.instance.store.dispose();
    AppState.instance.store = ProjectStore(root: tmp);
    AppState.instance.project = await AppState.instance.store.create('walls');
    expect(wallConfigFromAppState(), isNull);
  });

  test(
    'a project with grades: its own, and the design stresses follow them',
    () async {
      final tmp = await Directory.systemTemp.createTemp('walls-config');
      AppState.instance.store.dispose();
      AppState.instance.store = ProjectStore(root: tmp);
      final p = await AppState.instance.store.create('walls');
      p.setValue('slab', 'fcu', 35);
      p.setValue('slab', 'fy', 420);
      AppState.instance.project = p;

      final c = wallConfigFromAppState();
      expect(c, isNotNull);
      expect(c!.fcu, 35);
      expect(c.fy, 420);
      // 0.67 fcu / 1.5, the sheet's own relation, not a constant of the engine.
      expect(c.fcd, closeTo(0.67 * 35 / 1.5, 1e-9));
    },
  );
}
