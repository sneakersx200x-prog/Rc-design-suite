import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

// Eq [6-59], printed p.6-70: the short-direction steel of a footing is banded,
// and the central band carries A_sm/A_s = 2/((A/B)+1) = 2B/(A+B) of the total.
//
// The direction of the error matters: steel spread evenly puts B/A of the total
// in a band of width B, and 2/(A+B) is above 1/A whenever A > B - so a uniform
// mesh under-provides in the central band and over-provides at the edges. This
// test pins that direction as well as the numbers.

void main() {
  test('a square footing: the factor is 1 and nothing moves', () {
    final r = footingBandSteel(asTotalMm2: 1200, longMm: 2000, shortMm: 2000);
    expect(r.share, closeTo(1.0, 1e-12));
    expect(r.bandMm2, closeTo(1200, 1e-9));
    expect(r.under, isFalse);
  });

  test('A/B = 2: the band takes two thirds, and uniform is a third short', () {
    final r = footingBandSteel(asTotalMm2: 1200, longMm: 3000, shortMm: 1500);
    expect(r.share, closeTo(2 / 3, 1e-12));
    expect(r.bandMm2, closeTo(800, 1e-9));
    // Uniform over 3000 gives the 1500 band half the steel: 600 mm2.
    expect(r.uniformBandMm2, closeTo(600, 1e-9));
    expect(r.under, isTrue);
    expect(r.bandMm2 / r.uniformBandMm2, closeTo(4 / 3, 1e-12));
  });

  test('an awkward ratio, 1.35', () {
    final r = footingBandSteel(asTotalMm2: 1000, longMm: 1350, shortMm: 1000);
    expect(r.share, closeTo(2 * 1000 / 2350, 1e-12));
    expect(r.under, isTrue);
  });

  test('the two directions are independent', () {
    // A 3000 x 1500 footing: the band across the short side takes two thirds of
    // the short-direction steel; the other direction has its own geometry.
    final b = footingBandSteel(asTotalMm2: 900, longMm: 3000, shortMm: 1500);
    final l = footingBandSteel(asTotalMm2: 900, longMm: 1500, shortMm: 3000);
    expect(b.share, closeTo(2 / 3, 1e-12));
    // Swapping the arguments gives the same factor, because the formula is
    // symmetric in A and B - what differs is which direction the band is in,
    // and that is the caller's to name.
    expect(l.share, closeTo(b.share, 1e-12));
  });

  test('a footing with no steel or no size gives nothing, not a number', () {
    expect(footingBandSteel(asTotalMm2: 0, longMm: 3000, shortMm: 1500).share, 0);
    expect(footingBandSteel(asTotalMm2: 900, longMm: 0, shortMm: 0).bandMm2, 0);
  });
}
