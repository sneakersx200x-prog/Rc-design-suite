import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// A section past Mu,lim must never be reported as passing flexure on the
// strength of the limit steel alone. Since cl ٤-٢-١-٢-٤-د was implemented
// (printed p.4-8), past the limit is not a refusal any more: the section is
// designed with compression steel, and these cases now guard that design
// instead of the refusal that used to stand in its place.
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
}) => designBeam(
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

  test('a section past its limit is designed with compression steel, and the '
      'row says which clause', () {
    final r = _beam(depth: 400, muPos: 150);
    // 150 against Mu,lim 96.4: past the limit, so cl ٤-٢-١-٢-٤-د carries the
    // excess on A's. The tension steel is the limit steel plus the compression
    // steel's share, and the face passes because it is designed, not because
    // the limit was ignored.
    expect(r.muLimBottom, closeTo(96.4, 1.5));
    expect(r.asPrimePos, greaterThan(0));
    expect(r.doublyNote, contains('doubly reinforced'));
    expect(r.doublyNote, contains('item 1'));
    expect(r.flexureOk, isTrue);
    expect(r.flexureLine, startsWith('PASS'));
    expect(r.flexureLine, contains('M+ 150.0'));
  });

  test('the hogging face is designed the same way, with the compression steel '
      'at the bottom', () {
    final r = _beam(depth: 400, muNeg: 150);
    expect(r.muLimTop, closeTo(85.7, 1.5));
    expect(r.asPrimeNegLeft, greaterThan(0));
    expect(r.asPrimeNegRight, greaterThan(0));
    expect(r.doublyNote, contains('hogging left face'));
    expect(r.flexureOk, isTrue);
    expect(r.flexureLine, contains('M- 150.0'));
  });

  test('the stair landing beam is refused by the clause, not by a placeholder', () {
    // lib/stair_detailing.dart sets the landing depth from span/10 and reads
    // `passes: r.sectionOk && r.flexureOk`. This is that section shape: 60
    // kN.m on 250 x 300 against Mu,lim 50.2.
    //
    // It is still a false, and now for a reason the clause gives: at 300 mm
    // deep with this cover, d' is 41 mm, so d'/d is 0.158 and item 1 of
    // p.4-9 is not waived; the compression steel at x_max 82.9 mm reaches only
    // 303 N/mm2 against f_y/γ_s 347.8, so the moment Eq [4-6] assumes is not
    // developed. A shallow beam past its limit is refused by the clause itself.
    final r = _beam(depth: 300, muPos: 60, q: 15);
    expect(r.sectionOk, isTrue, reason: 'the shear is fine');
    expect(r.asPrimePos, greaterThan(0));
    expect(r.doublyOk, isFalse);
    expect(r.doublyNote, contains('FAIL | p.4-9 item 1'));
    expect(r.sectionOk && r.flexureOk, isFalse);
  });

  test('past the limit the steel is a design, and it says what it is', () {
    final under = _beam(depth: 400, muPos: 96);
    final over = _beam(depth: 400, muPos: 150);
    // Under the limit: the singly reinforced answer, no compression steel, no
    // doubly note. Past it: a larger tension steel carried with A's, and a note
    // that names the clause and the conditions. The old row gave the limit
    // steel for any moment at all and said the formula had left its range.
    expect(under.asPrimePos, 0);
    expect(under.doublyNote, isEmpty);
    expect(over.asPrimePos, greaterThan(0));
    expect(over.asPos, greaterThan(under.asPos));
    expect(over.doublyNote, isNotEmpty);
  });
}
