// The space solver, at its limits and at one millimetre past them.
//
// He asked for the tread and riser limits to refuse, not warn: «القيود تتنفذ
// كرفض مش كتحذير». So each test here is a boundary: the value at the limit
// passes, the value one millimetre past it refuses, and the refusal names the
// limit and both numbers.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

void main() {
  group('the riser and going limits, at the boundary', () {
    test('a 170 mm riser passes, 171 refuses', () {
      expect(StairSpaceSolver.acceptsRiserAndGoing(170, 280), isTrue);
      expect(StairSpaceSolver.acceptsRiserAndGoing(171, 280), isFalse);
    });

    test('a 270 mm going passes, 269 refuses', () {
      // At a 170 riser both are inside the comfort band, so the going is the
      // only thing that decides.
      expect(StairSpaceSolver.acceptsRiserAndGoing(170, 270), isTrue);
      expect(StairSpaceSolver.acceptsRiserAndGoing(170, 269), isFalse);
    });

    test('2R + T at 600 and 640 passes, one millimetre past refuses', () {
      // 2 x 165 + 270 = 600, the bottom of the band.
      expect(StairSpaceSolver.acceptsRiserAndGoing(165, 270), isTrue);
      // 2 x 164.5 + 270 = 599.
      expect(StairSpaceSolver.acceptsRiserAndGoing(164.5, 270), isFalse);
      // 2 x 160 + 320 = 640, the top of the band.
      expect(StairSpaceSolver.acceptsRiserAndGoing(160, 320), isTrue);
      // 2 x 160.5 + 320 = 641.
      expect(StairSpaceSolver.acceptsRiserAndGoing(160.5, 320), isFalse);
    });

    test('a going wider than 320 mm refuses even inside the comfort band', () {
      // 2 x 140 + 321 = 601, in the band, but the going is past its own limit.
      expect(StairSpaceSolver.acceptsRiserAndGoing(140, 321), isFalse);
    });
  });

  group('the solver, from the space', () {
    const small = StairSpaceInput();

    test('a 3.60 x 2.60 m well with a 3.00 m storey gives two flights', () {
      final r = StairSpaceSolver.solve(small);
      expect(r.fits, isTrue);
      expect(r.layout, StairLayout.dogLeg);
      expect(r.totalRisers, 18);
      expect(r.risersPerFlight, [9, 9]);
      expect(r.riserMm, lessThanOrEqualTo(170));
      expect(r.treadMm, greaterThanOrEqualTo(270));
      expect(r.comfortMm, inInclusiveRange(600, 640));
      expect(
        r.requiredLengthMm,
        lessThanOrEqualTo(small.openingLengthMm + 0.5),
      );
      expect(r.requiredWidthMm, lessThanOrEqualTo(small.openingWidthMm + 0.5));
    });

    test('a long well gets one straight flight, not two', () {
      final r = StairSpaceSolver.solve(
        small.copyWith(openingLengthMm: 5500, openingWidthMm: 1300),
      );
      expect(r.layout, StairLayout.straight);
      expect(r.risersPerFlight, [18]);
    });

    test('the opening at the limit fits, 60 mm under it refuses', () {
      final need = StairSpaceSolver.solve(small).requiredLengthMm;
      final atLimit = StairSpaceSolver.solve(
        small.copyWith(openingLengthMm: need),
      );
      expect(atLimit.fits, isTrue);

      final under = StairSpaceSolver.solve(
        small.copyWith(openingLengthMm: need - 60),
      );
      expect(under.fits, isFalse);
      expect(under.refusals, isNotEmpty);
      // The refusal names the number it needed and the number it was short by.
      final message = under.refusals.map((r) => r.message).join(' ');
      expect(message, contains('3.56'));
      expect(message, contains('0.06'));
    });

    test('a stair narrower than the code width refuses, 1 mm short', () {
      final ok = StairSpaceSolver.solve(small.copyWith(stairWidthMm: 1100));
      expect(
        ok.refusals.any((r) => r.rule == StairRules.widthMinUpToFourUnits),
        isFalse,
      );

      final short = StairSpaceSolver.solve(small.copyWith(stairWidthMm: 1099));
      expect(short.fits, isFalse);
      final refusal = short.refusals.firstWhere(
        (r) => r.rule == StairRules.widthMinUpToFourUnits,
      );
      expect(refusal.message, contains('1099'));
      expect(refusal.message, contains('1100'));
      expect(refusal.rule.source, StairRuleSource.code);
    });

    test('more than four units on the floor asks 1.30 m, and refuses 1.29', () {
      // A well wide enough for two 1.30 m flights, so the width rule is the
      // only thing that can refuse.
      final roomy = small.copyWith(openingLengthMm: 5500, openingWidthMm: 2800);
      final ok = StairSpaceSolver.solve(
        roomy.copyWith(unitsPerFloor: 6, stairWidthMm: 1300),
      );
      expect(ok.refusals, isEmpty);

      final short = StairSpaceSolver.solve(
        roomy.copyWith(unitsPerFloor: 6, stairWidthMm: 1299),
      );
      expect(short.fits, isFalse);
      expect(short.refusals.first.rule, StairRules.widthMinOverFourUnits);
    });

    test('low headroom refuses and names 2100', () {
      // The clear height is the storey less the waist on the slope and the
      // finishes. A finish deep enough to eat the clearance is a stand-in for a
      // stair that passes under a landing.
      final r = StairSpaceSolver.solve(small.copyWith(finishesMm: 900));
      expect(r.headroomMm, lessThan(2100));
      expect(r.fits, isFalse);
      final refusal = r.refusals.firstWhere(
        (rule) => rule.rule == StairRules.headroomMin,
      );
      expect(refusal.message, contains('2100'));
    });

    test(
      'a rise that no compliant step divides refuses instead of printing one',
      () {
        final r = StairSpaceSolver.solve(
          const StairSpaceInput(floorHeightMm: 200),
        );
        expect(r.fits, isFalse);
        expect(r.refusals, isNotEmpty);
      },
    );

    test('the verdict is one sentence with the numbers in it', () {
      final r = StairSpaceSolver.solve(small);
      expect(r.verdict.startsWith('Fits:'), isTrue);
      // One sentence: no full stop followed by a capital, which is how a second
      // sentence would start.
      expect(RegExp(r'\. [A-Z]').hasMatch(r.verdict), isFalse);
      expect(r.verdict, contains('167 mm'));
      expect(r.verdict, contains('297 mm'));
      expect(r.verdict, contains('630'));
    });

    test('every limit carries a source, code or practice', () {
      for (final rule in [
        StairRules.riserMax,
        StairRules.treadMin,
        StairRules.risersPerFlightMax,
        StairRules.landingTreadsMin,
        StairRules.headroomMin,
        StairRules.widthMinUpToFourUnits,
        StairRules.comfortMin,
        StairRules.comfortMax,
        StairRules.treadMax,
        StairRules.riserMin,
      ]) {
        expect(rule.citation, isNotEmpty);
        expect(rule.value, greaterThan(0));
      }
      expect(StairRules.riserMax.source, StairRuleSource.code);
      expect(StairRules.comfortMin.source, StairRuleSource.practice);
    });
  });

  threeFlights();
}

