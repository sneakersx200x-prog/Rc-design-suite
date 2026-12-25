/// الإطار كمنظومة إنشائية، مش كأداة تحليل: النوع بيتحدد من التربة والبحر،
/// والعمق من نسبة في البحر، والوصلة من نسبة جساءة الكمرة للعمود.
///
/// كل رقم هنا مأخوذ من المحاضرة وصفحته مكتوبة معاه، ومفيش رقم من غير مصدر:
/// lecture 8 (Frames) — ص 6 البحر، ص 7 العمق، ص 9 الاختيار، ص 13 الوصلات.
library;

import 'dart:math' as math;

import '../l10n.dart';

/// تربة الموقع، لأنها اللي بتحكم النوع (محاضرة 8، ص 8 و9).
enum FrameSoil {
  /// تربة ضعيفة (طفلة): هبوط مختلف متوقع.
  weak,

  /// مفيش بيانات تربة، أو رمل.
  none,

  /// تربة صلبة: صخر أو رمل مدكوك.
  hard,
}

String soilLabel(FrameSoil s) => switch (s) {
  FrameSoil.weak => pickText('تربة ضعيفة (طفلة)', 'weak soil (clay)'),
  FrameSoil.none => pickText(
    'مفيش بيانات تربة / رمل',
    'no soil data / sand',
  ),
  FrameSoil.hard => pickText(
    'تربة صلبة (صخر أو رمل مدكوك)',
    'stiff soil (rock or compacted sand)',
  ),
};

/// أنواع الإطار الستة (محاضرة 8، ص 4).
enum HallFrameType { threeHinged, twoHinged, fixed }

String typeLabel(HallFrameType t, {bool inclined = false}) {
  final base = switch (t) {
    HallFrameType.threeHinged => pickText('٣ مفاصل', 'three-hinged'),
    HallFrameType.twoHinged => pickText('٢ مفصلي', 'two-hinged'),
    HallFrameType.fixed => pickText('مثبت', 'fixed'),
  };
  return inclined ? pickText('$base مايل', '$base, sloping') : base;
}

/// درجة عدم التحديد: ٣ مفاصل = محدد، ٢ مفصلي = مرة، مثبت = مرتين (ص 5).
int indeterminacy(HallFrameType t) => switch (t) {
  HallFrameType.threeHinged => 0,
  HallFrameType.twoHinged => 1,
  HallFrameType.fixed => 2,
};

/// البحر المسموح، بالمتر، مع صفحته.
({double min, double max, double? maxWeakSoil, String source}) spanRangeM(
  HallFrameType t,
) => switch (t) {
  HallFrameType.threeHinged => (
    min: 12,
    max: 15,
    maxWeakSoil: 24,
    source: pickText('محاضرة 8 ص 6', 'lecture 8, p 6'),
  ),
  HallFrameType.twoHinged => (
    min: 12,
    max: 22,
    maxWeakSoil: null,
    source: pickText('محاضرة 8 ص 6', 'lecture 8, p 6'),
  ),
  HallFrameType.fixed => (
    min: 12,
    max: 24,
    maxWeakSoil: null,
    source: pickText('محاضرة 8 ص 6', 'lecture 8, p 6'),
  ),
};

/// نسبة العمق للبحر: ٣ مفاصل L/10، ٢ مفصلي L/(12→14)، مثبت L/(14→16).
({double shallowest, double deepest, String ratio, String source}) depthRatio(
  HallFrameType t,
) => switch (t) {
  HallFrameType.threeHinged => (
    shallowest: 1 / 10,
    deepest: 1 / 10,
    ratio: 'L/10',
    source: pickText('محاضرة 8 ص 7', 'lecture 8, p 7'),
  ),
  HallFrameType.twoHinged => (
    shallowest: 1 / 14,
    deepest: 1 / 12,
    ratio: 'L/(12→14)',
    source: pickText('محاضرة 8 ص 7 و11', 'lecture 8, p 7 and 11'),
  ),
  HallFrameType.fixed => (
    shallowest: 1 / 16,
    deepest: 1 / 14,
    ratio: 'L/(14→16)',
    source: pickText('محاضرة 8 ص 7 و12', 'lecture 8, p 7 and 12'),
  ),
};

/// العمق من البحر، بالمليمتر، كمدى: أعمق وأقل عمق تسمح به النسبة.
///
/// [inclinedSpanM] هو البحر المايل L′ لو الإطار مايل، والنسبة بتتطبق عليه لا على
/// البحر الأفقي (محاضرة 8، ص 7).
({double shallowestMm, double deepestMm, String ratio, String source})
frameDepthMm(
  HallFrameType type,
  double spanM, {
  bool inclined = false,
  double? inclinedSpanM,
}) {
  final r = depthRatio(type);
  final l = inclined ? (inclinedSpanM ?? spanM) : spanM;
  return (
    shallowestMm: l * r.shallowest * 1000,
    deepestMm: l * r.deepest * 1000,
    ratio: r.ratio,
    source: r.source,
  );
}

