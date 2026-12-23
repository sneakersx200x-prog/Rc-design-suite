import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// cl 6-3-1-9, printed p.6-39: the general conditions a T or L beam has to meet
// before the flange may be counted on. The engine designed the beam on the
// flange and said nothing about any of them, so a beam could come out PASS on
// a T action the drawing it issues does not produce.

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
    );

void main() {
  test('a plain rectangular beam has no flange conditions to meet', () {
    final r = _beam();
    expect(r.flangeConditions, isEmpty);
  });

  test('a flanged beam names every condition, and the unmet one blocks', () {
    final r = _beam(flange: 650, limit: 1800, flangeThickness: 150);
    expect(r.flangeConditions.length, 3);
    // Condition 2 is steel the engine does not schedule: it cannot be met here.
    final topSteel = r.flangeConditions.first;
    expect(topSteel.clause, contains('6-3-1-9'));
    expect(topSteel.met, isFalse);
    expect(topSteel.text, contains('0.30 per cent'));
    // So the row is a review, not a pass.
    expect(r.review, isNotNull);
    expect(r.review, contains('6-3-1-9'));
  });

  test('the flange thickness decides conditions 3 and 4 when it is given', () {
    final thin = _beam(flange: 650, limit: 1800, flangeThickness: 100);
    final thick = _beam(flange: 650, limit: 1800, flangeThickness: 150);
    // Half the 250 mm web is 125 mm: 100 fails, 150 holds.
    expect(thin.flangeConditions[2].met, isFalse);
    expect(thick.flangeConditions[2].met, isTrue);
    // With no thickness given the condition is not held, which is not "holds".
    final unknown = _beam(flange: 650, limit: 1800);
    expect(unknown.flangeConditions[2].met, isNull);
  });

  test('side bars appear on a beam deeper than 600 mm, at the clause diameter',
      () {
    // cl 6-3-1-9 (5)/(6): 300 mm spacing or closer, dia >= sqrt(S_b b / f_y).
    final deep = _beam(depth: 700);
    expect(deep.sideBarsPerFace, greaterThan(0));
    expect(deep.sideBarDiaMm, greaterThanOrEqualTo(14));
    final shallow = _beam(depth: 500);
    expect(shallow.sideBarsPerFace, 0);
  });
}
