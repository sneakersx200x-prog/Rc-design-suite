// The Warren truss in the screen, member by member against a hand solution.
//
// Geometry used by the engine (warrenTruss(panels: 2, panel: 4, height: 2)):
//   bottom: A(0,0) B(4,0) C(8,0)      apexes: D(2,2) E(6,2)
//   members: B1 A-B, B2 B-C, D1 A-D, D2 D-B, D3 B-E, D4 E-C, T1 D-E
//   load: 10 kN down at B, so R_A = R_C = 5 kN
//
// Hand solution, joint by joint:
//   joint A:  D1.sinθ = -5, sinθ = 2/2.828 = 0.7071  -> D1 = -7.071
//             B1 = -D1.cosθ                            -> B1 = +5.000
//   joint D:  D2 = -D1 = +7.071, T1 = -(D1.cosθ + D2.cosθ) = -10.000
//   joint B:  D3 = (10 - D2.sinθ)/sinθ = +7.071, B2 = +5.000
//   symmetry: D4 = -7.071
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/truss_model.dart';
import 'package:astruct/influence/truss_solver.dart';

void main() {
  test('the coordinates the engine uses are the ones drawn', () {
    final t = warrenTruss(panels: 2, panel: 4, height: 2);
    expect(t.joints.length, 5);
    expect(
      [for (final j in t.joints) '(${j.x},${j.y})'].join(' '),
      '(0.0,0.0) (4.0,0.0) (8.0,0.0) (2.0,2.0) (6.0,2.0)',
    );
    expect(t.members.length, 7);
  });

  test('member by member, engine against the hand solution', () {
    final base = warrenTruss(panels: 2, panel: 4, height: 2);
    final s = solveTruss(
      TrussModel(
        joints: base.joints,
        members: base.members,
        supports: base.supports,
        loads: const {1: (0.0, -10.0)},
      ),
    );
    expect(s.ok, isTrue, reason: s.error);

    final sinT = 2 / math.sqrt(8);
    final hand = <String, double>{
      'D1': -5 / sinT, // -7.0711
      'D2': 5 / sinT, // +7.0711
      'D3': 5 / sinT, // +7.0711
      'D4': -5 / sinT, // -7.0711
      'B1': 5.0,
      'B2': 5.0,
      'T1': -10.0,
    };
    hand.forEach((member, value) {
      expect(s.forceOf(member), closeTo(value, 1e-9), reason: 'member $member');
    });
    expect(s.reactions[0]!.$2, closeTo(5, 1e-9));
    expect(s.reactions[2]!.$2, closeTo(5, 1e-9));
    expect(s.worstJointResidual, lessThan(1e-9));
  });

  test('the same engine on a 2 m panel gives the 2 m hand answer', () {
    // panel 2, height 2: sinθ = 2/sqrt(5) = 0.8944, D1 = -5/0.8944 = -5.590
    final base = warrenTruss(panels: 2, panel: 2, height: 2);
    final s = solveTruss(
      TrussModel(
        joints: base.joints,
        members: base.members,
        supports: base.supports,
        loads: const {1: (0.0, -10.0)},
      ),
    );
    final sinT = 2 / math.sqrt(5);
    expect(s.forceOf('D1'), closeTo(-5 / sinT, 1e-9));
    expect(s.forceOf('B1'), closeTo(2.5, 1e-9));
  });
}
