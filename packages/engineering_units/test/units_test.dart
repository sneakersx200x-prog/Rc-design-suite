import 'package:engineering_units/engineering_units.dart';
import 'package:test/test.dart';

void main() {
  group('dimensions', () {
    test('force / area is stress', () {
      expect(Dimension.force / Dimension.area, Dimension.stress);
    });
    test('force * length is moment', () {
      expect(Dimension.force * Dimension.length, Dimension.moment);
    });
    test('length / length is dimensionless', () {
      expect(Dimension.length / Dimension.length, Dimension.none);
    });
  });

  group('unit conversion', () {
    test('1 kN = 1000 N', () {
      final q = Units.kilonewton.of(1);
      expect(q.si, closeTo(1000, 1e-9));
      expect(Units.newton.from(q), closeTo(1000, 1e-9));
    });
    test('1 MPa = 1 N/mm2 = 1e6 Pa', () {
      final mpa = Units.megapascal.of(30);
      expect(mpa.si, closeTo(30e6, 1e-3));
      expect(mpa.dimension, Dimension.stress);
      expect(Units.pascal.from(mpa), closeTo(30e6, 1e-3));
    });
    test('mm and m round-trip', () {
      final q = Units.millimetre.of(1500);
      expect(Units.metre.from(q), closeTo(1.5, 1e-12));
      expect(Units.millimetre.from(Units.metre.of(1.5)), closeTo(1500, 1e-9));
    });
    test('bar area 16 mm = 201.06 mm2 in m2', () {
      final a = Units.squareMillimetre.of(201.0619298);
      expect(a.si, closeTo(2.010619298e-4, 1e-15));
    });
    test('unknown symbol is rejected', () {
      expect(() => Units.bySymbol('furlong'), throwsArgumentError);
    });
  });

  group('quantity safety', () {
    test('adding different dimensions throws', () {
      expect(() => Units.newton.of(1) + Units.metre.of(1), throwsArgumentError);
    });
    test('same dimension adds in SI', () {
      final s = Units.kilonewton.of(1) + Units.newton.of(500);
      expect(Units.newton.from(s), closeTo(1500, 1e-9));
    });
    test('multiplying stress by area gives force', () {
      final f = Units.megapascal
          .of(13.4)
          .multiply(Units.squareMillimetre.of(1000));
      expect(f.dimension, Dimension.force);
      expect(Units.kilonewton.from(f), closeTo(13.4, 1e-9));
    });
    test('division by zero is refused', () {
      expect(() => Units.newton.of(1) / 0, throwsArgumentError);
    });
    test('comparing across dimensions throws', () {
      expect(
        () => Units.newton.of(1).equalsWithin(Units.metre.of(1), 0.1),
        throwsArgumentError,
      );
    });
  });
}
