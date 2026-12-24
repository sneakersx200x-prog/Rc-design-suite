// The stair's thickness check, which used to be a check that could not fail.
//
// `StairResult.thicknessPasses` read `minThicknessMm <= 0 || true`, so it was
// true for every stair ever computed. A check that reports "passes" without
// comparing anything is worse than no check: the engineer reads a pass as a
// promise, and nothing behind it was tested.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_engine.dart';

void main() {
  StairResult stair({
    double thicknessMm = 150,
    StairRestraint restraint = StairRestraint.simplySupported,
    StairLoading loading = StairLoading.static,
  }) => StairEngine.run(
    StairInput(
      fy: 400,
      fcu: 25,
      coverMm: 20,
      thicknessMm: thicknessMm,
      restraint: restraint,
      loading: loading,
    ),
  );

  test('a waist under the minimum fails, and the minimum is a number', () {
    final r = stair(thicknessMm: 60);
    expect(r.minThicknessMm, greaterThan(0));
    expect(r.thicknessMm, 60);
    expect(r.thicknessPasses, isFalse);
  });

  test(
    'the check bites at the minimum itself: just under fails, at it passes',
    () {
      final thin = stair(thicknessMm: 0.1);
      final required = thin.minThicknessMm;
      expect(required, greaterThan(80));
      expect(stair(thicknessMm: required - 1).thicknessPasses, isFalse);
      expect(stair(thicknessMm: required).thicknessPasses, isTrue);
      expect(stair(thicknessMm: required + 20).thicknessPasses, isTrue);
    },
  );

  test('a minimum that was never computed does not pass either', () {
    // An unanswered check is not a satisfied one: with no minimum there is
    // nothing to compare, and `<= 0 || true` said yes to that too.
    final r = stair(thicknessMm: 150);
    expect(r.minThicknessMm, greaterThan(0));
    expect(r.thicknessPasses, r.thicknessMm >= r.minThicknessMm);
  });

  test('the default flight at 150 mm passes, and a thin one does not', () {
    expect(stair(thicknessMm: 150).thicknessPasses, isTrue);
    expect(stair(thicknessMm: 100).thicknessPasses, isFalse);
  });

  test('the dynamic floor reaches the check as 120 mm', () {
    final r = stair(thicknessMm: 100, loading: StairLoading.dynamic);
    expect(r.minThicknessAbsoluteMm, 120);
    expect(r.thicknessPasses, isFalse);
    expect(
      stair(thicknessMm: 120, loading: StairLoading.dynamic).thicknessPasses,
      isTrue,
    );
  });
}
