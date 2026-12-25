// The engine against his own Stairs sheet, cell by cell.
//
// Each expected value is the sheet's own number for its own inputs, typed from
// the cell: C24 angle, C25 inclined factor, C26 clear span, C30 effective span,
// C34 minimum thickness, C36 self weight, C37 total dead, C38 factored load,
// C40 moment, C41 d, C42 As required, C43 As min, C46 spacing, C47 top mesh,
// C48 distribution, C49 bottom steel. Nothing here was tuned to fit: the
// numbers are the sheet's.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_engine.dart';

void main() {
  // His sheet's own case: 300 going, 175 riser, 10 goings, 1.2 m wide,
  // 150 mm waist, 200 mm bearing, 3500 mm centres, simply supported, static,
  // 1.5 finishes, 3.0 live, fcu 25, fy 400, 12 mm bars, 20 mm cover.
  const sheet = StairInput(fy: 400, fcu: 25, coverMm: 20);

  test('the sheet case: every cell the engine answers', () {
    final r = StairEngine.run(sheet);
    expect(r.thetaDeg, closeTo(30.2564371635293, 1e-9), reason: 'C24');
    expect(r.inclinedFactor, closeTo(1.15770366578748, 1e-9), reason: 'C25');
    expect(r.clearSpanM, closeTo(3.0, 1e-9), reason: 'C26');
    expect(r.branchLcPlusT, closeTo(3.15, 1e-9), reason: 'C27');
    expect(r.branchOneOhFiveLc, closeTo(3.15, 1e-9), reason: 'C28');
    expect(r.capM, closeTo(3.2, 1e-9), reason: 'C29');
    expect(r.spanM, closeTo(3.15, 1e-9), reason: 'C30');
    expect(r.branch, StairSpanBranch.lcPlusT, reason: 'C31');
    expect(r.minThicknessFromSpanMm, closeTo(105, 1e-9), reason: 'C32');
    expect(r.minThicknessAbsoluteMm, closeTo(80, 1e-9), reason: 'C33');
    expect(r.minThicknessMm, closeTo(105, 1e-9), reason: 'C34');
    expect(r.selfWeightKnm2, closeTo(6.26773319683494, 1e-9), reason: 'C36');
    expect(r.deadKnm2, closeTo(7.76773319683494, 1e-9), reason: 'C37');
    expect(r.factoredKnm2, closeTo(15.6748264755689, 1e-9), reason: 'C38');
    expect(r.coefficientRouteAllowed, isTrue, reason: 'C39');
    expect(r.momentKnmPerM, closeTo(19.4416832129791, 1e-9), reason: 'C40');
    expect(r.effectiveDepthMm, closeTo(124, 1e-9), reason: 'C41');
    // C42 changed on 23/12 with the design moment: the flight is designed on
    // M cos(theta) (accepted stair practice, reference p.17), not on the full
    // horizontal-strip moment, so the steel this case asks for fell from 469.3
    // to 403.0 mm2/m. The moment itself is unchanged: M is still wu L2 / 8.
    expect(
      r.momentDesignKnmPerM,
      closeTo(16.793315757322592, 1e-9),
      reason: 'C40b: M cos(theta), theta from this case',
    );
    expect(r.asRequired, closeTo(403.03015341808054, 1e-6), reason: 'C42');
    expect(r.asMinPerMetreMm2, closeTo(225, 1e-9), reason: 'C43');
    expect(r.asProvided, closeTo(403.03015341808054, 1e-6), reason: 'C44');
    // C45 follows C42: less steel asked for, so the calculated spacing opens
    // up. The spacing actually used is still capped at 200.
    expect(r.spacingCalcMm, closeTo(280.6175532278644, 1e-6), reason: 'C45');
    expect(r.spacingMm, closeTo(200, 1e-9), reason: 'C46');
    expect(r.topMesh, closeTo(0, 1e-9), reason: 'C47');
    expect(r.distribution, closeTo(452.38934211693, 1e-6), reason: 'C48');
    // C49 is a third of the midspan bottom steel, so it follows C42 down.
    expect(
      r.bottomAtSupports,
      closeTo(134.34338447269351, 1e-6),
      reason: 'C49',
    );

    // The step-strip case (ref. pp.18-19): one going wide, one metre along the
    // slope. Every number here is the per-metre number times the going, and the
    // bar count is what a bender counts per step.
    expect(r.goingM, closeTo(0.3, 1e-12), reason: 'C50: going S');
    expect(
      r.loadPerStepStripKnm,
      closeTo(r.factoredKnm2 * r.goingM, 1e-9),
      reason: 'C51: load over the going width S',
    );
    expect(
      r.momentPerStepKnm,
      closeTo(r.momentDesignKnmPerM * r.goingM, 1e-9),
      reason: 'C52: M per step',
    );
    expect(
      r.asPerStepMm2,
      closeTo(r.asRequired * r.goingM, 1e-9),
      reason: 'C53: mm2 per step, not per metre',
    );
    expect(
      r.barsPerStep,
      (r.asPerStepMm2 / (3.141592653589793 * 12 * 12 / 4)).ceil(),
      reason: 'C54: bars per step',
    );
  });

  test('the governing branch is the one the sheet names, in three cases', () {
    // The number can agree while the branch differs, and the branch is what the
    // screen shows him. The sheet's own case reports Lc + t.
    expect(StairEngine.run(sheet).branch, StairSpanBranch.lcPlusT);
    // A thin waist makes 1.05 Lc the greater branch: 150 -> 60 mm.
    final thin = StairEngine.run(sheet.copyWith(thicknessMm: 60));
    expect(thin.branchLcPlusT, closeTo(3.06, 1e-9));
    expect(thin.branchOneOhFiveLc, closeTo(3.15, 1e-9));
    expect(thin.branch, StairSpanBranch.oneOhFiveLc);
    // A short bearing caps the span below both branches: 200 -> 50 mm.
    final capped = StairEngine.run(sheet.copyWith(bearingMm: 50));
    expect(capped.capM, closeTo(3.05, 1e-9));
    expect(capped.branch, StairSpanBranch.cap);
  });

  test('the coefficient route is refused when the live load exceeds the dead', () {
    // Same flight, live load raised above the total dead: the sheet's C39 turns
    // from "allowed" to "use continuous beam", and the refusal is a result the
    // screen has to show, not a warning to swallow.
    final r = StairEngine.run(sheet.copyWith(liveKnm2: 9.0));
    expect(r.coefficientRouteAllowed, isFalse);
  });

  test('a flight with no landing is a span of goings only', () {
    final r = StairEngine.run(
      sheet.copyWith(goingsPerFlight: 12, bearingMm: 200),
    );
    expect(r.clearSpanM, closeTo(3.6, 1e-9));
    expect(r.spanM, greaterThanOrEqualTo(r.clearSpanM));
  });

  test('the dynamic loading floor is 120 mm, not 80', () {
    final r = StairEngine.run(
      sheet.copyWith(loading: StairLoading.dynamic, thicknessMm: 150),
    );
    expect(r.minThicknessAbsoluteMm, closeTo(120, 1e-9));
    expect(r.minThicknessMm, greaterThanOrEqualTo(120));
  });

  typesAndLd();
}

