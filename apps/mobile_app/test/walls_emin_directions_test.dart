import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// cl 6-4-3, borrowed from the columns chapter: the minimum eccentricity is 0.05
// of the section dimension **in that direction**, not less than 20 mm. The walls
// chapter's own clause 6-5-3-3 is scoped to walls considered unreinforced, so a
// reinforced shear wall takes the columns clause.
//
// The engine applied only the thickness direction, so the in-plane design
// moment had no floor. For a 200 x 3000 wall the thickness floor is 20 mm and
// the span floor is 150 mm, and the missing one was the larger.

void main() {
  test('200 x 3000: thickness floor 20 mm, span floor 150 mm', () {
    expect(wallMinEccentricity(thicknessMm: 200, wallLengthMm: 3000), (
      20.0,
      150.0,
    ));
  });

  test('a short thick wall takes 20 mm both ways', () {
    expect(wallMinEccentricity(thicknessMm: 300, wallLengthMm: 300), (
      20.0,
      20.0,
    ));
  });

  test(
    'the in-plane design moment uses the span floor, not the thickness one',
    () {
      // P = 1000 kN, M2 = 5 kN.m, not slender: Md = max(M2, P * e_min,span).
      // P * 150 mm = 150 kN.m against P * 20 mm = 20 kN.m: the floor that was
      // missing is the one that governs.
      final rows = WallsEngine.run(
        const WallInput(
          t: 200,
          hw: 3000,
          lw: 3000,
          lf: 3000,
          braced: true,
          support: Support.multiple,
          n: 1000,
          m: 5,
          rho: 0.8,
          fcu: 30,
          fy: 240,
        ),
      );
      final md = rows.firstWhere((s) => s.key == 'md');
      expect(md.value, contains('١٥٠'));
      final emin = rows.firstWhere((s) => s.key == 'emin');
      expect(emin.value, contains('اتجاه البحر'));
      expect(emin.value, contains('اتجاه السمك'));
    },
  );
}
