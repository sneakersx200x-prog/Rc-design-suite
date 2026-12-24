// The three rules printed on 4-52 and 4-53 that the app had to be made to obey.
//
// The page was read as an image (PDF 132 and 133 of the 2025 scan): table (4-7)
// with alpha, table (4-8) with beta, table (4-9) with the multiples of phi, and
// the three footnotes under it. These tests hold the app to what the page says,
// so a later change that quietly drops one of them fails here.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/development_length.dart';

void main() {
  test('table 4-9 as read: 55 phi at f_cu 25, and the equation under it', () {
    // Printed 4-53, the f_y 400/420 deformed column in tension.
    expect(table49MultipleTension(20), 60);
    expect(table49MultipleTension(25), 55);
    expect(table49MultipleTension(30), 50);
    expect(table49MultipleTension(35), 45);
    expect(table49MultipleTension(40), 42);
    expect(table49MultipleTension(45), 40);
    expect(table49MultipleTension(50), 40);

    // The equation on its own at f_cu 25 and phi 12 is 639; the table's 55 phi
    // is 660, so the table is the floor and the app takes 660.
    final eq = ldFromEquation(
      phiMm: 12,
      fy: 400,
      fcu: 25,
      alpha: 1,
      beta: 0.75,
      eta: 1,
    );
    expect(eq, closeTo(639, 1));
    final ld = developmentLengthMm(
      phiMm: 12,
      fy: 400,
      fcu: 25,
      surface: BarSurface.deformed,
    );
    expect(ld, closeTo(660, 1e-9));

    // Footnote ** of the same page: a hooked deformed bar takes 0.75 of it.
    final hooked = developmentLengthMm(
      phiMm: 12,
      fy: 400,
      fcu: 25,
      surface: BarSurface.deformed,
      end: BarEnd.hookU,
    );
    expect(hooked, closeTo(495, 1e-9));
  });

  test('above f_y 500 the table is skipped and the equation stands alone', () {
    // The page says it above the table: for steel with f_y greater than 500 the
    // development length is computed by Eq 4-66, not read off the table. Taking
    // the larger of the two there would be reading a column the page did not
    // tabulate for that steel.
    const fy = 550.0;
    final ld = developmentLengthMm(
      phiMm: 16,
      fy: fy,
      fcu: 30,
      surface: BarSurface.deformed,
    );
    final eq = ldFromEquation(
      phiMm: 16,
      fy: fy,
      fcu: 30,
      alpha: 1,
      beta: 0.75,
      eta: 1,
    );
    final floor = ldMinimumMm(phiMm: 16, surface: BarSurface.deformed);
    expect(ld, closeTo(eq > floor ? eq : floor, 1e-9));
    // And it is not the table's scaled 50 phi x 1.375 = 1100.
    expect(ld, isNot(closeTo(1100, 1)));
  });

  test('a plain bar without a hook is refused, not given a number', () {
    // Footnote *** on printed 4-53, in the page's own words: a plain bar
    // without a hook is not permitted. There is no length to print, so the call
    // refuses instead of returning one.
    expect(
      () => developmentLengthMm(
        phiMm: 12,
        fy: 240,
        fcu: 30,
        surface: BarSurface.plainWithRidges,
      ),
      throwsArgumentError,
    );
    // The same bar with a hook is permitted and gets a number.
    final hooked = developmentLengthMm(
      phiMm: 12,
      fy: 240,
      fcu: 30,
      surface: BarSurface.plainWithRidges,
      end: BarEnd.hookU,
    );
    expect(hooked, greaterThan(0));
  });

  test('the internal bend diameter is 6 phi on a high-grade bar', () {
    // Printed 4-52 under table (4-7): 4 phi at a 240 grade, 6 phi for a high
    // grade from 6 to 25 mm, 8 phi from 25 mm. The stair module drew 4 phi for
    // every bar, which is a bend tighter than the page allows.
    expect(bendDiameterFor(phiMm: 12, fy: 400), 72);
    expect(bendDiameterFor(phiMm: 16, fy: 400), 96);
    expect(bendDiameterFor(phiMm: 25, fy: 400), 200);
    expect(bendDiameterFor(phiMm: 12, fy: 240), 48);
  });
}
