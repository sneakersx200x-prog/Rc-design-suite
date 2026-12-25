/// جمالون حر: المستخدم بيدخل العقد والأعضاء، والمحرك بيبني المصفوفة.
///
/// الشكل مش قالب: العقد إحداثيات (x, y) بالأمتار، والأعضاء أزواج أرقام عقد
/// (i, j). قبل أي رقم، الشاشة بتفحص الاستقرار: `m + r` مقابل `2j`:
///   - أقل  → ميكانيزم (غير مستقر) — **مفيش أرقام**
///   - يساوي → محدد استاتيكياًً — الأرقام تطلع
///   - أكبر → غير محدد استاتيكياًًً (indeterminate) — **مفيش أرقام** بالطريقة دي
/// وفوق كده، حتى لو العدّ سليم، المصفوفة ممكن تكون شاذة (هندسة منحطة) —
/// الحل بيرجع فشل والشاشة بتقول السبب، مش بتطلّع أرقام.
library;

import 'dart:math' as math;

import '../l10n.dart';

import 'truss_model.dart';

/// نتيجة قراءة النص: عقد وأعضاء، أو سبب رفض بالنص.
({List<TrussJoint> joints, List<TrussMember> members, String? error})
parseTrussInput({required String jointsText, required String membersText}) {
  final joints = <TrussJoint>[];
  final jointLines = jointsText
      .split(RegExp(r'[\n;]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  for (var i = 0; i < jointLines.length; i++) {
    final parts = jointLines[i]
        .split(RegExp(r'[,\s]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length != 2) {
      return (
        joints: const [],
        members: const [],
        error: pickText(
          'العقدة رقم ${i + 1} مش (x, y): "${jointLines[i]}" — اكتب رقمين مفصولين بفاصلة.',
          'Joint ${i + 1} is not (x, y): "${jointLines[i]}" - write two numbers separated by a comma.',
        ),
      );
    }
    final x = double.tryParse(parts[0]);
    final y = double.tryParse(parts[1]);
    if (x == null || y == null) {
      return (
        joints: const [],
        members: const [],
        error: pickText(
          'العقدة رقم ${i + 1} فيها قيمة مش رقم: "${jointLines[i]}".',
          'Joint ${i + 1} has a value that is not a number: "${jointLines[i]}".',
        ),
      );
    }
    joints.add(TrussJoint(x, y));
  }
  if (joints.length < 3) {
    return (
      joints: const [],
      members: const [],
      error: pickText(
        'الجمالون محتاج ٣ عقد على الأقل — مكتوب ${joints.length}.',
        'The truss needs at least three joints - ${joints.length} written.',
      ),
    );
  }

  final members = <TrussMember>[];
  final memberLines = membersText
      .split(RegExp(r'[\n;]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  for (var k = 0; k < memberLines.length; k++) {
    final parts = memberLines[k]
        .split(RegExp(r'[,\s\-]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length != 2) {
      return (
        joints: joints,
        members: const [],
        error: pickText(
          'العضو رقم ${k + 1} مش (i, j): "${memberLines[k]}".',
          'Member ${k + 1} is not (i, j): "${memberLines[k]}".',
        ),
      );
    }
    final i = int.tryParse(parts[0]);
    final j = int.tryParse(parts[1]);
    if (i == null || j == null) {
      return (
        joints: joints,
        members: const [],
        error: pickText(
          'العضو رقم ${k + 1} فيه رقم عقدة مش صحيح.',
          'Member ${k + 1} has a joint number that is not valid.',
        ),
      );
    }
    if (i < 0 || j < 0 || i >= joints.length || j >= joints.length) {
      return (
        joints: joints,
        members: const [],
        error: pickText(
          'العضو رقم ${k + 1} بيشاور على عقدة مش موجودة ($i، $j) — عندك '
              '${joints.length} عقدة (من 0 ل${joints.length - 1}).',
          'Member ${k + 1} points at a joint that does not exist ($i, $j) - '
              'you have ${joints.length} joints (from 0 to '
              '${joints.length - 1}).',
        ),
      );
    }
    if (i == j) {
      return (
        joints: joints,
        members: const [],
        error: pickText(
          'العضو رقم ${k + 1} من عقدة لنفسها ($i).',
          'Member ${k + 1} runs from a joint to itself ($i).',
        ),
      );
    }
    final a = joints[i], b = joints[j];
    if ((a.x - b.x).abs() < 1e-9 && (a.y - b.y).abs() < 1e-9) {
      return (
        joints: joints,
        members: const [],
        error: pickText(
          'العضو رقم ${k + 1} بين عقدتين على نفس النقطة — طوله صفر.',
          'Member ${k + 1} joins two joints at the same point - its length is zero.',
        ),
      );
    }
    members.add(TrussMember(i, j, label: 'M${k + 1}'));
  }
  if (members.isEmpty) {
    return (
      joints: joints,
      members: const [],
      error: pickText(
        'مفيش أعضاء — اكتب عضو واحد على الأقل.',
        'No members: write at least one member.',
      ),
    );
  }
  return (joints: joints, members: members, error: null);
}

/// فحص الاستقرار بالعد: `m + r` مقابل `2j`.
///
/// ده شرط لازم مش كافي: ممكن يعدّي العد ويكون الشكل هندسياً غير مستقر،
/// وبعدين الحل نفسه يفشل — والشاشة بتوري الفشل ده كمان.
({String state, String message, int m, int r, int j, int dof}) trussStability({
  required int jointCount,
  required int memberCount,
  required int reactionCount,
}) {
  final dof = 2 * jointCount;
  final known = memberCount + reactionCount;
  final state = known < dof
      ? 'mechanism'
      : known == dof
      ? 'determinate'
      : 'indeterminate';
  final message = switch (state) {
    'mechanism' => pickText(
      'ميكانيزم: الأعضاء + ردود الفعل = $known، ودرجات الحرية = $dof '
          '(ناقص ${dof - known}) — الشكل غير مستقر، ومفيش أرقام.',
      'Mechanism: members + reactions = $known, and the degrees of freedom = '
          '$dof (short by ${dof - known}) - the shape is unstable, and there '
          'are no numbers.',
    ),
    'determinate' => pickText(
      'محدد استاتيكياً: الأعضاء + ردود الفعل = $known = درجات الحرية $dof.',
      'Statically determinate: members + reactions = $known = the degrees of '
          'freedom $dof.',
    ),
    _ => pickText(
      'غير محدد استاتيكياًً: الأعضاء + ردود الفعل = $known أكبر من درجات الحرية $dof '
          '(زيادة ${known - dof}) — الطريقة دي مش بتحله، ومفيش أرقام.',
      'Statically indeterminate: members + reactions = $known is more than the '
          'degrees of freedom $dof (over by ${known - dof}) - this method does '
          'not solve it, and there are no numbers.',
    ),
  };
  return (
    state: state,
    message: message,
    m: memberCount,
    r: reactionCount,
    j: jointCount,
    dof: dof,
  );
}

/// يبني الجمالون الحر بإسناد مفصل عند [pinJoint] ورولر عند [rollerJoint].
({TrussModel? model, String? error}) buildFreeTruss({
  required List<TrussJoint> joints,
  required List<TrussMember> members,
  required int pinJoint,
  required int rollerJoint,
  int loadJoint = 0,
  double loadKN = 1,
}) {
  if (pinJoint < 0 ||
      pinJoint >= joints.length ||
      rollerJoint < 0 ||
      rollerJoint >= joints.length) {
    return (
      model: null,
      error: pickText(
        'الإسناد بيشاور على عقدة مش موجودة.',
        'The supports point at a joint that does not exist.',
      ),
    );
  }
  if (pinJoint == rollerJoint) {
    return (
      model: null,
      error: pickText(
        'المفصل والرولر على نفس العقدة — الشكل بيلف، مفيش اتزان.',
        'The pin and the roller sit on the same joint - the shape turns, there is no equilibrium.',
      ),
    );
  }
  final a = joints[pinJoint], b = joints[rollerJoint];
  if ((a.x - b.x).abs() < 1e-9) {
    return (
      model: null,
      error: pickText(
        'المفصل والرولر على نفس الرأسي (x = ${a.x.toStringAsFixed(2)}) — الرولر مش بيمنع الدوران.',
        'The pin and the roller are on the same vertical '
            '(x = ${a.x.toStringAsFixed(2)}) - the roller does not stop rotation.',
      ),
    );
  }
  return (
    model: TrussModel(
      joints: joints,
      members: members,
      supports: {pinJoint: TrussSupport.pin, rollerJoint: TrussSupport.roller},
      loads: {
        loadJoint.clamp(0, math.max(0, joints.length - 1)): (0.0, -loadKN),
      },
      label: pickText('حر', 'free'),
    ),
    error: null,
  );
}
