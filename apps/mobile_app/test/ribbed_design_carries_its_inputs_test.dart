import 'package:astruct/ribbed_slab.dart';
import 'package:flutter_test/flutter_test.dart';

// A design result carries the inputs its consumers need.
//
// The schedule counts ribs across a span and measures every bar against one, so
// it reads the spans from the design that produced the steel. If it reached
// anywhere else - the screen, the model, a global - the schedule and the design
// could disagree, and a schedule that disagrees with the design it came from is
// the defect the rest of this work removed.

void main() {
  test('the ribbed design carries its spans, its bar and its cover', () {
    final d = ribbedPanelDesign(
      dimensions: const RibbedDimensions(
        kind: RibbedKind.ribbed,
        ribSpacingMm: 500,
        ribWidthMm: 120,
        toppingMm: 70,
        depthMm: 300,
      ),
      shortSpanM: 5,
      longSpanM: 7,
      wuKnm2: 12,
      liveLoadKnm2: 3,
      flangeComplete: true,
      toppingMm: 70,
      coverMm: 25,
      barMm: 12,
      fcu: 30,
      fy: 400,
      oneWay: false,
    );
    expect(d.shortSpanM, 5);
    expect(d.longSpanM, 7);
    expect(d.barMm, 12);
    expect(d.coverMm, 25);
    // And the steel the schedule will count came from those same numbers.
    expect(d.rib, isNotNull);
  });
}
