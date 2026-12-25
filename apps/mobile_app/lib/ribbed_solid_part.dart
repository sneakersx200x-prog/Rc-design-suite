/// The solid part a ribbed slab must carry at its supports, and the width it
/// needs.
///
/// The **requirement** is the code's: 6-2-2-4 p.6-15 says the parts of a
/// continuous slab at the supports are solid, to resist the negative moments
/// and the shear, and that the blocks may not run over a support.
///
/// The **width** is not in the code. 6-2-2-1, 6-2-2-2, 6-2-2-3 and 6-2-2-4
/// (pp.6-14, 6-15) print no limit on the width of the solid part, so the
/// 250 mm floor below is the lecture's (slide 22) and is reported as practice,
/// never as a clause.
///
/// The moment capacity comes from the app's own c/d limit (`kKlimFor`, tables
/// 4-1 and 4-2) and **not** from table (4-4) p.4-6, because table (4-4) prints
/// seven steel grades and 360 is not one of them, while 360 is the grade the
/// lecture's own worked examples use. Table (4-4) is kept as a cross-check: for
/// a grade it prints, the two routes are the same quantity and must agree
/// inside the rounding band.
library;

import 'dart:math' as math;

import 'k_limits.dart';

/// The lecture's minimum width of the solid part, in mm.
///
/// NO SOURCE beyond slide 22: the clause that governs a ribbed slab
/// (6-2-2-1..4, pp.6-14 and 6-15) prints no width for the solid part. Shown as
/// practice, never in a code column.
const double kSolidPartPracticeMinWidthMm = 250;

/// The band the two routes to R are allowed to differ by.
///
/// The table (4-4) rows are the same quantity as `kKlimFor(fy) / gammaC`,
/// printed rounded. Measured over all seven grades the largest gap is -0.80 %
/// (fy 420); the rest are -0.44, -0.29, -0.79, -0.20, +0.35 and 0.00 %. A 1.5 %
/// band covers the rounding and nothing else: a real disagreement is far
/// larger.
const double kTable44RoundingBand = 0.015;

/// One printed row of table (4-4) p.4-6: R_max and c_max/d for a steel grade,
/// for sections reinforced on the tension side only with 10 % redistribution.
class Table44Row {
  const Table44Row(this.grade, this.cMaxOverD, this.rMax);

  /// The steel grade the row is printed for, in N/mm2.
  final double grade;
  final double cMaxOverD;
  final double rMax;
}

/// Table (4-4) p.4-6 as read: seven grades, not the five the lecture prints.
const List<Table44Row> kTable44 = [
  Table44Row(240, 0.40, 0.180),
  Table44Row(350, 0.35, 0.161),
  Table44Row(400, 0.32, 0.150),
  Table44Row(420, 0.31, 0.146),
  Table44Row(500, 0.29, 0.137),
  Table44Row(600, 0.27, 0.128),
  Table44Row(700, 0.25, 0.120),
];

/// The solid part of one ribbed panel: the width the supports need, and the
/// evidence for the number.
class RibbedSolidPart {
  const RibbedSolidPart({
    required this.widthMm,
    required this.widthFromMomentMm,
    required this.widthFromShearMm,
    required this.governing,
    required this.rFromCd,
    required this.crossCheck,
    required this.practiceFloorMm,
  });

  /// The width to make solid: the largest of the moment, the shear and the
  /// practice floor.
  final double widthMm;

  /// The width that keeps the hogging moment inside the solid section's
  /// capacity, in mm of slab width.
  final double widthFromMomentMm;

  /// The width that keeps the support shear inside q_cu of Eq [4-29] p.4-19.
  final double widthFromShearMm;

  /// Which of the three set [widthMm]: `moment`, `shear` or `practice floor`.
  final String governing;

  /// R = kKlimFor(fy) / gammaC, the coefficient the capacity is built on.
  final double rFromCd;

  /// The cross-check against table (4-4) in one line, printed whether it passes
  /// or fails: both numbers and the gap between them.
  final String crossCheck;

