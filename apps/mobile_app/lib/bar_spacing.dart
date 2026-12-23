// One bar's area and the spacing that carries a design area, in one place.
//
// Rounding a spacing UP widens it and puts LESS steel in the section than the
// design asked for: phi 8 for 452 mm2/m is 111 mm, and 125 provides 402, eleven
// per cent short. So the spacing always rounds DOWN to the 25 mm grid a bar is
// set out on, and is capped and floored rather than rounded towards the cap.

/// The area of one bar, mm2.
double barAreaMm2(double dia) => 3.141592653589793 * dia * dia / 4;

/// The spacing for [areaMm2] using bars of [dia]: rounded down to 25 mm, capped
/// at [capMm], floored at 50 mm (the tightest a bar can be set by hand).
double spacingFor(double areaMm2, double dia, {required double capMm}) {
  if (areaMm2 <= 0) return capMm;
  final raw = 1000 * barAreaMm2(dia) / areaMm2;
  final rounded = (raw / 25).floor() * 25.0;
  final capped = rounded > capMm ? capMm : rounded;
  return capped < 50 ? 50 : capped;
}

/// The area a bar at [spacingMm] provides, mm2/m.
double providedMm2PerM(double dia, double spacingMm) =>
    spacingMm <= 0 ? 0 : 1000 * barAreaMm2(dia) / spacingMm;
