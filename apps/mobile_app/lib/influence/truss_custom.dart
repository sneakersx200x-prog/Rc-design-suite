/// جمالون حر: المستخدم بيدخل العقد والأعضاء، والمحرك بيبني المصفوفة.
///
/// الشكل مش قالب: العقد إحداثيات (x, y) بالأمتار، والأعضاء أزواج أرقام عقد
/// (i, j). قبل أي رقم، الشاشة بتفحص الاستقرار: `m + r` مقابل `2j`:
///   - أقل  → ميكانيزم (غير مستقر) — **مفيش أرقام**
///   - يساوي → محدد استاتيكياً — الأرقام تطلع
///   - أكبر → غير محدد استاتيكياً (indeterminate) — **مفيش أرقام** بالطريقة دي
/// وفوق كده، حتى لو العدّ سليم، المصفوفة ممكن تكون شاذة (هندسة منحطة) —
/// الحل بيرجع فشل والشاشة بتقول السبب، مش بتطلّع أرقام.
library;

import 'dart:math' as math;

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
        error:
            'العقدة رقم ${i + 1} مش (x, y): "${jointLines[i]}" — اكتب رقمين مفصولين بفاصلة.',
      );
    }
    final x = double.tryParse(parts[0]);
    final y = double.tryParse(parts[1]);
    if (x == null || y == null) {
      return (
        joints: const [],
        members: const [],
        error: 'العقدة رقم ${i + 1} فيها قيمة مش رقم: "${jointLines[i]}".',
      );
    }
    joints.add(TrussJoint(x, y));
  }
  if (joints.length < 3) {
    return (
      joints: const [],
      members: const [],
      error: 'الجمالون محتاج ٣ عقد على الأقل — مكتوب ${joints.length}.',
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
        error: 'العضو رقم ${k + 1} مش (i, j): "${memberLines[k]}".',
      );
    }
    final i = int.tryParse(parts[0]);
    final j = int.tryParse(parts[1]);
    if (i == null || j == null) {
      return (
        joints: joints,
        members: const [],
        error: 'العضو رقم ${k + 1} فيه رقم عقدة مش صحيح.',
      );
    }
    if (i < 0 || j < 0 || i >= joints.length || j >= joints.length) {
      return (
        joints: joints,
        members: const [],
        error:
            'العضو رقم ${k + 1} بيشاور على عقدة مش موجودة ($i، $j) — عندك '
            '${joints.length} عقدة (من 0 لـ${joints.length - 1}).',
      );
    }
    if (i == j) {
      return (
        joints: joints,
        members: const [],
        error: 'العضو رقم ${k + 1} من عقدة لنفسها ($i).',
      );
    }
    final a = joints[i], b = joints[j];
    if ((a.x - b.x).abs() < 1e-9 && (a.y - b.y).abs() < 1e-9) {
      return (
        joints: joints,
        members: const [],
        error: 'العضو رقم ${k + 1} بين عقدتين على نفس النقطة — طوله صفر.',
      );
    }
    members.add(TrussMember(i, j, label: 'M${k + 1}'));
  }
  if (members.isEmpty) {
    return (
      joints: joints,
      members: const [],
      error: 'مفيش أعضاء — اكتب عضو واحد على الأقل.',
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
    'mechanism' =>
      'ميكانيزم: الأعضاء + ردود الفعل = $known، ودرجات الحرية = $dof '
          '(ناقص ${dof - known}) — الشكل غير مستقر، ومفيش أرقام.',
    'determinate' =>
      'محدد استاتيكياً: الأعضاء + ردود الفعل = $known = درجات الحرية $dof.',
    _ =>
      'غير محدد استاتيكياً: الأعضاء + ردود الفعل = $known أكبر من درجات الحرية $dof '
          '(زيادة ${known - dof}) — الطريقة دي مش بتحله، ومفيش أرقام.',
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
    return (model: null, error: 'الإسناد بيشاور على عقدة مش موجودة.');
  }
  if (pinJoint == rollerJoint) {
    return (
      model: null,
      error: 'المفصل والرولر على نفس العقدة — الشكل بيلف، مفيش اتزان.',
    );
  }
  final a = joints[pinJoint], b = joints[rollerJoint];
  if ((a.x - b.x).abs() < 1e-9) {
    return (
      model: null,
      error:
          'المفصل والرولر على نفس الرأسي (x = ${a.x.toStringAsFixed(2)}) — الرولر مش بيمنع الدوران.',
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
      label: 'حر',
    ),
    error: null,
  );
}
