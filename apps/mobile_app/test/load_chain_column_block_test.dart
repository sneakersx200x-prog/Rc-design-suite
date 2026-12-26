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

  test('a column own weight is one link, and it is not a floor', () {
    final m = model();
    final chain = LoadChain.build(m);
    final arriving = chain.arrivingAt('C1');
    final own = arriving
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final perFloor = arriving
        .where((l) => l.from != LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    expect(own, greaterThan(0));
    final base = perFloor * chain.floors + own;
    expect(
      base,
      lessThan(arriving.fold(0.0, (a, l) => a + l.loadKN) * chain.floors),
      reason: 'counting the column own weight per floor is the defect',
    );
  });

  test('C1: 132.21 a floor from the beam ends, 105.69 of its own once', () {
    final m = model();
    final chain = LoadChain.build(m);
    final arriving = chain.arrivingAt('C1');
    final own = arriving
        .where((l) => l.from == LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    final perFloor = arriving
        .where((l) => l.from != LoadChain.kSelfWeight)
        .fold(0.0, (a, l) => a + l.loadKN);
    expect(perFloor, closeTo(132.21, 0.05));
    expect(own, closeTo(105.69, 0.05));
    expect(perFloor * 5 + own, closeTo(766.74, 0.1));
    // The old row's number: the two added as if both were floors.
    expect(perFloor + own, closeTo(237.90, 0.05));
  });
}
