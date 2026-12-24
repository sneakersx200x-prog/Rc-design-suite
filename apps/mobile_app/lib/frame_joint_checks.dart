// 6-8-2-3-2, printed p.6-87: the column of a frame of adequate ductility, as
// comparisons, each carrying the number it computed and the number it has to
// clear. A verdict with one number beside it is a statement; a check is two
// numbers side by side.
//
// The clause is the adequate grade's. 6-8-2-2-3 (printed 6-84) governs the
// columns of a limited frame and asks different things - stirrup spacing, not
// these four numbers - so a frame that has not declared the adequate grade is
// not asked them at all, and the row says which clause governs it instead. A
// real number on the wrong subject is worse than a number that is not there.
//
// Every input is nullable on purpose. A missing one does not become zero and
// does not become a pass: the check is `notComputed`, and its note names the
// number that is missing. The one thing this file never does is print a tick
// over a number nobody computed.

import 'seismic_engine.dart';

/// What became of one comparison.
enum FrameJointCheckState {
  /// Both numbers are there and the value clears the limit.
  passed,

  /// Both numbers are there and it does not.
  failed,

  /// The clause does not ask this of this member - a limited frame, or a
  /// compression below 0.04 A_g f_cu. Not asked is not a pass.
  notAsked,

  /// An input the comparison needs is missing, and the note names it.
  notComputed,
}

/// One comparison of 6-8-2-3-2.
class FrameJointCheck {
  const FrameJointCheck({
    required this.key,
    required this.item,
    required this.text,
    required this.state,
    required this.note,
    this.value,
    this.limit,
    this.unit = '',
    this.decimals = 0,
  });

  /// Stable key, so a test and a screen can name the same row.
  final String key;

  /// The clause's own letter: 'أ', 'ب' or 'ج'.
  final String item;

  /// The requirement in one line.
  final String text;

  final FrameJointCheckState state;

  /// Why the state is what it is: the two numbers, or the input that is
  /// missing, or the clause that governs instead.
  final String note;

  final double? value;
  final double? limit;
  final String unit;
  final int decimals;

  static const String clause = '6-8-2-3-2';
  static const String page = '6-87';

  bool get pass => state == FrameJointCheckState.passed;

  /// True only where both numbers are there. One number is a statement.
  bool get hasBothNumbers => value != null && limit != null;

  /// The row as the page prints it: the computed number, the relation, the
  /// limit. Empty where a number is missing, because there is nothing to
  /// compare and a relation with one side blank is a claim.
  String get valueLine {
    if (!hasBothNumbers) return '';
    // A row the clause did not ask has two numbers that are not a comparison:
    // printing them with a relation would read as a verdict nobody gave.
    if (state != FrameJointCheckState.passed &&
        state != FrameJointCheckState.failed) {
      return '';
    }
    final u = unit.isEmpty ? '' : ' $unit';
    final v = value!.toStringAsFixed(decimals);
    final l = limit!.toStringAsFixed(decimals);
    return '$v$u ${pass ? '≥' : '<'} $l$u';
  }
}