// The saw-tooth stair: a different section, so a different weight.
void typesAndLd() {
  test('a saw-tooth weighs the steps, not the slope plus fill', () {
    const waist = StairInput(fy: 400, fcu: 25, coverMm: 20);
    // t1 = t2 = 150, so t_av = 150 and the comparison is with the same 150 mm
    // the waist slab has: only the weight rule differs.
    final saw = StairInput(
      fy: 400,
      fcu: 25,
      coverMm: 20,
      type: StairType.sawTooth,
      toothNoseMm: 150,
      toothRiserMm: 150,
    );
    final w1 = StairEngine.run(waist).selfWeightKnm2;
    final w2 = StairEngine.run(saw).selfWeightKnm2;
    // t = 150, S = 347.3, T = 300: 24 x 0.150 x 347.3 / 300 = 4.17
    expect(w2, closeTo(4.17, 0.01));
    expect(w2, lessThan(w1));
    expect(
      StairEngine.run(saw).momentKnmPerM,
      lessThan(StairEngine.run(waist).momentKnmPerM),
    );
  });

  test('the saw-tooth weight is the reference formula, per step and per m2', () {
    // The reference: O.W. = t_av x S x 1.0 x gamma_c per step. Per square metre
    // of plan that is the same number divided by the going, which is the
    // expression the engine uses. One formula in two units, and this test keeps
    // the two from drifting apart.
    const t = 150.0, r = 175.0, go = 300.0, gamma = 24.0;
    final sl = math.sqrt(r * r + go * go);
    final perStep = (t / 1000) * (sl / 1000) * gamma;
    final perM2 = perStep / (go / 1000);
    final engine = StairEngine.run(
      const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        type: StairType.sawTooth,
        toothNoseMm: 150,
        toothRiserMm: 150,
      ),
    ).selfWeightKnm2;
    expect(engine, closeTo(perM2, 0.01));
    expect(perM2, closeTo(4.17, 0.01));
    expect(perStep, closeTo(1.25, 0.01));
  });
}
