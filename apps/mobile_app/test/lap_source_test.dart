// One lap, one source.
//
// The table (4-9) on printed p.4-53 governs a lap while fy <= 500; its footnote
// sends Eq [4-66] to fy above 500. The two used to live in different files and
// gave two numbers for the same bar. The dxf path now reads the shared table,
// and this test holds the numbers that were read off the page.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/development_length.dart';
import 'package:astruct/dxf/column_dxf.dart' as dxf;

void main() {
  test('the table gives the printed factors', () {
    // fy 400/420 column: 55 phi at fcu 25, 50 phi at fcu 30.
    expect(lapFactorTable9(25, 420), 55);
    expect(lapFactorTable9(30, 400), 50);
    // Compression is 40 phi in every row.
    expect(lapFactorTable9(25, 420, tension: false), 40);
    expect(lapFactorTable9(45, 500, tension: false), 40);
    // A dash is null, not zero.
    expect(lapFactorTable9(20, 500), isNull);
  });

  test('the dxf reads the same table, so the two cannot disagree', () {
    for (final c in [
      (fcu: 25.0, fy: 420.0, phi: 12.0, tension: true),
      (fcu: 30.0, fy: 400.0, phi: 16.0, tension: true),
      (fcu: 30.0, fy: 400.0, phi: 20.0, tension: false),
      (fcu: 40.0, fy: 500.0, phi: 25.0, tension: true),
    ]) {
      expect(
        dxf.lapLengthMm(
          fcu: c.fcu,
          fy: c.fy,
          diaMm: c.phi,
          tension: c.tension,
          bentHooks: false,
        ),
        lapLengthTable9Mm(
          fcu: c.fcu,
          fy: c.fy,
          diaMm: c.phi,
          tension: c.tension,
        ),
      );
    }
  });

  test('the table governs up to fy 500 and the equation above it', () {
    expect(lapTableGoverns(420), isTrue);
    expect(lapTableGoverns(500), isTrue);
    expect(lapTableGoverns(550), isFalse);
  });
}
