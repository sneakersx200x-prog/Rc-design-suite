import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';

import 'loads_fixture.dart';

// A design that did not happen is not a design that settled.
//
// The loop stops when a pass changes no section, and it read "no section
// changed" as "the design has converged". But a column the design refused - no
// frame for its line, so no joint moment - also changes no section: it keeps
// the section it was started on. The loop called that converged, in one pass,
// and published the starting size as if it were the answer. That is how a tree
// where nothing was designed reported every column at 500 mm and one pass.

void main() {
  test('a design that refused a column does not report converged', () {
    // A column with no line under it: X10 does not exist on a 5 m grid, so the
    // frame for its line is missing and the design refuses it by name.
    final model = BuildingModel(
      explicitColumns: const [
        ColumnNode(
          id: 'C99',
          i: 0,
          j: 9,
          xM: 2.5,
          yM: 99.0,
          tributaryM2: 1.0,
          kind: 'corner',
        ),
      ],
    );
    final c = convergeColumns(
      model,
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    expect(
      c.design.unanalysed,
      isNotEmpty,
      reason: 'the fixture must actually refuse a column',
    );
    expect(
      c.converged,
      isFalse,
      reason:
          'a refused column is not a settled design, whatever the pass '
          'count says',
    );
  });

  test('a column that only fits at the ceiling does not report converged', () {
    // 9 m spans at 30 kN/m2: the interior columns ask for more than the engine
    // will ever build, and the loop settled on a section past the cap.
    //
    // The loads, not a design load typed beside them: `designLoadKnm2: 30` on
    // this model disagrees with the loads it carries (12.853), so the model
    // refuses on the disagreement and never reaches a section at all. The
    // fixture has to be the building it says it is.
    final c = convergeColumns(
      BuildingModel(xSpans: [9, 9], ySpans: [9, 9], loads: loadsFor(30)),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    );
    final past = [
      for (final g in c.design.groups)
        if (g.bMm >= 1000) '${g.code} at ${g.bMm.round()} mm',
    ];
    expect(past, isNotEmpty, reason: 'the fixture must reach the ceiling');
    expect(
      c.converged,
      isFalse,
      reason:
          'a section at the cap is a section that failed, not one that '
          'settled',
    );
  });
}
