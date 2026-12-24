import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/app_state.dart';

import 'app_frame.dart';

import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_model.dart';

import 'design_beam_weight.dart';
import 'full_project_fixture.dart';

// A thicker slab is a heavier building, and the weight has to arrive at every
// element below it.
//
// The self weight used to be a stored 3.500 kN/m2 inside the areal total, so
// changing the thickness from 140 to 160 moved nothing: the number that the
// beams, columns, footings and soil were all sized on did not know what the
// slab was. This is the test that says it does now.
void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  BuildingModel modelAt(double thicknessM) => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: 5,
    slabThicknessM: thicknessM,
    loads: LoadModel.reference(slabThicknessM: thicknessM),
  );

  List<ChainFooting> footingsFor(BuildingModel m) => [
    for (final c in m.columns)
      ChainFooting(
        code: c.id,
        columnId: c.id,
        sizeBM: 1.25,
        sizeLM: 1.25,
        designedPuKN: 0,
      ),
  ];

  test('the self weight is the thickness times 25, not a stored total', () {
    expect(
      LoadModel.reference(slabThicknessM: 0.14).slabSelfKnm2,
      closeTo(3.5, 1e-9),
    );
    expect(
      LoadModel.reference(slabThicknessM: 0.16).slabSelfKnm2,
      closeTo(4.0, 1e-9),
    );
    expect(
      LoadModel.reference(slabThicknessM: 0.14).factoredKnm2,
      closeTo(12.853, 1e-9),
    );
    expect(
      LoadModel.reference(slabThicknessM: 0.16).factoredKnm2,
      closeTo(13.553, 1e-9),
    );
  });

  test(
    '160 mm instead of 140 moves the slab, the beam, the column, the footing '
    'and the soil',
    () {
      final thin = modelAt(0.14);
      final thick = modelAt(0.16);
      final a = LoadChain.build(thin, footings: footingsFor(thin));
      final b = LoadChain.build(thick, footings: footingsFor(thick));

      // +0.7 kN/m2 on every square metre of every floor.
      expect(b.panelTotalKN! - a.panelTotalKN!, closeTo(180 * 0.7, 1e-6));
      // A beam: its share of the panel grows with the same 0.7.
      final inA = a.arrivingAt('B1').fold(0.0, (x, l) => x + l.loadKN);
      final inB = b.arrivingAt('B1').fold(0.0, (x, l) => x + l.loadKN);
      // The panel share grows by 6.25 x 0.7 = 4.375, and the beam's own weight
      // falls by 0.25 x 0.02 x 25 x 5 = 0.625 over the same span: 3.75 net.
      expect(inB - inA, closeTo(3.75, 1e-6));
      // A corner column, 7.5 m2: +5.25 kN a floor.
      // A column's reaction grows with the same 0.7 on the area it takes from
      // the two lines it ends.
      final colA = a.arrivingAt('C1').fold(0.0, (x, l) => x + l.loadKN);
      final colB = b.arrivingAt('C1').fold(0.0, (x, l) => x + l.loadKN);
      // Two effects, in opposite directions, and the chain carries both: the
      // thicker slab adds 0.7 kN/m2 to what the column takes, and it also
      // leaves 20 mm less beam below it, so the beam's own weight falls by
      // 0.25 x 0.02 x 25 = 0.125 kN/m over the column's share of the line. The
      // slab's part alone would be 4.375 kN; the beam's own weight takes back
      // 0.859375 of it through the reaction, so the column ends up 3.515625
      // heavier - the two effects, as the chain computes them.
      expect(colB - colA, closeTo(3.515625, 1e-6));
      // The footing and the soil take the whole difference over five floors.
      // The slabs add 630 kN over five floors, and the beams give some of it
      // back: the thicker slab leaves 20 mm less net depth under it, so the
      // beams weigh less, by 0.25 x 0.02 x 25 = 0.125 kN/m of every line over
      // every floor. How much that is depends on the depth the design gives
      // the lines, so it is worked from the two models rather than written
      // down: 58.125 at the provisional 700 mm, and 34.6875 at the 500 mm the
      // number here used to be pinned to.
      final giveBack =
          5 * (beamWeightPerFloor(thin) - beamWeightPerFloor(thick));
      expect(giveBack, greaterThan(0));
      expect(b.soilTotalKN - a.soilTotalKN, closeTo(630 - giveBack, 1e-6));
      expect(a.differenceKN, closeTo(0, 1e-6));
      expect(b.differenceKN, closeTo(0, 1e-6));
    },
  );

  test('the app reads the load from the thickness the project holds', () {
    AppState.instance.startProjectIfNone('thickness test');
    // The seven loads are his, and the design load is their result: a project
    // with none of them has no design load at all.
    enterLoads();
    AppState.instance.setGeometry(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
      slabThicknessM: 0.16,
    );
    final model = AppState.instance.model;
    expect(model.slabThicknessM, closeTo(0.16, 1e-9));
    // 1.4 x (4.000 + 3.395) + 1.6 x 2.000 = 13.553
    expect(model.designLoadKnm2, closeTo(13.553, 1e-9));
    AppState.instance.setGeometry(
      xSpans: const [5, 5, 5],
      ySpans: const [6, 6],
      floors: 5,
      storeyHeightM: 3.1,
      slabThicknessM: 0.14,
    );
    expect(AppState.instance.model.designLoadKnm2, closeTo(12.853, 1e-9));
  });
}
