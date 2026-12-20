import 'package:engineering_core/engineering_core.dart';
import 'package:test/test.dart';

void main() {
  group('ECP 203-2025 material properties', () {
    test('fcd at fcu = 30 is 13.4 MPa (Loads!C5)', () {
      final r = Ecp203Materials.fcdMpa(30);
      expect(r.status, CalcStatus.pass);
      expect(r.value, closeTo(13.4, 1e-12));
    });

    test('fyd at fy = 400 is 347.826087 MPa (Loads!C6)', () {
      final r = Ecp203Materials.fydMpa(400);
      expect(r.status, CalcStatus.pass);
      expect(r.value, closeTo(347.826086956522, 1e-9));
    });

    test('Ec at fcu = 30 is 24099.79253 MPa (Loads!C13)', () {
      final r = Ecp203Materials.ecMpa(30);
      expect(r.status, CalcStatus.pass);
      expect(r.value, closeTo(24099.7925302273, 1e-6));
    });

    test('balanced xi at fy = 400 is 0.633027 (Loads!C14)', () {
      final r = Ecp203Materials.balancedXi(400);
      expect(r.status, CalcStatus.pass);
      expect(r.value, closeTo(0.63302752293578, 1e-12));
    });

    test('zero or negative fcu is INVALID INPUT, not a number', () {
      expect(Ecp203Materials.fcdMpa(0).status, CalcStatus.invalidInput);
      expect(Ecp203Materials.fcdMpa(-30).status, CalcStatus.invalidInput);
      expect(Ecp203Materials.fcdMpa(0).value, isNull);
    });

    test('fcu outside the tabulated range returns REVIEW with the value', () {
      final r = Ecp203Materials.fcdMpa(50);
      expect(r.status, CalcStatus.review);
      expect(r.value, closeTo(0.67 * 50 / 1.5, 1e-12));
      expect(r.reason, contains('outside the tabulated'));
    });

    test('an unverified steel grade returns REVIEW', () {
      final r = Ecp203Materials.fydMpa(500);
      expect(r.status, CalcStatus.review);
      expect(r.reason, contains('not one of the grades'));
    });
  });
}
