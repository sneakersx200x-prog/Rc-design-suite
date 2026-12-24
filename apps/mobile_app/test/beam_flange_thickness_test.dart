// A flange is counted only when its thickness says it is one.
//
// cl 6-3-1-9 (4), printed p.6-39: a flange thinner than half the web does not
// make the beam a T beam. The engine read "no thickness entered" as "not thin"
// and counted the flange anyway, so a beam was designed on a slab depth the
// project did not hold. These three cases pin the boundary: none, half, and
// more than half.

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/beam_engine.dart';

BeamResult _beam({required double flangeThicknessMm}) => designBeam(
  width: 250,
  depth: 500,
  fcu: 30,
  fy: 400,
  cover: 25,
  bottomBar: 16,
  topBar: 16,
  stirrup: 8,
  muPos: 67.2899271670519,
  muNegLeft: 62.5082291666667,
  muNegRight: 84.1775291666667,
  qSupport: 95.607877207133,
  flangeWidth: 650,
  flangeThicknessMm: flangeThicknessMm,
);

void main() {
  test('a flange with no thickness is a rectangle', () {
    final none = _beam(flangeThicknessMm: 0);
    final rectangle = designBeam(
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 67.2899271670519,
      muNegLeft: 62.5082291666667,
      muNegRight: 84.1775291666667,
      qSupport: 95.607877207133,
    );
    expect(none.asPos, closeTo(rectangle.asPos, 1e-9));
  });

  test('a flange thinner than half the web is not counted either', () {
    final thin = _beam(flangeThicknessMm: 124);
    final rectangle = designBeam(
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 67.2899271670519,
      muNegLeft: 62.5082291666667,
      muNegRight: 84.1775291666667,
      qSupport: 95.607877207133,
    );
    expect(thin.asPos, closeTo(rectangle.asPos, 1e-9));
  });

  test('a flange at least half the web thick is counted', () {
    final flanged = _beam(flangeThicknessMm: 200);
    final rectangle = designBeam(
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 67.2899271670519,
      muNegLeft: 62.5082291666667,
      muNegRight: 84.1775291666667,
      qSupport: 95.607877207133,
    );
    expect(
      flanged.asPos,
      isNot(closeTo(rectangle.asPos, 1.0)),
      reason:
          'a 200 mm flange on a 250 mm web is a T beam, and its steel is '
          'not the rectangle\'s',
    );
  });

  // cl 4-2-1-2-4-ح, printed p.4-10, Eq [4-9] and the note under it: for a T or
  // an L section the minimum reinforcement is computed on the web width. The
  // engine took the whole T area, so the minimum grew with a slab the beam does
  // not bend as: 353.54 on the web at every thickness, against 437.5 / 462.5 /
  // 512.5 as the flange thickened.
  test('the minimum steel is the web\'s, at every flange thickness', () {
    for (final hf in [0.0, 100.0, 140.0, 200.0, 300.0]) {
      expect(
        _beam(flangeThicknessMm: hf).asMinTotalMm2,
        closeTo(353.537794539663, 1e-6),
        reason: 'flange $hf mm must not move the minimum steel',
      );
    }
  });

  // cl 4-2-1-2-4-هـ, printed p.4-9, Eq [4-8]: a sagging moment puts the
  // compression in the flange, so its limit is taken on the effective flange
  // width B; a hogging moment puts it in the web alone, so its limit stays on
  // b_w (Eq [4-4], printed p.4-5). Both used the web width.
  test('the sagging limit is on the flange, the hogging limit on the web', () {
    final flanged = _beam(flangeThicknessMm: 140);
    final rectangle = designBeam(
      width: 250,
      depth: 500,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 67.2899271670519,
      muNegLeft: 62.5082291666667,
      muNegRight: 84.1775291666667,
      qSupport: 95.607877207133,
    );
    // kKlim(400) = 0.223232 and fcd = 0.67 x 30 / 1.5 = 13.4, so the limit at
    // a width b and a depth d is 0.223232 x 13.4 x b x d^2 / 1e6. The depth
    // comes from the result because the steel's own position sets it, and the
    // AT8 test above pins it.
    double limit(double b, double d) => 0.223232 * 13.4 * b * d * d / 1e6;
    expect(flanged.muLimBottom, closeTo(limit(650, flanged.dBottom), 1e-6));
    expect(flanged.muLimTop, closeTo(limit(250, flanged.dTop), 1e-6));
    // Without a flange both limits are the web's, and they differ only by the
    // lever arm their own steel leaves.
    expect(rectangle.muLimBottom, closeTo(limit(250, rectangle.dBottom), 1e-6));
    expect(rectangle.muLimTop, closeTo(limit(250, rectangle.dTop), 1e-6));
    // The flange is what the sagging limit was missing: 650/250 of it.
    expect(
      flanged.muLimBottom / rectangle.muLimBottom,
      closeTo(650 / 250, 0.01),
      reason: 'the sagging limit is taken on the flange width',
    );
    expect(
      flanged.muLimTop,
      closeTo(rectangle.muLimTop, 1e-6),
      reason: 'the hogging limit is the web\'s, flange or no flange',
    );
  });
}
