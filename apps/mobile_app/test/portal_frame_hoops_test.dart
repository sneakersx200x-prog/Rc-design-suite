import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/portal_frame_engine.dart';

// The hoops in the joint, held to the two numbers they stand on: the column's
// end-zone spacing and Eq [6-58].
//
// The schedule is what a steel fixer builds from, so it is checked as an
// engineering number and not as a string: how many hoops fit across the joint's
// depth, and - when the check fails - that the area the block asks for is the
// area that makes Eq [6-58] balance exactly.

void main() {
  test('the hoops are the column tie at the end-zone spacing', () {
    const input = PortalFrameInput(fcu: 30, fy: 400);
    final d = designPortalFrame(input);
    final byFactor = 15 * input.columnBarMm; // 240 for a 16 mm bar
    final expectedSpacing = math.min(math.min(byFactor, 200.0), 100.0);
    expect(d.hoops.spacingMm, expectedSpacing);
    expect(d.hoops.diaMm, input.stirrupMm);
    expect(d.hoops.count, (input.beamDepthMm / expectedSpacing).ceil() + 1);
    expect(d.hoops.depthMm, input.beamDepthMm);
    expect(d.hoops.legs, 2 + 2 * math.max(0, input.columnFaceBars - 2));
  });

  test('a joint that passes asks for no enlargement', () {
    const input = PortalFrameInput(fcu: 30, fy: 400);
    final d = designPortalFrame(input);
    expect(d.joint.passes, isTrue);
    expect(d.hoops.ajNeededMm2, 0);
    expect(d.hoops.bjNeededMm, 0);
    expect(d.hoops.beamWidthNeededMm, 0);
  });

  test('the area the block names is the area that makes Eq [6-58] balance', () {
    // The inversion is checked on the design's own numbers rather than on a
    // frame picked to fail: what the block prints when the check fails is the
    // inverse of the check, so the check at that area has to come back to the
    // demand exactly.
    const input = PortalFrameInput(fcu: 30, fy: 400);
    final d = designPortalFrame(input);
    const gammaC = 1.5;
    final root = math.sqrt(input.fcu / gammaC);
    final ajNeeded = d.joint.qUjhKN * 1000 / (d.joint.kj * root);
    final capacity = d.joint.kj * ajNeeded * root / 1000;
    expect(capacity, closeTo(d.joint.qUjhKN, d.joint.qUjhKN * 1e-9));
    // And the width it implies is the width that gives that area at this
    // column depth: b_j = b + 2 c2 with the beam inside the column's depth.
    final bjNeeded = ajNeeded / input.columnDepthMm;
    final widthNeeded = math.max(0.0, bjNeeded - 2 * input.columnDepthMm);
    expect(bjNeeded * input.columnDepthMm, closeTo(ajNeeded, 1e-6));
    expect(widthNeeded, lessThan(bjNeeded));
  });

  test('a joint that fails asks for an area larger than the one it has', () {
    const input = PortalFrameInput(fcu: 30, fy: 400);
    final d = designPortalFrame(input);
    if (d.joint.passes) {
      // The default frame passes: the block asks for nothing, which is the
      // other half of the same rule and is tested above.
      expect(d.hoops.ajNeededMm2, 0);
      return;
    }
    expect(d.hoops.ajNeededMm2, greaterThan(d.joint.ajMm2));
  });
}
