// Every equation a screen prints has to produce the number beside it.
//
// The chain screen printed "area x 12.853 kN/m2" under a floor load of 237.89 kN,
// and 7.500 m2 x 12.853 is 96.40: the line described the slab's share and was
// read as the total. A reader could not check the number, which is worse than a
// wrong number, because a wrong one can be caught.
//
// The split is what the screen prints now: the slab's share, the beams and the
// wall on the same routes, and the total - and the total is the two parts added.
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

  test('the parts a column floor load is printed as add up to it', () {
    final m = model();
    final chain = LoadChain.build(m);
    final areal = chain.arealKNm2;
    expect(areal, isNotNull);
    for (final c in m.columns) {
      final split = chain.floorSplitFor(c.id);
      expect(
        split.slabKN,
        closeTo(split.areaM2 * areal!, 1e-9),
        reason:
            '${c.id}: the printed area and areal load do not give the '
            'printed slab share',
      );
      expect(
        split.slabKN + split.beamsWallKN,
        closeTo(split.totalKN, 1e-9),
        reason: '${c.id}: the printed parts do not add up to the printed total',
      );
      expect(
        split.totalKN,
        closeTo(chain.arrivingAt(c.id).fold(0.0, (a, l) => a + l.loadKN), 1e-9),
      );
    }
  });

  test(
    'C1: the slab share is 7.500 m2 x 12.853, and the rest is the beams',
    () {
      final m = model();
      final chain = LoadChain.build(m);
      final split = chain.floorSplitFor('C1');
      expect(split.areaM2, closeTo(7.5, 1e-9));
      expect(split.slabKN, closeTo(96.3975, 1e-9));
      expect(split.beamsWallKN, greaterThanOrEqualTo(0));
    },
  );
}
