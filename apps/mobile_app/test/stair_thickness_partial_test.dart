// A check that could not be made is not a check that failed.
//
// The thickness check used to read `minThicknessMm <= 0 || true`, which is true
// for every stair ever computed. It now reads the minimum against the waist, and
// it has a third answer for the case where the minimum was never worked out: a
// minimum of zero read as a minimum would fail every stair with
// 't = 150 < 0 mm required' - a verdict about a number nobody computed.
//
// No stair the engine can design today reaches that state, so the case is built
// here by taking the engine's own result and removing the minimum from it. The
// point of the test is that the words change when the number is missing.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/stair_engine.dart';

/// The engine's own result with the minimum thickness taken out, which is the
/// one field a copy has to change: every other number stands as the engine
/// computed it.
StairResult _withoutMinimum(StairResult r) => StairResult(
  thetaDeg: r.thetaDeg,
  inclinedFactor: r.inclinedFactor,
  clearSpanM: r.clearSpanM,
  branchLcPlusT: r.branchLcPlusT,
  branchOneOhFiveLc: r.branchOneOhFiveLc,
  capM: r.capM,
  spanM: r.spanM,
  branch: r.branch,
  restraint: r.restraint,
  minThicknessFromSpanMm: r.minThicknessFromSpanMm,
  minThicknessAbsoluteMm: r.minThicknessAbsoluteMm,
  minThicknessMm: 0,
  thicknessMm: r.thicknessMm,
  designThicknessMm: r.designThicknessMm,
  selfWeightPerStepKnm: r.selfWeightPerStepKnm,
  selfWeightKnm2: r.selfWeightKnm2,
  deadKnm2: r.deadKnm2,
  factoredKnm2: r.factoredKnm2,
  coefficientRouteAllowed: r.coefficientRouteAllowed,
  momentKnmPerM: r.momentKnmPerM,
  momentDesignKnmPerM: r.momentDesignKnmPerM,
  effectiveDepthMm: r.effectiveDepthMm,
  asRequired: r.asRequired,
  asMinPerMetreMm2: r.asMinPerMetreMm2,
  asProvided: r.asProvided,
  spacingCalcMm: r.spacingCalcMm,
  spacingMm: r.spacingMm,
  topMesh: r.topMesh,
  distribution: r.distribution,
  goingM: r.goingM,
  loadPerStepStripKnm: r.loadPerStepStripKnm,
  momentPerStepKnm: r.momentPerStepKnm,
  asPerStepMm2: r.asPerStepMm2,
  barsPerStep: r.barsPerStep,
  bottomAtSupports: r.bottomAtSupports,
);

void main() {
  const input = StairInput(fy: 420, fcu: 30, coverMm: 25);

  test('a computed minimum gives PASS or FAIL, and prints both numbers', () {
    final r = StairEngine.run(input);
    expect(r.thicknessComputed, isTrue);
    expect(r.thicknessState, anyOf('PASS', 'FAIL'));
    final verdict = r.thicknessVerdict;
    expect(verdict, startsWith(r.thicknessState));
    // The number judged and the number it was judged against are both in the
    // sentence: a verdict with no numbers beside it is a pass on trust.
    expect(verdict, contains('t = ${r.designThicknessMm.toStringAsFixed(0)}'));
    expect(verdict, contains(r.minThicknessMm.toStringAsFixed(0)));
  });

  test('an uncomputed minimum is PARTIAL, and says what is missing', () {
    final r = _withoutMinimum(StairEngine.run(input));
    expect(r.thicknessComputed, isFalse);
    expect(r.thicknessState, 'PARTIAL');
    // Not a FAIL: the waist is not too thin, the check was never made.
    expect(r.thicknessPasses, isFalse);
    final verdict = r.thicknessVerdict;
    expect(verdict, startsWith('PARTIAL'));
    expect(verdict, contains('not computed'));
    // And it does not print a zero as the requirement, which is the failure
    // this state exists to stop.
    expect(verdict, isNot(contains('< 0 mm')));
  });
}
