// The code's development length, ported from his own engine block at Inputs
// 1709 to 1731: cl 4-2-5-1, Eq 4-66 and Eq 4-67 on printed 4-50 to 4-51, the
// minimum on 4-51 item c, and the Table 4-9 multiples he transcribed at
// F1736:H1752. No table number is printed on a sheet; the clause and its
// printed page are cited instead.
//
// His cells, one for one:
//   fbu   C1719 = 0.30 sqrt(fcu / gam_c)                      Eq 4-67
//   Ld    C1720 = alpha beta eta (fy / gam_s) / (4 fbu) phi   Eq 4-66
//   min   C1721 = max(40 phi, 300), or max(35 phi, 400) plain  printed 4-51 (c)
//   table C1727 = multiple x phi x eta                          Table 4-9
//   design C1728 = the larger of the formula and the table
//   final C1730 = design x (As required / As provided)          p 4-51
//
// The factors come from his own case selectors: alpha from C1712 (1.00, 0.75,
// 0.70, 0.50), beta from C1714 (1.00, 0.70, 0.75, 0.45), eta from C1716
// (1.00, or 1.30 with more than 300 mm of concrete cast below the bar).

import 'dart:math' as math;

/// Table 4-9 as he transcribed it: key to the multiple of the bar diameter.
/// The key is (grade index + 1) x 10 + steel class.
const Map<int, (double tension, double compression)> table49 = {
  21: (38, 35),
  22: (60, 40),
  31: (36, 35),
  32: (55, 40),
  33: (67, 40),
  41: (35, 35),
  42: (50, 40),
  43: (65, 40),
  51: (35, 35),
  52: (45, 40),
  53: (57, 40),
  61: (35, 35),
  62: (42, 40),
  63: (53, 40),
  71: (35, 35),
  72: (40, 40),
  73: (50, 40),
};

class LdCode {
  const LdCode({
    // Required, not defaulted: f_bu is 0.30 sqrt(f_cu/gamma_c) and L_d carries
    // f_y in its numerator, so 30/400 here is an anchorage length for another
    // building, printed beside the bar it does not belong to.
    required this.fcu,
    required this.fy,
    this.gammaC = 1.5,
    this.gammaS = 1.15,
  });

  final double fcu;
  final double fy;
  final double gammaC;
  final double gammaS;

  /// C1719, Eq 4-67.
  double get fbu => 0.30 * math.sqrt(fcu / gammaC);

  /// The grade index of C1723.
  int get gradeIndex {
    if (fcu <= 20) return 1;
    if (fcu <= 25) return 2;
    if (fcu <= 30) return 3;
    if (fcu <= 35) return 4;
    if (fcu <= 40) return 5;
    return 6;
  }

  /// The steel class of C1724.
  int get steelClass => fy <= 280 ? 1 : (fy <= 420 ? 2 : 3);

  /// The lookup key of C1725.
  int get tableKey => (gradeIndex + 1) * 10 + steelClass;

  /// The multiple of the diameter from the table, or null when the key is not
  /// in his transcription.
  double? tableMultiple({bool tension = true}) {
    final row = table49[tableKey];
    if (row == null) return null;
    return tension ? row.$1 : row.$2;
  }

  /// C1721, the minimum on printed 4-51 item c.
  double minimumFor(double phiMm) =>
      fy <= 280 ? math.max(35 * phiMm, 400) : math.max(40 * phiMm, 300);

  /// C1720, Eq 4-66.
  // Eq 4-66's alpha is the bond coefficient of C1712 (1.00, 0.75, ...), not
  // the simple-support multiplier of 4-2-5-3-1 below. Same letter, two
  // clauses, two meanings: they carry their clauses in their names.
  double formulaFor(
    double phiMm, {
    double alphaBond = 1,
    double beta = 1,
    double eta = 1,
  }) => alphaBond * beta * eta * (fy / gammaS) / (4 * fbu) * phiMm;

  /// C1727, the table value: multiple x phi x eta.
  double? tableFor(double phiMm, {double eta = 1, bool tension = true}) {
    final m = tableMultiple(tension: tension);
    return m == null ? null : m * phiMm * eta;
  }

  /// C1728 and C1730: the design length, then the As required over provided
  /// reduction. [asRatio] is required / provided and must not exceed 1.
  double finalLd(
    double phiMm, {
    double alphaBond = 1,
    double beta = 1,
    double eta = 1,
    double asRatio = 1,
    bool tension = true,
  }) {
    final withMin = math.max(
      formulaFor(phiMm, alphaBond: alphaBond, beta: beta, eta: eta),
      minimumFor(phiMm),
    );
    final table = tableFor(phiMm, eta: eta, tension: tension);
    final design = table == null ? withMin : math.max(withMin, table);
    return design * asRatio;
  }

  /// The anchorage a simple support needs, cl 4-2-5-3-1 on printed 4-56:
  /// alpha (Mu / Qu) + la >= ld + 0.30 d. Returns what is on the left and what
  /// is on the right, in mm, so the row can print both and the verdict.
  ({double left, double right, bool met}) simpleSupport({
    required double ldMm,
    required double dMm,
    required double muKNm,
    required double quKN,
    required double laMm,
    required bool endSupportWithCompressionOnLowerEdge,
  }) {
    final alphaSimpleSupport = endSupportWithCompressionOnLowerEdge
        ? 1.30
        : 1.00;
    final muOverQu = quKN <= 0 ? 0.0 : muKNm / quKN * 1000;
    final left = alphaSimpleSupport * muOverQu + laMm;
    final right = ldMm + 0.30 * dMm;
    return (left: left, right: right, met: left >= right);
  }
}
