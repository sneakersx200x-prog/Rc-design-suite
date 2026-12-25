// جمالون حر: القراءة، الاستقرار، والرفض قبل الأرقام.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/influence/truss_custom.dart';
import 'package:astruct/influence/truss_model.dart';

import 'dart:math' as math;

import 'package:astruct/influence/truss_solver.dart';
import 'package:astruct/app_state.dart';

void main() {
  // The messages these tests read are Arabic text: pin the language so the
  // engine's pickText/tr path is read in the language the assertions name,
  // instead of whichever language the test machine happens to run.
  setUp(() => AppState.instance.setLanguage('ar'));

  test('قراءة العقد والأعضاء، والأخطاء بترجع سبب بالنص', () {
    final ok = parseTrussInput(
      jointsText: '0,0\n4,0\n8,0\n0,3\n4,3\n8,3',
      membersText: '0,1\n1,2\n3,4\n4,5\n0,3\n1,4\n2,5\n0,4\n4,2',
    );
    expect(ok.error, isNull);
    expect(ok.joints.length, 6);
    expect(ok.members.length, 9);
    expect(ok.members.first.label, 'M1');

    final badJoint = parseTrussInput(
      jointsText: '0,0\n4\n0,3',
      membersText: '0,1',
    );
    expect(badJoint.error, contains('العقدة رقم 2'));

    final badMember = parseTrussInput(
      jointsText: '0,0\n4,0\n0,3',
      membersText: '0,7',
    );
    expect(badMember.error, contains('عقدة مش موجودة'));

    final self = parseTrussInput(
      jointsText: '0,0\n4,0\n0,3',
      membersText: '1,1',
    );
    expect(self.error, contains('لنفسها'));

    final samePoint = parseTrussInput(
      jointsText: '0,0\n0,0\n0,3',
      membersText: '0,1',
    );
    expect(samePoint.error, contains('طول'));

    final fewJoints = parseTrussInput(
      jointsText: '0,0\n4,0',
      membersText: '0,1',
    );
    expect(fewJoints.error, contains('٣ عقد'));
  });

  test('الاستقرار بالعد: ميكانيزم / محدد / غير محدد', () {
    final mech = trussStability(
      jointCount: 6,
      memberCount: 8,
      reactionCount: 3,
    );
    expect(mech.state, 'mechanism');
    expect(mech.dof, 12);
    expect(mech.message, contains('غير مستقر'));

    final det = trussStability(jointCount: 6, memberCount: 9, reactionCount: 3);
    expect(det.state, 'determinate');
    expect(det.message, contains('محدد استاتيكياً'));

    final ind = trussStability(
      jointCount: 6,
      memberCount: 10,
      reactionCount: 3,
    );
    expect(ind.state, 'indeterminate');
    expect(ind.message, contains('غير محدد'));
  });

  test('الإسناد: مفصل ورولر على نفس العقدة أو على نفس الرأسي — مرفوض', () {
    final joints = [
      const TrussJoint(0, 0),
      const TrussJoint(4, 0),
      const TrussJoint(0, 3),
    ];
    final members = [
      const TrussMember(0, 1, label: 'M1'),
      const TrussMember(1, 2, label: 'M2'),
      const TrussMember(0, 2, label: 'M3'),
    ];
    final sameJoint = buildFreeTruss(
      joints: joints,
      members: members,
      pinJoint: 0,
      rollerJoint: 0,
    );
    expect(sameJoint.error, contains('نفس العقدة'));

    final sameVertical = buildFreeTruss(
      joints: joints,
      members: members,
      pinJoint: 0,
      rollerJoint: 2,
    );
    expect(sameVertical.error, contains('نفس الرأسي'));

    final ok = buildFreeTruss(
      joints: joints,
      members: members,
      pinJoint: 0,
      rollerJoint: 1,
    );
    expect(ok.error, isNull);
    expect(ok.model!.supports.length, 2);
  });

  test('مثلث حر 4×3 بحمل 10 kN: ردود الفعل 5/5 والقوى على الحل المغلق', () {
    final joints = [
      const TrussJoint(0, 0),
      const TrussJoint(4, 0),
      const TrussJoint(2, 3),
    ];
    final members = [
      const TrussMember(0, 1, label: 'M1'),
      const TrussMember(0, 2, label: 'M2'),
      const TrussMember(1, 2, label: 'M3'),
    ];
    final built = buildFreeTruss(
      joints: joints,
      members: members,
      pinJoint: 0,
      rollerJoint: 1,
      loadJoint: 2,
      loadKN: 10,
    );
    final sol = solveTruss(built.model!);
    expect(sol.ok, isTrue, reason: sol.error ?? '');
    final ry = sol.reactions.values.map((e) => e.$2.abs()).toList()..sort();
    expect(ry[0], closeTo(5, 1e-6));
    expect(ry[1], closeTo(5, 1e-6));
    final n = 5 / (3 / math.sqrt(13));
    final forces = sol.memberForces.map((f) => f.abs()).toList()..sort();
    expect(forces.last, closeTo(n, 1e-6));
    expect(forces.first, closeTo(5 * 2 / 3, 1e-6));
  });
}
