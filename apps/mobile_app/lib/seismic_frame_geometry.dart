/// cl 6-8-2-1-1, printed p.6-81 (PDF 272): the two geometry conditions every
/// seismic-resisting frame has to satisfy before any ductility level is
/// discussed.
///
/// Read from the page, not from a summary:
///
/// «يُشترط في الإطارات المقاومة للزلازل أن تحقق عناصرها ما يلي:
///  أ. ألا تزيد المسافة بين محور الكمرة ومنتصف قطاع العمود في المسقط الأفقي
///     على ربع بُعد العمود مقاسًا في الاتجاه العمودي على محور الكمرة.
///  ب. ألا يزيد عرض الكمرة على الأقل من: عرض العمود + عمق الكمرة · ضعف عرض
///     العمود.»
///
/// The second condition's two limits sit as bullets under «الأقل من», so the
/// beam width may not exceed **the lesser of** them - not the first alone and
/// not both together.
///
/// A frame outside these is outside 6-8-2 altogether, so the app must refuse it
/// rather than design it and print a ductility level the code does not support.
library;

/// The verdict for one beam line.
class FrameGeometry {
  const FrameGeometry({
    required this.ok,
    required this.limitMm,
    required this.governingTerm,
    required this.note,
  });

  final bool ok;

  /// The lesser of the two limits on the beam width, mm.
  final double limitMm;

  /// Which of the two terms produced [limitMm], by the clause's own wording.
  final String governingTerm;

  /// What the row says, never empty.
  final String note;
}

/// Condition (ب): beam width not more than the lesser of (column width + beam
/// depth) and (twice the column width).
///
/// [columnWidthMm] is the column dimension **perpendicular to the beam axis**,
/// the same dimension condition (أ) measures. The page does not say which of the
/// column's two dimensions it means, so the row prints which one it used rather
/// than choosing silently.
FrameGeometry seismicFrameWidth({
  required double beamWidthMm,
  required double beamDepthMm,
  required double columnWidthMm,
  required bool alongX,
}) {
  if (beamWidthMm <= 0 || beamDepthMm <= 0 || columnWidthMm <= 0) {
    return const FrameGeometry(
      ok: false,
      limitMm: 0,
      governingTerm: 'not computed',
      note:
          'cl 6-8-2-1-1(ب) p.6-81: needs the beam width, the beam depth and the '
          'column dimension perpendicular to the beam axis. One of them was not '
          'held, so no limit is printed rather than a limit with a guessed term '
          'in it.',
    );
  }
  final sum = columnWidthMm + beamDepthMm;
  final twice = 2 * columnWidthMm;
  final governsSum = sum < twice;
  final limit = governsSum ? sum : twice;
  final term = governsSum
      ? 'عرض العمود + عمق الكمرة'
      : 'ضعف عرض العمود';
  final ok = beamWidthMm <= limit;
  final axis = alongX ? 'X' : 'Y';
  return FrameGeometry(
    ok: ok,
    limitMm: limit,
    governingTerm: term,
    note:
        'cl 6-8-2-1-1(ب) p.6-81: عرض الكمرة ${beamWidthMm.toStringAsFixed(0)} مم '
        'مقابل ${limit.toStringAsFixed(0)} مم = الأقل من '
        '(${sum.toStringAsFixed(0)} = عرض العمود ${columnWidthMm.toStringAsFixed(0)} '
        '+ عمق الكمرة ${beamDepthMm.toStringAsFixed(0)}) و'
        '(${twice.toStringAsFixed(0)} = ٢ × عرض العمود) — الحاكم: $term · '
        'بُعد العمود المستخدم هو العمودي على محور الكمرة (الكمرة على محور $axis)'
        '${ok ? "" : " · الإطار ده برّه ٦-٨-٢، فمستوى المطاولة وقيمة R مش مثبتين له، والتطبيق مش المفروض يصممه في صمت"}',
  );
}

/// Condition (أ), as a sentence and not a pass.
///
/// The model places beams on grid lines and columns at their intersections, so
/// the distance between the beam axis and the column centre is zero for every
/// frame it can hold. That satisfies the condition **by construction and not by
/// check**, and a row that printed "accepted" for it would be a pass nobody
/// tested - which is the failure this file exists to avoid.
const String seismicFrameOffsetNotRepresented =
    'cl 6-8-2-1-1(أ) p.6-81: الشرط إن المسافة بين محور الكمرة ومنتصف قطاع '
    'العمود ما تزيدش على ربع بُعد العمود في الاتجاه العمودي على المحور. '
    '**الموديل مابيمثّلش إزاحة عمود عن محور الكمرة** — الكمرات على خطوط '
    'الشبكة والأعمدة على تقاطعاتها، فالمسافة صفر بالبناء ومش بالفحص. '
    'الشرط مش متحقق، هو مش قابل للفحص لحد ما يبقى فيه مدخل للإزاحة.';
