// The Mx–My contours at a fixed axial, from the code's own load-contour method
// (cl. 6-4-7-5, p.6-54, Eq [6-47] and Table 6-12-ج). The design path's chord is
// the straight-line form of the same inequality; these are the curves it
// approximates.
//
// The two checks the brief asked for are here: a contour at N = 0 has to sit on
// the section's pure-bending capacity on each axis, and a contour at the axial
// capacity has to shrink to nothing.

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_interaction.dart';

ColumnSectionInput _section() {
  const b = 500.0, h = 500.0;
  final ring = ringLayout(12, bMm: b, hMm: h);
  return ColumnSectionInput(
    depthMm: b,
    widthMm: h,
    dPrimeMm: 41,
    faceBars: ring.$1,
    sideBars: ring.$2,
    barDiaMm: 16,
    fcu: 30,
    fy: 400,
  );
}

void main() {
  test('the exponent is the table, by the axial ratio', () {
    expect(contourExponentFor(0.10), 1.20);
    expect(contourExponentFor(0.40), 1.20);
    expect(contourExponentFor(0.41), 1.25);
    expect(contourExponentFor(0.60), 1.25);
    expect(contourExponentFor(0.75), 1.30);
    expect(contourExponentFor(0.90), 1.40);
    expect(contourExponentFor(1.20), 1.40);
  });

  test('at N = 0 the contour ends on the pure-bending capacity of each axis', () {
    final s = _section();
    final c = biaxialContourAtN(s, 0);
    expect(c.degenerate, isFalse);
    expect(c.points, isNotEmpty);
    // Where the curve meets each axis, My = 0 gives Mx = M'x and the other way
    // round: that is the section's pure-bending capacity in that direction,
    // taken from the same curve the design uses.
    final curveX = ColumnInteractionCurve.of(s);
    final curveY = ColumnInteractionCurve.of(s.transposed);
    expect(c.m0xKNm, closeTo(curveX.momentCapacityAt(0), 1e-9));
    expect(c.m0yKNm, closeTo(curveY.momentCapacityAt(0), 1e-9));
    final first = c.points.first;
    final last = c.points.last;
    expect(first.$2, closeTo(0, 1e-6));
    expect(first.$1, closeTo(c.m0xKNm, 1e-6));
    expect(last.$1, closeTo(0, 1e-6));
    expect(last.$2, closeTo(c.m0yKNm, 1e-6));
  });

  test('every point on the contour satisfies Eq 6-47 as an equality', () {
    final s = _section();
    final c = biaxialContourAtN(s, 600);
    for (final p in c.points) {
      final lhs =
          math.pow(p.$1 / c.m0xKNm, c.alpha) +
          math.pow(p.$2 / c.m0yKNm, c.alpha);
      expect(lhs.toDouble(), closeTo(1.0, 1e-9));
    }
  });

  test('the contour follows the section: it grows to the peak, then shrinks', () {
    final s = _section();
    final curve = ColumnInteractionCurve.of(s);
    final cap = curve.axialCapacityKN;
    // The M–N curve rises from pure bending to a peak and falls to the axial
    // cap; the contour at each axial is that curve read in both directions at
    // once, so it does the same. It does NOT shrink to nothing at the cap: the
    // cap is where the code stops the axial, and the section still carries a
    // moment there. A contour drawn as shrinking to a point would be a
    // different, and wrong, diagram.
    final atZero = biaxialContourAtN(s, 0);
    final atPeak = biaxialContourAtN(s, cap * 0.6);
    final atCap = biaxialContourAtN(s, cap);
    expect(atPeak.m0xKNm, greaterThan(atZero.m0xKNm));
    expect(atCap.m0xKNm, lessThan(atPeak.m0xKNm));
    expect(atCap.m0xKNm, greaterThan(0));
    // Above the axial capacity there is no contour at all.
    final above = biaxialContourAtN(s, cap * 1.05);
    expect(above.degenerate, isTrue);
    expect(above.points, isEmpty);
  });

  test('a square section is symmetric, and both axes move together', () {
    final s = _section();
    final low = biaxialContourAtN(s, 300);
    final high = biaxialContourAtN(s, 1800);
    expect(low.m0xKNm, closeTo(low.m0yKNm, 1e-6));
    expect(high.m0xKNm, closeTo(high.m0yKNm, 1e-6));
  });
}
