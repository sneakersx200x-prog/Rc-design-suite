import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// cl 6-3-1-9, printed p.6-39: the general conditions a T or L beam has to meet
// before the flange may be counted on. The engine designed on the flange and
// said nothing about any of them, so a beam could come out PASS on a T action
// the drawing it issues does not produce.
//
// Three of them are answered here. (2) the top steel across the web is sized
// and named as its own schedule line; (3) the link is carried into the flange
// once its thickness is known; (4) a flange under half the web means the beam
// is not a T at all, and the design falls back to the rectangle - which is a
// design, not a refusal.

BeamResult _beam({
  double flange = 0,
  double limit = 0,
  double flangeThickness = 0,
  double depth = 500,
}) => designBeam(
      width: 250,
      depth: depth,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 100,
      muNegLeft: 80,
      muNegRight: 80,
      qSupport: 100,
      clearSpanM: 5,
      flangeWidth: flange,
      flangeLimitMm: limit,
      flangeThicknessMm: flangeThickness,
      supportWidthMm: 300,
      bearingReactionKN: 100,
    );

void main() {
  test('a plain rectangular beam has no flange conditions to meet', () {
    final r = _beam();
    expect(r.flangeConditions, isEmpty);
    expect(r.flangeSteelLine, isNull);
  });

  test('with the slab thickness known every condition is answered', () {
    final r = _beam(flange: 650, limit: 1800, flangeThickness: 150);
    expect(r.flangeConditions.length, 3);
    for (final c in r.flangeConditions) {
      expect(c.met, isTrue, reason: c.clause);
    }
    // The steel is a schedule line of its own, sized on the flange section.
    expect(r.flangeSteelLine, isNotNull);
    expect(r.flangeSteelLine, contains('at 200 mm'));
    expect(r.flangeSteelLine, contains('transverse to the web'));
    expect(r.flangeSteelLine, isNot(contains('each way')));
    expect(r.flangeSteelLine, contains('0.30 per cent'));
    expect(r.review, isNull);
  });

  test('with no slab thickness the steel cannot be sized, and it blocks', () {
    final r = _beam(flange: 650, limit: 1800);
    expect(r.flangeConditions.first.met, isFalse);
    expect(r.flangeSteelLine, isNull);
    expect(r.review, contains('6-3-1-9'));
    // The link condition is not held either: "not held" is not "holds".
    expect(r.flangeConditions[1].met, isNull);
  });

  test('a flange under half the web is not a T, and the beam designs as a '
      'rectangle', () {
    final thin = _beam(flange: 650, limit: 1800, flangeThickness: 100);
    expect(thin.flangeConditions[2].met, isFalse);
    expect(thin.flangeConditions[2].text, contains('rectangle'));
    // A design, not a refusal.
    expect(thin.review, isNull);
    // And the section is the rectangle, not the flange.
    expect(thin.asPos, _beam(flangeThickness: 100).asPos);
  });

  test('side bars appear on a beam deeper than 600 mm, at the clause diameter',
      () {
    // cl 6-3-1-9 (5)/(6): 300 mm spacing or closer, dia >= sqrt(S_b b / f_y).
    final deep = _beam(depth: 700);
    expect(deep.sideBarsPerFace, greaterThan(0));
    expect(deep.sideBarDiaMm, greaterThanOrEqualTo(14));
    expect(_beam(depth: 500).sideBarsPerFace, 0);
  });
}

// Eq 6-27-a, printed p.6-38, is the T section: 16 ts and L2/5. Eq 6-27-b on
// p.6-39 is the L section and the sloped flange: 6 ts and L2/10. A sloped
// flange used to be read as a T, which gave it a width the clause does not
// allow - 2170 mm against 970 on a 120 mm slab over a 250 mm web.
