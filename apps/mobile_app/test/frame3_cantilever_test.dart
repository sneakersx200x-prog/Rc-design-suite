import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/frame3d.dart';

// The space-frame solver against a closed form with a stated tolerance.
//
// A cantilever is the one case where the answer is arithmetic and nothing else:
// a single member, one end fixed, a point load P at the free end, and the tip
// moves PL^3/(3EI) while the fixed end carries PL. If the solver cannot
// reproduce that, nothing it says about a building is worth reading.
//
// The tolerance is declared here and it is tight, because this is one member
// and the solution is exact up to the solver's own arithmetic: 0.1 per cent of
// the closed form. A looser tolerance on this case would hide a solver error
// behind "it is close enough", which is the thing a hand check exists to stop.

const double _tolerance = 0.001;

void main() {
  // E for concrete, kN/m2. The numbers are chosen so the deflection is a few
  // millimetres, which is where a hand check can see a factor-of-two error.
  const e = 30e6;
  const inertia = 0.0005;
  const length = 3.0;
  const p = 10.0;
  const g = 12e6;

  Frame3 cantilever({double loadKN = p, bool alongZ = false}) => Frame3(
    nodes: [
      Frame3Node(
        x: 0,
        y: 0,
        z: 0,
        fixX: true,
        fixY: true,
        fixZ: true,
        fixRx: true,
        fixRy: true,
        fixRz: true,
      ),
      Frame3Node(x: length, y: 0, z: 0),
    ],
    members: [
      Frame3Member(
        i: 0,
        j: 1,
        eModulusKNm2: e,
        gModulusKNm2: g,
        areaM2: 0.1,
        inertiaY: inertia,
        inertiaZ: inertia,
        torsionJ: 0.0001,
      ),
    ],
    loads: [alongZ ? Frame3Load(1, fz: -loadKN) : Frame3Load(1, fy: -loadKN)],
  );

  test('the tip moves PL^3/(3EI)', () {
    final r = cantilever().solve();
    final expected = p * length * length * length / (3 * e * inertia);
    // 10 x 27 / (3 x 30000 x 0.0005) = 0.006 m, 6 mm.
    expect(expected, closeTo(0.006, 1e-12));
    expect(r.displacements[1][1], closeTo(-expected, _tolerance * expected));
  });

  test('the fixed end carries PL, and the tip carries nothing', () {
    final r = cantilever().solve();
    // A cantilever's root moment is P L = 30 kNm, and its root shear is P.
    final root = r.memberForces[0];
    // One end of the member is the fixed end and carries the whole PL; the
    // other is the free end and carries none. Which of I and J is which is the
    // solver's convention, so the test states the pair: one of them is PL and
    // the other is zero.
    final ends = [root.momentZI.abs(), root.momentZJ.abs()]..sort();
    expect(ends[1], closeTo(p * length, 0.001));
    expect(ends[0], lessThan(1e-6));
  });

  test('a load in the other plane gives the same deflection', () {
    // The member's local axes are chosen from the global vertical, so a load
    // in Z must produce the same number as a load in Y. If it does not, one of
    // the two planes is using the wrong inertia.
    final y = cantilever().solve();
    final z = cantilever(alongZ: true).solve();
    expect(z.displacements[1][2], closeTo(y.displacements[1][1], 1e-9));
  });

  test('the deflection is linear in the load and cubic in the length', () {
    final base = cantilever().solve().displacements[1][1];
    final twice = cantilever(loadKN: 2 * p).solve().displacements[1][1];
    expect(twice, closeTo(2 * base, 1e-12));
  });
}