/// النوع اللي التربة والبحر بيفرضوه (محاضرة 8، ص 9).
({HallFrameType type, String reason, String source}) suggestType(
  FrameSoil soil,
  double spanM,
) {
  switch (soil) {
    case FrameSoil.weak:
      if (spanM <= 22) {
        return (
          type: HallFrameType.threeHinged,
          reason: pickText(
            'تربة ضعيفة: النظام المحدد لا يتأثر بالهبوط المختلف (ص 8)، والبحر 12→22 م يقع في مدى ٣ مفاصل',
            'weak soil: a determinate system does not feel differential '
            'settlement (p 8), and a span of 12→22 m falls in the three-hinged '
            'range',
          ),
          source: pickText('محاضرة 8 ص 9', 'lecture 8, p 9'),
        );
      }
      return (
        type: HallFrameType.fixed,
        reason: pickText(
          'بحر أكبر من 22 م: المحاضرة تسمح بـ٣ مفاصل حتى 24 م في التربة الضعيفة فقط بقرار من المصمم',
          'span over 22 m: the lecture allows three hinges up to 24 m in weak '
          'soil only, and only on the designer\'s decision',
        ),
        source: pickText('محاضرة 8 ص 6 و9', 'lecture 8, p 6 and 9'),
      );
    case FrameSoil.none:
      if (spanM <= 22) {
        return (
          type: HallFrameType.twoHinged,
          reason: pickText(
            'مفيش بيانات تربة أو رمل، والبحر 12→22 م',
            'no soil data, or sand, and a span of 12→22 m',
          ),
          source: pickText('محاضرة 8 ص 9', 'lecture 8, p 9'),
        );
      }
      return (
        type: HallFrameType.fixed,
        reason: pickText(
          'مفيش بيانات تربة، والبحر 22→24 م',
          'no soil data, and a span of 22→24 m',
        ),
        source: pickText('محاضرة 8 ص 9', 'lecture 8, p 9'),
      );
    case FrameSoil.hard:
      return (
        type: HallFrameType.fixed,
        reason: pickText(
          'تربة صلبة (صخر أو رمل مدكوك): البحر 12→24 م',
          'stiff soil (rock or compacted sand): a span of 12→24 m',
        ),
        source: pickText('محاضرة 8 ص 9', 'lecture 8, p 9'),
      );
  }
}

/// هل اختيار المستخدم يخالف التربة أو البحر؟ الفحص بيرجع سبباً مكتوباً أو null.
({String message, String source})? typeConflict(
  FrameSoil soil,
  double spanM,
  HallFrameType chosen,
) {
  final r = spanRangeM(chosen);
  final maxAllowed = soil == FrameSoil.weak ? (r.maxWeakSoil ?? r.max) : r.max;
  if (spanM > maxAllowed + 1e-9) {
    return (
      message: pickText(
        'البحر ${spanM.toStringAsFixed(1)} م أكبر من أقصى بحر لنوع '
            '${typeLabel(chosen)} (${maxAllowed.toStringAsFixed(0)} م)',
        'The span ${spanM.toStringAsFixed(1)} m is more than the largest span '
            'for a ${typeLabel(chosen)} frame '
            '(${maxAllowed.toStringAsFixed(0)} m)',
      ),
      source: r.source,
    );
  }
  if (spanM < r.min - 1e-9) {
    return (
      message: pickText(
        'البحر ${spanM.toStringAsFixed(1)} م أصغر من أقل بحر للإطار '
            '(${r.min.toStringAsFixed(0)} م): الإطار نظام للبحور الكبيرة',
        'The span ${spanM.toStringAsFixed(1)} m is less than the smallest span '
            'for a frame (${r.min.toStringAsFixed(0)} m): a frame is a system '
            'for large spans',
      ),
      source: r.source,
    );
  }
  final s = suggestType(soil, spanM);
  if (s.type != chosen && indeterminacy(chosen) > indeterminacy(s.type)) {
    return (
      message: pickText(
        '${soilLabel(soil)} مع بحر ${spanM.toStringAsFixed(1)} م: '
            'المحاضرة تختار ${typeLabel(s.type)}، و${typeLabel(chosen)} غير محدد '
            'أكثر، والهبوط المختلف يقلب اتجاه العزم فيه (ص 8)',
        '${soilLabel(soil)} with a span of ${spanM.toStringAsFixed(1)} m: the '
            'lecture picks ${typeLabel(s.type)}, and ${typeLabel(chosen)} is '
            'more indeterminate, so differential settlement turns the moment '
            'round in it (p 8)',
      ),
      source: pickText('محاضرة 8 ص 8 و9', 'lecture 8, p 8 and 9'),
    );
  }
  return null;
}

