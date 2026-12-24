import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ld_code.dart';

// His own engine block, checked against his own cells at Inputs 1719 to 1730:
// fcu 30, fy 400, a 16 mm bar, alpha 0.75, beta 0.75, eta 1.00. His numbers are
// fbu 1.34164078649987, Ld from Eq 4-66 583.322081086902, minimum 640, Table
// 4-9 multiple 50 at key 42, table Ld 800, design 800, final 800.

void main() {
  const c = LdCode(fcu: 30, fy: 400);

  test('fbu, Eq 4-67', () {
    expect(c.fbu, closeTo(1.34164078649987, 1e-12));
  });

  test('the indices and the lookup key', () {
    expect(c.gradeIndex, 3); // fcu 30
    expect(c.steelClass, 2); // fy 400
    expect(c.tableKey, 42);
    expect(c.tableMultiple(), 50); // Table 4-9, tension
    expect(c.tableMultiple(tension: false), 40);
  });

  test('Eq 4-66 with his factors', () {
    expect(
      c.formulaFor(16, alphaBond: 0.75, beta: 0.75),
      closeTo(583.322081086902, 1e-9),
    );
  });

  test('the minimum, printed 4-51 item c', () {
    expect(c.minimumFor(16), 640); // max(40 x 16, 300)
    expect(
      const LdCode(fcu: 30, fy: 240).minimumFor(10),
      400,
    ); // plain: max(35 x 10, 400)
  });

  test('the table value and the design length', () {
    expect(c.tableFor(16), 800); // 50 x 16 x 1.00
    expect(
      c.finalLd(16, alphaBond: 0.75, beta: 0.75),
      800,
    ); // the larger of 640 and 800
  });

  test('As required over provided scales the design length', () {
    expect(
      c.finalLd(16, alphaBond: 0.75, beta: 0.75, asRatio: 0.8),
      closeTo(640, 1e-9),
    );
  });

  test('eta 1.30 when there is concrete below the bar', () {
    expect(c.tableFor(16, eta: 1.3), closeTo(1040, 1e-9));
  });

  test('the simple-support comparison, cl 4-2-5-3-1', () {
    final r = c.simpleSupport(
      ldMm: 800,
      dMm: 450,
      muKNm: 150,
      quKN: 120,
      laMm: 300,
      endSupportWithCompressionOnLowerEdge: true,
    );
    // alpha 1.30 x (150/120) m = 1625 mm, plus 300 mm of bar past the axis.
    expect(r.left, closeTo(1.30 * 150 / 120 * 1000 + 300, 1e-6));
    expect(r.right, closeTo(800 + 0.30 * 450, 1e-6));
    expect(r.met, isTrue);
  });

  test('and it fails when the bar stops at the face', () {
    final r = c.simpleSupport(
      ldMm: 800,
      dMm: 450,
      muKNm: 40,
      quKN: 120,
      laMm: 0,
      endSupportWithCompressionOnLowerEdge: false,
    );
    expect(r.met, isFalse);
  });
}
