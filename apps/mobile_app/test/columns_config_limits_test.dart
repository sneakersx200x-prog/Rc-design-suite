// The grades are the project's, and a caller that states them has answered the
// question. This holds both halves: a config with grades designs even when the
// project has none, a config without them refuses by name, and no production
// file carries a grade of its own.
//
// The last one is the guard: a hard-coded 30/400 in lib/ is how a column came
// back at 250 mm instead of 450 mm and looked plausible. Three screens were
// fixed for it in one day, so the rule is checked rather than remembered.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/project_store.dart';

import 'schedule_materials_fixture.dart';

Future<void> _projectWithLoadsAndNoGrades() async {
  final tmp = await Directory.systemTemp.createTemp('columns-config');
  AppState.instance.store.dispose();
  AppState.instance.store = ProjectStore(root: tmp);
  AppState.instance.project = await AppState.instance.store.create('grades');
  putHisLoads(AppState.instance.project!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a config that states the grades designs, though the project states '
      'none', () async {
    await _projectWithLoadsAndNoGrades();
    final result = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    expect(result.refusal, isNull);
    expect(result.design.groups, isNotEmpty);
  });

  test(
    'a config with no grades refuses by name instead of designing',
    () async {
      await _projectWithLoadsAndNoGrades();
      final result = convergeColumns(
        BuildingModel(),
        config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 1),
      );
      expect(result.refusal, isNotNull);
      expect(result.refusal, contains('f_cu'));
      expect(result.refusal, contains('f_y'));
      expect(result.design.groups, isEmpty);
    },
  );

  test('the column and frame path carries no grade of its own', () {
    // The files that size a column: a literal 30/400 here is how a column came
    // back at 250 mm instead of 450 mm and looked plausible.
    const path = [
      'lib/column_engine.dart',
      'lib/column_convergence.dart',
      'lib/line_frame.dart',
      'lib/beam_loads.dart',
      'lib/building_model.dart',
      'lib/column_screen.dart',
      'lib/charts_screen.dart',
    ];
    final offenders = <String>[];
    final re = RegExp(r'(fcu|fy)\s*:\s*(30|400)(\.0)?\s*[,)]');
    for (final p in path) {
      final f = File(p);
      if (!f.existsSync()) continue;
      if (re.hasMatch(f.readAsStringSync())) offenders.add(p);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'a grade is written into the column path: ${offenders.join(', ')}',
    );
  });
}
