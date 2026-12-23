// Development length against the code's own table.
//
// Eq [4-66] and Eq [4-67] are the implementation; Table (4-9) on 4-53 is the
// cross-check. At η = 1.0, deformed bars in tension, f_y 400, γ_s 1.15, γ_c 1.5,
// the equation must land on the table's number at every grade the table covers,
// to the rounding the table carries.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/development_length.dart';

void main() {
  test('Eq [4-66] reproduces Table (4-9) at every grade it covers', () {
    for (final (fcu, table) in kTable49DeformedTension) {
      final perPhi = ldFromEquation(
        phiMm: 1,
        fy: 400,
        fcu: fcu,
        alpha: 1.0,
        beta: 0.75,
        eta: 1.0,
      );
      // The table rounds to whole diameters; 8% covers the rounding without
      // hiding a coefficient error, which would be tens of percent.
      expect(
        perPhi,
        closeTo(table, table * 0.08),
        reason:
            'fcu $fcu: equation ${perPhi.toStringAsFixed(1)} vs table $table',
      );
    }
  });

  test('the surface minimums are the clause floors, not the equation', () {
    expect(ldMinimumMm(phiMm: 16, surface: BarSurface.deformed), 640);
    expect(ldMinimumMm(phiMm: 6, surface: BarSurface.deformed), 300);
    expect(ldMinimumMm(phiMm: 16, surface: BarSurface.plainWithRidges), 560);
    expect(ldMinimumMm(phiMm: 10, surface: BarSurface.plainWithRidges), 400);
  });

  test('the minimum governs a small bar and the equation a large one', () {
    final small = developmentLengthMm(
      phiMm: 6,
      fy: 400,
      fcu: 30,
      surface: BarSurface.deformed,
    );
    expect(small, 300, reason: '6 phi develops 48.6 phi = 292, floor is 300');

    final large = developmentLengthMm(
      phiMm: 25,
      fy: 400,
      fcu: 30,
      surface: BarSurface.deformed,
    );
    // The table's 50 phi governs: the equation gives 48.6 phi at this grade,
    // and the table is the code's own tabulation, so it is the floor.
    expect(large, 50 * 25);
  });

  test('eta is 1.30 only for a horizontal tension bar cast over 300 mm', () {
    expect(etaFor(BarPosition.belowThreeHundredMm, tension: true), 1.30);
    expect(etaFor(BarPosition.belowThreeHundredMm, tension: false), 1.00);
    expect(etaFor(BarPosition.other, tension: true), 1.00);
  });

  test('a tension lap is 1.3 L_d only under the clause conditions', () {
    expect(
      tensionLapMm(
        ldMm: 600,
        lessThanTwiceRequired: true,
        moreThanHalfSpliced: false,
      ),
      780,
    );
    expect(
      tensionLapMm(
        ldMm: 600,
        lessThanTwiceRequired: false,
        moreThanHalfSpliced: true,
      ),
      780,
    );
    expect(
      tensionLapMm(
        ldMm: 600,
        lessThanTwiceRequired: false,
        moreThanHalfSpliced: false,
      ),
      600,
    );
  });

  test('spliced bar spacing is the lesser of 150 mm and 20% of the lap', () {
    expect(maxSplicedBarSpacingMm(lapMm: 900), 150);
    expect(maxSplicedBarSpacingMm(lapMm: 600), 120);
  });

  test('no lap splice at all in a member in axial tension', () {
    expect(lapsPermitted(axialTension: true), isFalse);
    expect(lapsPermitted(axialTension: false), isTrue);
  });

  test('a plain bar without a hook is not permitted in tension', () {
    expect(
      () => table49Factor(
        surface: BarSurface.plainWithRidges,
        end: BarEnd.straight,
      ),
      throwsArgumentError,
    );
    expect(
      table49Factor(surface: BarSurface.deformed, end: BarEnd.hook180),
      0.75,
    );
  });
}
