// The clear height of a column is its storey height less the deepest beam that
// meets it - not less the deepest beam in the building.
//
// A single 700 mm for every column shortened the clear height of columns that
// meet nothing that deep: shorter clear height, lower slenderness, smaller
// moment, and the error sits on the unsafe side. On a building whose lines are
// all one depth the defect is invisible, which is why this test builds one
// whose lines are not.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    // A 7 m bay beside a 3 m one: the two X lines cannot settle on one depth.
    // Five storeys because the config's storey count comes from the project's
    // own model, and a design asked for more storeys than the frame has refuses
    // every column - which is the refusal working, not this test's subject.
    xSpans: AppState.instance.numbers('model', 'xSpans', const [7, 3]),
    ySpans: AppState.instance.numbers('model', 'ySpans', const [4, 4]),
    floors: 5,
    storeyHeightM: 3.1,
    loads: AppState.instance.loads,
  );

  test('each column takes the deepest beam that meets it', () {
    final m = model();
    final d = modelColumnDesign(m, columnsConfigFromAppState());
    final perLine = m.beamDepthPerLine;
    expect(perLine.length, greaterThan(1), reason: 'the lines differ');

    for (final loc in d.locations) {
      // ColumnLocation.id is the column's position in the model's list, 1-based.
      final c = m.columns[loc.id - 1];
      final expected = math.max(
        perLine['X${c.j + 1}'] ?? 0,
        perLine['Y${c.i + 1}'] ?? 0,
      );
      expect(
        loc.beamMaxDepthMm,
        closeTo(expected, 1e-9),
        reason: 'C${loc.id}: the deepest of its two lines, not the building\'s',
      );
    }

    // And the clear heights follow: at least two columns in the same building
    // end up with different clear heights, which a single building-wide number
    // could never produce.
    // Not rounded: 2.45 and 2.40 are the two clear heights, and rounding both
    // to 2 would hide exactly the difference this test exists to see.
    final clears = {
      for (final g in d.groups)
        if (g.group == 1) g.clearHeightM,
    };
    expect(
      clears.length,
      greaterThan(1),
      reason: 'a column beside the 3 m bay is not the same as one beside 7 m',
    );
  });
}
