import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// cl 6-8-3-2, printed p.6-79 with figure 6-42: in the critical region the
// thickness may not be below one tenth of the clear storey height. The
// workbook states the same rule and computes it (Inputs!B496 = hu/10, 280 mm
// for hu = 2800), so the number is not only a page reading.
//
// cl 6-5-2-1-2-ج is a different number for a different job: 0.04 of the lesser
// of the effective height and the wall length, never below 120 mm, and it is a
// gate on the simplified method, not a floor on the dimension. cl 6-8-1 nests
// them, so a seismic wall satisfies both and the larger governs.
//
// The two rows below are the ones the finding was measured on: the engine's
// gate passes walls that the floor refuses, by 2.5 and by 5.

void main() {
  test('clear height 3000, length 1000: gate 120, floor 300, 2.5x', () {
    final r = wallThickness(
      tMm: 120,
      clearStoreyHeightMm: 3000,
      effectiveHeightMm: 3000,
      lengthMm: 1000,
      seismic: true,
    );
    // 0.04 × min(3000, 1000) = 40, floored at 120.
    expect(r.gateMm, 120);
    // 0.1 × 3000.
    expect(r.floorMm, 300);
    expect(r.governing, 300);
    expect(r.governingClause, '6-8-3-2 (hu/10)');
    expect(r.floorMm! / r.gateMm, closeTo(2.5, 1e-12));
    expect(r.ok(120), isFalse);
    expect(r.ok(299), isFalse);
    expect(r.ok(300), isTrue);
  });

  test('clear height 2800: the floor is 280, the number the sheet holds', () {
    final r = wallThickness(
      tMm: 200,
      clearStoreyHeightMm: 2800,
      effectiveHeightMm: 2800,
      lengthMm: 4000,
      seismic: true,
    );
    // Inputs!B496 of the workbook is hu/10 = 280 for hu = 2800. The engine used
    // to answer 120 here, the gate alone, which is 2.3 times short of the
    // clause and would be built at 120 on a drawing.
    expect(r.floorMm, 280);
    expect(r.governing, 280);
    expect(r.governingClause, contains('6-8-3-2'));
    expect(r.ok(120), isFalse);
    expect(r.ok(280), isTrue);
    // With the clear height missing the floor cannot be computed, and the note
    // says so rather than quietly answering the gate.
    final noHu = wallThickness(
      tMm: 200,
      clearStoreyHeightMm: null,
      effectiveHeightMm: 2800,
      lengthMm: 4000,
      seismic: true,
    );
    expect(noHu.floorMm, isNull);
    expect(noHu.governing, 120);
    expect(noHu.note, contains('hu'));
  });

  test('clear height 6000, length 2000: gate 120, floor 600, 5x', () {
    final r = wallThickness(
      tMm: 120,
      clearStoreyHeightMm: 6000,
      effectiveHeightMm: 6000,
      lengthMm: 2000,
      seismic: true,
    );
    // 0.04 × 2000 = 80, floored at 120.
    expect(r.gateMm, 120);
    expect(r.floorMm, 600);
    expect(r.floorMm! / r.gateMm, closeTo(5.0, 1e-12));
    expect(r.ok(120), isFalse);
    expect(r.ok(600), isTrue);
  });

  test('the floor is on the clear height, not on the effective height', () {
    // k = 0.5 gives an effective height of 1500 for a clear height of 3000.
    // The gate follows the effective height; the floor follows the clear one.
    final r = wallThickness(
      tMm: 150,
      clearStoreyHeightMm: 3000,
      effectiveHeightMm: 1500,
      lengthMm: 4000,
      seismic: true,
    );
    expect(r.gateMm, 120); // 0.04 × 1500 = 60, floored at 120
    expect(r.floorMm, 300); // 0.1 × 3000, unaffected by k
    expect(r.governing, 300);
  });

  test('a wall stated as not seismic keeps the gate alone', () {
    final r = wallThickness(
      tMm: 150,
      clearStoreyHeightMm: 3000,
      effectiveHeightMm: 3000,
      lengthMm: 1000,
      seismic: false,
    );
    expect(r.floorMm, isNull);
    expect(r.governing, 120);
    expect(r.governingClause, '6-5-2-1-2-ج');
    expect(r.ok(150), isTrue);
    expect(r.note, contains('مش واجب'));
  });

  test('an unstated wall takes the floor as a stand-in and says so', () {
    final r = wallThickness(
      tMm: 150,
      clearStoreyHeightMm: 3000,
      effectiveHeightMm: 3000,
      lengthMm: 1000,
      seismic: null,
    );
    expect(r.stated, isFalse);
    expect(r.floorMm, 300);
    expect(r.governing, 300);
    expect(r.ok(150), isFalse);
    // The sentence names the stand-in and what would replace it.
    expect(r.note, contains('بديل'));
    expect(r.note, contains('١٢٠'));
  });

  test('without the clear storey height the floor is not computed', () {
    // The wall's total height is not a stand-in: a 15 m wall would demand a
    // 1.5 m thickness. Missing hu means the floor is null and the row says so.
    final r = wallThickness(
      tMm: 200,
      clearStoreyHeightMm: null,
      effectiveHeightMm: 3000,
      lengthMm: 1000,
      seismic: true,
    );
    expect(r.floorMm, isNull);
    expect(r.governing, 120);
    expect(r.governingClause, '6-5-2-1-2-ج');
    expect(r.note, contains('مش محسوب'));
    expect(r.note, contains('hu'));
  });

  test('the wall row carries the row and the two clauses', () {
    final rows = WallsEngine.run(
      const WallInput(
        t: 200,
        hw: 3000,
        lw: 4000,
        lf: 3000,
        braced: true,
        support: Support.multiple,
        n: 1500,
        m: 150,
        rho: 0.8,
        fcu: 30,
        fy: 240,
        seismicWall: true,
        huMm: 3000,
      ),
    );
    final row = rows.firstWhere((s) => s.key == 'thickness_6812');
    expect(row.computed, isTrue);
    expect(row.value, contains('6-8-3-2'));
    expect(row.value, contains('٦-٥-٢-١-٢'));
  });
}