/// نوع الوصلة بين الكمرة والعمود، محكوم بنسبة t_b إلى t_c لا باختيار حر
/// (محاضرة 8 ص 13، ومحاضرة 7 ص 6).
({bool rigid, String verdict, String source, List<String> options}) jointType({
  required double beamDepthM,
  required double columnDepthM,
}) {
  final tb = beamDepthM * 1000;
  final tc = columnDepthM * 1000;
  if (tc >= 0.8 * tb) {
    return (
      rigid: true,
      verdict: pickText(
        'وصلة مثبتة: t_c = ${tc.round()} ≥ 0.8 t_b = ${(0.8 * tb).round()} مم، '
            'والعزم يتوزع على العمود والكمرة',
        'Fixed connection: t_c = ${tc.round()} ≥ 0.8 t_b = '
            '${(0.8 * tb).round()} mm, and the moment is shared between the '
            'column and the beam',
      ),
      source: pickText('محاضرة 8 ص 13', 'lecture 8, p 13'),
      options: const [],
    );
  }
  if (tc <= tb / 2 + 1e-9) {
    return (
      rigid: false,
      verdict: pickText(
        'وصلة مفصلية: t_c = ${tc.round()} ≈ t_b/2 = ${(tb / 2).round()} مم، '
            'والعمود لا يأخذ عزماً من الكمرة',
        'Pinned connection: t_c = ${tc.round()} ≈ t_b/2 = ${(tb / 2).round()} '
            'mm, and the column takes no moment from the beam',
      ),
      source: pickText('محاضرة 8 ص 13', 'lecture 8, p 13'),
      options: const [],
    );
  }
  // الحالة اللي بين الاثنين: المحاضرة ما بتغطيهاش، فبنعرض القرارات اللي
  // بتدخلها في حالة معروفة بدل ما نسيب المصمم واقف.
  final maxBeamForRigidMm = tc / 0.8;
  final minBeamForHingedMm = 2 * tc;
  return (
    rigid: false,
    verdict: pickText(
      'بين الاثنين: t_c = ${tc.round()} أصغر من 0.8 t_b = '
          '${(0.8 * tb).round()} مم وأكبر من t_b/2 = ${(tb / 2).round()} مم — '
          'المحاضرة لا تعطي وصلة بين الحالتين، فالاختيار يحتاج قرار المصمم',
      'Between the two: t_c = ${tc.round()} is less than 0.8 t_b = '
          '${(0.8 * tb).round()} mm and more than t_b/2 = '
          '${(tb / 2).round()} mm - the lecture gives no connection between the '
          'two states, so the choice needs the designer\'s decision',
    ),
    source: pickText('محاضرة 8 ص 13', 'lecture 8, p 13'),
    options: [
      pickText(
        'مثبتة: قلل عمق الكمرة إلى ${maxBeamForRigidMm.floor()} مم أو أقل '
            '(t_b ≤ t_c/0.8 = ${maxBeamForRigidMm.toStringAsFixed(0)} مم)',
        'Fixed: reduce the beam depth to ${maxBeamForRigidMm.floor()} mm or '
            'less (t_b ≤ t_c/0.8 = ${maxBeamForRigidMm.toStringAsFixed(0)} mm)',
      ),
      pickText(
        'مفصلية: قلل عمق الكمرة أو كبّر العمود لحد t_b ≥ 2 t_c = '
            '${minBeamForHingedMm.toStringAsFixed(0)} مم',
        'Pinned: reduce the beam depth, or enlarge the column until '
            't_b ≥ 2 t_c = ${minBeamForHingedMm.toStringAsFixed(0)} mm',
      ),
      pickText(
        'أو خدها مثبتة بالتحفظ، والتحفظ يتكتب على الشاشة مع رقمه',
        'Or take it as fixed on the conservative side, and the conservatism is '
            'written on the screen with its number',
      ),
    ],
  );
}

/// المفصل الحقيقي: أبعاده من المحاضرة (محاضرة 8، ص 10).
({double gapMm, double xMm, double eMm, String source}) realHingeDimensions({
  required double t1Mm,
  required double t2Mm,
  required double yMm,
}) {
  final x = (t1Mm + t2Mm) / 3;
  final e = x * (t1Mm + t2Mm) / yMm;
  return (
    gapMm: 20,
    xMm: x,
    eMm: e,
    source: pickText('محاضرة 8 ص 10', 'lecture 8, p 10'),
  );
}

/// أقل بحر يقع فيه عمق معين، للعرض: البحر اللي النسبة تطلبه.
double spanForDepthMm(HallFrameType type, double depthMm) {
  final r = depthRatio(type);
  return depthMm / 1000 / math.max(r.shallowest, r.deepest);
}
