// The flexure limit K_lim, derived from the steel grade rather than frozen.
//
// Loads!C15 is a grade table (Table 4-1 with no redistribution, Table 4-2 with
// it), Loads!C16 = k_a x C15 with k_a = 0.8, and Loads!C17 = ad_lim*(1 -
// ad_lim/2). At fy 400 with redistribution that is 0.8 x 0.32 = 0.256 and
// 0.256 x 0.872 = 0.223232, which is the number the slab, beam and footing
// engines each carried as a literal. At 420 it is 0.21725, at 600 0.19267, at
// 700 0.18000, so a beam or a footing at a grade other than 400 was being
// checked against the 400 limit.
//
// The app has no redistribution switch of its own, so it follows the sheet's
// live state, which is redistribution on.
double kKlimFor(double fy, {bool redistribution = true}) {
  const grades = [240.0, 350.0, 400.0, 420.0, 500.0, 600.0, 700.0];
  const withRedistribution = [0.40, 0.35, 0.32, 0.31, 0.29, 0.27, 0.25];
  const without = [0.50, 0.45, 0.42, 0.41, 0.39, 0.36, 0.33];
  final table = redistribution ? withRedistribution : without;
  final f = fy.clamp(grades.first, grades.last);
  var cMaxOverD = table.last;
  for (var i = 0; i < grades.length - 1; i++) {
    if (f <= grades[i + 1]) {
      cMaxOverD =
          table[i] +
          (f - grades[i]) *
              (table[i + 1] - table[i]) /
              (grades[i + 1] - grades[i]);
      break;
    }
  }
  final d = 0.8 * cMaxOverD;
  return d * (1 - d / 2);
}
