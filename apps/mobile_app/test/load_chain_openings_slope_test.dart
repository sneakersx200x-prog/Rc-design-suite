import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/levels.dart';
import 'package:astruct/load_chain.dart';

// The two things the chain was missing: a hole in a floor takes its area out
// of the load, and a column on falling ground is longer and heavier.
//
// Every number below is worked by hand from the grid.
void main() {
  BuildingModel model() => BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    designLoadKnm2: 12.853,
    floors: 5,
    columnSideM: 0.50,
  );

  test('an opening takes its area out of the panel it sits in', () {
    // 2 x 3 m = 6 m2 of the first panel: 30 - 6 = 24 m2.
    final chain = LoadChain.build(
      model(),
      openings: const [
        SlabOpening(x0: 1, y0: 1, x1: 3, y1: 4, label: 'skylight'),
      ],
    );
    expect(chain.openingAreaM2, closeTo(6.0, 1e-9));
    expect(chain.panelAreaM2, closeTo(180.0 - 6.0, 1e-9));
    final fromS1 = chain.links.where((l) => l.from == 'S1');
    final s1Area = fromS1.fold(0.0, (a, l) => a + l.areaM2);
    expect(s1Area, closeTo(24.0, 1e-9));
    // The other panels are untouched.
    final fromS2 = chain.links.where((l) => l.from == 'S2');
    expect(fromS2.fold(0.0, (a, l) => a + l.areaM2), closeTo(30.0, 1e-9));
    // And the basis says a hole was taken out.
    expect(fromS1.first.basis, contains('opening'));
  });

  test('a column on falling ground is longer, and its weight follows', () {
    // Ground falls 2 % with x over 15 m: 0.30 m lower at the far edge.
    final levels = Levels(
      input: const LevelsInput(
        benchmarkLevelM: 12.500,
        backsightM: 1.420,
        foundingDepthM: 1.500,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 2.315,
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 1.905,
            role: SurveyRole.groundFloor,
          ),
        ],
        groundSlopeX: -0.02,
        groundSlopeY: 0.0,
      ),
      floors: 5,
      heightsM: const [3.1, 3.1, 3.1, 3.1, 3.1],
      slabThicknessM: 0.14,
      footingThicknessM: 0.681,
    );
    // At x = 0: ground 11.605, bottom 10.105, top 10.786. The column runs from
    // there to the roof at 27.515: 16.729 m.
    expect(levels.naturalGroundAt(0, 0), closeTo(11.605, 1e-9));
    expect(levels.columnLengthAt(0, 0), closeTo(16.729, 1e-9));
    // The stub to the ground floor is the 1.229 m a section shows.
    expect(levels.pedestalHeightAt(0, 0), closeTo(1.229, 1e-9));
    // At x = 15: ground 11.305, bottom 9.805, top 10.486, column 17.029 m.
    expect(levels.naturalGroundAt(15, 0), closeTo(11.305, 1e-9));
    expect(levels.columnLengthAt(15, 0), closeTo(17.029, 1e-9));

    final m = model();
    final lengths = {
      for (final c in m.columns) c.id: levels.columnLengthAt(c.xM, c.yM)!,
    };
    final chain = LoadChain.build(m, columnLengthsM: lengths);
    // C1 at the origin: 0.5 x 0.5 x 16.729 x 25 = 104.55625 kN.
    final c1 = chain
        .arrivingAt('C1')
        .where((l) => l.from == LoadChain.kSelfWeight)
        .single;
    expect(c1.loadKN, closeTo(104.55625, 1e-9));
    // C10 at x = 15: 0.25 x 17.029 x 25 = 106.43125 kN.
    final c10 = chain
        .arrivingAt('C10')
        .where((l) => l.from == LoadChain.kSelfWeight)
        .single;
    expect(c10.loadKN, closeTo(106.43125, 1e-9));
  });

  test('with the holes and the weights in, the chain still closes', () {
    final m = model();
    final levels = Levels(
      input: const LevelsInput(
        benchmarkLevelM: 12.500,
        backsightM: 1.420,
        foundingDepthM: 1.500,
        points: [
          SurveyPoint(
            label: 'Natural ground',
            readingM: 2.315,
            role: SurveyRole.naturalGround,
          ),
          SurveyPoint(
            label: 'Ground floor slab',
            readingM: 1.905,
            role: SurveyRole.groundFloor,
          ),
        ],
        groundSlopeX: -0.02,
        groundSlopeY: 0.0,
      ),
      floors: 5,
      heightsM: const [3.1, 3.1, 3.1, 3.1, 3.1],
      slabThicknessM: 0.14,
      footingThicknessM: 0.681,
    );
    final lengths = {
      for (final c in m.columns) c.id: levels.columnLengthAt(c.xM, c.yM)!,
    };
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
    final chain = LoadChain.build(
      m,
      footings: footings,
      openings: const [
        SlabOpening(x0: 1, y0: 1, x1: 3, y1: 4, label: 'skylight'),
      ],
      columnLengthsM: lengths,
    );
    // What goes in: the floors' net load plus every column's own weight.
    final inKN =
        chain.panelTotalKN * chain.floors +
        chain.beamWeightKN * chain.floors +
        chain.selfWeightKN;
    // What comes out: the soil, and nothing else, because every column has a
    // footing under it.
    expect(chain.noPathKN, closeTo(0, 1e-9));
    expect(chain.soilTotalKN, closeTo(inKN, 1e-6));
    expect(chain.differenceKN, closeTo(0, 1e-6));
    // The self weight is real, not zero: twelve columns of 16.7 to 17 m.
    expect(chain.selfWeightKN, greaterThan(1200));
    expect(chain.selfWeightKN, lessThan(1300));
  });
}
