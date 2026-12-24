import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';
import 'package:astruct/seismic_engine.dart';

// cl 6-8-2-2-2, printed p.6-84: in a seismic beam the first link sits 50 mm
// from the face of the support; the critical region takes the least of h/4,
// 8 × the smallest longitudinal bar, 24 × the link diameter and 200 mm; the
// rest of the span takes the lesser of h/2 and 200 mm.
//
// The numbers below are worked by hand, so a return to a single 200, or a
// spacing printed when a dimension was never given, fails here.
//
// Every call now names its ductility grade and its f_y. Before that, the engine
// took the limited grade's rule whatever the frame was designed to, so a beam
// in an adequate-ductility frame was given the 200 mm cap where cl 6-8-2-3-1
// asks for 150. The grade is not the same question as 'is this beam in the
// frame': that flag decides whether any critical region exists, and the grade
// decides which clause sets its numbers.

void main() {
  test('a 600 deep beam with 16 mm bars and 8 mm links', () {
    final r = seismicStirrupLimits(
      seismic: true,
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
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
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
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
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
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
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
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
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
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
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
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
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
      depthMm: 600,
      smallestLongitudinalMm: 16,
      stirrupMm: 8,
    );
    expect(unknown.computed, isFalse);
    expect(unknown.note, contains('not stated'));

    final ordinary = seismicStirrupLimits(
      seismic: false,
      ductility: DuctilityLevel.limited,
      fyMpa: 420,
      depthMm: 600,
      smallestLongitudinalMm: 16,
      stirrupMm: 8,
    );
    expect(ordinary.computed, isFalse);
    expect(ordinary.note, contains('not a seismic beam'));
  });

  test('the design carries the limits, and stays null when unstated', () {
    BeamResult design({bool? seismic, DuctilityLevel? ductility}) => designBeam(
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
      ductility: ductility,
    );

    final unstated = design();
    expect(unstated.seismicStirrups, isNotNull);
    expect(unstated.seismicStirrups!.computed, isFalse);

    // Stated as seismic, grade stated: the limited clause's numbers.
    final stated = design(seismic: true, ductility: DuctilityLevel.limited);
    expect(stated.seismicStirrups!.endMm, 128);
    expect(stated.seismicStirrups!.midMm, 200);

    // Stated as seismic, grade NOT stated: no spacing. This used to fall back
    // to the limited clause and print 128, which is a number from a clause the
    // frame may not be designed to.
    final noGrade = design(seismic: true);
    expect(noGrade.seismicStirrups!.computed, isFalse);
    expect(
      noGrade.seismicStirrups!.note,
      contains('ductility grade is not stated'),
    );
  });

  test('the grade picks the clause, and f_y 500 runs the other way', () {
    // The same beam, four times: the two grades and the two steel grades. This
    // is the test that keeps anyone from writing "adequate is always stricter":
    // at f_y 500 the adequate clause allows 6 d_b where the limited clause
    // keeps 8 d_b, so it is the wider rule there and the tighter one on the cap.
    SeismicStirrupLimits run(DuctilityLevel d, double fy) =>
        seismicStirrupLimits(
          seismic: true,
          ductility: d,
          fyMpa: fy,
          depthMm: 1200,
          smallestLongitudinalMm: 25,
          stirrupMm: 10,
        );

    // limited, 420: h/4 = 300, 8 d_b = 200, 24 d_s = 240, cap 200 -> 200.
    expect(run(DuctilityLevel.limited, 420).endMm, 200);
    // limited, 500: the clause does not split on f_y, so it is still 8 d_b.
    expect(run(DuctilityLevel.limited, 500).endMm, 200);
    // adequate, 420: 8 d_b = 200 against the 150 cap -> 150.
    final a420 = run(DuctilityLevel.adequate, 420);
    expect(a420.endMm, 150);
    expect(a420.governing, '150 mm');
    // adequate, 500: 6 d_b = 150, the same number by a different term.
    final a500 = run(DuctilityLevel.adequate, 500);
    expect(a500.endMm, 150);
    // And the cap is what the grade changes: 200 against 150.
    expect(run(DuctilityLevel.limited, 420).midMm, 200);
    expect(run(DuctilityLevel.adequate, 420).midMm, 200);

    // The table carries the source on every row, and the column rule is a row
    // that says it does not apply to beams.
    final rows = a420.table;
    expect(rows, isNotEmpty);
    for (final row in rows) {
      expect(row.source, isNotEmpty, reason: row.requirement);
    }
    expect(
      rows.any((r) => r.value.contains('column rule, cl 6-8-2-2-3(a)')),
      isTrue,
    );
    // The adequate clause's lap rule is a row, because it turns into steel.
    expect(rows.any((r) => r.requirement == 'laps'), isTrue);
  });

  test('a seismic beam with no grade stated gets no spacing, not the '
      'limited one', () {
    final r = seismicStirrupLimits(
      seismic: true,
      ductility: null,
      fyMpa: 420,
      depthMm: 600,
      smallestLongitudinalMm: 16,
      stirrupMm: 8,
    );
    expect(r.endMm, isNull);
    expect(r.note, contains('ductility grade is not stated'));
  });
}
