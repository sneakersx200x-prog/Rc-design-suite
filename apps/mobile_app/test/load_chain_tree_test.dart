import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/load_model.dart';

// The tree, level by level, with every stage's total and the gap between the
// first and the last.
//
// The numbers here are worked by hand: 180 m2 of slab at 12.853 kN/m2 is
// 2313.54 kN a floor, the same load passes through the beams and the columns,
// and the soil takes the five floors plus the columns' own weight.
void main() {
  BuildingModel model() => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: 5,
    slabThicknessM: 0.14,
    columnSideM: 0.50,
    loads: const LoadModel(slabThicknessM: 0.14),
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
    // 180 m2 x 12.853 = 2313.54 a floor.
    expect(stages['Slab']!.totalKN, closeTo(11567.7, 1e-6));
    expect(stages['Beams']!.totalKN, closeTo(12913.95, 1e-6));
    expect(stages['Columns']!.totalKN, closeTo(12913.95, 1e-6));
    // 12 x 0.25 x 16.729 x 25 = 1254.675.
    expect(stages["Columns' own weight"]!.totalKN, closeTo(1254.675, 1e-6));
    expect(stages['Footings']!.totalKN, closeTo(14168.625, 1e-6));
    expect(stages['Soil']!.totalKN, closeTo(14168.625, 1e-6));
    // The first against the last: the columns' own weight, plus the beams'
    // weight over the five floors (1346.25), which arrives on the way.
    expect(chain.firstToLastKN, closeTo(2600.925, 1e-6));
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
    // The soil takes nothing, so the last stage is the first one less the
    // whole of it: -11567.70 kN, not a rounding.
    expect(chain.firstToLastKN, closeTo(-11567.7, 1e-6));
    expect(chain.unfoundedBaseKN, closeTo(14168.625, 1e-6));
  });
}
