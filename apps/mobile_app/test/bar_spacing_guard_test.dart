// The guard the drawings answer to: a call that says "@ 125" is a ceiling, and
// no drawn spacing may be over it. The wall elevation spreads its bars evenly
// between the two covers, so the spacing it draws is the clear length over one
// less than the count - this test holds that number under the call for the
// lengths and spacings the engine produces, including the ones that do not
// divide.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/wall_pdf.dart';

void main() {
  void check({
    required double length,
    required double cover,
    required double spacing,
  }) {
    final xs = WallPdfReport.wallBarPositions(
      lengthMm: length,
      coverMm: cover,
      spacingMm: spacing,
    );
    expect(xs, isNotEmpty, reason: 'L $length c $cover s $spacing drew no bar');

    // The first bar is a cover off one face and the last a cover off the other.
    expect(xs.first, closeTo(cover, 1e-9));
    expect(xs.last, closeTo(length - cover, 1e-9));

    // No gap is over the spacing the call prints.
    for (var i = 1; i < xs.length; i++) {
      final gap = xs[i] - xs[i - 1];
      expect(
        gap,
        lessThanOrEqualTo(spacing + 1e-9),
        reason:
            'L $length c $cover s $spacing drew a gap of '
            '${gap.toStringAsFixed(2)} mm, over the call',
      );
    }

    // The count is the one that fits at that spacing, not one fewer and not a
    // bar more: ceil(clear / spacing) + 1.
    final clear = length - 2 * cover;
    expect(xs.length, (clear / spacing).ceil() + 1);
  }

  test('a length that does not divide: 2450 clear at 125 is 21 bars', () {
    final xs = WallPdfReport.wallBarPositions(
      lengthMm: 2500,
      coverMm: 25,
      spacingMm: 125,
    );
    expect(xs.length, 21);
    expect(xs[1] - xs[0], closeTo(122.5, 1e-9));
    check(length: 2500, cover: 25, spacing: 125);
  });

  test('2000 at 125 and 25 cover is 17 bars at 121.875', () {
    final xs = WallPdfReport.wallBarPositions(
      lengthMm: 2000,
      coverMm: 25,
      spacingMm: 125,
    );
    expect(xs.length, 17);
    expect(xs[1] - xs[0], closeTo(121.875, 1e-9));
    check(length: 2000, cover: 25, spacing: 125);
  });

  test('a length that divides exactly keeps the call spacing', () {
    // 2500 clear of 50 at 125: 20 spaces, 21 bars, every gap exactly 125.
    final xs = WallPdfReport.wallBarPositions(
      lengthMm: 2550,
      coverMm: 25,
      spacingMm: 125,
    );
    expect(xs.length, 21);
    expect(xs[1] - xs[0], closeTo(125, 1e-9));
    check(length: 2550, cover: 25, spacing: 125);
  });

  test('the engine spacings the demo walls use all pass the guard', () {
    for (final s in [100.0, 125.0, 150.0, 200.0]) {
      for (final l in [2000.0, 2500.0, 3000.0, 3100.0, 4200.0]) {
        check(length: l, cover: 25, spacing: s);
      }
    }
  });
}
