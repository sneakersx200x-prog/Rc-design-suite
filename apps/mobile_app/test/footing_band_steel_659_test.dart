import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

// Eq [6-59], printed p.6-70: the short-direction steel of a footing is banded,
// and the central band carries A_sm/A_s = 2/((A/B')+1) = 2B'/(A+B') of the
// total, where B' is the band's width: the short side of the footing, or the
// column's dimension along the long side plus the thickness, whichever is
// greater.
//
// The direction of the error matters: steel spread evenly puts B/A of the total
// in a band of width B, and 2/(A+B) is above 1/A whenever A > B - so a uniform
// mesh under-provides in the central band and over-provides at the edges. This
// test pins that direction as well as the numbers.

void main() {
  test('a square footing: the factor is 1 and nothing moves', () {
    final r = footingBandSteel(
      asTotalMm2: 1200,
      longMm: 2000,
      bandWidthMm: 2000,
    );
    expect(r.share, closeTo(1.0, 1e-12));
    expect(r.bandMm2, closeTo(1200, 1e-9));
    expect(r.under, isFalse);
  });

  test('A/B = 2: the band takes two thirds, and uniform is a third short', () {
    final r = footingBandSteel(
      asTotalMm2: 1200,
      longMm: 3000,
      bandWidthMm: 1500,
    );
    expect(r.share, closeTo(2 / 3, 1e-12));
    expect(r.bandMm2, closeTo(800, 1e-9));
    // Uniform over 3000 gives the 1500 band half the steel: 600 mm2.
    expect(r.uniformBandMm2, closeTo(600, 1e-9));
    expect(r.under, isTrue);
    expect(r.bandMm2 / r.uniformBandMm2, closeTo(4 / 3, 1e-12));
  });

  test('an awkward ratio, 1.35', () {
    final r = footingBandSteel(
      asTotalMm2: 1000,
      longMm: 1350,
      bandWidthMm: 1000,
    );
    expect(r.share, closeTo(2 * 1000 / 2350, 1e-12));
    expect(r.under, isTrue);
  });

  test('the factor follows the band width, not the footing side', () {
    // A 3000 long side with a 1500 band takes two thirds.
    final b = footingBandSteel(
      asTotalMm2: 900,
      longMm: 3000,
      bandWidthMm: 1500,
    );
    expect(b.share, closeTo(2 / 3, 1e-12));
    // The same long side with a 1000 band takes less: the strip is narrower.
    final narrow = footingBandSteel(
      asTotalMm2: 900,
      longMm: 3000,
      bandWidthMm: 1000,
    );
    expect(narrow.share, closeTo(2 * 1000 / 4000, 1e-12));
    expect(narrow.share, lessThan(b.share));
    // A band wider than the long side is the whole footing.
    final whole = footingBandSteel(
      asTotalMm2: 900,
      longMm: 1500,
      bandWidthMm: 3000,
    );
    expect(whole.share, 1);
  });

  test('a band wider than the short side is the whole footing, not more', () {
    // A 900 x 1800 column with a 700 thick footing: the column's dimension plus
    // the thickness (2500) is wider than the footing's short side (2050), so the
    // clause's band is 2500 and the share is computed from that - not from 2050.
    final r = footingBandSteel(
      asTotalMm2: 3000,
      longMm: 4100,
      bandWidthMm: 2500,
    );
    expect(r.share, closeTo(2 * 2500 / (4100 + 2500), 1e-12));
    // A wider band carries MORE of the steel, not less: it is a bigger strip.
    // Against the short side governing (2050) the share would have been 67%.
    expect(r.share, greaterThan(2 * 2050 / (4100 + 2050)));
    // And a band as wide as the footing takes all of it.
    final whole = footingBandSteel(
      asTotalMm2: 3000,
      longMm: 2000,
      bandWidthMm: 2600,
    );
    expect(whole.share, 1);
    expect(whole.bandMm2, 3000);
    expect(whole.under, isFalse);
  });

  test('a footing with no steel or no size gives nothing, not a number', () {
    expect(
      footingBandSteel(asTotalMm2: 0, longMm: 3000, bandWidthMm: 1500).share,
      0,
    );
    expect(
      footingBandSteel(asTotalMm2: 900, longMm: 0, bandWidthMm: 0).bandMm2,
      0,
    );
  });
}
