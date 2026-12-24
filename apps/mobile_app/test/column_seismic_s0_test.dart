// cl 6-8-2-2-3, printed p.6-84 (PDF 275): the confinement spacing of a column
// in a frame of limited ductility. The clause is read here in its own numbers,
// because the card can only print what this returns and a printed number is
// not a check.
//
// The clause: s0 is the smallest of eight times the smallest longitudinal bar
// at f_y 420, six times it at f_y 500, 24 times the stirrup diameter, half the
// least section dimension, and 150 mm. The first stirrup sits at s0/2 from the
// beam face, the rest of the height takes 2 s0 capped at 200 mm, and the
// critical region reaches the largest of a sixth of the clear height, the
// largest section dimension, and 500 mm (cl 6-8-2, p.6-80).

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/column_engine.dart';

void main() {
  test('s0 on a 250 x 600 column, 4 phi 16 and an 8 mm stirrup at f_y 420', () {
    // Eight times 16 is 128; 24 times 8 is 192; half of 250 is 125; the cap is
    // 150. The least is 125, and it is the section's own half-width that
    // governs, not a bar rule. A by-hand number, written here so the engine is
    // held to it rather than the other way round.
    final r = seismicConfinementSpacing(
      smallestBarMm: 16,
      stirrupDiaMm: 8,
      leastSideMm: 250,
      fy: 420,
    );
    expect(r.s0Mm, 125);
    expect(r.governedBy, 'نصف أصغر بُعد');
    // The rest of the storey: 2 s0 = 250, capped at 200.
    expect(confinementSpacingElsewhere(r.s0Mm), 200);
    // The first stirrup: s0/2 from the beam face.
    expect(r.s0Mm / 2, 62.5);
    // The critical region at each end: a sixth of the clear height 3000 is
    // 500, the largest section dimension is 600, and the floor is 500. The
    // largest of the three is 600.
    expect(confinementRegionMm(clearHeightMm: 3000, bMm: 250, hMm: 600), 600);
    // A short column: a sixth of 1200 is 200, the section gives 600, and the
    // floor of 500 keeps the region at 600 rather than 200.
    expect(confinementRegionMm(clearHeightMm: 1200, bMm: 250, hMm: 600), 600);
  });

  test('the bar rule is eight at f_y 420 and six at f_y 500', () {
    // On a wide column the section does not govern and the bar rule does:
    // eight times 20 is 160, 24 times 10 is 240, half of 900 is 450, and the
    // 150 cap is what remains - so widen the section and shorten the cap by
    // taking a smaller bar. Eight times 12 is 96.
    final mild = seismicConfinementSpacing(
      smallestBarMm: 12,
      stirrupDiaMm: 10,
      leastSideMm: 900,
      fy: 420,
    );
    expect(mild.s0Mm, 96);
    expect(mild.governedBy, '8 d_b');
    // At 500 the same bars give six times 12 = 72, which is less than 96: the
    // clause's tighter rule for the higher grade, not a wider one.
    final high = seismicConfinementSpacing(
      smallestBarMm: 12,
      stirrupDiaMm: 10,
      leastSideMm: 900,
      fy: 500,
    );
    expect(high.s0Mm, 72);
    expect(high.governedBy, '6 d_b');
  });
}
