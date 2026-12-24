import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/app_state.dart';
import 'package:astruct/load_chain.dart';
import 'package:astruct/project_store.dart';
import 'package:astruct/load_model.dart';

// The tree, level by level, with every stage's total and the gap between the
// first and the last.
//
// The numbers here are worked by hand: 180 m2 of slab at 12.853 kN/m2 is
// 2313.54 kN a floor, the same load passes through the beams and the columns,
// and the soil takes the five floors plus the columns' own weight.
void main() {
  // The project's grades, from his sheet (Inputs C27/C28): the app holds no
  // fallback for f_cu and f_y, and a beam depth read off a design that never
  // ran is the provisional 700 mm, not this building's section.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 400},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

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
    // 180 m2 x 12.853 = 2313.54 a floor.
    expect(stages['Slab']!.totalKN, closeTo(11567.7, 1e-6));
    expect(stages['Beams']!.totalKN, closeTo(12876.45, 1e-6));
    expect(stages['Columns']!.totalKN, closeTo(12876.45, 1e-6));
    // 12 x 0.25 x 16.729 x 25 = 1254.675.
    expect(stages["Columns' own weight"]!.totalKN, closeTo(1254.675, 1e-6));
    expect(stages['Footings']!.totalKN, closeTo(14131.125, 1e-6));
    expect(stages['Soil']!.totalKN, closeTo(14131.125, 1e-6));
    // The first against the last: the columns' own weight, plus the beams'
    // weight over the five floors (1308.75 = 5 x 261.75, the sections the
    // design sizes this grid to), which arrives on the way: 1254.675 +
    // 1308.75 = 2563.425.
    expect(chain.firstToLastKN, closeTo(2563.425, 1e-6));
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
    expect(chain.unfoundedBaseKN, closeTo(14131.125, 1e-6));
  });
}
