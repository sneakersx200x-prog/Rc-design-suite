// Every joint of a solved truss must balance: sum Fx = 0 and sum Fy = 0.
//
// This is the check that catches a wrong member force without anyone knowing
// the right number in advance. It was written after a hand check of the free
// truss: a member list cut off on screen hid the diagonal, and the arithmetic
// looked wrong when it was right. This test does the same arithmetic for every
// joint of every truss the module builds, so the next disagreement is decided
// by numbers and not by who reads the picture.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/truss_custom.dart';
import 'package:astruct/influence/truss_model.dart';
import 'package:astruct/influence/truss_solver.dart';

/// The unbalanced force at every joint, in kN, for a solved truss.
Map<int, (double, double)> jointResiduals(TrussModel model, TrussSolution s) {
  final out = <int, (double, double)>{};
  for (var j = 0; j < model.joints.length; j++) {
    var fx = 0.0;
    var fy = 0.0;
    for (var k = 0; k < model.members.length; k++) {
      final m = model.members[k];
      if (m.i != j && m.j != j) continue;
      final a = model.joints[m.i];
      final b = model.joints[m.j];
      final dx = b.x - a.x;
      final dy = b.y - a.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-12) continue;
      // tension positive pulls the joint toward the other end
      final sign = m.i == j ? 1.0 : -1.0;
      final f = s.memberForces[k] * sign;
      fx += f * dx / len;
      fy += f * dy / len;
    }
    final load = model.loads[j];
    if (load != null) {
      fx += load.$1;
      fy += load.$2;
    }
    final r = s.reactions[j];
    if (r != null) {
      fx += r.$1;
      fy += r.$2;
    }
    out[j] = (fx, fy);
  }
  return out;
}

/// The largest member force in the solution, in kN. The tolerance is relative
/// to it: a 1e-9 kN imbalance is nothing beside a 500 kN chord, and it is a
/// real error beside a 1e-6 kN web member.
double _peakForce(TrussSolution s) {
  var peak = 1.0;
  for (final f in s.memberForces) {
    if (f.abs() > peak) peak = f.abs();
  }
  return peak;
}

/// The member that pushes hardest at [joint], for naming it in a failure.
String _worstMember(TrussModel model, TrussSolution s, int joint) {
  var worst = '-';
  var biggest = 0.0;
  for (var k = 0; k < model.members.length; k++) {
    final m = model.members[k];
    if (m.i != joint && m.j != joint) continue;
    final f = s.memberForces[k].abs();
    if (f > biggest) {
      biggest = f;
      worst =
          '${m.label} (${m.i}-${m.j}) = ${s.memberForces[k].toStringAsFixed(3)} kN';
    }
  }
  return worst;
}

void main() {
  test('the free truss balances at every joint', () {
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
    final model = t.model;
    expect(model, isNotNull, reason: t.error ?? '');
    final s = solveTruss(model!);
    expect(s.ok, isTrue, reason: s.error ?? '');
    final tol = 1e-6 * _peakForce(s);
    for (final e in jointResiduals(model, s).entries) {
      expect(
        e.value.$1.abs(),
        lessThan(tol),
        reason:
            'joint ${e.key}: Fx = ${e.value.$1} kN, biggest member there: '
            '${_worstMember(model, s, e.key)}',
      );
      expect(
        e.value.$2.abs(),
        lessThan(tol),
        reason:
            'joint ${e.key}: Fy = ${e.value.$2} kN, biggest member there: '
            '${_worstMember(model, s, e.key)}',
      );
    }
  });

  test('every template the truss tab offers balances at every joint', () {
    for (final style in TrussStyle.values) {
      final base = panelTruss(panels: 3, panel: 4, height: 3, style: style);
      final model = TrussModel(
        joints: base.joints,
        members: base.members,
        supports: base.supports,
        loads: const {1: (0.0, -12.0)},
        label: style.name,
      );
      final s = solveTruss(model);
      expect(s.ok, isTrue, reason: '${style.name}: ${s.error ?? ''}');
      final tol = 1e-6 * _peakForce(s);
      for (final e in jointResiduals(model, s).entries) {
        expect(
          e.value.$1.abs(),
          lessThan(tol),
          reason:
              '${style.name} joint ${e.key}: Fx = ${e.value.$1} kN, '
              'biggest member there: ${_worstMember(model, s, e.key)}',
        );
        expect(
          e.value.$2.abs(),
          lessThan(tol),
          reason:
              '${style.name} joint ${e.key}: Fy = ${e.value.$2} kN, '
              'biggest member there: ${_worstMember(model, s, e.key)}',
        );
      }
    }
  });

  test('a truss with a member missing does not balance, so the check bites', () {
    // same truss without the left diagonal: the solver should either refuse it
    // or report forces that leave a joint unbalanced. Either way, not silent.
    final parsed = parseTrussInput(
      jointsText: '0,0\n4,0\n8,0\n0,3\n4,3\n8,3',
      membersText: '0,1\n1,2\n3,4\n4,5\n0,3\n1,4\n2,5\n4,2',
    );
    final t = buildFreeTruss(
      joints: parsed.joints,
      members: parsed.members,
      pinJoint: 0,
      rollerJoint: 2,
      loadJoint: 1,
      loadKN: 10,
    );
    final model = t.model;
    if (model == null) {
      expect(t.error, isNotNull);
      return;
    }
    final s = solveTruss(model);
    if (!s.ok) return;
    final residuals = jointResiduals(model, s);
    final worst = residuals.values
        .map((r) => r.$1.abs() + r.$2.abs())
        .reduce((a, b) => a > b ? a : b);
    expect(
      worst,
      greaterThan(1e-6),
      reason: 'a truss missing a member must not pass the balance check',
    );
  });
}
