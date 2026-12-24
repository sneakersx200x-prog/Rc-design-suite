// The steel: every mark, every check, and the two things he named himself.
//
// The crank is the point of the module: the main bars bend at both kinks, and
// the bend has to fit inside the waist. The other point is the one the old
// screen got wrong: the steel over a support is at the TOP, because the moment
// there is negative.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

StairDetail _detail([StairSpaceInput? space, StairInput? base]) {
  final s = space ?? const StairSpaceInput();
  return StairDetailer.detail(
    spaceInput: s,
    base: base ?? const StairInput(fy: 400, fcu: 25, coverMm: 20),
    space: StairSpaceSolver.solve(s),
  );
}

void main() {
  test('the marks a stair is built from', () {
    final d = _detail();
    // N1 last: the nosing bar is practice, and it is its own row so a reader
    // can tell it from the marks a clause asks for.
    expect(d.marks.map((m) => m.mark), [
      'S1',
      'S1A',
      'S2',
      'S3',
      'S4',
      'S5',
      'N1',
    ]);
    final n1 = d.marks.last;
    expect(n1.source, contains('practice — no clause'));
    expect(n1.role, contains('practice — no clause'));
    for (final m in d.marks) {
      expect(m.cutLengthMm, greaterThan(0));
      expect(m.count, greaterThan(0));
      expect(m.source, isNotEmpty);
    }
    expect(d.totalMassKg, greaterThan(0));
  });

  test('the main bar is cranked and its bend fits the waist', () {
    final d = _detail();
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    // One crank, at the bottom kink. The top kink is concave and the bar
    // passes it straight, which is why S1A exists.
    expect(s1.shape, 'two cranks');
    expect(d.crank.angleDeg, greaterThan(0));
    expect(d.crank.bendRadiusMm, 2 * d.barDiaMm);
    expect(d.crank.fits, isTrue);
    expect(d.checks.firstWhere((c) => c.name.contains('Crank')).passes, isTrue);
  });

  test('a waist too thin for the crank refuses', () {
    // 60 mm of waist cannot hold 20 mm of cover, a 12 mm bar and a 4 phi bend.
    final d = _detail(
      null,
      const StairInput(fy: 400, fcu: 25, coverMm: 20, thicknessMm: 60),
    );
    final check = d.checks.firstWhere((c) => c.name.contains('Crank'));
    expect(check.passes, isFalse);
    expect(check.detail, contains('60 mm waist'));
  });

  test('the steel over a support is at the top face', () {
    final d = _detail();
    final s2 = d.marks.firstWhere((m) => m.mark == 'S2');
    expect(s2.position, 'top');
    expect(s2.role.toLowerCase(), contains('top over the support'));
    // And it is not the same number as the bottom bar continued: the two are
    // separate marks and the note says so.
    expect(d.notes.join(' '), contains('top face'));
  });

  test('every provided area is at or over what the design asks', () {
    final d = _detail();
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    final design = d.flights.first.design;
    expect(s1.areaPerMetre + 1e-6, greaterThanOrEqualTo(design.asRequired));
    for (final c in d.checks.where((c) => c.name.contains('provided'))) {
      expect(c.passes, isTrue, reason: c.detail);
    }
  });

  test('a big bar in a short landing fails the anchorage', () {
    // phi 25 at fcu 25 needs more than the four-going landing offers.
    final d = _detail(
      null,
      const StairInput(fy: 400, coverMm: 20, barMm: 25, fcu: 25),
    );
    expect(d.ldMm, greaterThan(d.landingMm));
    final check = d.checks.firstWhere((c) => c.name.contains('Anchorage'));
    expect(check.passes, isFalse);
    expect(check.detail, contains('L_d'));
  });

  test('the landing is designed, not assumed to match the flight', () {
    final d = _detail();
    final s4 = d.marks.firstWhere((m) => m.mark == 'S4');
    expect(s4.role, contains('landing'));
    expect(s4.areaPerMetre, greaterThan(0));
  });

  test('a dog-leg is detailed on both flights and one landing', () {
    final d = _detail();
    expect(d.space.flights, 2);
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    // Seven bars per flight, two flights.
    expect(s1.count, 14);
    final s4 = d.marks.firstWhere((m) => m.mark == 'S4');
    expect(s4.count, greaterThan(0));
  });

  stacked();
  ld();
}

