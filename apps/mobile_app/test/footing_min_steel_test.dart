// cl. 6-7-1, p.6-69: minimum reinforcement of footings divides on the steel
// type and on f_cu, and not on f_y.
//
// Mild steel: 0.25% of the gross concrete area. High-strength (ribbed) steel:
// 0.15% at f_cu <= 30 rising linearly to 0.18% at f_cu >= 40. In both cases
// not less than 5 bars of 12 mm per metre.
//
// The engine used to carry a first term, max(0.0025 * 240 / f_y, 0.0015), which
// is in no clause: 0.0025 * 240 is the mild-steel percentage times the
// mild-steel yield, and dividing it by f_y reproduces the clause only at f_y 240
// and f_y 400. Between those it asked more steel than the clause, and it hid
// the f_cu ramp. The tests below are the clause's own percentages.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

void main() {
  /// The minimum percentage the engine asks, over the thickness it adopted.
  // A footing is sized on the soil report's capacity, so a project without one has no footings.
  double asMinPercent({required double fy, required double fcu}) {
    final d = hisFootings(
      FootingsConfig(
        qAllow: sampleFootingsConfig.qAllow,
        foundingDepth: 1.5,
        fy: fy,
        fcu: fcu,
        serviceRatio: sampleFootingsConfig.serviceRatio,
      ),
    );
    final r = d.results.first;
    return r.asMinTotalMm2 / (r.thicknessMm * 1000) * 100;
  }

  test('high-strength steel at f_cu 30 asks 0.15%', () {
    expect(asMinPercent(fy: 400, fcu: 30), closeTo(0.15, 1e-9));
  });

  test('high-strength steel at f_cu 40 asks 0.18%, not 0.15%', () {
    expect(asMinPercent(fy: 400, fcu: 40), closeTo(0.18, 1e-9));
  });

  test('high-strength steel ramps linearly between f_cu 30 and 40', () {
    expect(asMinPercent(fy: 400, fcu: 35), closeTo(0.165, 1e-9));
  });

  test('mild steel asks 0.25% whatever f_cu is', () {
    expect(asMinPercent(fy: 240, fcu: 25), closeTo(0.25, 1e-9));
    expect(asMinPercent(fy: 240, fcu: 40), closeTo(0.25, 1e-9));
  });

  test('f_y 300 no longer asks the removed 0.200%', () {
    // The removed term gave 0.200% here, a third more than the clause's 0.150%,
    // from a formula that is in no clause. What governs now is the workbook's
    // slab floor (slabK 0.6 on the effective depth), which still asks 0.179%:
    // more than the clause, and from a slab formula rather than a footing one.
    // That one is left in place and named, not removed on this evidence.
    final pct = asMinPercent(fy: 300, fcu: 30);
    expect(pct, lessThan(0.2));
    // The exact percentage is the slab floor divided by the section, so it
    // moves with the thickness: it was 0.1793 on the 714 mm footing the
    // anchorage used to produce, and it is 0.1704 on the clause's thinner one.
    // What the test is for is that the removed 0.200% term is gone and that
    // something between the clause's 0.150% and the removed term still
    // governs, so the band is the assertion and the two numbers are named.
    expect(pct, greaterThan(0.15));
    expect(pct, lessThan(0.2));
  });

  test('the five-bar floor holds where the percentage is small', () {
    // 565 mm2/m is 5 bars of 12 mm. On a 400 mm footing 0.10% would be
    // 400 mm2, so the bar floor is what a thin footing gets.
    final d = hisFootings(
      FootingsConfig(
        qAllow: sampleFootingsConfig.qAllow,
        foundingDepth: 1.5,
        fy: 400,
        fcu: 30,
        serviceRatio: sampleFootingsConfig.serviceRatio,
      ),
    );
    for (final r in d.results) {
      expect(r.asMinTotalMm2, greaterThanOrEqualTo(5 * 3.141592653589793 * 36));
    }
  });
}
