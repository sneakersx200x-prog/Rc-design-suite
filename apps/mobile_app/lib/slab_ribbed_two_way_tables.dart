/// The two α/β tables for two-way ribbed slabs, transcribed from the code.
///
/// α and β are **independent moment coefficients, one for each direction**,
/// not shares of the load: Eq [6-7a/b/c] p.6-8 read M1 = alpha * w * a^2 / 8
/// and M2 = beta * w * b^2 / 8, with `a` the short span and `b` the long one.
/// Their sum is therefore not one by construction, and a table whose rows sum
/// below one is not missing anything.
///
/// Table (6-2-a), p.6-9: solid slabs on walls and two-way ribbed slabs whose
/// **compression flange is complete**. The page prints it (أ-٢-٦), which in the
/// print's mirror numbering reads 6-2-a. The rows sum 0.792 at r = 1.0 rising
/// to 0.902 at r = 2.0.
///
/// Two cells were read from a scan that carries a smudge: alpha at r = 1.2
/// (0.543) and beta at r = 1.7 (0.093). They are transcribed as read, and the
/// r = 1.2 row is also the one the index read as missing a digit. Check them
/// against a cleaner copy before either is quoted on a sheet.
///
/// Table (6-2-b), p.6-15: ribbed slabs whose **compression flange is
/// incomplete**. The rows sum 1.000 exactly, which falls out of the numbers and
/// is not a rule.
///
/// The two tables are separate transcriptions of separate printed tables.
///
/// Neither table prints an equation. The values below are the printed values,
/// and a value between two printed rows is a straight-line interpolation that
/// the result reports as interpolated: the app must be able to say on the sheet
/// that the number it used is not one the code printed.
library;

/// Which flange the slab has, and so which table applies.
enum CompressionFlange {
  /// Table (6-2-a) p.6-9. α + β < 1.
  complete,

  /// Table (6-2-b) p.6-15. α + β = 1.
  incomplete,
}

/// One row of either table, as read for a given r.
class TwoWayAlphaBeta {
  const TwoWayAlphaBeta({
    required this.r,
    required this.alpha,
    required this.beta,
    required this.flange,
    required this.interpolated,
  });

  /// The ratio the row was read at: the long clear span over the short one.
  final double r;
  final double alpha, beta;
  final CompressionFlange flange;

  /// True when r fell between two printed rows, so α and β were interpolated
  /// rather than printed. The sheet says so.
  final bool interpolated;

  /// α + β. Below 1 on table (6-2-a), exactly 1 on table (6-2-b).
  double get sum => alpha + beta;

  /// The clause the row comes from, for the sheet.
  String get basis => flange == CompressionFlange.complete
      ? 'Table 6-2-a, p.6-9'
      : 'Table 6-2-b, p.6-15';
}

/// Table (6-2-a) p.6-9: complete compression flange.
final Map<double, List<double>> kAlphaBetaCompleteFlange = {
  1.0: [0.396, 0.396],
  1.1: [0.473, 0.333],
  1.2: [0.543, 0.262],
  1.3: [0.606, 0.212],
  1.4: [0.660, 0.172],
  1.5: [0.706, 0.140],
  1.6: [0.746, 0.113],
  1.7: [0.778, 0.093],
  1.8: [0.806, 0.077],
  1.9: [0.830, 0.063],
  2.0: [0.849, 0.053],
};

/// Table (6-2-b) p.6-15: incomplete compression flange.
final Map<double, List<double>> kAlphaBetaIncompleteFlange = {
  1.0: [0.500, 0.500],
  1.1: [0.595, 0.405],
  1.2: [0.672, 0.328],
  1.3: [0.742, 0.258],
  1.4: [0.797, 0.203],
  1.5: [0.834, 0.166],
  1.6: [0.867, 0.133],
  1.7: [0.893, 0.107],
  1.8: [0.914, 0.086],
  1.9: [0.928, 0.072],
  2.0: [0.941, 0.059],
};

/// The rows the code prints, which is the only range either table covers.
const double kTwoWayRMin = 1.0;
const double kTwoWayRMax = 2.0;

/// α and β for this r, or null when r is outside the printed range.
///
/// r outside 1.0..2.0 is refused rather than clamped: the code does not print
/// a row there, and inventing one would be a number with no source. A ratio
/// below 1.0 is a caller that passed the spans the wrong way round.
TwoWayAlphaBeta? twoWayAlphaBeta(
  double r, {
  required CompressionFlange flange,
}) {
  if (r.isNaN || r.isInfinite) return null;
  if (r < kTwoWayRMin - 1e-9 || r > kTwoWayRMax + 1e-9) return null;
  final table = flange == CompressionFlange.complete
      ? kAlphaBetaCompleteFlange
      : kAlphaBetaIncompleteFlange;
  final keys = table.keys.toList()..sort();
  for (final k in keys) {
    if ((r - k).abs() < 1e-9) {
      final v = table[k]!;
      return TwoWayAlphaBeta(
        r: k,
        alpha: v[0],
        beta: v[1],
        flange: flange,
        interpolated: false,
      );
    }
  }
  for (var i = 0; i < keys.length - 1; i++) {
    final lo = keys[i], hi = keys[i + 1];
    if (r > lo && r < hi) {
      final a = table[lo]!, b = table[hi]!;
      final t = (r - lo) / (hi - lo);
      return TwoWayAlphaBeta(
        r: r,
        alpha: a[0] + (b[0] - a[0]) * t,
        beta: a[1] + (b[1] - a[1]) * t,
        flange: flange,
        interpolated: true,
      );
    }
  }
  return null;
}
