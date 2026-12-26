// Every equation a screen prints has to produce the number beside it.
//
// The chain screen printed "area x 12.853 kN/m2" under a floor load of 237.89 kN.
// 7.500 m2 x 12.853 is 96.40: the line described the panel's share and was read
// as the total, and a reader could not check either number against the other. A
// line nobody can check is worse than a wrong one, because a wrong one can be
// caught.
//
// The two are different decompositions of the same floor, and this pins that: the
// area the column stands under times the areal load is the panels' share, and what
// arrives at the column is the beam ends' reactions - their own weight and the
// wall on them included - which is why no single multiplication produces the
// arriving number.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_model.dart';

import 'full_project_fixture.dart';

void main() {
  setUp(installFullProject);
  tearDown(clearFullProject);

  BuildingModel model() => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: 5,
    slabThicknessM: 0.14,
    loads: LoadModel.reference(slabThicknessM: 0.14),
  );

  test('the panel share is the area times the areal load, by definition', () {
    final m = model();
    final chain = LoadChain.build(m);
    final areal = chain.arealKNm2;
    expect(areal, isNotNull);
    for (final c in m.columns) {
      final s = chain.floorSplitFor(c.id);
      expect(
        s.panelShareKN,
        closeTo(s.areaM2 * areal!, 1e-9),
        reason:
            '${c.id}: the printed area and areal load do not give the '
            'printed panel share',
      );
      expect(
        s.arrivingKN,
        closeTo(chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN), 1e-9),
      );
      // The gap is what the two decompositions differ by, and it is the number
      // the screen must not print as a formula.
      expect(s.gapKN, closeTo(s.arrivingKN - s.panelShareKN, 1e-9));
    }
  });

  test('C1: 7.500 m2 x 12.853 is 96.40, and the column takes 89.18 - so the '
      'area is not the multiplier', () {
    final m = model();
    final chain = LoadChain.build(m);
    final s = chain.floorSplitFor('C1');
    expect(s.areaM2, closeTo(7.5, 1e-9));
    expect(s.panelShareKN, closeTo(96.3975, 1e-9));
    expect(s.arrivingKN, closeTo(89.181406, 1e-6));
    expect(s.gapKN, closeTo(-7.216094, 1e-6));
    expect(s.arrivingKN, isNot(closeTo(s.panelShareKN, 1e-9)));
  });
}
