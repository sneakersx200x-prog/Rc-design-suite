import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/line_frame.dart';

// One defect, one guard.
//
// A screen that built a BuildingModel from `storeyHeightM` alone threw away the
// per-storey heights the project holds, so a building whose storeys differ was
// solved, drawn and designed as one whose storeys do not. It was found in the
// frame and fixed there; this is the sweep for the rest of it, and the rule
// that keeps it from coming back.
void main() {
  test('the model carries one height per storey, and levels add up', () {
    final model = BuildingModel(
      floors: 3,
      storeyHeightM: 3.0,
      storeyHeights: const [3.0, 4.5, 3.2],
    );
    expect(model.heightsM, [3.0, 4.5, 3.2]);
    expect(model.levelOf(1), closeTo(3.0, 1e-9));
    expect(model.levelOf(2), closeTo(7.5, 1e-9));
    expect(model.levelOf(3), closeTo(10.7, 1e-9));
    expect(model.storeysDiffer, isTrue);
  });

  test('a frame node stands at the level its storey puts it at', () {
    final model = BuildingModel(
      floors: 3,
      storeyHeightM: 3.0,
      storeyHeights: const [3.0, 4.5, 3.2],
    );
    final line = model.beamLines.first;
    final mesh = buildLineFrame(model, line, [
      for (final _ in line.beams) 20.0,
    ]);
    // Every node's elevation is the model's own level for that storey: with
    // equal heights this is the old l x height, and with unequal ones it is
    // the building he entered.
    final levels = {for (var l = 0; l <= model.floors; l++) model.levelOf(l)};
    for (final n in mesh.nodes) {
      expect(
        levels.any((z) => (z - n.y).abs() < 1e-9),
        isTrue,
        reason: 'a node stands at ${n.y} m, which is not a storey level',
      );
    }
  });

  test('no screen builds a model without the heights the project holds', () {
    // The sweep: every constructor call in the app that sets a single storey
    // height has to pass the list too. The files listed below are the ones
    // where a single height is the whole input - the project store writes one,
    // the new-project form asks for one, and the two screens that design a
    // standalone demo model are another agent's - so they are named rather
    // than silently skipped.
    const allowed = {
      'building_model.dart', // the declaration itself
      'project_store.dart', // where the single height is written
      'app_state.dart', // passes the list through
      'plan_screen.dart', // the geometry form: one height, or the list
      'new_project_screen.dart', // a new project opens on one height
      'slabs_screen.dart', // standalone demo model, owned elsewhere
      'bar_schedules_screen.dart', // standalone demo model, owned elsewhere
    };
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final name = f.uri.pathSegments.last;
      if (allowed.contains(name)) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].contains('storeyHeightM:')) continue;
        // The constructor call this line belongs to, up to its closing brace.
        final window = lines
            .sublist(i, i + 12 > lines.length ? lines.length : i + 12)
            .join('\n');
        if (!window.contains('storeyHeights:')) {
          offenders.add('${f.path}:${i + 1}');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'these build a model from one height and drop the project\'s own: '
          '${offenders.join(", ")}',
    );
  });
}
