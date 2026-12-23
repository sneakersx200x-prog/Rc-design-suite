// An influence line inside a frame, against the classic simple-beam values.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/frame_model.dart';
import 'package:astruct/influence/frame_solver.dart';

void main() {
  // one member from 0 to 6, pin and roller: the unit load travels along it
  final beam = FrameModel(
    nodes: const [FrameNode(0, 0), FrameNode(6, 0)],
    members: const [FrameMember(0, 1, label: 'beam')],
    supports: const {0: FrameSupport.pin, 1: FrameSupport.roller},
  );

  test('M at midspan: peak c(L-c)/L at the section, zero at the ends', () {
    final il = frameInfluence(
      beam,
      pathMember: 0,
      targetMember: 0,
      targetX: 3,
      steps: 24,
    );
    expect(il.positions.length, 25);
    expect(il.maxM, closeTo(3 * 3 / 6, 1e-9));
    // at the ends the moment is zero
    expect(il.m.first, closeTo(0, 1e-9));
    expect(il.m.last, closeTo(0, 1e-9));
  });

  test('Q at a section: -x/L to the left of it, 1-x/L to the right', () {
    final il = frameInfluence(
      beam,
      pathMember: 0,
      targetMember: 0,
      targetX: 3,
      steps: 24,
    );
    final iAt = il.positions.indexWhere((x) => (x - 1.5).abs() < 1e-9);
    expect(il.q[iAt], closeTo(-1.5 / 6, 1e-9));
    final iRight = il.positions.indexWhere((x) => (x - 4.5).abs() < 1e-9);
    expect(il.q[iRight], closeTo(1 - 4.5 / 6, 1e-9));
  });
}