/// The four rows of 6-8-2-3-2: (أ) twice, (ب), and (ج).
List<FrameJointCheck> frameJointChecks({
  required DuctilityLevel? grade,
  required double columnLeastMm,
  required double columnLargestMm,
  required double columnDepthAlongBeamMm,
  required double? largestBeamBarThroughJointMm,
  required List<double>? beamCapacitiesKNm,
  required double? columnCapacityBelowKNm,
  required double? columnCapacityAboveKNm,
  required double? axialKN,
  required double? grossAreaMm2,
  required double? fcu,
}) {
  if (grade != DuctilityLevel.adequate) {
    final why = grade == DuctilityLevel.limited
        ? 'الإطار معلن محدود المطاولة، والحاكم على أعمدة ده البند ٦-٨-٢-٢-٣ '
              '(ص.٦-٨٤)، وهو بيسأل عن مسافات الكانات مش عن الأرقام دي. '
              'مفيش رقم من طبقة تانية بيتكتب على العمود هنا.'
        : 'مستوى المطاولة مش معلن، فالبند مش موجّه للعمود ده: '
              'من غير إعلان المطاولة الكافية مفيش حكم، ومفيش تمرير بالصمت.';
    return [
      for (final row in _rows)
        FrameJointCheck(
          key: row.$1,
          item: row.$2,
          text: row.$3,
          state: FrameJointCheckState.notAsked,
          note: why,
        ),
    ];
  }

  final out = <FrameJointCheck>[];

  // (أ), first number: the smallest side of the section.
  const leastLimitMm = 300.0;
  out.add(
    FrameJointCheck(
      key: 'a1',
      item: 'أ',
      text: 'أصغر بعد في قطاع العمود لا يقل عن ٣٠٠ مم',
      value: columnLeastMm,
      limit: leastLimitMm,
      unit: 'mm',
      state: columnLeastMm >= leastLimitMm
          ? FrameJointCheckState.passed
          : FrameJointCheckState.failed,
      note: columnLeastMm >= leastLimitMm
          ? 'أصغر بعد ${columnLeastMm.toStringAsFixed(0)} مم يقابل الحد '
                '${leastLimitMm.toStringAsFixed(0)} مم.'
          : 'أصغر بعد ${columnLeastMm.toStringAsFixed(0)} مم أقل من '
                '${leastLimitMm.toStringAsFixed(0)} مم؛ القطاع نفسه هو الغلط، '
                'والحديد مش بيصلحه.',
    ),
  );

  // (أ), second number: the shape of the section, not its size.
  const ratioLimit = 0.40;
  final ratio = columnLargestMm <= 0 ? null : columnLeastMm / columnLargestMm;
  out.add(
    FrameJointCheck(
      key: 'a2',
      item: 'أ',
      text: 'نسبة أصغر بعد إلى أكبر بعد لا تقل عن ٠٫٤٠',
      value: ratio,
      limit: ratioLimit,
      decimals: 2,
      state: ratio == null
          ? FrameJointCheckState.notComputed
          : (ratio >= ratioLimit
                ? FrameJointCheckState.passed
                : FrameJointCheckState.failed),
      note: ratio == null
          ? 'أكبر بعد في القطاع مش مدخل، فالنسبة مش محسوبة.'
          : 'النسبة ${ratio.toStringAsFixed(2)} على قطاع '
                '${columnLeastMm.toStringAsFixed(0)} × '
                '${columnLargestMm.toStringAsFixed(0)} مم مقابل '
                '${ratioLimit.toStringAsFixed(2)}؛ الحد بيسأل عن النسبة مش عن '
                'المساحة، فمقطع كبير ورفيع بيسقط.',
    ),
  );

  // (ب): the depth along the beam, against twenty bar diameters.
  final phi = largestBeamBarThroughJointMm;
  out.add(
    FrameJointCheck(
      key: 'b',
      item: 'ب',
      text: 'بعد العمود في اتجاه الكمرة لا يقل عن ٢٠ مثل قطر أكبر سيخ ممتد '
          'عبر الوصلة',
      value: columnDepthAlongBeamMm,
      limit: phi == null ? null : 20 * phi,
      unit: 'mm',
      state: phi == null
          ? FrameJointCheckState.notComputed
          : (columnDepthAlongBeamMm >= 20 * phi
                ? FrameJointCheckState.passed
                : FrameJointCheckState.failed),
      note: phi == null
          ? 'قطر أكبر سيخ ممتد عبر الوصلة مش مدخل، فالعشرين ضعف مش محسوبة.'
          : 'بعد العمود ${columnDepthAlongBeamMm.toStringAsFixed(0)} مم مقابل '
                '٢٠ × ${phi.toStringAsFixed(0)} = '
                '${(20 * phi).toStringAsFixed(0)} مم.',
    ),
  );

  // (ج): the strong column, weak beam sum, and the compression that decides
  // whether the clause asks for it at all.
  final below = columnCapacityBelowKNm;
  final above = columnCapacityAboveKNm;
  double? sumColumn;
  String? missing;
  if (below == null) {
    missing = 'مقاومة العمود اللي تحت الوصلة مش محسوبة.';
  } else if (above == null) {
    missing =
        'العمود اللي فوق الوصلة مش في الموديل، فمجموع مقاومة الأعمدة عند '
        'الوصلة مش محسوب: البند بيجمع الاتنين، ورقم واحد مش مجموع.';
  } else {
    sumColumn = below + above;
  }

  JointCapacity? j;
  if (sumColumn != null) {
    j = SeismicActions.jointCapacity(
      beamCapacitiesKNm: beamCapacitiesKNm,
      sumColumnCapacitiesKNm: sumColumn,
      axialKN: axialKN,
      grossAreaMm2: grossAreaMm2,
      fcu: fcu,
    );
  }

  FrameJointCheckState state;
  String note;
  if (j == null) {
    state = FrameJointCheckState.notComputed;
    note =
        missing ??
        'مقاومة الكمرات أو الحمل المحوري أو مساحة المقطع الإجمالية أو f_cu '
            'ناقصة، والمعادلة [6-62] محتاجة الأربعة.';
  } else if (!j.required) {
    state = FrameJointCheckState.notAsked;
    note =
        'الضغط المحوري ${j.compressionRatio.toStringAsFixed(3)} من '
        'A_g f_cu، أي أقل من ٠٫٠٤: البند مش بيطلب الشرط ده هنا. '
        'ومش طلب مش تمرير.';
  } else {
    state = j.pass!
        ? FrameJointCheckState.passed
        : FrameJointCheckState.failed;
    note =
        'الضغط المحوري ${j.compressionRatio.toStringAsFixed(3)} من '
        'A_g f_cu فوق ٠٫٠٤، فالشرط مطلوب: ΣM_c = '
        '${j.sumColumnKNm.toStringAsFixed(1)} كN.م مقابل ١٫٢ × ΣM_g = '
        '${j.requiredColumnKNm.toStringAsFixed(1)} كN.م.';
  }
  out.add(
    FrameJointCheck(
      key: 'c',
      item: 'ج',
      text: 'ΣM_c لا تقل عن ١٫٢ ΣM_g حيث الضغط المحوري > ٠٫٠٤ A_g f_cu',
      value: j?.sumColumnKNm ?? sumColumn,
      limit: j?.requiredColumnKNm,
      unit: 'kN.m',
      decimals: 1,
      state: state,
      note: note,
    ),
  );

  return out;
}

/// The rows in order, before any number: the keys, the letters and the text.
const List<(String, String, String)> _rows = [
  ('a1', 'أ', 'أصغر بعد في قطاع العمود لا يقل عن ٣٠٠ مم'),
  ('a2', 'أ', 'نسبة أصغر بعد إلى أكبر بعد لا تقل عن ٠٫٤٠'),
  ('b', 'ب', 'بعد العمود في اتجاه الكمرة لا يقل عن ٢٠ مثل قطر أكبر سيخ'),
  ('c', 'ج', 'ΣM_c لا تقل عن ١٫٢ ΣM_g حيث الضغط المحوري > ٠٫٠٤ A_g f_cu'),
];

/// The failed rows, in the order the clause prints them. Empty means nothing
/// this clause asks of this frame failed - which is not the same as the frame
/// passing, because a row that was not asked and a row that could not be
/// computed are both absent from here.
List<FrameJointCheck> frameJointFailures(List<FrameJointCheck> checks) =>
    checks.where((c) => c.state == FrameJointCheckState.failed).toList();
