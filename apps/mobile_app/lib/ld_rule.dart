// His anchorage ladder, ported cell by cell from the bar-bending sheet: Ld in
// Bars!L39 to L41 and the check in Bars!N39 to N41.
//
// Ld = max(40 d, 300, K d), where K is 60, 55, 50, 45, 42 or 40 by fcu band,
// multiplied by 1.3 on a top bar. The check reads what anchorage the cut length
// actually gives against that Ld: at or above Ld it is sufficient, at or above
// 0.75 Ld it needs its hook, below that it is short. His own beam B12 prints
// short on all three of its rows, which is his sheet's own finding and not the
// app's opinion.

/// The ladder and the check, for one concrete strength.
class LdRule {
  /// The concrete grade the K band is read at. Required: the band moves L_d by
  /// up to 50 %, and 30 MPa standing in for it is a length for another
  /// building.
  const LdRule({required this.fcu});

  final double fcu;

  /// K by fcu band, as the nested IF in L39 reads it.
  double get k {
    if (fcu <= 20) return 60;
    if (fcu <= 25) return 55;
    if (fcu <= 30) return 50;
    if (fcu <= 35) return 45;
    if (fcu <= 40) return 42;
    return 40;
  }

  /// Ld in mm for a bar of [diameterMm]; [top] applies the 1.3 on a top bar.
  double forBar(double diameterMm, {bool top = false}) {
    final kk = top ? 1.3 * k : k;
    final a = 40 * diameterMm;
    final b = kk * diameterMm;
    return a > b ? (a > 300 ? a : 300) : (b > 300 ? b : 300);
  }

  /// The anchorage the bar actually has, in mm: half of what the cut length
  /// gives past the span for a straight bar, the whole of it for an extra top
  /// bar, which is how M39 to M41 read.
  static double availableFromCut({
    required double cutM,
    required double spanM,
    bool extra = false,
  }) {
    final past = (cutM - spanM) * 1000;
    return extra ? past : past / 2;
  }

  /// His N39 to N41 verdict, in his own three words.
  ///
  /// His own note under those cells names a table number, and the workbook line
  /// has since mapped the print: that number is not an anchorage table in the
  /// 2025 edition, so the app prints no table number here at all. The words
  /// stand on their own: at or above the Ld the ladder gives, at or above
  /// three quarters of it, below that.
  ///
  /// NOT applied to a simple support by the schedule. His cell compares against
  /// the full Ld, while the print normally asks for a fraction of Ld beyond the
  /// face of the support; until the clause is reported, the schedule prints the
  /// available length, the Ld and the ratio and leaves the verdict open. The
  /// rule itself stays here, tested, because it is his cell and it will be the
  /// rule again the moment the clause settles what it is applied to.
  String check({
    required double availableMm,
    required double diameterMm,
    bool top = false,
  }) {
    final ld = forBar(diameterMm, top: top);
    if (availableMm >= ld) return 'ℹ كاف';
    if (availableMm >= 0.75 * ld) return 'تحذير: بخطاف';
    return 'تحذير: قصير';
  }

  /// The English gloss for the printed sheet, where Arabic cannot be set.
  static String english(String verdict) {
    if (verdict.contains('كاف')) return 'sufficient';
    if (verdict.contains('بخطاف')) return 'with hook';
    return 'short';
  }
}
