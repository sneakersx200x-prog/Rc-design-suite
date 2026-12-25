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
    // D = 6 phi for a high-grade bar up to 25 mm, printed 4-52, so the radius
    // is 3 phi. It was 2 phi - a bend tighter than the page allows.
    expect(d.crank.bendRadiusMm, 3 * d.barDiaMm);
    expect(
      d.crank.depthNeededMm,
      closeTo(d.coverMm + d.barDiaMm + 6 * d.barDiaMm, 1e-9),
    );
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
    // The support is the project's number now. It was a `const 350.0` inside
    // the detailer, and that invented width is what made this check pass: at
    // bearing 200 it reported 550 mm of anchorage, while a 250 mm beam gives
    // 450. A width nobody stated is not 350 and it is not zero - it is a
    // failure that names the missing number.
    final unstated = _detail();
    final unstatedCheck = unstated.checks.firstWhere(
      (c) => c.name.contains('their support'),
    );
    expect(unstatedCheck.passes, isFalse);
    expect(unstatedCheck.detail, contains('not stated'));

    // A phi 12 bar at fcu 25 needs 660 mm straight, and 0.75 of that - 495 mm -
    // when it ends in a 90 degree hook: alpha 0.75 for a 90 degree bend in
    // tension, table 4-7 p 4-52. The bar develops into the bearing plus the
    // support, 200 + 250 = 450 mm, so the hooked bar is 45 mm short.
    final beam250 = _detail(
      null,
      const StairInput(fy: 400, fcu: 25, coverMm: 20, supportWidthMm: 250),
    );
    final fail = beam250.checks.firstWhere(
      (c) => c.name.contains('their support'),
    );
    expect(beam250.availableMm, closeTo(450, 1e-6));
    expect(beam250.ldHookedMm, closeTo(0.75 * beam250.ldMm, 1.0));
    expect(fail.passes, isFalse);
    expect(fail.detail, contains('450'));
    expect(fail.detail, contains('495'));
    expect(fail.detail, contains('short by 45'));
    // The least change that passes, in the same model the check judges: a
    // 90 degree hook plus a 300 mm support (500 mm of anchorage), because the
    // hook alone leaves the 250 mm support 45 mm short and without a hook the
    // support would have to be 460 mm.
    expect(fail.detail, contains('300 mm support'));
    expect(fail.detail, contains('460 mm'));

    // The same bar with a support that develops it passes, and the numbers on
    // the row are the ones the check used.
    final wide = _detail(
      null,
      const StairInput(fy: 400, fcu: 25, coverMm: 20, supportWidthMm: 300),
    );
    final pass = wide.checks.firstWhere(
      (c) => c.name.contains('their support'),
    );
    expect(wide.availableMm, closeTo(wide.bearingMm + 300, 1e-6));
    expect(pass.passes, isTrue);
    expect(pass.detail, contains('${wide.availableMm.round()}'));
    expect(pass.detail, contains('${wide.ldHookedMm.round()}'));
  });

  test('the beam at the landing level is required, not asked about', () {
    // The reference lists it first among the four things a stair's beam system
    // carries, and says why: it carries the stair even where the flat slab
    // beside it needs no beam (pp.200, 202). An unstated support is therefore a
    // failure with a name, not an amber "cannot tell".
    final unstated = _detail();
    final c = unstated.checks.firstWhere(
      (x) => x.name.contains('landing level'),
    );
    expect(c.passes, isFalse);
    expect(c.unverified, isFalse);
    expect(c.detail, contains('no support at the landing level is stated'));

    final slabOnly = _detail(
      null,
      const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        landingSupport: LandingSupport.slabOnly,
      ),
    );
    final onSlab = slabOnly.checks.firstWhere(
      (x) => x.name.contains('landing level'),
    );
    expect(onSlab.passes, isFalse);
    expect(onSlab.detail, contains('cannot carry a flight'));

    for (final s in [LandingSupport.beam, LandingSupport.wall]) {
      final d = _detail(
        null,
        StairInput(fy: 400, fcu: 25, coverMm: 20, landingSupport: s),
      );
      final ok = d.checks.firstWhere((x) => x.name.contains('landing level'));
      expect(ok.passes, isTrue, reason: s.name);
    }
  });

  test('every number on the screen carries one of the two tags', () {
    final d = _detail();
    for (final c in d.checks) {
      expect(c.tag, isNotNull, reason: c.name);
      expect(c.tag.label, anyOf('CODE-VERIFIED', 'ARITHMETIC ONLY'));
    }
    // The two rows whose rule was read at its printed page are the anchorage
    // rows: Eq 4-66 on 4-50 and item ج on 4-51.
    final anchored = d.checks.firstWhere(
      (c) => c.name.contains('their support'),
    );
    expect(anchored.tag, StairTag.codeVerified);
    final intoLanding = d.checks.firstWhere(
      (c) => c.name.contains('Anchorage into the landing'),
    );
    expect(intoLanding.tag, StairTag.codeVerified);
    // The geometry limits are the building code's, and the article number of
    // that code is unconfirmed, so they are arithmetic only.
    final riser = d.checks.firstWhere(
      (c) => c.name.startsWith('Riser, maximum'),
    );
    expect(riser.tag, StairTag.arithmeticOnly);
  });
  test('the drop: no drop is said in words, and a short one names its fix', () {
    // No drop is not a zero to divide by: the row says so, and it passes
    // because the ordinary stair starts at floor level.
    final none = _detail();
    final row = none.checks.firstWhere((c) => c.name.contains('Drop at'));
    expect(row.passes, isTrue);
    expect(row.detail, contains('no drop is entered'));

    // A drop of 300 mm leaves 275 mm below the cover against 495 mm of hooked
    // anchorage: short, and the row says by how much and what passes.
    final short = _detail(
      null,
      const StairInput(fy: 400, fcu: 25, coverMm: 25, dropMm: 300),
    );
    final fail = short.checks.firstWhere((c) => c.name.contains('in the drop'));
    expect(fail.passes, isFalse);
    expect(fail.detail, contains('275'));
    expect(fail.detail, contains('495'));
    expect(fail.detail, contains('short by 220'));
    expect(fail.detail, contains('520')); // the drop that just covers it
    expect(fail.tag, StairTag.codeVerified);

    // Deep enough and it passes, with the same two numbers on the row.
    final deep = _detail(
      null,
      const StairInput(fy: 400, fcu: 25, coverMm: 25, dropMm: 520),
    );
    final pass = deep.checks.firstWhere((c) => c.name.contains('in the drop'));
    expect(pass.passes, isTrue);
    expect(pass.detail, contains('495'));
  });

  test('a saw-tooth is detailed as its own section, not as a waist slab', () {
    // This test used to hold the opposite rule: a saw-tooth was called the
    // inclined slab itself, so it carried the waist slab's marks. It is not:
    // its soffit falls to t2 at every riser, its section is t_av, and its steel
    // is counted per step. A waist-slab schedule on a saw-tooth section is a
    // schedule for a different stair.
    final waist = _detail(
      null,
      const StairInput(fy: 400, fcu: 25, coverMm: 20),
    );
    final saw = _detail(
      null,
      const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        type: StairType.sawTooth,
        toothNoseMm: 150,
        toothRiserMm: 210,
      ),
    );
    expect(saw.refused, isFalse);
    expect(saw.type, StairType.sawTooth);
    expect(saw.marks.map((m) => m.mark), isNot(waist.marks.map((m) => m.mark)));
    expect(saw.marks.map((m) => m.mark), ['T1', 'T2', 'T3', 'T4', 'T5', 'T6']);
    // Same geometry, different weight: the saw-tooth has no fill over the
    // waist, so its own weight is the step volume, and the factored load moves.
    final a = StairEngine.run(const StairInput(fy: 400, fcu: 25, coverMm: 20));
    final b = StairEngine.run(
      const StairInput(
        fy: 400,
        fcu: 25,
        coverMm: 20,
        type: StairType.sawTooth,
        toothNoseMm: 150,
        toothRiserMm: 210,
      ),
    );
    expect(b.selfWeightKnm2, isNot(closeTo(a.selfWeightKnm2, 0.01)));
    expect(
      saw.flights.first.design.factoredKnm2,
      isNot(closeTo(waist.flights.first.design.factoredKnm2, 0.01)),
    );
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
