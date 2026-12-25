import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_solid_part.dart';

void main() {
  group('table (4-4) p.4-6', () {
    test('prints seven grades and no 360', () {
      expect(kTable44.length, 7);
      expect(kTable44.map((r) => r.grade).toList(), [
        240.0,
        350.0,
        400.0,
        420.0,
        500.0,
        600.0,
        700.0,
      ]);
      expect(table44RowFor(360), isNull);
      expect(table44RowFor(400)!.rMax, 0.150);
    });
  });

  group('the cross-check speaks in both directions', () {
    test('a printed grade prints both numbers and the gap', () {
      final part = ribbedSolidPartFor(
        momentKNmPerM: 100,
        shearKNPerM: 60,
        depthMm: 270,
        fcu: 25,
        fy: 400,
      )!;
      expect(part.crossCheck, contains('0.1488'));
      expect(part.crossCheck, contains('0.150'));
      expect(part.crossCheck, contains('-0.79'));
      expect(part.crossCheck, contains('inside'));
    });

    test('fy 360 has no row and says so on the line', () {
      final part = ribbedSolidPartFor(
        momentKNmPerM: 100,
        shearKNPerM: 60,
        depthMm: 270,
        fcu: 25,
        fy: 360,
      )!;
      expect(table44RowFor(360), isNull);
      expect(part.crossCheck, contains('no row in table (4-4)'));
      expect(part.crossCheck, contains('0.1582'));
      expect(part.rFromCd, closeTo(0.158222, 1e-6));
    });

    test('fy 700 agrees exactly', () {
      final part = ribbedSolidPartFor(
        momentKNmPerM: 10,
        shearKNPerM: 5,
        depthMm: 270,
        fcu: 25,
        fy: 700,
      )!;
      expect(part.crossCheck, contains('0.00'));
      expect(part.crossCheck, contains('inside'));
    });
  });

  group('the width', () {
    test('the moment governs when it is the larger', () {
      final part = ribbedSolidPartFor(
        momentKNmPerM: 100,
        shearKNPerM: 60,
        depthMm: 270,
        fcu: 25,
        fy: 400,
      )!;
      expect(part.widthFromMomentMm, closeTo(368.7, 0.5));
      expect(part.widthFromShearMm, closeTo(340.2, 0.5));
      expect(part.governing, 'moment');
      expect(part.widthMm, closeTo(368.7, 0.5));
      expect(part.floorGoverns, isFalse);
    });

    test('the 250 mm practice floor governs a light panel and is named', () {
      final part = ribbedSolidPartFor(
        momentKNmPerM: 10,
        shearKNPerM: 5,
        depthMm: 270,
        fcu: 25,
        fy: 400,
      )!;
      expect(part.widthMm, kSolidPartPracticeMinWidthMm);
      expect(part.governing, 'practice floor');
      expect(part.floorGoverns, isTrue);
      expect(part.practiceFloorMm, 250);
    });

    test('q_cu is the code 0.16 sqrt(fcu/gammaC), in N/mm2', () {
      // 0.16 * sqrt(25/1.5) = 0.6532 N/mm2 = 653 kN/m2, not 0.16 kN/m2.
      final part = ribbedSolidPartFor(
        momentKNmPerM: 0,
        shearKNPerM: 100,
        depthMm: 270,
        fcu: 25,
        fy: 400,
      )!;
      final capacityKNPerM = 100 / part.widthFromShearMm * 1000;
      expect(capacityKNPerM, closeTo(176.4, 0.5));
    });

    test('nothing is sized from a missing depth', () {
      expect(
        ribbedSolidPartFor(
          momentKNmPerM: 100,
          shearKNPerM: 60,
          depthMm: 0,
          fcu: 25,
          fy: 400,
        ),
        isNull,
      );
    });
  });
}
