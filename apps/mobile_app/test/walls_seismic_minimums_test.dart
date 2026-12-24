import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/wall_engine.dart' as design;
import 'package:astruct/walls_engine.dart';

// cl 6-8-3-3 «تسليح حوائط القص», printed p.6-91 (PDF 284), and the clause that
// follows it on printed 6-92.
//
// One test per printed number, because the clause asks six different things and
// a single test would let five of them be wrong while it passed. The last two
// are the reason the clause was read at all:
//
//   * a wall can pass 6-5 and still be under the 0.25 % floor, because Table
//     6-14's own row drops to 0.15 % with high-strength steel. That wall is
//     what 6-8-3-3-1 exists for, and a test that only ever feeds it walls where
//     6-5 already asks more than 0.25 % proves nothing;
//   * nothing here may weaken the 6-5 path: the rows for 6-5 are still computed
//     and still printed beside the seismic floor, and the larger governs.

/// The section every number below is a percentage of: 200 mm × 4000 mm.
const ac = 200.0 * 4000.0;

/// The minimums for a wall, with the 6-5 requirements given as percentages so
/// the arithmetic in each test is the clause's own.
WallSeismicMinimums minimums({
  double rho = 0.8,
  double vertical65Pct = 0.25,
  double horizontal65Pct = 0.30,
  double? verticalBar,
  double? verticalSpacing,
  double? horizontalBar,
  double? horizontalSpacing,
}) => wallSeismicMinimums(
  acMm2: ac,
  verticalProvidedMm2: rho / 100 * ac,
  vertical65Mm2: vertical65Pct / 100 * ac,
  horizontal65Pct: horizontal65Pct,
  verticalBarMm: verticalBar,
  verticalSpacingMm: verticalSpacing,
  horizontalBarMm: horizontalBar,
  horizontalSpacingMm: horizontalSpacing,
);

