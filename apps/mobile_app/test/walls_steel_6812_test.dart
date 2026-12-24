import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// 6-8-3-3 on printed p.6-91, read from the page:
//   6-8-3-3-1(ب) vertical distributed bars not below 10 mm, spacing <= 200 mm
//   6-8-3-3-2(ب) horizontal distributed bars not below 10 mm, spacing <= 200 mm
//   6-8-3-3-2(ج) when the vertical distributed steel is above 1% of the section,
//                a closed hoop of >= 8 mm or a quarter of the vertical bar ties
//                the two meshes across the wall, four points per square metre
//   6-8-3-3-3    central vertical steel at each end: bar >= 12 mm, >= 0.1% of
//                the gross section outside the critical region and >= 0.2% inside
//
// The engine printed 8 mm for the distributed bars, which is below the code's
// minimum and would have gone onto a drawing, and it had no central-steel
// number and no tie condition at all.

void main() {
  List<StepValue> run({double rho = 0.8}) => WallsEngine.run(
    WallInput(
      t: 200,
      hw: 3000,
      lw: 3000,
      lf: 3000,
      braced: true,
      support: Support.multiple,
      n: 1000,
      m: 100,
      rho: rho,
      fcu: 30,
      fy: 240,
    ),
  );

  test('the distributed bar minimum is 10 mm, not 8', () {
    final h = run().firstWhere((s) => s.key == 'horizontal_steel');
    expect(h.value, contains('١٠'));
    expect(h.value, isNot(contains('٨ مم')));
  });

  test('central steel: 0.1% outside and 0.2% inside, per end', () {
    // Gross section 200 x 3000 = 600000 mm2: 600 mm2 and 1200 mm2.
    final c = run().firstWhere((s) => s.key == 'central_steel');
    expect(c.value, contains('٦٠٠'));
    expect(c.value, contains('١٢٠٠'));
    expect(c.value, contains('١٢'));
  });

  test('ties are required only above 1% vertical distributed steel', () {
    // 1% of 600000 is 6000 mm2, which is rho = 1.0% of the section.
    final low = run(rho: 0.8).firstWhere((s) => s.key == 'wall_ties');
    expect(low.value, contains('مش مطلوبة'));
    final high = run(rho: 1.2).firstWhere((s) => s.key == 'wall_ties');
    expect(high.value, contains('مطلوبة'));
    // And the row says the governing diameter is not computed, because the
    // vertical bar diameter is not an input.
    expect(high.value, contains('مش محسوب'));
  });
}
