import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/frame_solver.dart';

// A hinged connection is a released rotational degree of freedom on the member,
// not a smaller stiffness. This holds the solver's condensation: at a released
// end the member carries no moment, and the rest of the frame still balances.

Frame _portal({required bool released}) {
  // Two columns 3 m tall, fixed at the base, one 5 m beam on top, uniformly
  // loaded. Rigid joints by default, hinged when [released].
  final nodes = [
    FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true), // 0 base left
    FrameNode(x: 0, y: 3), // 1 top left
    FrameNode(x: 5, y: 3), // 2 top right
    FrameNode(x: 5, y: 0, fixX: true, fixY: true, fixR: true), // 3 base right
  ];
  final members = [
    FrameMember(
      i: 0,
      j: 1,
      eModulusKNm2: 30000,
      areaM2: 0.25,
      inertiaM4: 0.0052,
    ),
    FrameMember(
      i: 1,
      j: 2,
      eModulusKNm2: 30000,
      areaM2: 0.15,
      inertiaM4: 0.0028,
      wKNm: 30,
      releaseI: released,
      releaseJ: released,
    ),
    FrameMember(
      i: 2,
      j: 3,
      eModulusKNm2: 30000,
      areaM2: 0.25,
      inertiaM4: 0.0052,
    ),
  ];
  return Frame(nodes: nodes, members: members);
}

void main() {
  test('a rigid joint carries the beam moment into the column', () {
    final r = _portal(released: false).solve();
    expect(
      r.memberEndForces[1][2].abs(),
      greaterThan(1.0),
      reason: 'beam end moment at the joint',
    );
    expect(
      r.memberEndForces[0][5].abs(),
      greaterThan(1.0),
      reason: 'column top moment',
    );
  });

  test('a released end carries no moment there', () {
    final r = _portal(released: true).solve();
    expect(
      r.memberEndForces[1][2].abs(),
      lessThan(1e-6),
      reason: 'beam moment at the hinge',
    );
    expect(
      r.memberEndForces[1][5].abs(),
      lessThan(1e-6),
      reason: 'beam moment at the hinge',
    );
    // With both ends hinged the beam is simply supported, so the joint puts no
    // moment into the column either.
    expect(r.memberEndForces[0][5].abs(), lessThan(1e-6));
  });

  test('a released frame still balances', () {
    final r = _portal(released: true).solve();
    final load = 30.0 * 5.0;
    final reaction = r.reactions.values.fold(0.0, (a, v) => a + v[1]);
    expect(reaction, closeTo(load, 1e-6));
  });
}
