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
}
