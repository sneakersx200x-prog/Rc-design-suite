/// الإطار كمنظومة إنشائية، مش كأداة تحليل: النوع بيتحدد من التربة والبحر،
/// والعمق من نسبة في البحر، والوصلة من نسبة جساءة الكمرة للعمود.
///
/// كل رقم هنا مأخوذ من المحاضرة وصفحته مكتوبة معاه، ومفيش رقم من غير مصدر:
/// lecture 8 (Frames) — ص 6 البحر، ص 7 العمق، ص 9 الاختيار، ص 13 الوصلات.
library;

import 'dart:math' as math;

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
  FrameSoil.weak => 'تربة ضعيفة (طفلة)',
  FrameSoil.none => 'مفيش بيانات تربة / رمل',
  FrameSoil.hard => 'تربة صلبة (صخر أو رمل مدكوك)',
};

/// أنواع الإطار الستة (محاضرة 8، ص 4).
enum HallFrameType { threeHinged, twoHinged, fixed }

String typeLabel(HallFrameType t, {bool inclined = false}) {
  final base = switch (t) {
    HallFrameType.threeHinged => '٣ مفاصل',
    HallFrameType.twoHinged => '٢ مفصلي',
    HallFrameType.fixed => 'مثبت',
  };
  return inclined ? '$base مايل' : base;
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
    source: 'محاضرة 8 ص 6',
  ),
  HallFrameType.twoHinged => (
    min: 12,
    max: 22,
    maxWeakSoil: null,
    source: 'محاضرة 8 ص 6',
  ),
  HallFrameType.fixed => (
    min: 12,
    max: 24,
    maxWeakSoil: null,
    source: 'محاضرة 8 ص 6',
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
    source: 'محاضرة 8 ص 7',
  ),
  HallFrameType.twoHinged => (
    shallowest: 1 / 14,
    deepest: 1 / 12,
    ratio: 'L/(12→14)',
    source: 'محاضرة 8 ص 7 و11',
  ),
  HallFrameType.fixed => (
    shallowest: 1 / 16,
    deepest: 1 / 14,
    ratio: 'L/(14→16)',
    source: 'محاضرة 8 ص 7 و12',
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
          reason: 'تربة ضعيفة: النظام المحدد لا يتأثر بالهبوط المختلف (ص 8)، والبحر 12→22 م يقع في مدى ٣ مفاصل',
          source: 'محاضرة 8 ص 9',
        );
      }
      return (
        type: HallFrameType.fixed,
        reason: 'بحر أكبر من 22 م: المحاضرة تسمح بـ٣ مفاصل حتى 24 م في التربة الضعيفة فقط بقرار من المصمم',
        source: 'محاضرة 8 ص 6 و9',
      );
    case FrameSoil.none:
      if (spanM <= 22) {
        return (
          type: HallFrameType.twoHinged,
          reason: 'مفيش بيانات تربة أو رمل، والبحر 12→22 م',
          source: 'محاضرة 8 ص 9',
        );
      }
      return (
        type: HallFrameType.fixed,
        reason: 'مفيش بيانات تربة، والبحر 22→24 م',
        source: 'محاضرة 8 ص 9',
      );
    case FrameSoil.hard:
      return (
        type: HallFrameType.fixed,
        reason: 'تربة صلبة (صخر أو رمل مدكوك): البحر 12→24 م',
        source: 'محاضرة 8 ص 9',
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
      message:
          'البحر ${spanM.toStringAsFixed(1)} م أكبر من أقصى بحر لنوع '
          '${typeLabel(chosen)} (${maxAllowed.toStringAsFixed(0)} م)',
      source: r.source,
    );
  }
  if (spanM < r.min - 1e-9) {
    return (
      message:
          'البحر ${spanM.toStringAsFixed(1)} م أصغر من أقل بحر للإطار '
          '(${r.min.toStringAsFixed(0)} م): الإطار نظام للبحور الكبيرة',
      source: r.source,
    );
  }
  final s = suggestType(soil, spanM);
  if (s.type != chosen && indeterminacy(chosen) > indeterminacy(s.type)) {
    return (
      message:
          '${soilLabel(soil)} مع بحر ${spanM.toStringAsFixed(1)} م: '
          'المحاضرة تختار ${typeLabel(s.type)}، و${typeLabel(chosen)} غير محدد '
          'أكثر، والهبوط المختلف يقلب اتجاه العزم فيه (ص 8)',
      source: 'محاضرة 8 ص 8 و9',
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
      verdict:
          'وصلة مثبتة: t_c = ${tc.round()} ≥ 0.8 t_b = ${(0.8 * tb).round()} مم، '
          'والعزم يتوزع على العمود والكمرة',
      source: 'محاضرة 8 ص 13',
      options: const [],
    );
  }
  if (tc <= tb / 2 + 1e-9) {
    return (
      rigid: false,
      verdict:
          'وصلة مفصلية: t_c = ${tc.round()} ≈ t_b/2 = ${(tb / 2).round()} مم، '
          'والعمود لا يأخذ عزماً من الكمرة',
      source: 'محاضرة 8 ص 13',
      options: const [],
    );
  }
  // الحالة اللي بين الاثنين: المحاضرة ما بتغطيهاش، فبنعرض القرارات اللي
  // بتدخلها في حالة معروفة بدل ما نسيب المصمم واقف.
  final maxBeamForRigidMm = tc / 0.8;
  final minBeamForHingedMm = 2 * tc;
  return (
    rigid: false,
    verdict:
        'بين الاثنين: t_c = ${tc.round()} أصغر من 0.8 t_b = '
        '${(0.8 * tb).round()} مم وأكبر من t_b/2 = ${(tb / 2).round()} مم — '
        'المحاضرة لا تعطي وصلة بين الحالتين، فالاختيار يحتاج قرار المصمم',
    source: 'محاضرة 8 ص 13',
    options: [
      'مثبتة: قلل عمق الكمرة إلى ${maxBeamForRigidMm.floor()} مم أو أقل '
          '(t_b ≤ t_c/0.8 = ${maxBeamForRigidMm.toStringAsFixed(0)} مم)',
      'مفصلية: قلل عمق الكمرة أو كبّر العمود لحد t_b ≥ 2 t_c = '
          '${minBeamForHingedMm.toStringAsFixed(0)} مم',
      'أو خدها مثبتة بالتحفظ، والتحفظ يتكتب على الشاشة مع رقمه',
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
  return (gapMm: 20, xMm: x, eMm: e, source: 'محاضرة 8 ص 10');
}

/// أقل بحر يقع فيه عمق معين، للعرض: البحر اللي النسبة تطلبه.
double spanForDepthMm(HallFrameType type, double depthMm) {
  final r = depthRatio(type);
  return depthMm / 1000 / math.max(r.shallowest, r.deepest);
}