// The stacked-flight clearance is computed per case, not a constant, and the
// landing's bars are checked against the support that carries them.
void stacked() {
  test('the clearance changes with the storey, and is the geometry itself', () {
    final a = _detail(
      const StairSpaceInput(
        openingLengthMm: 4000,
        openingWidthMm: 2800,
        floorHeightMm: 4900,
      ),
    );
    final b = _detail(
      const StairSpaceInput(
        openingLengthMm: 4500,
        openingWidthMm: 2800,
        floorHeightMm: 5300,
      ),
    );
    expect(a.space.flights, 3);
    expect(b.space.flights, 3);
    expect(a.clearanceMm, greaterThan(2100));
    expect(b.clearanceMm, greaterThan(2100));
    // A taller storey with the same flights lifts the third flight higher.
    expect((a.clearanceMm - b.clearanceMm).abs(), greaterThan(50));

    // And it is the geometry: the third flight starts a storey above the first,
    // less its own rise.
    final s = a.space;
    final startOfThird = s.riseMm - s.risersPerFlight.last * s.riserMm;
    expect(startOfThird, closeTo(2 * s.risersPerFlight.first * s.riserMm, 2));
    expect(a.clearanceMm, lessThan(startOfThird));
    expect(a.clearanceMm, greaterThan(startOfThird - a.waistMm - 500));
  });

  test('the landing bars are checked against the support that carries them', () {
    final d = _detail();
    final check = d.checks.firstWhere((c) => c.name.contains('their support'));
    // A phi 12 bar at fcu 25 needs 660 mm straight, and 0.75 of that - 495 mm -
    // when it ends in a 90 degree hook: alpha 0.75 for a 90 degree bend in
    // tension, table 4-7 p 4-52. What the bar has to develop in is the bearing
    // plus the support the landing sits on, 200 + 350 = 550 mm, so the hooked
    // bar develops its length and the check passes.
    //
    // Both numbers are read off the detail, not typed here: the available
    // length is the bearing plus the support, and the needed length is
    // 0.75 x L_d. A test that carried its own copy of either would pass while
    // the check it is testing had moved.
    expect(check.detail, contains('${d.availableMm.round()}'));
    expect(check.detail, contains('${d.ldHookedMm.round()}'));
    expect(d.availableMm, closeTo(d.bearingMm + d.supportMm, 1e-6));
    expect(d.ldHookedMm, closeTo(0.75 * d.ldMm, 1.0));
    expect(d.availableMm, greaterThan(d.ldHookedMm));
    expect(d.ldMm, greaterThan(550));
    expect(check.passes, isTrue);
  });
}

// The development length is a computed number, and it says REVIEW while its
// basis is unconfirmed.
void ld() {
  test('L_d moves with fcu and with fy', () {
    final a = _detail(null, const StairInput(coverMm: 20, fcu: 25, fy: 400));
    final b = _detail(null, const StairInput(coverMm: 20, fcu: 35, fy: 400));
    final c = _detail(null, const StairInput(coverMm: 20, fcu: 25, fy: 500));
    expect(b.ldMm, lessThan(a.ldMm), reason: 'stronger concrete bonds better');
    expect(c.ldMm, greaterThan(a.ldMm), reason: 'stronger steel needs more');
  });

  test('the anchorage cites the safety factors, now that they are read', () {
    final d = _detail();
    final anchorage = d.checks.where((c) => c.name.contains('Anchorage'));
    expect(anchorage, isNotEmpty);
    for (final c in anchorage) {
      // The basis is read: p.3-5, Eq 3-15. Not REVIEW any more, and the page is
      // cited rather than the clause number, because the print numbers its
      // pages inconsistently.
      expect(c.unverified, isFalse, reason: c.name);
      expect(c.source, contains('p.3-5'));
      expect(c.source, contains('Eq 3-15'));
      expect(c.source, contains('1.15'));
      expect(c.source, contains('1.50'));
    }
  });
}
