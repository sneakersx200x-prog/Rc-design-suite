import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/torsion_engine.dart';

// A beam that carries torsion and whose torsion design comes back with no
// steel is not a beam with zero links at the support: it is a section the
// engine could not design. Before this test the row answered with sSupport 0,
// asvReq 0 and count 0 - a printout that reads like a designed section and is
// not one.

BeamResult _beam({double torsionKnm = 0, TorsionType? type}) => designBeam(
  width: 250,
  depth: 500,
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
  torsionKnm: torsionKnm,
  torsionType: type,
  supportWidthMm: 300,
  bearingReactionKN: 100,
);

void main() {
  flangeTests();
  bearingTests();

  test('no torsion is not a review: the row designs', () {
    final r = _beam();
    expect(r.review, isNull);
    expect(r.sSupport, greaterThan(0));
  });

  test('torsion with no steel designed is a review, not zero links', () {
    // The type is left unnamed on purpose: the torsion engine refuses rather
    // than assuming a type, and that refusal has to reach the row.
    final r = _beam(torsionKnm: 20);
    expect(r.review, isNotNull);
    expect(r.review, contains('torsion'));
    expect(r.review, contains('no torsion steel'));
    // What the old row printed: a spacing of zero and no links, with no word
    // saying it was not a design.
    // Null, not zero: a zero is a number a person can read as a design.
    expect(r.sSupport, isNull);
    expect(r.count, isNull);
  });
}

// cl 6-3-1-8 / 6-3-1-9: the effective flange width has a limit, and
// lib/flange_width.dart computes it. The engine took whatever width was handed
// to it, so a flange wider than the clause allows designed the beam on a
// moment the slab does not deliver.

void flangeTests() {
  // The flange is the slab over the beam: 140 mm, the thickness his own sheet
  // gives it. Without it the section is not a T beam at all - cl 6-3-1-9 (4)
  // counts a flange only when it is at least half the web, and an unstated
  // thickness is not a stated one - so the engine designs a rectangle and says
  // so, and the width limit these tests are about is never reached.
  BeamResult beam({double flange = 0, double limit = 0}) => designBeam(
    width: 250,
    depth: 500,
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
    flangeThicknessMm: flange > 0 ? 140 : 0,
    flangeLimitMm: limit,
  );

  test('a width over the clause limit is refused with both numbers', () {
    final r = beam(flange: 3000, limit: 1800);
    expect(r.review, isNotNull);
    expect(r.review, contains('3000'));
    expect(r.review, contains('1800'));
    expect(r.review, contains('6-3-1-8'));
    // And the design is the clamped one, not the entered one.
    expect(r.asPos, beam(flange: 1800, limit: 1800).asPos);
  });

  test('a width with no computed limit is reviewed, and the section is not '
      'quietly redesigned', () {
    final r = beam(flange: 3000);
    expect(r.review, isNotNull);
    expect(r.review, contains('not computed'));
    // The entered width is still the one designed on, as it was before this
    // check existed: the review says the limit is missing, it does not turn a
    // flanged beam into a rectangle.
    expect(r.asPos, beam(flange: 3000, limit: 0).asPos);
  });
}

// cl 4-2-4-1: the bearing pressure needs the length the beam bears on. The
// engine used to be handed the project's column width, which is not that
// length: a 300 x 600 column carrying a beam on its 300 face bears on 300, and
// taking 500 makes the capacity larger than the real one. With no length given
// the check does not run - and now says so instead of leaving no line at all.

void bearingTests() {
  test('no bearing length is a review, not a silent absence', () {
    final r = designBeam(
      width: 250,
      depth: 500,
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
    );
    expect(r.bearing, isNull);
    expect(r.review, isNotNull);
    expect(r.review, contains('4-2-4-1'));
    expect(r.review, contains('300'));
  });
}