void main() {
  test('6-8-3-3-1 (أ): the vertical floor is 0.25 % of the section', () {
    final at = minimums(rho: 0.25, vertical65Pct: 0.15);
    expect(at.verticalSeismicMm2, closeTo(0.0025 * ac, 1e-9));
    expect(at.verticalSeismicMm2, closeTo(2000, 1e-9));
    expect(at.verticalOk, isTrue);

    final under = minimums(rho: 0.24, vertical65Pct: 0.15);
    expect(under.verticalOk, isFalse);
    // The shortfall is printed as a number, not as the word FAIL alone.
    expect(
      under.verticalRequiredMm2 - under.verticalProvidedMm2,
      closeTo(0.0001 * ac, 1e-9),
    );
  });

  test('6-8-3-3-1 (ب): the vertical bar is 10 mm or more, the spacing 200 mm '
      'or less', () {
    final pass = minimums(verticalBar: 10, verticalSpacing: 200);
    expect(pass.verticalBarOk, isTrue);
    expect(pass.verticalSpacingOk, isTrue);

    expect(minimums(verticalBar: 9.9).verticalBarOk, isFalse);
    expect(minimums(verticalSpacing: 200.1).verticalSpacingOk, isFalse);
    expect(minimums(verticalBar: 12).verticalBarOk, isTrue);
    expect(minimums(verticalSpacing: 150).verticalSpacingOk, isTrue);
  });

  test('a bar nobody has given is a question, not 10 mm and not 200 mm', () {
    final blank = minimums();
    expect(blank.verticalBarOk, isNull);
    expect(blank.verticalSpacingOk, isNull);
    expect(blank.horizontalBarOk, isNull);
    expect(blank.horizontalSpacingOk, isNull);
  });

  test('6-8-3-3-2 (أ): the horizontal floor is 0.25 %, and 6-5-2-2 asks more '
      'for mild steel', () {
    final mild = minimums(horizontal65Pct: 0.30);
    expect(mild.horizontalSeismicMm2, closeTo(0.0025 * ac, 1e-9));
    expect(mild.horizontal65Mm2, closeTo(0.0030 * ac, 1e-9));
    // The larger governs: 0.30 % here, and it is 6-5-2-2 that produced it.
    expect(mild.horizontalRequiredMm2, closeTo(0.0030 * ac, 1e-9));
    expect(mild.horizontalFromSeismic, isFalse);

    final high = minimums(horizontal65Pct: 0.25);
    expect(high.horizontalRequiredMm2, closeTo(0.0025 * ac, 1e-9));
    // Equal is not larger: at 0.25 % the two agree and the floor is not the
    // one that decided it.
    expect(high.horizontalFromSeismic, isFalse);
  });

  test('6-8-3-3-2 (ب): the horizontal bar is 10 mm or more, the spacing '
      '200 mm or less', () {
    final pass = minimums(horizontalBar: 10, horizontalSpacing: 200);
    expect(pass.horizontalBarOk, isTrue);
    expect(pass.horizontalSpacingOk, isTrue);

    expect(minimums(horizontalBar: 9.9).horizontalBarOk, isFalse);
    expect(minimums(horizontalSpacing: 200.1).horizontalSpacingOk, isFalse);
  });

  test(
    '6-8-3-3-2 (ج): the ties are required only above 1 % vertical steel',
    () {
      expect(minimums(rho: 1.00).tieApplies, isFalse);
      expect(minimums(rho: 1.01).tieApplies, isTrue);
      final t = minimums(rho: 1.2);
      expect(t.tieTriggerMm2, closeTo(0.01 * ac, 1e-9));
      expect(t.tiePointsPerM2, 4);
    },
  );

  test('6-8-3-3-2 (ج): the tie is 8 mm or a quarter of the vertical bar, '
      'whichever is larger', () {
    // 0.25 × 20 = 5 mm, under the 8 mm floor.
    final small = minimums(rho: 1.2, verticalBar: 20);
    expect(small.tieMinMm, 8.0);
    expect(small.tieFromBar, isFalse);

    // 0.25 × 40 = 10 mm, over it.
    final big = minimums(rho: 1.2, verticalBar: 40);
    expect(big.tieMinMm, closeTo(10.0, 1e-9));
    expect(big.tieFromBar, isTrue);

    // 0.25 × 32 = 8 mm exactly: equal to the floor is not larger than it.
    final edge = minimums(rho: 1.2, verticalBar: 32);
    expect(edge.tieMinMm, 8.0);
    expect(edge.tieFromBar, isFalse);
  });

  test(
    'a wall that passes 6-5 can still be governed by the seismic minimum',
    () {
      // fy 400, fcu 35, a section bent on one face: Table 6-14's row is
      // 0.15 + 0.03 × (35 − 30)/10 = 0.165 %, which is under the 0.25 % floor.
      // A wall at 0.20 % therefore clears 6-5 and fails 6-8-3-3-1.
      final trap = minimums(rho: 0.20, vertical65Pct: 0.165);
      expect(
        trap.verticalProvidedMm2 >= trap.vertical65Mm2,
        isTrue,
        reason: 'the 6-5 minimum is met: 0.20 % is over 0.165 %',
      );
      expect(trap.verticalFromSeismic, isTrue);
      expect(trap.verticalRequiredMm2, closeTo(0.0025 * ac, 1e-9));
      expect(trap.verticalOk, isFalse);
      expect(
        trap.verticalRequiredMm2 - trap.verticalProvidedMm2,
        closeTo(0.0005 * ac, 1e-9),
      );
    },
  );

  test('the guide computes 6-5 first and prints the seismic floor beside it, '
      'naming the one that governs', () {
    // The same trap, through the engine: fcu 35 and fy 400 put Table 6-14 on
    // its 0.165 % row, and rho 0.20 % clears it.
    final steps = {
      for (final s in WallsEngine.run(
        const WallInput(
          t: 200,
          hw: 3000,
          lw: 4000,
          lf: 3000,
          braced: true,
          support: Support.multiple,
          n: 200,
          m: 150,
          rho: 0.20,
          fcu: 35,
          fy: 400,
          verticalBarMm: 12,
          verticalSpacingMm: 200,
          horizontalBarMm: 12,
          horizontalSpacingMm: 200,
        ),
      ))
        s.key: s,
    };

    final vertical = steps['seismic_vertical']!;
    expect(vertical.computed, isTrue);
    // 6-5's own minimum, printed beside the floor: 0.165 % × 800 000 = 1320 mm².
    expect(vertical.value, contains('١٣٢٠'));
    // And the clause that governs it.
    expect(vertical.value, contains('الحد الزلزالي 6-8-3-3-1'));
    expect(vertical.value, contains('مرفوض'));

    // Nothing was removed or weakened on the 6-5 side: its rows are still
    // computed, in the same run, beside the new ones.
    expect(steps['vertical_steel']!.computed, isTrue);
    // The 6-5 steel-ceiling row is `central_steel` in wall_guide.dart; this
    // test asked for `vertical_steel_max`, a key no version of the guide has,
    // so it failed on its own branch as well as here. The row it means is the
    // one still computed beside the new seismic ones.
    expect(steps['central_steel']!.computed, isTrue);
    expect(steps['horizontal_steel']!.computed, isTrue);
    expect(steps['method']!.computed, isTrue);

    // A bar that was given is checked, not assumed.
    expect(steps['seismic_vertical_bar']!.computed, isTrue);
    expect(steps['seismic_vertical_bar']!.value, contains('مقبول'));
    expect(steps['seismic_horizontal_bar']!.computed, isTrue);
    expect(steps['seismic_ties']!.computed, isTrue);
    // The concentrated steel is a detailing rule with no ratio in the clause,
    // so the row states it and says the engine places no bars.
    expect(steps['seismic_concentrated']!.computed, isFalse);
    expect(steps['seismic_concentrated']!.reason, contains('6-8-3-3-3'));
  });

  test('the design engine carries the same minimum as its own row', () {
    final w = design.designWall(
      const design.WallInput(
        id: 'W1',
        t: 200,
        length: 4000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        support: 1,
        rhoPct: 0.20,
        puKn: 200,
        m2Knm: 150,
        m1Knm: 150,
        k: 1,
        seismicWall: true,
      ),
      const design.WallConfig(
        fcu: 35,
        fy: 400,
        fcd: 15,
        dc: 16,
        dcs: 8,
        ka: 0.8,
        cbd: 0.85,
        cover: 25,
      ),
    );
    final seismic = w.seismic;
    expect(seismic, isNotNull);
    expect(seismic!.verticalFromSeismic, isTrue);
    expect(w.seismicVerticalCheck, startsWith('FAIL'));
    expect(w.seismicVerticalCheck, contains('6-8-3-3-1'));
    expect(w.seismicVerticalCheck, contains('p.6-91'));
    // The bar and the spacing are blank on this row, so the row asks for them.
    expect(w.seismicVerticalBarCheck, startsWith('REVIEW'));
    expect(w.seismicHorizontalBarCheck, startsWith('REVIEW'));
    // 0.20 % is under 1 %, so the ties are not required, and the row says why.
    expect(w.seismicTieCheck, startsWith('not required'));
    expect(w.seismicConcentratedCheck, startsWith('REVIEW'));
  });

  test('6-5-2-2-1: the 0.40 % floor is on the TOTAL vertical steel, and the '
      'ends count toward it', () {
    design.WallDesign wall({int? bars, double? dia}) => design.designWall(
      design.WallInput(
        id: 'W3',
        t: 200,
        length: 4000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        support: 1,
        rhoPct: 0.20,
        puKn: 200,
        m2Knm: 150,
        m1Knm: 150,
        k: 1,
        seismicWall: true,
        endBarCount: bars,
        endBarDiaMm: dia,
      ),
      const design.WallConfig(
        fcu: 30,
        fy: 400,
        fcd: 15,
        dc: 16,
        dcs: 8,
        ka: 0.8,
        cbd: 0.85,
        cover: 25,
      ),
    );

    // 0.20 % of 800 000 = 1600 mm2 distributed; 0.40 % = 3200 mm2 total.
    final blank = wall();
    expect(blank.seismicTotalVerticalCheck, startsWith('REVIEW'));
    expect(blank.seismicTotalVerticalCheck, contains('0.40 %'));

    // Four 16 mm bars at each of two ends = 1608 mm2: 1600 + 1608 = 3208 >= 3200.
    final passing = wall(bars: 4, dia: 16);
    expect(passing.input.endSteelMm2, closeTo(1608.5, 0.5));
    expect(passing.seismicTotalVerticalCheck, startsWith('OK'));

    // Two 16 mm bars at each end = 804 mm2: 1600 + 804 = 2404 < 3200, and a row
    // that only ever passes would not be a check.
    final failing = wall(bars: 2, dia: 16);
    expect(failing.seismicTotalVerticalCheck, startsWith('FAIL'));
    expect(failing.seismicTotalVerticalCheck, contains('2404'));
  });

  test('a wall over 1 % of vertical steel is told its ties are required', () {
    final w = design.designWall(
      const design.WallInput(
        id: 'W2',
        t: 200,
        length: 4000,
        height: 3000,
        lf: 3000,
        bracing: 1,
        support: 1,
        rhoPct: 1.2,
        puKn: 200,
        m2Knm: 150,
        m1Knm: 150,
        k: 1,
        seismicWall: true,
        barDiaMm: 20,
        barSpacingMm: 150,
        hBarDiaMm: 12,
        hBarSpacingMm: 200,
      ),
      const design.WallConfig(
        fcu: 35,
        fy: 400,
        fcd: 15,
        dc: 16,
        dcs: 8,
        ka: 0.8,
        cbd: 0.85,
        cover: 25,
      ),
    );
    expect(w.seismicTieCheck, startsWith('REQUIRED'));
    expect(w.seismicTieCheck, contains('8 mm'));
    expect(w.seismicVerticalBarCheck, startsWith('OK'));
    expect(w.seismicHorizontalBarCheck, startsWith('OK'));
  });
}
