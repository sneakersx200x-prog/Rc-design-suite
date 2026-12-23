// Closed-form checks for the influence / internal-force engine. The same
// numbers are printed as a table by tool/influence_check.dart; this file makes
// them part of the suite.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';
import 'package:astruct/influence/influence_line.dart';
import 'package:astruct/influence/truss_model.dart';
import 'package:astruct/influence/truss_solver.dart';

void main() {
  group('simple beam, moving concentrated load', () {
    const L = 6.0, P = 10.0;

    test('reactions follow P(L-a)/L and Pa/L at two load positions', () {
      for (final a in [2.5, 4.5]) {
        final s = solveBeam(
          BeamModel(
            spans: const [L],
            supports: const [SupportKind.pin, SupportKind.roller],
            loads: [BeamLoad.point(a, P)],
          ),
        );
        expect(s.ok, isTrue, reason: s.error);
        expect(s.reactions[0], closeTo(P * (L - a) / L, 1e-9));
        expect(s.reactions[1], closeTo(P * a / L, 1e-9));
      }
    });

    test('Mmax = PL/4 at midspan', () {
      final s = solveBeam(
        BeamModel(
          spans: const [L],
          supports: const [SupportKind.pin, SupportKind.roller],
          loads: const [BeamLoad.point(3, P)],
        ),
      );
      final d = s.diagram();
      expect(d.maxM, closeTo(P * L / 4, 1e-6));
      expect(d.xAtMaxM, closeTo(3, 1e-5));
    });

    test('Mmax = Pab/L under an off-centre load', () {
      const a = 2.5;
      final s = solveBeam(
        BeamModel(
          spans: const [L],
          supports: const [SupportKind.pin, SupportKind.roller],
          loads: const [BeamLoad.point(a, P)],
        ),
      );
      expect(s.diagram().maxM, closeTo(P * a * (L - a) / L, 1e-6));
      expect(s.diagram().xAtMaxM, closeTo(a, 1e-5));
    });
  });

  group('other support conditions', () {
    test('cantilever: M at the fix is -PL', () {
      final s = solveBeam(
        BeamModel(
          spans: const [3],
          supports: const [SupportKind.fixed, null],
          loads: const [BeamLoad.point(3, 8)],
        ),
      );
      expect(s.reactions[0], closeTo(8, 1e-9));
      expect(s.momentAt(1e-6), closeTo(-24, 1e-4));
    });

    test('cantilever with w: M at the fix is -wL^2/2', () {
      final s = solveBeam(
        BeamModel(
          spans: const [3],
          supports: const [SupportKind.fixed, null],
          loads: const [BeamLoad.uniform(0, 3, 4)],
        ),
      );
      expect(s.reactions[0], closeTo(12, 1e-9));
      expect(s.momentAt(1e-6), closeTo(-18, 1e-4));
    });

    test('propped cantilever: 5wL/8, 3wL/8, -wL^2/8, 9wL^2/128 at 5L/8', () {
      const L = 6.0, w = 6.0;
      final s = solveBeam(
        BeamModel(
          spans: const [L],
          supports: const [SupportKind.fixed, SupportKind.roller],
          loads: const [BeamLoad.uniform(0, L, w)],
        ),
      );
      expect(s.reactions[0], closeTo(5 * w * L / 8, 1e-9));
      expect(s.reactions[1], closeTo(3 * w * L / 8, 1e-9));
      expect(s.momentAt(1e-6), closeTo(-w * L * L / 8, 1e-4));
      expect(s.diagram().maxM, closeTo(9 * w * L * L / 128, 1e-9));
      expect(s.diagram().xAtMaxM, closeTo(5 * L / 8, 1e-5));
    });

    test('fixed at both ends: -wL^2/12 at the ends, +wL^2/24 at midspan', () {
      const L = 6.0, w = 6.0;
      final s = solveBeam(
        BeamModel(
          spans: const [L],
          supports: const [SupportKind.fixed, SupportKind.fixed],
          loads: const [BeamLoad.uniform(0, L, w)],
        ),
      );
      expect(s.reactions[0], closeTo(w * L / 2, 1e-9));
      expect(s.momentAt(1e-6), closeTo(-w * L * L / 12, 1e-4));
      expect(s.momentAt(L / 2), closeTo(w * L * L / 24, 1e-9));
    });

    test('two equal spans with w: 3/8, 10/8, 3/8 and -wL^2/8 inside', () {
      const L = 6.0, w = 6.0;
      final s = solveBeam(
        BeamModel(
          spans: const [L, L],
          supports: const [
            SupportKind.pin,
            SupportKind.roller,
            SupportKind.roller,
          ],
          loads: const [BeamLoad.uniform(0, 2 * L, w)],
        ),
      );
      expect(s.reactions[0], closeTo(3 * w * L / 8, 1e-9));
      expect(s.reactions[1], closeTo(10 * w * L / 8, 1e-9));
      expect(s.reactions[2], closeTo(3 * w * L / 8, 1e-9));
      expect(s.momentAt(L - 1e-6), closeTo(-w * L * L / 8, 1e-4));
    });

    test('triangular load: wL/6 and wL/3, Mmax = wL^2/(9*sqrt3)', () {
      const L = 6.0;
      final s = solveBeam(
        BeamModel(
          spans: const [L],
          supports: const [SupportKind.pin, SupportKind.roller],
          loads: const [BeamLoad.distributed(0, L, 0, 6)],
        ),
      );
      expect(s.reactions[0], closeTo(6 * L / 6, 1e-9));
      expect(s.reactions[1], closeTo(6 * L / 3, 1e-9));
      expect(
        s.diagram().maxM,
        closeTo(6 * L * L / (9 * 1.7320508075688772), 1e-9),
      );
      expect(s.diagram().xAtMaxM, closeTo(L / 1.7320508075688772, 1e-5));
    });

    test('a couple on a cantilever gives a constant moment and no shear', () {
      final s = solveBeam(
        BeamModel(
          spans: const [3],
          supports: const [SupportKind.fixed, null],
          loads: const [BeamLoad.couple(3, 9)],
        ),
      );
      expect(s.momentAt(1.5), closeTo(-9, 1e-9));
      expect(s.shearAt(1.5), closeTo(0, 1e-9));
      expect(s.reactions[0], closeTo(0, 1e-9));
    });

    test('a beam on one simple support is refused, not answered', () {
      final s = solveBeam(
        BeamModel(
          spans: const [6],
          supports: const [SupportKind.pin, null],
          loads: const [BeamLoad.point(1, 5)],
        ),
      );
      expect(s.ok, isFalse);
      expect(s.error, isNotNull);
    });
  });

  group('uplift at a support', () {
    test('a load on the second span pulls the first support down', () {
      final s = solveBeam(
        BeamModel(
          spans: const [6, 6],
          supports: const [
            SupportKind.pin,
            SupportKind.roller,
            SupportKind.roller,
          ],
          loads: const [BeamLoad.point(9, 10)],
        ),
      );
      expect(s.reactions[0], lessThan(0));
      expect(s.upliftSupports, contains(0));
      expect(s.tensionAtFixed, isEmpty);
    });

    test('a fixed end may carry tension, and is reported separately', () {
      final s = solveBeam(
        BeamModel(
          spans: const [6, 6],
          supports: const [
            SupportKind.fixed,
            SupportKind.roller,
            SupportKind.roller,
          ],
          loads: const [BeamLoad.point(9, 10)],
        ),
      );
      expect(s.reactions[0], lessThan(0));
      expect(s.upliftSupports, isEmpty);
      expect(s.tensionAtFixed, contains(0));
    });
  });

  group('influence lines', () {
    const L = 6.0;
    final model = BeamModel(
      spans: const [L],
      supports: const [SupportKind.pin, SupportKind.roller],
    );

    test('reaction line is straight: 1 at its support, 0 at the other', () {
      final il = influenceLines(model, sections: const [3]);
      final ra = il.reactions[0];
      expect(ra.at(0), closeTo(1, 1e-9));
      expect(ra.at(L), closeTo(0, 1e-9));
      expect(ra.at(2.5), closeTo(1 - 2.5 / L, 1e-9));
      expect(ra.at(4.5), closeTo(1 - 4.5 / L, 1e-9));
    });

    test('M line at midspan peaks at c(L-c)/L', () {
      final il = influenceLines(model, sections: const [3]);
      final m = il.moments[0];
      expect(m.maxValue, closeTo(3 * (L - 3) / L, 1e-9));
      expect(m.xAtMaxValue, closeTo(3, 1e-5));
      expect(m.at(0), closeTo(0, 1e-9));
      expect(m.at(L), closeTo(0, 1e-9));
    });

    test('Q line at a section jumps from -x/L to 1-x/L', () {
      final il = influenceLines(model, sections: const [3]);
      final q = il.shears[0];
      expect(q.at(1.5), closeTo(-1.5 / L, 1e-9));
      expect(q.at(4.5), closeTo(1 - 4.5 / L, 1e-9));
    });

    test(
      'interior support of two spans carries 1.0 when the load is on it',
      () {
        final two = BeamModel(
          spans: const [L, L],
          supports: const [
            SupportKind.pin,
            SupportKind.roller,
            SupportKind.roller,
          ],
        );
        final il = influenceLines(two);
        expect(il.reactions[1].at(0), closeTo(0, 1e-9));
        expect(il.reactions[1].at(L), closeTo(1, 1e-9));
        expect(il.reactions[1].at(2 * L), closeTo(0, 1e-9));
      },
    );
  });

  group('truss', () {
    test(
      'three-bar triangle: N = -P/(2 sin) in the rafters, PL/(4h) in the tie',
      () {
        final t = TrussModel(
          joints: const [TrussJoint(0, 0), TrussJoint(4, 0), TrussJoint(2, 3)],
          members: const [
            TrussMember(0, 2, label: 'AC'),
            TrussMember(1, 2, label: 'BC'),
            TrussMember(0, 1, label: 'AB'),
          ],
          supports: const {0: TrussSupport.pin, 1: TrussSupport.roller},
          loads: const {2: (0.0, -10.0)},
        );
        final s = solveTruss(t);
        expect(s.ok, isTrue, reason: s.error);
        const sinTheta = 3 / 3.605551275463989;
        expect(s.forceOf('AC'), closeTo(-10 / (2 * sinTheta), 1e-9));
        expect(s.forceOf('BC'), closeTo(-10 / (2 * sinTheta), 1e-9));
        expect(s.forceOf('AB'), closeTo(10 * 4 / (4 * 3), 1e-9));
        expect(s.reactions[0]!.$2, closeTo(5, 1e-9));
        expect(s.worstJointResidual, lessThan(1e-9));
      },
    );

    test('two-panel Warren: diagonal strut -P/sin, chords +P and -P', () {
      final w = warrenTruss(panels: 2, panel: 4, height: 2);
      final s = solveTruss(
        TrussModel(
          joints: w.joints,
          members: w.members,
          supports: w.supports,
          loads: const {3: (0.0, -10.0), 4: (0.0, -10.0)},
        ),
      );
      const sinW = 2 / 2.8284271247461903;
      expect(s.forceOf('D1'), closeTo(-10 / sinW, 1e-9));
      expect(s.forceOf('B1'), closeTo(10, 1e-9));
      expect(s.forceOf('T1'), closeTo(-10, 1e-9));
      expect(s.worstJointResidual, lessThan(1e-9));
    });
  });
}
