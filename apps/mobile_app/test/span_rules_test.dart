// The two effective-span rules point opposite ways, and the app holds both.
//
// 6-3-1-2 p.6-34 (beams): the span is the *least* of centre-to-centre,
// clear + depth, and 1.05 x clear.
// 6-2-1-1-1 p.6-3 (slabs and stairs): the span is the *greatest* of
// clear + thickness and 1.05 x clear, capped at centre-to-centre.
//
// One geometry, both modules, and the answer has to differ in the direction the
// clauses say. A module given the other's rule returns the other's number, so
// this test fails on that mistake rather than on a reading of the code.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_span.dart';
import 'package:astruct/stair_engine.dart';

void main() {
  // One geometry for both: 3.00 m clear, 200 mm deep, 300 mm to the centres.
  const clearMm = 3000.0;
  const depthMm = 200.0;
  const bearingMm = 300.0;
  const centreToCentreMm = clearMm + bearingMm; // 3300

  test('a beam takes the least measure and a slab the greatest', () {
    final beam = beamEffectiveSpanMm(
      support: BeamSupport.simple,
      centreToCentreMm: centreToCentreMm,
      clearMm: clearMm,
      depthMm: depthMm,
    );

    final stair = StairEngine.run(
      const StairInput(
        goingMm: 300,
        riserMm: 175,
        goingsPerFlight: 10, // 10 x 300 = 3.00 m clear
        thicknessMm: depthMm,
        bearingMm: bearingMm,
        coverMm: 20,
        fcu: 30,
        fy: 400,
      ),
    );

    // The three measures, spelled out so the numbers below are checked against
    // the clause rather than against the implementation.
    expect(centreToCentreMm, 3300);
    expect(clearMm + depthMm, 3200);
    expect(1.05 * clearMm, closeTo(3150, 1e-9));

    // Beam: 1.05 x clear wins because it is the least.
    expect(beam, closeTo(3150, 1e-6));
    // Slab: clear + thickness wins because it is the greatest, under the cap.
    expect(stair.spanM * 1000, closeTo(3200, 1e-6));

    // The reversal itself, in one line: the slab's span is longer, and each
    // equals a different branch.
    expect(stair.spanM * 1000, greaterThan(beam));
    expect(beam, closeTo(1.05 * clearMm, 1e-6));
    expect(stair.spanM * 1000, closeTo(clearMm + depthMm, 1e-6));

    // And the mistake this guards: handing either module the other's rule
    // returns the other's number, which the two expectations above reject.
    expect(beam, isNot(closeTo(clearMm + depthMm, 1e-6)));
    expect(stair.spanM * 1000, isNot(closeTo(1.05 * clearMm, 1e-6)));
  });

  test('the slab span stops at centre-to-centre when clear + thickness runs past it',
      () {
    // 3.00 m clear, a 500 mm waist: clear + thickness = 3500, past the 3300 cap.
    final stair = StairEngine.run(
      const StairInput(
        goingMm: 300,
        riserMm: 175,
        goingsPerFlight: 10,
        thicknessMm: 500,
        bearingMm: bearingMm,
        coverMm: 20,
        fcu: 30,
        fy: 400,
      ),
    );
    expect(stair.spanM * 1000, closeTo(centreToCentreMm, 1e-6));
    // The cap is the slab's ceiling; the beam has no such ceiling and would
    // still take the smaller of its three measures.
    final beam = beamEffectiveSpanMm(
      support: BeamSupport.simple,
      centreToCentreMm: centreToCentreMm,
      clearMm: clearMm,
      depthMm: 500,
    );
    expect(beam, closeTo(3150, 1e-6));
    expect(beam, lessThan(stair.spanM * 1000));
  });
}
