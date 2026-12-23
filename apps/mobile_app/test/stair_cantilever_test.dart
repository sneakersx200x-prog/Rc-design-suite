// A cantilever flight: the engine designs it, the detailing refuses it.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

void main() {
  test('a cantilever is designed on Lc/10 and w L^2/2', () {
    final r = StairEngine.run(
      const StairInput(restraint: StairRestraint.cantilever),
    );
    // ts = Lc / 10 (reference p.27, S2 Cantilever), and the moment a cantilever
    // carries sits at its support: w L^2 / 2, not w L^2 / 8.
    expect(
      r.minThicknessFromSpanMm,
      closeTo(r.clearSpanM * 1000 / 10, 1e-9),
      reason: 'C60: ts = Lc / 10',
    );
    expect(
      r.momentKnmPerM,
      closeTo(r.factoredKnm2 * r.spanM * r.spanM / 2, 1e-9),
      reason: 'C61: w L^2 / 2 at the support',
    );
    final oneWay = StairEngine.run(const StairInput());
    expect(
      r.momentKnmPerM,
      greaterThan(oneWay.momentKnmPerM * 3),
      reason: 'a cantilever of the same span is not a simply supported slab',
    );
  });

  test('no bottom-steel drawing is produced for a cantilever', () {
    const room = StairSpaceInput();
    expect(
      () => StairDetailer.detail(
        spaceInput: room,
        base: const StairInput(restraint: StairRestraint.cantilever),
        space: StairSpaceSolver.solve(room),
      ),
      throwsA(isA<StairDetailUnsupported>()),
      reason: 'the main steel of a cantilever is over the support',
    );
  });
}
