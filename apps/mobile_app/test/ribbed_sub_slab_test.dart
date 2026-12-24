import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// 6-2-2-1 p.6-14: the blocks are not effective statically. The load between two
// ribs is therefore carried by the topping over the clear width, designed as a
// one-way slab on that span. The note in 6-2-2-4 about the blocks being designed
// as sub-slabs is not read in this app, and the record says so.
void main() {
  HollowBlockSubSlab? slab({
    double spacingMm = 500,
    double ribWidthMm = 120,
    double toppingMm = 70,
    double wu = 12.85,
  }) => hollowBlockSubSlabFor(
    ribSpacingMm: spacingMm,
    ribWidthMm: ribWidthMm,
    toppingMm: toppingMm,
    wuKnm2: wu,
    coverMm: 20,
    barMm: 8,
    fcu: 30,
    fy: 400,
  );

  test('the sub-slab spans the clear width, not the rib spacing', () {
    final s = slab()!;
    expect(s.clearSpanMm, 380);
    expect(s.momentKNmPerM, closeTo(12.85 * 0.38 * 0.38 / 8, 1e-9));
    expect(s.steelMm2PerM, greaterThan(0));
  });

  test(
    'a wider clear span takes more moment, and the block carries nothing',
    () {
      final narrow = slab(spacingMm: 400)!;
      final wide = slab(spacingMm: 700)!;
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
