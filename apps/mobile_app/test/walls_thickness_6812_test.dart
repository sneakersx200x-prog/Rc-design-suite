import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/walls_engine.dart';

// cl 6-8-3-2, printed p.6-90 (PDF 283) with figure 6-42 on p.6-91: in the critical region the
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
    // Clause numbers are Latin: in Arabic-Indic digits they cannot be matched
    // against the register or read by the citation checker.
    expect(row.value, contains('6-5-2-1-2'));
  });

  // cl 6-8-3-5-ب, printed p.6-93 (PDF 286): a ductile wall may leave the
  // concrete out of its critical-region shear capacity only while its axial
  // load is below 0.05 f_cu A_c. The engine used to leave it out for every
  // ductile wall, so the wall carrying the most axial load was given the
  // smallest capacity - the unconservative direction.
  WallInput wallWith(double n) => WallInput(
    t: 600,
    hw: 6000,
    lw: 2500,
    lf: 3000,
    braced: true,
    support: Support.multiple,
    n: n,
    m: 200,
    rho: 1.2,
    fcu: 30,
    fy: 400,
    qU: 400,
    huMm: 6000,
    seismicWall: true,
  );

  test(
    'a lightly loaded ductile wall drops the concrete, as the clause allows',
    () {
      // 0.05 × 30 × 600 × 2500 = 2 250 000 N = 2250 kN. 600 kN is below it.
      final rows = WallsEngine.run(wallWith(600));
      final shear = rows.firstWhere((r) => r.key == 'shear');
      expect(shear.value, contains('الخرسانة مش محسوبة'));
      expect(shear.value, contains('أقل من'));
    },
  );

  test('a heavily loaded ductile wall keeps the concrete term', () {
    // 3000 kN is above the 2250 kN threshold, so the concrete stays in q_max.
    final rows = WallsEngine.run(wallWith(3000));
    final shear = rows.firstWhere((r) => r.key == 'shear');
    expect(shear.value, contains('والخرسانة محسوبة'));
    expect(shear.value, contains('مش متحقق'));
    // The capacity with the concrete in is the larger of the two, so a wall
    // that used to be refused on the steel term alone can now pass.
    final light = WallsEngine.run(wallWith(600))
        .firstWhere((r) => r.key == 'shear');
    expect(light.value, isNot(equals(shear.value)));
  });
}
