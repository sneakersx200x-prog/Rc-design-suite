import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// The critical-region definition in the seismic chapter, printed p.6-78 with
// figure 6-5: the length is not less than the greater of one sixth of the
// wall's total height and the wall's length, and may not exceed twice the
// wall's length.
//
// The engine applied the first half and not the cap. The cap is conservative
// either way - a longer critical region is more confinement steel - but the
// engine's own row printed the cap and the code did not apply it, which is the
// defect this test pins.

void main() {
  test('the cap binds on a long thin wall: 30000 x 1000 gives 2000', () {
    final r = criticalRegionLength(totalHeightMm: 30000, wallLengthMm: 1000);
    // h/6 = 5000, lw = 1000 -> greater is 5000, cap is 2000.
    expect(r.lengthMm, 2000);
    expect(r.capped, isTrue);
    expect(r.governedBy, contains('سقف'));
  });

  test('the height governs when it is between the length and the cap', () {
    final r = criticalRegionLength(totalHeightMm: 6000, wallLengthMm: 2000);
    // h/6 = 1000, lw = 2000 -> greater is 2000, cap is 4000.
    expect(r.lengthMm, 2000);
    expect(r.capped, isFalse);
    expect(r.governedBy, contains('طول الحائط'));
  });

  test('the height governs on a tall wall', () {
    final r = criticalRegionLength(totalHeightMm: 24000, wallLengthMm: 2000);
    // h/6 = 4000, lw = 2000 -> greater is 4000, cap is 4000.
    expect(r.lengthMm, 4000);
    expect(r.capped, isFalse);
    expect(r.governedBy, contains('سُدس'));
  });

  test('a wall exactly at the cap is not reported as capped', () {
    // h/6 = 4000 and cap = 4000: the two are equal, so nothing was cut.
    final r = criticalRegionLength(totalHeightMm: 24000, wallLengthMm: 2000);
    expect(r.capped, isFalse);
    expect(r.lengthMm, 2 * 2000);
  });

  test('the row prints which limit governed', () {
    final rows = WallsEngine.run(
      const WallInput(
        t: 1000,
        hw: 30000,
        lw: 1000,
        lf: 3000,
        braced: true,
        support: Support.multiple,
        n: 500,
        m: 100,
        rho: 0.8,
        fcu: 30,
        fy: 240,
        seismicWall: true,
      ),
    );
    final row = rows.firstWhere((s) => s.key == 'seismic');
    expect(row.value, contains('المنطقة الحرجة'));
    expect(row.value, contains('٢٠٠٠'));
    expect(row.value, contains('السقف'));
  });
}
