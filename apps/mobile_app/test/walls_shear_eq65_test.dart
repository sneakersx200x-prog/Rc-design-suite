import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// Eq 6-65, printed p.6-92: q_umax = 0.9 αc √(fcu/γc) + μst fy/γs, capped at
// 0.55 √(fcu/γc). The cap is the plain concrete number and carries no αc. A
// version that multiplied the cap by αc would hand every squat wall a
// resistance above the clause's ceiling: the unsafe direction, and the one
// this test exists to catch.

WallInput wall({double rho = 0.8, double fcu = 30, double fy = 240}) =>
    WallInput(
      t: 200,
      hw: 3000,
      lw: 4000,
      lf: 3000,
      braced: true,
      support: Support.multiple,
      n: 1500,
      m: 150,
      rho: rho,
      fcu: fcu,
      fy: fy,
    );

void main() {
  const gamC = 1.5;
  const gamS = 1.15;

  test('the cap is 0.55 √(fcu/γc) and nothing else', () {
    final r = WallsEngine.shear65(wall(), 1.0);
    final expected = 0.55 * math.sqrt(30 / gamC);
    expect(r.cap, closeTo(expected, 1e-12));
    // Not multiplied by αc: the same cap at an aspect where αc is at its floor.
    final tall = WallsEngine.shear65(wall(), 2.5);
    expect(tall.cap, closeTo(expected, 1e-12));
  });

  test('a large αc does not lift the cap', () {
    // αc is at its largest at hw/lw ≤ 1.5, and the concrete term alone is
    // 0.9 × 0.18 = 0.162 √, well under the 0.55 cap. The steel term is what
    // reaches it: at ρ = 4% the first term is far above the ceiling.
    final r = WallsEngine.shear65(wall(rho: 4.0), 1.0);
    expect(r.alphaC, 0.18);
    expect(r.capped, isTrue);
    expect(r.qMax, closeTo(r.cap, 1e-12));
    expect(r.qMax, lessThan(r.firstTerm));
  });

  test('under the ceiling the first term is the answer', () {
    final r = WallsEngine.shear65(wall(rho: 0.8), 1.0);
    final expected = 0.9 * 0.18 * math.sqrt(30 / gamC) + 0.8 / 100 * 240 / gamS;
    expect(r.capped, isFalse);
    expect(r.qMax, closeTo(expected, 1e-12));
  });

  test('αc falls with the aspect and the answer is the lesser of the two', () {
    final r1 = WallsEngine.shear65(wall(), 1.5);
    final r2 = WallsEngine.shear65(wall(), 2.0);
    final r3 = WallsEngine.shear65(wall(), 3.0);
    expect(r1.alphaC, 0.18);
    expect(r2.alphaC, closeTo(0.133, 1e-12));
    expect(r3.alphaC, closeTo(0.133, 1e-12));
    for (final r in [r1, r2, r3]) {
      expect(r.qMax, math.min(r.firstTerm, r.cap));
    }
  });
}
