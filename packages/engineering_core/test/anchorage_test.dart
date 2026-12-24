import 'package:engineering_core/engineering_core.dart';
import 'package:test/test.dart';

void main() {
  group('ld_tens (ECP 203-2025 Table 4-9)', () {
    test('fy = 400, fcu = 30 gives 50 bar diameters', () {
      final r = Ecp203Anchorage.ldTens(400, 30);
      expect(r.status, CalcStatus.pass);
      expect(r.value, 50);
    });

    test('fy = 240 uses the low-grade table: 35 at fcu = 30', () {
      expect(Ecp203Anchorage.ldTens(240, 30).value, 35);
    });

    test('fcu band boundaries follow Excel MATCH semantics', () {
      expect(Ecp203Anchorage.ldTens(400, 20).value, 60);
      expect(Ecp203Anchorage.ldTens(400, 24.9).value, 60);
      expect(Ecp203Anchorage.ldTens(400, 25).value, 55);
      expect(Ecp203Anchorage.ldTens(400, 45).value, 40);
      expect(Ecp203Anchorage.ldTens(400, 60).value, 40);
    });

    test(
      'a 500 grade returns REVIEW, never a guessed row (known defect D7)',
      () {
        final r = Ecp203Anchorage.ldTens(500, 30);
        expect(r.status, CalcStatus.review);
        expect(r.value, isNull);
        expect(r.reason, contains('no verified row above 420'));
      },
    );

    test('fcu outside the tabulated bands returns REVIEW', () {
      expect(Ecp203Anchorage.ldTens(400, 50).status, CalcStatus.review);
    });

    test('negative fcu is INVALID INPUT', () {
      expect(Ecp203Anchorage.ldTens(400, -1).status, CalcStatus.invalidInput);
    });
  });

  group('development length', () {
    test('fy = 400, fcu = 30, 16 mm bar gives 800 mm (Beams!FL8)', () {
      final r = Ecp203Anchorage.developmentLengthMm(
        fyMpa: 400,
        fcuMpa: 30,
        barDiameterMm: 16,
      );
      expect(r.status, CalcStatus.pass);
      expect(r.value, closeTo(800, 1e-9));
      expect(r.reason, contains('ld_tens*d_b'));
    });

    test('the 300 mm floor governs small bars', () {
      final r = Ecp203Anchorage.developmentLengthMm(
        fyMpa: 240,
        fcuMpa: 30,
        barDiameterMm: 6,
      );
      expect(r.value, closeTo(300, 1e-9));
      expect(r.reason, contains('300 mm'));
    });

    test('a 500 grade propagates REVIEW through the length', () {
      final r = Ecp203Anchorage.developmentLengthMm(
        fyMpa: 500,
        fcuMpa: 30,
        barDiameterMm: 16,
      );
      expect(r.status, CalcStatus.review);
      expect(r.value, isNull);
    });

    test('zero bar diameter is INVALID INPUT', () {
      expect(
        Ecp203Anchorage.developmentLengthMm(
          fyMpa: 400,
          fcuMpa: 30,
          barDiameterMm: 0,
        ).status,
        CalcStatus.invalidInput,
      );
    });
  });
}
