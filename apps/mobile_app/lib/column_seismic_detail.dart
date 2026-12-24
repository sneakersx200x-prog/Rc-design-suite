// The seismic detailing of a column, held to the frame's ductility grade.
//
// Two clauses, and the grade decides which one the rows are held to:
//
//   limited ductility  - cl 6-8-2-2-3, printed p.6-84 (PDF 275)
//   adequate ductility - cl 6-8-2-3-2, printed p.6-87 (PDF 280)
//
// The engine had the limited clause's s0 and never received the flag that
// turns it on, and the screen said in words that the detailing was not
// implemented - which was true of the screen and false of the engine. Neither
// of them read the grade. A frame the seismic screen calls adequate takes
// R = 7.0, and its columns were detailed on the limited numbers or on nothing:
// a rule applied under the wrong grade is a claim nobody checked, and the
// number it protects is the frame's R.
//
// Every row carries the clause and the printed page it is read from. A
// requirement whose page has not been read here, or whose number this app does
// not compute, says so - it is not a pass, and the word on the block is the
// worst of the rows.
//
// Pure Dart, no Flutter: the screen prints what this returns, and a test holds
// it to numbers written by hand.

import 'dart:math' as math;

import 'column_engine.dart';
import 'seismic_engine.dart' show DuctilityLevel;

/// How one requirement of the seismic clause stands on this column.
enum ColumnSeismicVerdict {
  /// The row meets it, and the number is on the screen.
  pass,

  /// The row does not meet it.
  fail,

  /// The clause prefers it (يفضل) rather than requires it: reported, and it
  /// does not fail the design.
  advisory,

  /// The requirement is read, and what it takes to check it is not computed
  /// here. Not a pass.
  notRead,

  /// It does not apply to this column: no seismic frame, a grade below
  /// limited, or a condition the clause states that this column does not meet.
  notApplicable,

  /// Nobody has said what the row needs - the grade, or a bar diameter.
  notStated,
}

/// One requirement, the number on this column, and the page it comes from.
class ColumnSeismicRow {
  const ColumnSeismicRow({
    required this.requirement,
    required this.measured,
    required this.source,
    required this.verdict,
    this.note = '',
  });

  /// The clause's requirement, in the words this app uses for it.
  final String requirement;

  /// The number on this column, or what is missing and why.
  final String measured;

  /// The clause and the printed page, e.g. 'cl 6-8-2-2-3 (أ), p.6-84'.
  final String source;

  final ColumnSeismicVerdict verdict;

  /// A qualification the number needs. Empty when it needs none.
  final String note;
}

/// The whole detailing of one column group, one row per requirement.
class ColumnSeismicDetail {
  const ColumnSeismicDetail({
    required this.grade,
    required this.heading,
    required this.note,
    required this.rows,
    this.general = const [],
    this.standsAs,
  });

  /// The frame's grade, as the seismic screen holds it. Null is nobody having
  /// said, and it is not 'limited'.
  final DuctilityLevel? grade;

  /// What this block is, and the clause it is being held to.
  final String heading;

  /// The sentence under the rows: what the block does not claim.
  final String note;

  final List<ColumnSeismicRow> rows;

  /// The requirements that hold every element of a seismic system, not only
  /// the column: cl 6-8-1-3, printed p.6-80. Kept apart from [rows] because
  /// they are not the column clause's, and printed as their own block so a
  /// reader does not take them for the ductility grade's requirements.
  final List<ColumnSeismicRow> general;

  /// The word for a block with no rows at all: there is nothing to pass, and a
  /// block of nothing that read PASS would be the lie this file exists to stop.
  final String? standsAs;

  Iterable<ColumnSeismicRow> get _all => [...rows, ...general];

  int get failedCount =>
      _all.where((r) => r.verdict == ColumnSeismicVerdict.fail).length;

  int get unreadCount => _all
      .where(
        (r) =>
            r.verdict == ColumnSeismicVerdict.notRead ||
            r.verdict == ColumnSeismicVerdict.notStated,
      )
      .length;