  /// The 250 mm floor, so the screen can say where it came from.
  final double practiceFloorMm;

  /// True when the floor, not a computed quantity, set the width.
  bool get floorGoverns => governing == 'practice floor';

  @override
  String toString() =>
      'solid part ${widthMm.toStringAsFixed(0)} mm ($governing); $crossCheck';
}

/// Size the solid part of a ribbed panel at a support.
///
/// Returns null when a value the sizing needs is missing or not positive: a
/// width computed from a missing number is a number nobody can trace.
RibbedSolidPart? ribbedSolidPartFor({
  required double momentKNmPerM,
  required double shearKNPerM,
  required double depthMm,
  required double fcu,
  required double fy,
  double gammaC = 1.5,
  bool redistribution = true,
}) {
  if (depthMm <= 0 || fcu <= 0 || fy <= 0 || gammaC <= 0) return null;
  if (momentKNmPerM < 0 || shearKNPerM < 0) return null;

  final k = kKlimFor(fy, redistribution: redistribution);
  final r = k / gammaC;

  // Capacity of a 1 m wide strip in kN.m: R * fcu * b * d^2, b = 1000 mm.
  final mCapacity = r * fcu * 1000 * depthMm * depthMm / 1e6;
  // q_cu of Eq [4-29] p.4-19 in N/mm2, on the same strip, in kN.
  final qcu = 0.16 * math.sqrt(fcu / gammaC);
  final qCapacity = qcu * depthMm;
  if (mCapacity <= 0 || qCapacity <= 0) return null;

  final fromMoment = momentKNmPerM / mCapacity * 1000;
  final fromShear = shearKNPerM / qCapacity * 1000;
  var width = fromMoment > fromShear ? fromMoment : fromShear;
  var governing = fromMoment >= fromShear ? 'moment' : 'shear';
  if (width < kSolidPartPracticeMinWidthMm) {
    width = kSolidPartPracticeMinWidthMm;
    governing = 'practice floor';
  }

  return RibbedSolidPart(
    widthMm: width,
    widthFromMomentMm: fromMoment,
    widthFromShearMm: fromShear,
    governing: governing,
    rFromCd: r,
    crossCheck: solidPartCrossCheck(fy, r),
    practiceFloorMm: kSolidPartPracticeMinWidthMm,
  );
}

/// The cross-check line. Both numbers, always: a check that only speaks when it
/// fails leaves the reader unable to see what it compared.
String solidPartCrossCheck(double fy, double r) {
  final row = table44RowFor(fy);
  const band = kTable44RoundingBand * 100;
  if (row == null) {
    return 'R = ${r.toStringAsFixed(4)} from c/d at fy '
        '${fy.toStringAsFixed(0)} / gammaC; no row in table (4-4) p.4-6 for '
        'this grade, so nothing to compare against.';
  }
  final gap = (r - row.rMax) / row.rMax;
  final pct = (gap * 100).toStringAsFixed(2);
  final verdict = gap.abs() <= kTable44RoundingBand
      ? 'inside the ${band.toStringAsFixed(1)} % rounding band'
      : 'OUTSIDE the ${band.toStringAsFixed(1)} % band - refuse, do not pick '
            'one';
  return 'R = ${r.toStringAsFixed(4)} (c/d ${row.cMaxOverD.toStringAsFixed(2)} '
      'at fy ${fy.toStringAsFixed(0)} / gammaC) - table (4-4) p.4-6: '
      '${row.rMax.toStringAsFixed(3)} - gap $pct % ($verdict)';
}

/// The table (4-4) row printed for [fy], or null when the grade is not one the
/// table prints. No interpolation: a grade between two printed rows has no row,
/// and the caller says so instead of choosing the nearer one.
Table44Row? table44RowFor(double fy) {
  for (final row in kTable44) {
    if ((row.grade - fy).abs() < 0.5) return row;
  }
  return null;
}
