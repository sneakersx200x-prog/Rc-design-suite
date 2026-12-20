// Parity against build311 (sha256 28718e2cb740cd227f16c52ce693b3411db707fed2100665847ada485a4337fa).
// No number this test holds moved between build280 and build311.
import 'package:flutter_test/flutter_test.dart';
import 'package:rc_design_suite_app/slab_engine.dart';

void main() {
  group('one-way panel design (Slabs rows 24..59)', () {
    PanelResult panel({int continuity = 1, double span = 5, double other = 11}) =>
        designOneWayPanel(
          spanM: span,
          otherSpanM: other,
          wu: 12.853,
          fcu: 30,
          fy: 400,
          thickness: 140,
          cover: 20,
          barDiameter: 10,
          continuity: continuity,
        );

    test('simply supported panel: M+ = wu L^2 / 8, no negative moment', () {
      final r = panel(continuity: 0);
      expect(r.applicable, isTrue);
      expect(r.mPos, closeTo(12.853 * 25 / 8, 1e-9));
      expect(r.mNeg, 0);
      expect(r.asNeg, 0);
    });

    test('one end continuous: M+ and M- both wu L^2 / 10', () {
      final r = panel(continuity: 1);
      expect(r.mPos, closeTo(12.853 * 25 / 10, 1e-9));
      expect(r.mNeg, closeTo(12.853 * 25 / 10, 1e-9));
    });

    test('both ends continuous: wu L^2 / 12', () {
      final r = panel(continuity: 2);
      expect(r.mPos, closeTo(12.853 * 25 / 12, 1e-9));
      expect(r.mNeg, closeTo(12.853 * 25 / 12, 1e-9));
    });

    test('Mu,lim matches Slabs!AK24 = 39.56005888', () {
      expect(panel().muLim, closeTo(39.56005888, 1e-6));
    });

    test('steel is at least the minimum 210 mm2/m', () {
      expect(panel(continuity: 2, span: 2).asPos, closeTo(210, 1e-6));
    });

    test('flexure solves As = fcd b x / fyd from the moment', () {
      final r = panel(continuity: 1);
      // x = d - sqrt(d^2 - 2M*1e6/(fcd*b)); As = fcd*b*x/fyd
      const d = 115.0, fcd = 13.4, fyd = 400 / 1.15;
      final m = 12.853 * 25 / 10;
      final x = d - _sqrtLocal(d * d - 2 * m * 1e6 / (fcd * 1000));
      expect(r.asPos, closeTo(fcd * 1000 * x / fyd, 1e-6));
    });

    test('shear: q = wu L / 2 with the 1.15 continuity factor', () {
      final r = panel(continuity: 1);
      final qKnm = 12.853 * 5 / 2 * 1.15;
      expect(r.q, closeTo(qKnm * 1000 / (1000 * 115), 1e-9));
      expect(r.shearOk, isTrue);
    });

    test('a two-way panel is refused, not silently designed as one-way', () {
      final r = panel(span: 5, other: 6);
      expect(r.applicable, isFalse);
      expect(r.note, contains('two-way'));
      expect(r.asPos, 0);
    });

    test('a short panel still respects the flexural limit', () {
      final r = panel(span: 4, other: 9);
      expect(r.flexureOk, isTrue);
    });
  });
}

double _sqrtLocal(double v) {
  var g = v / 2;
  for (var i = 0; i < 80; i++) {
    g = 0.5 * (g + v / g);
  }
  return g;
}
