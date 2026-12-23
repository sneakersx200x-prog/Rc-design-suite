// Regression: a distributed load that covers only part of a span.
//
// The stiffness assembly samples the intensity at each element's two ends. If
// both ends are read as closed values, the element just past the load's end
// starts at w and ramps to zero across its whole length, which invents load:
// a 5 kN/m load over [0, 2] of a 6 m span reacted 20 kN instead of 10. The
// samples are now one-sided limits (right at the left end, left at the right
// end), so the invented ramp is gone.
//
// Every case is checked against the closed form: total w(b - a) acting at the
// centroid (a + b)/2, so R_A = W (L - cg)/L and R_B = W cg / L.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/beam_model.dart';
import 'package:astruct/influence/beam_solver.dart';

const _eps = 1e-9;

BeamModel _beam(List<BeamLoad> loads, {double L = 6.0}) => BeamModel(
  spans: [L],
  supports: const [SupportKind.pin, SupportKind.roller],
  loads: loads,
);

void main() {
  group('partial distributed load, reactions', () {
    final cases = <String, List<double>>{
      // w, a, b
      'full span': [5.0, 0.0, 6.0],
      'left half': [5.0, 0.0, 3.0],
      'right half': [5.0, 3.0, 6.0],
      'short strip': [5.0, 1.5, 3.5],
      'middle': [3.0, 2.0, 4.0],
      'first metre': [8.0, 0.0, 1.0],
      'last metre': [8.0, 5.0, 6.0],
    };
    for (final e in cases.entries) {
      final w = e.value[0], a = e.value[1], b = e.value[2];
      test(e.key, () {
        const L = 6.0;
        final s = solveBeam(_beam([BeamLoad.uniform(a, b, w)]));
        final W = w * (b - a);
        final cg = (a + b) / 2;
        final ra = W * (L - cg) / L;
        final rb = W * cg / L;
        expect(s.reactions[0], closeTo(ra, 1e-9), reason: 'R_A');
        expect(s.reactions[1], closeTo(rb, 1e-9), reason: 'R_B');
        expect(
          s.reactions[0] + s.reactions[1],
          closeTo(W, 1e-9),
          reason: 'sum of reactions = total load',
        );
      });
    }
  });

  test('shear and moment at a section, point + distributed', () {
    const L = 6.0;
    const p = 10.0, px = 3.0;
    const w = 5.0, a = 1.5, b = 3.5;
    final s = solveBeam(
      _beam([const BeamLoad.point(px, p), const BeamLoad.uniform(a, b, w)]),
    );
    final W = w * (b - a); // 10 kN at 2.5 m
    final ra = (p * (L - px) + W * (L - (a + b) / 2)) / L; // 10.8333
    final rb = p + W - ra;
    expect(s.reactions[0], closeTo(ra, 1e-9));
    expect(s.reactions[1], closeTo(rb, 1e-9));
    expect(ra + rb, closeTo(p + W, 1e-9));

    // section on the right of both loads: only the free body to the left
    for (final x in <double>[4.0, 5.0, 5.9]) {
      final v = ra - p - W;
      final m = ra * x - p * (x - px) - W * (x - (a + b) / 2);
      expect(s.shearAt(x), closeTo(v, 1e-9), reason: 'V($x)');
      expect(s.momentAt(x), closeTo(m, 1e-9), reason: 'M($x)');
    }
    // inside the distributed load, before the point load
    for (final x in <double>[2.0, 2.5, 2.9]) {
      final wLeft = w * (x - a);
      final v = ra - wLeft;
      final m = ra * x - wLeft * (x - (a + x) / 2);
      expect(s.shearAt(x), closeTo(v, 1e-9), reason: 'V($x)');
      expect(s.momentAt(x), closeTo(m, 1e-9), reason: 'M($x)');
    }
    // right of both loads: the point load is to the left of the section too
    for (final x in <double>[3.6, 3.8]) {
      expect(s.shearAt(x), closeTo(ra - W - p, 1e-9), reason: 'V($x)');
      expect(
        s.momentAt(x),
        closeTo(ra * x - W * (x - (a + b) / 2) - p * (x - px), 1e-9),
        reason: 'M($x)',
      );
    }
  });

  test('equilibrium holds for a triangular partial load', () {
    const L = 8.0;
    final s = solveBeam(
      BeamModel(
        spans: const [L],
        supports: const [SupportKind.pin, SupportKind.roller],
        loads: const [BeamLoad.distributed(2.0, 5.0, 0.0, 6.0)],
      ),
    );
    // triangular: W = q_max (b - a) / 2 at cg = a + 2(b - a)/3
    const W = 6.0 * 3.0 / 2;
    const cg = 2.0 + 2 * 3.0 / 3;
    expect(s.reactions[0] + s.reactions[1], closeTo(W, 1e-9));
    expect(s.reactions[0], closeTo(W * (L - cg) / L, 1e-9));
    // at x = 7 only the left support is on the free body
    expect(s.shearAt(7.0), closeTo(s.reactions[0] - W, 1e-9), reason: 'V(7)');
    // and the moment at the right support must close to zero
    expect(s.momentAt(L), closeTo(0.0, 1e-9), reason: 'M(L)');
  });
}
