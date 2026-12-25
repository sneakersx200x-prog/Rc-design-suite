import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// A section past Mu,lim must never be reported as passing flexure.
//
// The defect these cases were written against: BeamResult.flexureOk was
// `muLimTop > 0`, which is true whenever a limit was computed, whatever the
// moment. The stair landing beam reads it as `passes: r.sectionOk &&
// r.flexureOk` (lib/stair_detailing.dart), so a landing beam past its limit
// passed, and the portal frame's verdict chain never read the flexure limit at
// all.
//
// The numbers below are worked by hand from the app's own limit, kKlim for
// fy 400 = 0.223232, with fcd = 0.67 fcu / 1.5 = 13.4 N/mm2 at fcu 30, and
// d = h - cover - stirrup - bar/2 = h - 25 - 8 - 8:
//
//   250 x 400: d 359, Mu,lim = 0.223232 * 13.4 * 250 * 359^2 / 1e6 = 96.4 kN.m
//   250 x 300: d 259, Mu,lim = 0.223232 * 13.4 * 250 * 259^2 / 1e6 = 50.2 kN.m
//
// so 150 kN.m on the 400 is past the limit, and 60 kN.m on the 300 is too.

BeamResult _beam({
  required double depth,
  double muPos = 0,
  double muNeg = 0,
  double q = 20,
}) =>
    designBeam(
      width: 250,
      depth: depth,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: muPos,
      muNegLeft: muNeg,
      muNegRight: muNeg,
      qSupport: q,
      clearSpanM: 4,
    );

void main() {
  test('the limit at these sections is the one the hand work gives', () {
    expect(_beam(depth: 400).muLimBottom, closeTo(96.4, 1.5));
    expect(_beam(depth: 300).muLimBottom, closeTo(50.2, 1.0));
  });

  test('a section under its limit passes flexure', () {
    final r = _beam(depth: 400, muPos: 80);
    expect(r.flexureOk, isTrue);
    expect(r.flexureLine, startsWith('PASS'));
  });

  test('a section past its limit fails flexure, and says so on the face', () {
    final r = _beam(depth: 400, muPos: 150);
    expect(r.flexureOk, isFalse,
        reason: 'M+ 150 against a limit of 96.4 kN.m was reported as a pass');
    expect(r.flexureLine, startsWith('FAIL'));
    expect(r.flexureLine, contains('M+ 150.0'));
  });

  test('the hogging face is read too', () {
    final r = _beam(depth: 400, muNeg: 150);
    expect(r.flexureOk, isFalse);
    expect(r.flexureLine, contains('M- 150.0'));
  });

  test('the stair landing beam no longer passes past its limit', () {
    // lib/stair_detailing.dart sets the landing depth from span/10 and reads
    // `passes: r.sectionOk && r.flexureOk`. This is that section shape, at a
    // moment past its limit: 60 kN.m on 250 x 300 against 50.2.
    final r = _beam(depth: 300, muPos: 60, q: 15);
    expect(r.sectionOk, isTrue, reason: 'the shear is fine; the moment is not');
    expect(r.sectionOk && r.flexureOk, isFalse,
        reason: 'this is the expression the landing beam reported as a pass');
  });

  test('steel stops growing past the limit instead of looking like a design',
      () {
    final under = _beam(depth: 400, muPos: 96);
    final over = _beam(depth: 400, muPos: 150);
    // Uncapped, the quadratic kept answering: the 150 kN.m case returned about
    // 1550 mm2 against about 770 for the limit case, and nothing on the result
    // said the formula had left its range.
    expect(over.asPos, closeTo(under.asPos, 30));
    expect(over.review, isNotNull);
    expect(over.review!, contains('compression steel'));
  });
}