// Three flights: a storey too tall for two, and the third flight costs no more
// room because it sits over the first.
void threeFlights() {
  test('a 4.90 m storey needs three flights and still fits the same well', () {
    const room = StairSpaceInput(
      openingLengthMm: 4000,
      openingWidthMm: 2800,
      floorHeightMm: 4900,
    );
    final r = StairSpaceSolver.solve(room);
    expect(r.totalRisers, 29);
    expect(r.flights, 3);
    expect(r.risersPerFlight, [10, 10, 9]);
    expect(r.fits, isTrue);
    expect(r.requiredWidthMm, lessThanOrEqualTo(room.openingWidthMm + 0.5));
    expect(r.verdict, contains('three flights'));
  });

  test('the third flight is detailed with two landings', () {
    const room = StairSpaceInput(
      openingLengthMm: 4000,
      openingWidthMm: 2800,
      floorHeightMm: 4900,
    );
    final d = StairDetailer.detail(
      spaceInput: room,
      base: const StairInput(fy: 400, fcu: 25, coverMm: 20),
      space: StairSpaceSolver.solve(room),
    );
    expect(d.flights.length, 3);
    expect(d.space.flights, 3);
    final s1 = d.marks.firstWhere((m) => m.mark == 'S1');
    expect(s1.count, greaterThan(14));
  });
}