  /// The word beside the block: the worst of the rows, never the best.
  String get verdictWord {
    // A block with no rows of its own is whatever its state is - 'not stated',
    // 'not applicable' - even when the general block is there to print.
    if (rows.isEmpty && standsAs != null) return standsAs!;
    if (_all.isEmpty) return 'NOT READ';
    if (failedCount > 0) return 'FAIL';
    if (unreadCount > 0) return 'NOT READ';
    return 'PASS';
  }
}

/// A hair of slack on the comparisons, so a number the design printed at the
/// clause's own value is not failed by floating point.
const double _epsilon = 1e-9;

String _mm(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

String _kN(double v) => v.toStringAsFixed(0);

/// The clause's own name for the term that set s0, in this file's words. The
/// engine returns the governor in the language of the card; a row that mixes
/// the two reads as two rules.
String _governorInEnglish(String governedBy) => switch (governedBy) {
  '8 d_b' => '8 d_b',
  '6 d_b' => '6 d_b',
  '24 d_s' => '24 d_s',
  'نصف أصغر بُعد' => 'half the smaller side',
  '١٥٠ مم' => '150 mm',
  _ => governedBy,
};

/// The requirements that hold every element of a seismic system: cl 6-8-1-3,
/// printed p.6-80. They are not the column clause's, and they are not asked of
/// a column that is not in a seismic frame.
List<ColumnSeismicRow> _generalRows(double fcuMpa) => <ColumnSeismicRow>[
  ColumnSeismicRow(
    requirement: 'the concrete grade is not below 25 N/mm2',
    measured: 'f_cu = ${_mm(fcuMpa)} N/mm2',
    source: 'cl 6-8-1-3, p.6-80',
    verdict: fcuMpa + _epsilon >= 25
        ? ColumnSeismicVerdict.pass
        : ColumnSeismicVerdict.fail,
  ),
  const ColumnSeismicRow(
    requirement:
        'plain round bars are not allowed in the longitudinal steel: ribbed '
        'bars are required, mild or high grade',
    measured:
        'not stated: the project does not say whether its longitudinal '
        'steel is ribbed',
    source: 'cl 6-8-1-3, p.6-80',
    verdict: ColumnSeismicVerdict.notStated,
  ),
  const ColumnSeismicRow(
    requirement:
        'the effective stiffness (effective moment of inertia) of the '
        'seismic system is taken as cl 6-1-7 states',
    measured:
        'not applicable: the frame analysis this screen designs on takes the '
        'gross section, and no effective stiffness is applied',
    source: 'cl 6-8-1-3, p.6-80, naming 6-1-7',
    verdict: ColumnSeismicVerdict.notApplicable,
  ),
];

/// The seismic detailing of one column group.
///
/// [tieEndMm] and [tieMidMm] are the spacings the row actually carries, and
/// [confineLengthMm] the length of its critical region, so each row compares
/// what is drawn with what the clause asks for rather than printing the rule
/// twice. [beamBarDiaMm] is the largest beam bar extending through the joint,
/// which only the adequate grade's item (ب) needs.
ColumnSeismicDetail columnSeismicDetail({
  required bool? seismic,
  required DuctilityLevel? grade,
  required double bMm,
  required double hMm,
  required double clearHeightMm,
  required double barDiaMm,
  required double stirrupDiaMm,
  required double fyMpa,
  required double fcuMpa,
  required double puKN,
  required int barsOnFaceB,
  required int barsOnFaceH,
  required double tieEndMm,
  required double tieMidMm,
  required double confineLengthMm,
  double? beamBarDiaMm,
  double? sumColumnMomentKNm,
  double? sumBeamMomentKNm,
}) {
  if (seismic == null) {
    return const ColumnSeismicDetail(
      grade: null,
      heading: 'Seismic detailing: not stated',
      standsAs: 'NOT STATED',
      note:
          'Nobody has said whether these columns are in a seismic frame, so '
          'neither cl 6-8-2-2-3 nor cl 6-8-2-3-2 is claimed. The rows carry '
          'the ordinary stirrup rule, and the tie spacing on them is not the '
          'seismic one. Stating the frame is what brings the checks in.',
      rows: [],
    );
  }
  if (!seismic) {
    return ColumnSeismicDetail(
      grade: grade,
      heading: 'Seismic detailing: not a seismic frame',
      standsAs: 'NOT APPLICABLE',
      note:
          'Stated as not seismic: cl 6-8-2-2-3 and cl 6-8-2-3-2 do not apply, '
          'and the ordinary stirrup spacing is the rule on these rows. A '
          'column that joins a seismic frame later needs the checks back.',
      rows: const [],
    );
  }
  if (grade == null) {
    return ColumnSeismicDetail(
      grade: null,
      heading: 'Seismic detailing: the ductility grade is not stated',
      standsAs: 'NOT STATED',
      general: _generalRows(fcuMpa),
      note:
          'The columns are stated as seismic and the frame ductility grade is '
          'not: cl 6-8-2-2-3 (limited) and cl 6-8-2-3-2 (adequate) ask for '
          'different things, and this screen will not pick one of two clauses '
          'for the reader. The seismic screen is where the grade is set.',
      rows: [],
    );
  }
  if (grade == DuctilityLevel.belowLimited) {
    return ColumnSeismicDetail(
      grade: DuctilityLevel.belowLimited,
      heading: 'Seismic detailing: below limited ductility',
      standsAs: 'NOT APPLICABLE',
      general: _generalRows(fcuMpa),
      note:
          'The frame is detailed below limited ductility, so neither column '
          'clause applies: cl 6-8-2-2-3 is written for limited-ductility '
          'frames and cl 6-8-2-3-2 for adequate ones. cl 6-8-2-1, p.6-81 '
          'takes 85 per cent of the limited grade\'s R for such a frame, and '
          'that discount is what the design carries.',
      rows: [],
    );
  }

  final limited = grade == DuctilityLevel.limited;
  final s0 = seismicConfinementSpacing(
    smallestBarMm: barDiaMm,
    stirrupDiaMm: stirrupDiaMm,
    leastSideMm: math.min(bMm, hMm),
    fy: fyMpa,
  );
  final elsewhere = confinementSpacingElsewhere(s0.s0Mm);
  final region = confinementRegionMm(
    clearHeightMm: clearHeightMm,
    bMm: bMm,
    hMm: hMm,
  );

  final rows = <ColumnSeismicRow>[];

  if (limited) {
    rows.add(
      ColumnSeismicRow(
        requirement:
            'the tie spacing in the critical region, s0: the least of 8 d_b at '
            'f_y 420, 6 d_b at f_y 500, 24 d_s, half the smaller section '
            'dimension, and 150 mm',
        measured:
            's0 = ${_mm(s0.s0Mm)} mm, set by '
            '${_governorInEnglish(s0.governedBy)}; the row carries '
            '${_mm(tieEndMm)} mm',
        source: 'cl 6-8-2-2-3 (أ), p.6-84',
        verdict: tieEndMm <= s0.s0Mm + 0.5
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.fail,
        note: fyMpa >= 500
            ? 'f_y is ${_mm(fyMpa)} N/mm2, so the 6 d_b term applies, not 8'
            : '',
      ),
    );
    rows.add(
      const ColumnSeismicRow(
        requirement:
            'the first tie sits at s0/2 from the face of the beam-column '
            'connection',
        measured:
            'not computed: the tie detail counts the ties and does not place '
            'the first one',
        source: 'cl 6-8-2-2-3 (أ), p.6-84',
        verdict: ColumnSeismicVerdict.notRead,
      ),
    );
    rows.add(
      ColumnSeismicRow(
        requirement:
            'the spacing outside the critical region: 2 s0, capped at 200 mm',
        measured:
            '2 × ${_mm(s0.s0Mm)} = ${_mm(2 * s0.s0Mm)} mm, so '
            '${_mm(elsewhere)} mm; the row carries ${_mm(tieMidMm)} mm',
        source: 'cl 6-8-2-2-3, p.6-84',
        verdict: tieMidMm <= elsewhere + 0.5
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.fail,
      ),
    );
    rows.add(
      ColumnSeismicRow(
        requirement:
            'the critical region at each end: the largest of a sixth of the '
            'clear height, the largest section dimension, and 500 mm',
        measured:
            'max(${_mm(clearHeightMm)}/6 = ${_mm(clearHeightMm / 6)}, '
            '${_mm(math.max(bMm, hMm))}, 500) = ${_mm(region)} mm; the row '
            'confines ${_mm(confineLengthMm)} mm',
        source: 'cl 6-8-1-3, p.6-80',
        verdict: confineLengthMm + 0.5 >= region
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.fail,
      ),
    );
    final leastBars = math.min(barsOnFaceB, barsOnFaceH);
    rows.add(
      ColumnSeismicRow(
        requirement: 'at least three longitudinal bars on every face',
        measured:
            '$leastBars on the leanest face (${barsOnFaceB} and '
            '${barsOnFaceH} on the two)',
        source: 'cl 6-8-2-2-3, p.6-84',
        verdict: leastBars >= 3
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.fail,
      ),
    );
    rows.add(
      const ColumnSeismicRow(
        requirement:
            'the column shear is taken with two opposite signs of the moment, '
            'at the axial load that gives the largest capacity',
        measured:
            'not computed: the engine sizes the ties from the spacing rules '
            'and takes no shear with a reversed sign of the moment',
        source: 'cl 6-8-2-2-3, p.6-84',
        verdict: ColumnSeismicVerdict.notRead,
      ),
    );
  } else {
    final leastSide = math.min(bMm, hMm);
    final ratio = leastSide / math.max(bMm, hMm);
    rows.add(
      ColumnSeismicRow(
        requirement:
            'the least dimension of the column section is not below '
            '300 mm',
        measured: '${_mm(leastSide)} mm',
        source: 'cl 6-8-2-3-2 (أ), p.6-87',
        verdict: leastSide + 0.5 >= 300
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.fail,
      ),
    );
    rows.add(
      ColumnSeismicRow(
        requirement:
            'the ratio of the smaller section dimension to the larger is '
            'preferably not below 0.40',
        measured:
            '${_mm(leastSide)} / ${_mm(math.max(bMm, hMm))} = '
            '${ratio.toStringAsFixed(2)}',
        source: 'cl 6-8-2-3-2 (أ), p.6-87',
        verdict: ratio + _epsilon >= 0.40
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.advisory,
        note: ratio + _epsilon >= 0.40
            ? ''
            : 'the clause says «يفضل» (preferred), so this is reported and '
                  'does not fail the design',
      ),
    );
    final throughBar = beamBarDiaMm;
    if (throughBar == null || throughBar <= 0) {
      rows.add(
        const ColumnSeismicRow(
          requirement:
              'the column dimension in the direction of the beam is not below '
              '20 times the largest beam bar extending through the joint',
          measured:
              'not stated: the largest beam bar through this joint is not on '
              'this screen',
          source: 'cl 6-8-2-3-2 (ب), p.6-87',
          verdict: ColumnSeismicVerdict.notStated,
        ),
      );
    } else {
      final need = 20 * throughBar;
      rows.add(
        ColumnSeismicRow(
          requirement:
              'the column dimension in the direction of the beam is not below '
              '20 times the largest beam bar extending through the joint',
          measured:
              '20 × ${_mm(throughBar)} = ${_mm(need)} mm against '
              '${_mm(leastSide)} mm; beams run both ways here, so the smaller '
              'side is the one checked',
          source: 'cl 6-8-2-3-2 (ب), p.6-87',
          verdict: leastSide + 0.5 >= need
              ? ColumnSeismicVerdict.pass
              : ColumnSeismicVerdict.fail,
        ),
      );
    }
    final trigger = 0.04 * bMm * hMm * fcuMpa / 1000;
    final strongColumn = ColumnSeismicRow(
      requirement:
          'where the axial compression is above 0.04 A_g f_cu, the columns at '
          'the joint resist Σ M_c ≥ 1.2 Σ M_g',
      measured:
          'not computed: this screen does not hold the moments either '
          'side of the joint',
      source: 'cl 6-8-2-3-2 (ج), p.6-87, Eq [6-62]',
      verdict: ColumnSeismicVerdict.notRead,
    );
    if (puKN <= trigger + _epsilon) {
      rows.add(
        ColumnSeismicRow(
          requirement:
              'where the axial compression is above 0.04 A_g f_cu, the columns '
              'at the joint resist Σ M_c ≥ 1.2 Σ M_g',
          measured:
              'not triggered: P_u = ${_kN(puKN)} kN against 0.04 A_g f_cu = '
              '${_kN(trigger)} kN',
          source: 'cl 6-8-2-3-2 (ج), p.6-87, Eq [6-62]',
          verdict: ColumnSeismicVerdict.notApplicable,
        ),
      );
    } else if (sumColumnMomentKNm == null || sumBeamMomentKNm == null) {
      rows.add(
        ColumnSeismicRow(
          requirement: strongColumn.requirement,
          measured:
              'triggered: P_u = ${_kN(puKN)} kN is above 0.04 A_g f_cu = '
              '${_kN(trigger)} kN, and the moments either side of the joint '
              'are not on this screen',
          source: strongColumn.source,
          verdict: ColumnSeismicVerdict.notRead,
        ),
      );
    } else {
      final need = 1.2 * sumBeamMomentKNm;
      rows.add(
        ColumnSeismicRow(
          requirement: strongColumn.requirement,
          measured:
              'Σ M_c = ${sumColumnMomentKNm.toStringAsFixed(0)} kN·m against '
              '1.2 Σ M_g = ${need.toStringAsFixed(0)} kN·m',
          source: strongColumn.source,
          verdict: sumColumnMomentKNm + 1e-6 >= need
              ? ColumnSeismicVerdict.pass
              : ColumnSeismicVerdict.fail,
        ),
      );
    }
    rows.add(
      ColumnSeismicRow(
        requirement: 'the tie spacing of a column of adequate ductility',
        measured:
            's0 = ${_mm(s0.s0Mm)} mm, set by '
            '${_governorInEnglish(s0.governedBy)}, reached from cl 6-8-2-3-2 '
            '(و); the row carries ${_mm(tieEndMm)} mm',
        source:
            'cl 6-8-2-2-3 (أ), p.6-84, reached from cl 6-8-2-3-2 (و), p.6-87',
        verdict: tieEndMm <= s0.s0Mm + 0.5
            ? ColumnSeismicVerdict.pass
            : ColumnSeismicVerdict.fail,
        note:
            'item (و) on p.6-87 sends the column\'s tie requirements to the '
            'clause it numbers 6-8-2-3-2 - the page itself. The requirements '
            'it names are the ones printed in cl 6-8-2-2-3, so that is the '
            'rule this row is held to; the print\'s self-reference is '
            'recorded here rather than read as a second clause.',
      ),
    );
  }

  return ColumnSeismicDetail(
    grade: grade,
    heading: limited
        ? 'Limited ductility - cl 6-8-2-2-3, p.6-84'
        : 'Adequate ductility - cl 6-8-2-3-2, p.6-87',
    note: limited
        ? 'One row per requirement cl 6-8-2-2-3 sets on a column, with the '
              'number this column carries. A row that says NOT READ is a '
              'requirement the app does not compute yet: it is not a pass, '
              'and the block is not green while it stands.'
        : 'One row per requirement cl 6-8-2-3-2 sets on a column of an '
              'adequate-ductility frame. The grade is the one the seismic '
              'screen carries, and R = 7.0 is what this detailing is for.',
    rows: rows,
    general: _generalRows(fcuMpa),
  );
}
