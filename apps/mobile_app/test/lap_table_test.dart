import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/dxf/column_dxf.dart';

// ECP 203-2025 Table 4-9, cell by cell: the lap factor in multiples of the bar
// diameter, tension and compression, and the cells the table leaves empty.
void main() {
  test('the tension column, every grade the table carries', () {
    // fy 400/420/350
    expect(lapFactor(20, 400), 60);
    expect(lapFactor(25, 400), 55);
    expect(lapFactor(30, 400), 50);
    expect(lapFactor(35, 400), 45);
    expect(lapFactor(40, 400), 42);
    expect(lapFactor(45, 400), 40);
    expect(lapFactor(50, 420), 40);
    // fy 500
    expect(lapFactor(25, 500), 67);
    expect(lapFactor(30, 500), 65);
    expect(lapFactor(35, 500), 57);
    expect(lapFactor(40, 500), 53);
    expect(lapFactor(45, 500), 50);
    // fy 240/280
    expect(lapFactor(20, 240), 38);
    expect(lapFactor(25, 280), 36);
    expect(lapFactor(30, 240), 35);
    expect(lapFactor(40, 280), 35);
  });

  test('the compression column', () {
    for (final fcu in [20.0, 25.0, 30.0, 35.0, 40.0, 45.0]) {
      expect(lapFactor(fcu, 400, tension: false), 40, reason: 'fcu $fcu');
      expect(lapFactor(fcu, 500, tension: false), 40, reason: 'fcu $fcu');
      expect(lapFactor(fcu, 280, tension: false), 35, reason: 'fcu $fcu');
    }
  });

  test('a cell the table leaves empty is not permitted, not zero', () {
    expect(lapFactor(20, 500), isNull);
    expect(lapLengthMm(fcu: 20, fy: 500, diaMm: 16), isNull);
  });

  test('the length: 50 phi at fcu 30 / fy 400, and 0.75 for a bent hook', () {
    expect(lapLengthMm(fcu: 30, fy: 400, diaMm: 16), 800);
    expect(lapLengthMm(fcu: 30, fy: 400, diaMm: 16, bentHooks: true), 600);
    expect(lapLengthMm(fcu: 30, fy: 400, diaMm: 16, bentHooks: false), 800);
    // The tension and compression columns give different lengths for the same
    // bar: a compression lap of a phi 16 at fcu 30 is 640, not 800.
    expect(lapLengthMm(fcu: 30, fy: 400, diaMm: 16, tension: false), 640);
  });
}
