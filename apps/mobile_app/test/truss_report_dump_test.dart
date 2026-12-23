// يطبع أرقام جمالون حر (المثال الافتراضي) كـJSON عشان يتبني منها تقرير A4
// بره التطبيق — نفس المحرك، مفيش رقم محسوب مرتين.
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/truss_custom.dart';
import 'package:astruct/influence/truss_model.dart';
import 'package:astruct/influence/truss_solver.dart';

void main() {
  test('dump truss report json', () {
    const jointsText = '0,0\n4,0\n8,0\n0,3\n4,3\n8,3';
    const membersText = '0,1\n1,2\n3,4\n4,5\n0,3\n1,4\n2,5\n0,4\n4,2';
    final parsed = parseTrussInput(
      jointsText: jointsText,
      membersText: membersText,
    );
    expect(parsed.error, isNull);
    final built = buildFreeTruss(
      joints: parsed.joints,
      members: parsed.members,
      pinJoint: 0,
      rollerJoint: 2,
      loadJoint: 1,
      loadKN: 10,
    );
    final model = built.model!;
    final sol = solveTruss(model);
    final stab = trussStability(
      jointCount: model.joints.length,
      memberCount: model.members.length,
      reactionCount: model.supports.values.fold<int>(
        0,
        (a, k) => a + (k == TrussSupport.pin ? 2 : 1),
      ),
    );

    final members = <Map<String, dynamic>>[];
    for (var i = 0; i < model.members.length; i++) {
      final m = model.members[i];
      final il = memberInfluenceLine(model, m.label);
      var maxV = 0.0, maxAt = 0.0, minV = 0.0, minAt = 0.0;
      for (var k = 0; k < il.values.length; k++) {
        final v = il.values[k] * 10.0;
        if (v > maxV) {
          maxV = v;
          maxAt = il.positions[k];
        }
        if (v < minV) {
          minV = v;
          minAt = il.positions[k];
        }
      }
      members.add({
        'label': m.label,
        'i': m.i,
        'j': m.j,
        'length': double.parse(model.memberLength(m).toStringAsFixed(3)),
        'force': double.parse(sol.memberForces[i].toStringAsFixed(3)),
        'maxT': double.parse(maxV.toStringAsFixed(3)),
        'maxTAt': double.parse(maxAt.toStringAsFixed(2)),
        'maxC': double.parse(minV.toStringAsFixed(3)),
        'maxCAt': double.parse(minAt.toStringAsFixed(2)),
      });
    }

    final reactions = <String, dynamic>{};
    for (final e in sol.reactions.entries) {
      reactions['${e.key}'] = {
        'rx': double.parse(e.value.$1.toStringAsFixed(3)),
        'ry': double.parse(e.value.$2.toStringAsFixed(3)),
      };
    }

    final out = {
      'joints': [
        for (var i = 0; i < model.joints.length; i++)
          {
            'i': i,
            'x': model.joints[i].x,
            'y': model.joints[i].y,
            'support': model.supports[i]?.name ?? 'none',
          },
      ],
      'members': members,
      'load': {'joint': 1, 'kN': 10.0},
      'stability': {
        'state': stab.state,
        'm': stab.m,
        'r': stab.r,
        'j': stab.j,
        'dof': stab.dof,
        'message': stab.message,
      },
      'reactions': reactions,
      'residual': sol.worstJointResidual,
      'ok': sol.ok,
      'error': sol.error,
      'width':
          model.joints.map((j) => j.x).reduce(math.max) -
          model.joints.map((j) => j.x).reduce(math.min),
      'height':
          model.joints.map((j) => j.y).reduce(math.max) -
          model.joints.map((j) => j.y).reduce(math.min),
    };
    // ignore: avoid_print
    print('REPORT_JSON_BEGIN');
    // ignore: avoid_print
    print(jsonEncode(out));
    // ignore: avoid_print
    print('REPORT_JSON_END');
  });
}
