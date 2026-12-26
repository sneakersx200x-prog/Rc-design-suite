import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/load_model.dart';
import 'package:astruct/slab_self_weight.dart';

// The slab's own weight, by the floor the building has.
//
// A solid slab weighs its thickness and nothing else. A hollow-block floor is a
// topping over ribs with blocks between them, so it weighs less than the same
// depth poured solid, and by an amount that depends on the block - which is the
// reason the two cannot share one formula. Every number here is worked by hand
// from the geometry, not read back from the engine.
void main() {
  SlabSelfInputs hollow({
    double depth = 140,
    double top = 60,
    double b = 100,
    double e = 400,
    double? block = 8,
  }) => SlabSelfInputs(
    kind: SlabKind.hollowBlock,
    thicknessM: depth / 1000,
    concreteKnm3: 25,
    toppingMm: top,
    ribWidthMm: b,
    ribSpacingMm: e,
    depthMm: depth,
    blockKnm3: block,
  );

  test('a solid slab is its thickness times the density', () {
    final w = slabSelfWeight(
      const SlabSelfInputs(
        kind: SlabKind.solid,
        thicknessM: 0.14,
        concreteKnm3: 25,
      ),
    );
    // 0.140 x 25 = 3.500
    expect(w.knm2, closeTo(3.5, 1e-12));
    expect(w.missing, isEmpty);
  });

  test('a hollow-block floor is the topping, its ribs and its blocks', () {
    final w = slabSelfWeight(hollow());
    // Topping 60 mm x 25 = 1.500 a square metre, whole.
    // Ribs are 100 of every 500 mm of width: 0.20 x 80 mm x 25 = 0.400.
    // Blocks are the 400 left: 0.80 x 80 mm x 8 = 0.512.
    // 1.500 + 0.400 + 0.512 = 2.412
    expect(w.knm2, closeTo(2.412, 1e-12));
    expect(w.missing, isEmpty);
  });

  test(
    'the same depth poured solid is heavier, and that is the whole point',
    () {
      final solid = slabSelfWeight(
        const SlabSelfInputs(
          kind: SlabKind.solid,
          thicknessM: 0.14,
          concreteKnm3: 25,
        ),
      );
      final ribbed = slabSelfWeight(hollow());
      // 3.500 solid against 2.412 hollow: a floor that weighs 1.088 kN/m2 less,
      // which every beam, column and footing in the building then carries less of.
      expect(ribbed.knm2, lessThan(solid.knm2!));
      expect(solid.knm2! - ribbed.knm2!, closeTo(1.088, 1e-12));
    },
  );

  test('a heavier block is a heavier floor, and the ribs do not move', () {
    final light = slabSelfWeight(hollow(block: 8));
    final heavy = slabSelfWeight(hollow(block: 14));
    // 0.80 x 80 mm x 6 kN/m3 more = 0.384
    expect(heavy.knm2! - light.knm2!, closeTo(0.384, 1e-12));
  });

  test('no block density is no self weight, never an invented one', () {
    final w = slabSelfWeight(hollow(block: null));
    expect(w.knm2, isNull);
    expect(w.missing, contains('the block density'));
  });

  test('the geometry it needs is named when it is not there', () {
    final w = slabSelfWeight(
      const SlabSelfInputs(
        kind: SlabKind.hollowBlock,
        thicknessM: 0.14,
        concreteKnm3: 25,
      ),
    );
    expect(w.knm2, isNull);
    expect(w.missing, [
      'the topping thickness',
      'the rib width',
      'the rib spacing',
      'the overall depth',
      'the block density',
    ]);
  });

  test('a topping as deep as the floor is refused, not weighed', () {
    final w = slabSelfWeight(hollow(depth: 140, top: 140));
    expect(w.knm2, isNull);
    expect(w.missing, contains('a topping thinner than the overall depth'));
  });

  test('the load model carries the floor, and a hollow one has no design load '
      'until its block density is entered', () {
    final solid = LoadModel.reference(slabThicknessM: 0.14);
    expect(solid.slabSelfKnm2, closeTo(3.5, 1e-12));
    // His seven loads: 1.4 x (3.500 + 3.395) + 1.6 x 2.000 = 12.853
    expect(solid.factoredKnm2, closeTo(12.853, 1e-9));

    final ribbed = solid.copyWith(
      slabKind: SlabKind.hollowBlock,
      toppingMm: 60,
      ribWidthMm: 100,
      ribSpacingMm: 400,
      depthMm: 140,
      blockKnm3: 8,
    );
    // 1.4 x (2.412 + 3.395) + 1.6 x 2.000 = 11.330
    expect(ribbed.slabSelfKnm2, closeTo(2.412, 1e-12));
    expect(ribbed.factoredKnm2, closeTo(11.330, 1e-9));

    final noBlock = ribbed.copyWith();
    expect(noBlock.blockKnm3, isNotNull);
    final bare = LoadModel.reference(slabThicknessM: 0.14).copyWith(
      slabKind: SlabKind.hollowBlock,
      toppingMm: 60,
      ribWidthMm: 100,
      ribSpacingMm: 400,
      depthMm: 140,
    );
    expect(bare.slabSelfKnm2, isNull);
    expect(bare.factoredKnm2, isNull);
    expect(bare.missing, contains('the block density'));
  });
}
