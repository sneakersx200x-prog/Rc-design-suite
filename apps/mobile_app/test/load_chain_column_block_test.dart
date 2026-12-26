// The column block on the chain screen, and the one link that is not a floor.
//
// The chain hands a column one link per floor from the beam ends, and one more:
// its own weight over its whole length, from the top of the footing to the roof.
// The block folded that link into the row labelled "Load, one floor", so C1 read
// 237.89 kN for a column whose beam ends bring 132.21 - and the base row then
// multiplied the whole thing by five and counted the column's weight five times.
//
// The rest of the screen already had the rule: the add-footings pass filters the
// same link out and adds it once. This pins it for the column block.
//
// The numbers below are this test's own building - a bare model, no wall on it,
// no project behind it - so they are the chain's arithmetic and nothing else: the
// beam ends bring 89.18 kN a floor at C1, and a column 16.91 m long weighs
// 0.25 m2 x 16.91 m x 25 = 105.69 kN. A project with a wall on those lines
// brings more to the same column; that is the project's number, not this test's.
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

  double ownOf(LoadChain c, String id) => c
      .arrivingAt(id)
      .where((l) => l.from == LoadChain.kSelfWeight)
      .fold(0.0, (a, l) => a + l.loadKN);

  double floorsOf(LoadChain c, String id) => c
      .arrivingAt(id)
      .where((l) => l.from != LoadChain.kSelfWeight)
      .fold(0.0, (a, l) => a + l.loadKN);

  test('the column own weight is one link, added once, not per floor', () {
    final m = model();
    final bare = LoadChain.build(m);
    final withLengths = LoadChain.build(
      m,
      columnLengthsM: {for (final c in m.columns) c.id: 16.91},
    );

    expect(ownOf(bare, 'C1'), 0);
    expect(floorsOf(bare, 'C1'), closeTo(89.18, 0.05));

    expect(ownOf(withLengths, 'C1'), closeTo(105.69, 0.05));
    expect(floorsOf(withLengths, 'C1'), closeTo(floorsOf(bare, 'C1'), 1e-9));

    final base =
        floorsOf(withLengths, 'C1') * withLengths.floors +
        ownOf(withLengths, 'C1');
    expect(base, closeTo(551.59, 0.05));

    final perFloorIfFolded =
        floorsOf(withLengths, 'C1') + ownOf(withLengths, 'C1');
    expect(perFloorIfFolded * withLengths.floors, greaterThan(base));
  });
}
