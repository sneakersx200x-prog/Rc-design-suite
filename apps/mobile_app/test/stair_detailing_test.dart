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
    base: base ?? const StairInput(),
    space: StairSpaceSolver.solve(s),
  );
}

void main() {
  test('the marks a stair is built from', () {
    final d = _detail();
    expect(d.marks.map((m) => m.mark), ['S1', 'S2', 'S3', 'S4', 'S5']);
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
    expect(s1.shape, 'crank');
    expect(d.crank.angleDeg, greaterThan(0));
    expect(d.crank.bendRadiusMm, 2 * d.barDiaMm);
    expect(d.crank.fits, isTrue);
    expect(d.checks.firstWhere((c) => c.name.contains('Crank')).passes, isTrue);
  });

  test('a waist too thin for the crank refuses', () {
    // 60 mm of waist cannot hold 20 mm of cover, a 12 mm bar and a 4 phi bend.
    final d = _detail(null, const StairInput(thicknessMm: 60));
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
      const StairInput(barMm: 25, fcu: 25),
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
}
