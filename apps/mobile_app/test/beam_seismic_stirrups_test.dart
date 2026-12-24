import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

// cl 6-8-2-2-2, printed p.6-84: in a seismic beam the first link sits 50 mm
// from the face of the support; the critical region takes the least of h/4,
// 8 × the smallest longitudinal bar, 24 × the link diameter and 200 mm; the
// rest of the span takes the lesser of h/2 and 200 mm.
//
// The numbers below are worked by hand, so a return to a single 200, or a
// spacing printed when a dimension was never given, fails here.

void main() {
  test('a 600 deep beam with 16 mm bars and 8 mm links', () {
    final r = seismicStirrupLimits(
      seismic: true,
      depthMm: 600,
      smallestLongitudinalMm: 16,
      stirrupMm: 8,
    );
    // h/4 = 150, 8 d_b = 128, 24 d_s = 192, 200 -> 128 governs.
    expect(r.endMm, 128);
    expect(r.governing, '8 d_b');
    // h/2 = 300 against 200 -> 200.
    expect(r.midMm, 200);
    expect(r.computed, isTrue);
    expect(SeismicStirrupLimits.firstFromFaceMm, 50);
  });

  test('h/4 governs on a shallow beam with big bars', () {
    final r = seismicStirrupLimits(
      seismic: true,
      depthMm: 400,
      smallestLongitudinalMm: 25,
      stirrupMm: 8,
    );
    // h/4 = 100, 8 d_b = 200, 24 d_s = 192, 200 -> 100.
    expect(r.endMm, 100);
    expect(r.governing, 'h/4');
    // h/2 = 200 against 200 -> 200.
    expect(r.midMm, 200);
  });

  test('a tie is a tie: the first term that reaches the least names it', () {
    final r = seismicStirrupLimits(
      seismic: true,
      depthMm: 1200,
      smallestLongitudinalMm: 25,
      stirrupMm: 10,
    );
    // h/4 = 300, 8 d_b = 200, 24 d_s = 240, 200 -> 200, and 8 d_b is the
    // first term to reach it, so it is the one named.
    expect(r.endMm, 200);
    expect(r.governing, '8 d_b');
    expect(r.midMm, 200);
  });

  test('a small beam is limited by 8 d_b, not by 200', () {
    final r = seismicStirrupLimits(
      seismic: true,
      depthMm: 400,
      smallestLongitudinalMm: 10,
      stirrupMm: 8,
    );
    // h/4 = 100, 8 d_b = 80, 24 d_s = 192, 200 -> 80.
    expect(r.endMm, 80);
    expect(r.governing, '8 d_b');
    // h/2 = 200 against 200 -> 200.
    expect(r.midMm, 200);
  });

  test('24 d_s governs when the links are large', () {
    final r = seismicStirrupLimits(
      seismic: true,
      depthMm: 800,
      smallestLongitudinalMm: 25,
      stirrupMm: 6,
    );
    // h/4 = 200, 8 d_b = 200, 24 d_s = 144, 200 -> 144.
    expect(r.endMm, 144);
    expect(r.governing, '24 d_s');
  });

  test('a dimension the section did not hold is null, never a guess', () {
    final r = seismicStirrupLimits(
      seismic: true,
      depthMm: 600,
      smallestLongitudinalMm: 0,
      stirrupMm: 8,
    );
    expect(r.endMm, isNull);
    expect(r.midMm, isNull);
    expect(r.computed, isFalse);
    expect(r.note, contains('smallest longitudinal diameter'));
  });

  test('a beam nobody stated as seismic does not claim the clause', () {
    final unknown = seismicStirrupLimits(
      seismic: null,
      depthMm: 600,
      smallestLongitudinalMm: 16,
      stirrupMm: 8,
    );
    expect(unknown.computed, isFalse);
    expect(unknown.note, contains('not stated'));

    final ordinary = seismicStirrupLimits(
      seismic: false,
      depthMm: 600,
      smallestLongitudinalMm: 16,
      stirrupMm: 8,
    );
    expect(ordinary.computed, isFalse);
    expect(ordinary.note, contains('not a seismic beam'));
  });

  test('the design carries the limits, and stays null when unstated', () {
    BeamResult design({bool? seismic}) => designBeam(
      mildSteel: false,
      exposureClass: 1,
      width: 250,
      depth: 600,
      fcu: 30,
      fy: 400,
      cover: 25,
      bottomBar: 16,
      topBar: 16,
      stirrup: 8,
      muPos: 100,
      muNegLeft: 120,
      muNegRight: 120,
      qSupport: 60,
      seismicBeam: seismic,
    );

    final unstated = design();
    expect(unstated.seismicStirrups, isNotNull);
    expect(unstated.seismicStirrups!.computed, isFalse);

    final stated = design(seismic: true);
    expect(stated.seismicStirrups!.endMm, 128);
    expect(stated.seismicStirrups!.midMm, 200);
  });
}
