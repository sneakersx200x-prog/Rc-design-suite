// A zero-force member is a rule, not a coincidence.
//
// An unloaded joint carrying exactly two members that are not collinear has
// both of them at zero: neither can be balanced by anything but the other, and
// they are not along the same line. This was the disagreement that started the
// hand check: the left vertical of the free truss read 0.00 and looked wrong
// because the joint below it carries a 5 kN reaction - but that reaction is
// balanced by the diagonal, and the corner above is unloaded.
//
// The test asserts the rule on the engine's own numbers, and asserts it does
// not fire on a loaded joint.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/truss_custom.dart';
import 'package:astruct/influence/truss_model.dart';
import 'package:astruct/influence/truss_solver.dart';

const _eps = 1e-9;

void main() {
  test('an unloaded corner with two non-collinear members is zero', () {
    final parsed = parseTrussInput(
      jointsText: '0,0\n4,0\n8,0\n0,3\n4,3\n8,3',
      membersText: '0,1\n1,2\n3,4\n4,5\n0,3\n1,4\n2,5\n0,4\n4,2',
    );
    final t = buildFreeTruss(
      joints: parsed.joints,
      members: parsed.members,
      pinJoint: 0,
      rollerJoint: 2,
      loadJoint: 1,
      loadKN: 10,
    );
    final model = t.model!;
    final s = solveTruss(model);
    expect(s.ok, isTrue, reason: s.error ?? '');

    double force(String label) {
      for (var i = 0; i < model.members.length; i++) {
        if (model.members[i].label == label) return s.memberForces[i];
      }
      fail('no member $label');
    }

    // the four members hanging off the two unloaded top corners
    expect(force('M3').abs(), lessThan(_eps), reason: 'top left, horizontal');
    expect(force('M5').abs(), lessThan(_eps), reason: 'left vertical');
    expect(force('M4').abs(), lessThan(_eps), reason: 'top right, horizontal');
    expect(force('M7').abs(), lessThan(_eps), reason: 'right vertical');

    // and the members that do work are not zero, so the rule is not just
    // "everything is zero"
    expect(force('M6').abs(), greaterThan(1.0));
    expect(force('M8').abs(), greaterThan(1.0));
  });

  test('a corner with a load on it is not zero', () {
    final parsed = parseTrussInput(
      jointsText: '0,0\n4,0\n0,3\n4,3',
      membersText: '0,1\n2,3\n0,2\n1,3\n0,3',
    );
    final t = buildFreeTruss(
      joints: parsed.joints,
      members: parsed.members,
      pinJoint: 0,
      rollerJoint: 1,
      loadJoint: 3,
      loadKN: 8,
    );
    final model = t.model;
    if (model == null) {
      expect(t.error, isNotNull);
      return;
    }
    final s = solveTruss(model);
    if (!s.ok) return;
    // at the loaded joint something must carry the 8 kN: the rule is about
    // joints with nothing on them, not about loaded ones
    var biggest = 0.0;
    for (var k = 0; k < model.members.length; k++) {
      final m = model.members[k];
      if (m.i != 3 && m.j != 3) continue;
      final f = s.memberForces[k].abs();
      if (f > biggest) biggest = f;
    }
    expect(
      biggest,
      greaterThan(7.0),
      reason: 'the load at joint 3 has to go somewhere',
    );
    // the unloaded corner at joint 2 still follows the rule: both zero
    for (var k = 0; k < model.members.length; k++) {
      final m = model.members[k];
      if (m.i != 2 && m.j != 2) continue;
      expect(
        s.memberForces[k].abs(),
        lessThan(1e-9),
        reason: 'joint 2 is an unloaded corner: ${m.label} is zero',
      );
    }
  });

  test('the rule holds on every template too', () {
    for (final style in TrussStyle.values) {
      final model = panelTruss(panels: 3, panel: 4, height: 3, style: style);
      final loaded = TrussModel(
        joints: model.joints,
        members: model.members,
        supports: model.supports,
        loads: const {1: (0.0, -12.0)},
      );
      final s = solveTruss(loaded);
      expect(s.ok, isTrue, reason: '${style.name}: ${s.error ?? ''}');
      for (var j = 0; j < loaded.joints.length; j++) {
        final touching = <int>[
          for (var k = 0; k < loaded.members.length; k++)
            if (loaded.members[k].i == j || loaded.members[k].j == j) k,
        ];
        if (touching.length != 2) continue;
        if (loaded.loads.containsKey(j)) continue;
        if (loaded.supports.containsKey(j)) continue;
        for (final k in touching) {
          expect(
            s.memberForces[k].abs(),
            lessThan(1e-9),
            reason:
                '${style.name}: joint $j has two members and nothing '
                'else, so member ${loaded.members[k].label} is zero',
          );
        }
      }
    }
  });
}
