import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_model.dart';

import 'design_beam_weight.dart';
import 'full_project_fixture.dart';

// The tree, level by level, with every stage's total and the gap between the
// first and the last.
//
// The numbers here are worked by hand: 180 m2 of slab at 12.853 kN/m2 is
// 2313.54 kN a floor, the same load passes through the beams and the columns,
// and the soil takes the five floors plus the columns' own weight.
//
// The beams' own weight is the one number that is not written down: it comes
// from the depth the design gives, so it is worked from the model (see
// design_beam_weight.dart). On 24 Dec that depth moved from 500 mm to 700, and
// a literal here would have gone stale by 281.25 kN over the five floors.
void main() {
  // The design and the screens read the project: with no grades, cover, loads
  // or building they refuse, and a refusal is not what these tests check.
  setUp(installFullProject);
  tearDown(clearFullProject);
  BuildingModel model() => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: 5,
    slabThicknessM: 0.14,
    columnSideM: 0.50,
    loads: LoadModel.reference(slabThicknessM: 0.14),
  );

  test('each stage carries the same floors, and the soil adds the columns', () {
    final m = model();
    final footings = [
      for (final c in m.columns)
        ChainFooting(
          code: c.id,
          columnId: c.id,
          sizeBM: 1.25,
          sizeLM: 1.25,
          designedPuKN: 0,
        ),
    ];
    // The columns run 16.729 m from the top of a 681 mm footing to the roof.
    final lengths = {for (final c in m.columns) c.id: 16.729};
    final chain = LoadChain.build(
      m,
      footings: footings,
      columnLengthsM: lengths,
    );

    final stages = {for (final s in chain.stages) s.name: s};
    // 180 m2 x 12.853 = 2313.54 a floor, and the beams' own weight on top of
    // it, at the depth the design gives.
    final beams = beamWeightPerFloor(m);
    final slab = 5 * 180 * 12.853;
    expect(stages['Slab']!.totalKN, closeTo(slab, 1e-6));
    expect(stages['Beams']!.totalKN, closeTo(slab + 5 * beams, 1e-6));
    // The columns carry what the beams hand them: nothing is added or lost
    // between two stages that are the same load.
    expect(stages['Columns']!.totalKN, closeTo(slab + 5 * beams, 1e-6));
    // 12 columns x 0.25 x 16.729 x 25 = 1254.675: the levels are his, and the
    // length runs from the top of a 681 mm footing to the roof.
    const columnsOwn = 1254.675;
    expect(stages["Columns' own weight"]!.totalKN, closeTo(columnsOwn, 1e-6));
    expect(
      stages['Footings']!.totalKN,
      closeTo(slab + 5 * beams + columnsOwn, 1e-6),
    );
    expect(
      stages['Soil']!.totalKN,
      closeTo(slab + 5 * beams + columnsOwn, 1e-6),
    );
    // The first against the last: the beams' weight over the five floors,
    // which arrives on the way, plus the columns' own weight.
    expect(chain.firstToLastKN, closeTo(5 * beams + columnsOwn, 1e-6));
    expect(chain.unfoundedBaseKN, closeTo(0, 1e-9));
  });

  test('a stage that loses load is the one that names the gap', () {
    final m = model();
    // No footings at all: the soil stage takes nothing, and the load that
    // reaches no soil is named rather than dropped.
    final chain = LoadChain.build(
      m,
      columnLengthsM: {for (final c in m.columns) c.id: 16.729},
    );
    expect(chain.soilTotalKN, closeTo(0, 1e-9));
    // The soil stage has no number at all now: nothing stands on it, so it is
    // null with the reason, not a zero. A zero there would be a claim that the
    // soil carries nothing, which is true here and false the moment a footing
    // exists - the difference between "nothing arrives" and "nobody computed
    // it" is the whole rule.
    final soil = chain.stages.last;
    expect(soil.name, 'Soil');
    expect(soil.totalKN, isNull);
    expect(soil.notComputed, contains('no footing'));
    expect(chain.firstToLastKN, isNull);
    // What the columns take with nothing under them is still named, to the kN.
    expect(
      chain.unfoundedBaseKN,
      closeTo(5 * 180 * 12.853 + 5 * beamWeightPerFloor(m) + 1254.675, 1e-6),
    );
  });
}
