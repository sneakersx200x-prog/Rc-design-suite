import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// 6-2-2-1 p.6-14: the blocks are not effective statically. The load between two
// ribs is therefore carried by the topping over the clear width, designed as a
// one-way slab on that span. The note in 6-2-2-4 about the blocks being designed
// as sub-slabs is not read in this app, and the record says so.
void main() {
  HollowBlockSubSlab? slab({
    double clearSpaceMm = 500,
    double ribWidthMm = 120,
    double toppingMm = 70,
    double wu = 12.85,
  }) => hollowBlockSubSlabFor(
    clearSpaceMm: clearSpaceMm,
    ribWidthMm: ribWidthMm,
    toppingMm: toppingMm,
    wuKnm2: wu,
    coverMm: 20,
    barMm: 8,
    fcu: 30,
    fy: 400,
  );

  test('the sub-slab spans the clear space, and nothing is subtracted twice', () {
    final s = slab()!;
    // The clear space is the span: 500 mm between two ribs whose faces are
    // 500 apart. This read 380 - the rib width taken off a number that was
    // already the clear space - so the sub-slab was designed for a span 120 mm
    // shorter than the one it has, and its steel was 1.73x lighter for it.
    expect(s.clearSpanMm, 500);
    expect(s.momentKNmPerM, closeTo(12.85 * 0.50 * 0.50 / 8, 1e-9));
    expect(s.steelMm2PerM, greaterThan(0));
  });

  test(
    'a wider clear span takes more moment, and the block carries nothing',
    () {
      final narrow = slab(clearSpaceMm: 400)!;
      final wide = slab(clearSpaceMm: 700)!;
      expect(wide.momentKNmPerM, greaterThan(narrow.momentKNmPerM));
      expect(wide.caveat, contains('6-2-2-1'));
      expect(wide.caveat, contains('not effective statically'));
      expect(wide.caveat, contains('6-2-2-4'));
      // ignore: avoid_print
      print(
        'SUBSLAB clear=${wide.clearSpanMm.toStringAsFixed(0)} '
        'm=${wide.momentKNmPerM.toStringAsFixed(1)} '
        'steel=${wide.steelMm2PerM.toStringAsFixed(0)}',
      );
    },
  );

  test('no topping, no sub-slab', () {
    expect(slab(toppingMm: 0), isNull);
  });
}
