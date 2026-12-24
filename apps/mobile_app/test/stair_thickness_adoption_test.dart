// Whose number the waist is, and whether the check is allowed to say yes.
//
// Two modes, and the difference has to be visible:
//   auto   - the app sizes the waist, so it replaces a short one with the
//            minimum. That is the mode's job, and it is not silent: the flight
//            carries the number that was replaced.
//   manual - his number stands. A waist under the minimum comes back failing,
//            from the engine, with the number it needs. Nothing is quietly
//            raised to make a failing stair look designed.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

StairDetail _detail({
  required StairThicknessMode mode,
  required double thicknessMm,
}) => StairDetailer.detail(
  spaceInput: const StairSpaceInput(),
  base: StairInput(
    fy: 400,
    fcu: 25,
    coverMm: 20,
    thicknessMm: thicknessMm,
    thicknessMode: mode,
  ),
  space: StairSpaceSolver.solve(const StairSpaceInput()),
);

StairFlight _worst(StairDetail d) => d.flights.firstWhere((f) => f.isWorst);

void main() {
  test('manual: a thin waist keeps his number and fails the check', () {
    final f = _worst(_detail(mode: StairThicknessMode.manual, thicknessMm: 60));
    expect(f.thicknessMm, 60);
    expect(f.thicknessRaisedFromMm, isNull);
    expect(f.design.thicknessMm, 60);
    expect(f.design.minThicknessMm, greaterThan(60));
    expect(f.design.thicknessPasses, isFalse);
    expect(f.design.thicknessVerdict, startsWith('FAIL'));
    expect(
      f.design.thicknessVerdict,
      contains(f.design.minThicknessMm.toStringAsFixed(0)),
    );
  });

  test(
    'auto: the minimum replaces a short waist, and says what it replaced',
    () {
      final f = _worst(_detail(mode: StairThicknessMode.auto, thicknessMm: 60));
      expect(f.thicknessMm, greaterThan(60));
      expect(f.thicknessMm, f.design.minThicknessMm.ceilToDouble());
      expect(f.thicknessRaisedFromMm, 60);
      expect(f.design.thicknessPasses, isTrue);
      expect(f.design.thicknessVerdict, startsWith('PASS'));
    },
  );

  test('auto leaves a waist that is already deep enough alone', () {
    final f = _worst(_detail(mode: StairThicknessMode.auto, thicknessMm: 200));
    expect(f.thicknessMm, 200);
    expect(f.thicknessRaisedFromMm, isNull);
    expect(f.design.thicknessPasses, isTrue);
  });
}
