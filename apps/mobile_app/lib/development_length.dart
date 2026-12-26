// Development length, laps and the bar-surface minimums, from the 2025 print.
//
// One module, because the beam, the slab and the footing engines all need it and
// a copy per engine is how two of them end up disagreeing.
//
// Every expression below is read off a page identified by its own footer:
//   Eq [4-66] on printed 4-50:  L_d = [α β η (f_y / γ_s)] / (4 f_bu) × φ
//   Eq [4-67] on printed 4-51:  f_bu = 0.30 √(f_cu / γ_c)
//   α, Table (4-7) on 4-52, β, Table (4-8) on 4-53, η per bar as noted below.
//   The minimums are item ج on 4-51, keyed on the bar's surface, not its grade.
//   The laps are items ج, د and ه on 4-58; the spacing between spliced bars is
//   item أ on 4-57.
//
// γ_s = 1.15 and γ_c = 1.50 are the printed values, read on p.3-5 (PDF 79),
// clause 3-2-1-2-3 «معامل خفض المقاومة γ», Eq [3-15-a] for γ_c and Eq [3-15-b]
// for γ_s. The clause names «التماسك» - bond - in its list of the effects the
// two factors apply to, which is what puts them on L_d. They used to be marked
// unconfirmed here; the page has now been read, and with γ_c = 1.50 Eq [4-66]
// gives 55.9φ where table (4-9) prints 55φ, so the two agree to within a
// rounding and the lap does not depend on which of them is used.

import 'dart:math' as math;

/// The bar's surface, which is what the minimums are keyed on.
enum BarSurface {
  /// Plain bars with side ridges: 35 φ or 400 mm, whichever is greater.
  plainWithRidges,

  /// Deformed bars: 40 φ or 300 mm, whichever is greater.
  deformed,
}

/// Where the bar sits in the pour, which sets η.
enum BarPosition {
  /// Horizontal tension bar with more than 300 mm of concrete cast below it.
  belowThreeHundredMm,

  /// Everything else, including every vertical bar and every compression bar.
  other,
}

/// Table (4-7) on 4-52: α, by the bar's end and the transverse steel present.
enum BarEnd {
  straight,
  hookU,
  hookL,
  hook150,
  hook180,

  /// A straight bar with no transverse steel within L_d. Tension 1.00.
  straightNoTransverse,

  /// A straight bar with transverse reinforcement within L_d. 0.70.
  straightWithTransverse,
}

/// Table (4-8) on 4-53: β, by the bar's surface and whether it is in tension.
double betaFor(BarSurface surface, {required bool tension}) =>
    switch ((surface, tension)) {
      (BarSurface.plainWithRidges, true) => 1.00,
      (BarSurface.plainWithRidges, false) => 0.70,
      (BarSurface.deformed, true) => 0.75,
      (BarSurface.deformed, false) => 0.45,
    };

/// Table (4-7) on 4-52: α, tension and compression.
double alphaFor(BarEnd end, {required bool tension}) => switch (end) {
  BarEnd.straight => 1.00,
  BarEnd.hookU ||
  BarEnd.hookL ||
  BarEnd.hook150 ||
  BarEnd.hook180 => tension ? 0.75 : 1.00,
  BarEnd.straightNoTransverse => 1.00,
  BarEnd.straightWithTransverse => 0.70,
};

/// η, per bar: 1.30 for a horizontal tension bar with more than 300 mm of
/// concrete below it, 1.00 for everything else.
double etaFor(BarPosition position, {required bool tension}) =>
    tension && position == BarPosition.belowThreeHundredMm ? 1.30 : 1.00;

/// γ_s. Read from the print: clause 3-2-1-2-3 «معامل خفض المقاومة γ» on
/// printed p.3-5 (PDF 79), Eq [3-15-b], γ_s = 1.15.
///
/// The clause names the effects these factors are taken for - axial and
/// eccentric tension, bending, shear and torsion, bearing, and «التماسك»
/// (bond) - and bond is what puts development and lap lengths under them.
const double kGammaS = 1.15;

/// γ_c. Read from the print: the same clause on printed p.3-5 (PDF 79),
/// Eq [3-15-a], γ_c = 1.50.
///
/// This is the number the table agrees with, not one it merely tolerates:
/// جدول (٤-٩) on printed p.4-53 prints L_d in multiples of φ for η = 1.0, and
/// at f_cu = 25 N/mm², f_y = 420 N/mm², α = 1.00 and β = 0.75 (a deformed bar
/// in tension) Eq [4-66] gives 55.9 φ with γ_c = 1.50 against 57.75 φ with
/// γ_c = 1.60. The table prints 55, so the print's own arithmetic is the one
/// that uses 1.50. The table's footnote sends f_y > 500 to Eq [4-66].
const double kGammaC = 1.5;

/// Eq [4-67] on 4-51: the bond stress the bar develops, N/mm².
double bondStressNmm2({required double fcu, double gammaC = kGammaC}) =>
    0.30 * math.sqrt(fcu / gammaC);

/// Eq [4-66] on 4-50: the development length, mm, before the minimum is applied.
double ldFromEquation({
  required double phiMm,
  required double fy,
  required double fcu,
  required double alpha,
  required double beta,
  required double eta,
  double gammaS = kGammaS,
  double gammaC = kGammaC,
}) {
  final fbu = bondStressNmm2(fcu: fcu, gammaC: gammaC);
  return alpha * beta * eta * (fy / gammaS) / (4 * fbu) * phiMm;
}

/// The floor of item ج on 4-51: 35 φ or 400 mm for a plain bar with ridges,
/// 40 φ or 300 mm for a deformed bar, whichever is greater.
double ldMinimumMm({required double phiMm, required BarSurface surface}) =>
    switch (surface) {
      BarSurface.plainWithRidges => math.max(35 * phiMm, 400),
      BarSurface.deformed => math.max(40 * phiMm, 300),
    };

/// The internal bend diameter D, printed 4-52 under table (4-7): 4 phi for a
/// 240 grade, 6 phi for a high-grade bar from 6 to 25 mm, 8 phi at 25 mm and
/// above. It is a diameter; the radius is D/2.
///
/// One function, because the stair module used to draw 4 phi for every bar
/// while the bar schedules used 6 phi: two answers for one bend, and the stair's
/// was tighter than the page allows on the bars it actually uses. At phi 12 the
/// crank needs cover + phi + 6 phi = 109 mm, not the 80 that 4 phi gave.
double bendDiameterFor({required double phiMm, required double fy}) =>
    fy <= 240 ? 4 * phiMm : (phiMm >= 25 ? 8 * phiMm : 6 * phiMm);

/// The grade the app's links are made of, 240 N/mm2.
///
/// This is the app's value and not a clause value, in the same sense as
/// `kWallCrackedStiffness`: the project's stirrup grade is not an input
/// anywhere in this app yet - the beam engine takes it as a parameter that
/// every caller leaves at 240 - so the link's bend diameter had no grade to
/// read and fell back to the main-bar 400. One beam was designed for shear on
/// 240 and had its links cut for 400, which is 6 phi instead of the table's
/// 4 phi: 25 to 38 mm long on every link, and a link cut long does not close
/// inside the cover.
///
/// Named here so the two halves of the beam agree today, and so the day the
/// stirrup grade becomes project data this constant is the one place that
/// changes.
const double kStirrupFyMpa = 240;

/// Table (4-9)'s multiple of φ for a deformed bar in tension at f_y 400, for a
/// given f_cu. READ at printed 4-53 on the 2025 print (PDF page 133): the column
/// for high-grade deformed bars at f_y 400 or 420, in tension. Every number
/// below matches the page, so this is the printed table and not a transcription
/// any more. A grade between two tabulated ones takes the next lower grade's
/// multiple, which is the larger of the two and so the safe side; below the
/// first grade the first multiple stands, above the last the last.
double table49MultipleTension(double fcu) {
  if (fcu <= kTable49DeformedTension.first.$1) {
    return kTable49DeformedTension.first.$2;
  }
  if (fcu >= kTable49DeformedTension.last.$1) {
    return kTable49DeformedTension.last.$2;
  }
  for (var i = 0; i < kTable49DeformedTension.length - 1; i++) {
    final (grade, multiple) = kTable49DeformedTension[i];
    final (nextGrade, _) = kTable49DeformedTension[i + 1];
    if (fcu >= grade && fcu < nextGrade) return multiple;
  }
  return kTable49DeformedTension.last.$2;
}

/// Table (4-9) as a length: the multiple of φ for this bar, with the table's own
/// footnote on hooks (a hooked deformed bar takes 0.75 of the table), scaled off
/// f_y 400 where the bar's steel differs. The table is the code's tabulation and
/// Eq [4-66] lands under it at the low grades (59.5 against 60 at f_cu 20, 53.3
/// against 55 at 25, 48.6 against 50 at 30), so the table is the floor and the
/// equation can only add to it.
double table49LengthMm({
  required double phiMm,
  required double fy,
  required double fcu,
  BarEnd end = BarEnd.straight,
}) =>
    table49MultipleTension(fcu) *
    phiMm *
    (end == BarEnd.straight ? 1.0 : 0.75) *
    (fy / 400);

/// The development length a bar is actually given: the equation's answer, never
/// below the surface's floor and never below the code's own table.
double developmentLengthMm({
  required double phiMm,
  required double fy,
  required double fcu,
  required BarSurface surface,
  BarEnd end = BarEnd.straight,
  BarPosition position = BarPosition.other,
  bool tension = true,
  double gammaS = kGammaS,
  double gammaC = kGammaC,
}) {
  // Footnote *** of table (4-9) on printed 4-53, in the page's own words: a
  // plain bar without a hook is not permitted. It is not a note to print beside
  // a number - there is no number to print, so the call refuses.
  if (tension &&
      surface == BarSurface.plainWithRidges &&
      end == BarEnd.straight) {
    throw ArgumentError(
      'a plain bar without a hook is not permitted in tension, printed 4-53',
    );
  }
  final fromEq = ldFromEquation(
    phiMm: phiMm,
    fy: fy,
    fcu: fcu,
    alpha: alphaFor(end, tension: tension),
    beta: betaFor(surface, tension: tension),
    eta: etaFor(position, tension: tension),
    gammaS: gammaS,
    gammaC: gammaC,
  );
  // Table (4-9) is tabulated for a deformed bar in tension only, at f_y 400 and
  // 420 (the page's own column), and the page says above the table: for steel
  // with f_y greater than 500, L_d is computed by Eq [4-66], not read off the
  // table. So the table is a floor only up to that grade; above it the equation
  // stands alone. For a plain bar the equation's beta is 1.00 against the
  // deformed 0.75, so the equation is already the larger of the two and the
  // table adds nothing.
  final fromTable = surface == BarSurface.deformed && tension && fy <= 500
      ? table49LengthMm(phiMm: phiMm, fy: fy, fcu: fcu, end: end)
      : 0.0;
  return math.max(
    math.max(fromEq, fromTable),
    ldMinimumMm(phiMm: phiMm, surface: surface),
  );
}

/// Item ج of 4-2-5-4-1 on 4-58: a tension lap is 1.3 L_d when the steel at the
/// section is less than twice what is required, or when more than half of it is
/// spliced there. Otherwise the lap is L_d. The 1.3 is read at 4x on the 2025
/// copy; an earlier reading of 1.5 was wrong.
double tensionLapMm({
  required double ldMm,
  required bool lessThanTwiceRequired,
  required bool moreThanHalfSpliced,
}) => lessThanTwiceRequired || moreThanHalfSpliced ? 1.3 * ldMm : ldMm;

/// Item د on 4-58: compression laps may all be made at one section, and the lap
/// is the compression development length.
double compressionLapMm({required double ldCompressionMm}) => ldCompressionMm;

/// Item ه on 4-58: no lap splices at all in a member in axial tension.
bool lapsPermitted({required bool axialTension}) => !axialTension;

/// Item أ on 4-57: the clear distance between the axes of any two spliced bars
/// is not more than 150 mm or 20% of the lap length, whichever is less.
double maxSplicedBarSpacingMm({required double lapMm}) =>
    math.min(150, 0.20 * lapMm);

/// Table (4-9) on 4-53 as read: L_d as a multiple of φ at η = 1.0, deformed
/// bars in tension, by fcu. Read at printed 4-53 (PDF 133) on the 2025 print; the
/// page's footnotes are enforced beside it - ** a hooked bar takes 0.75 of the
/// table, *** a plain bar without a hook is not permitted, * the minimum of item
/// ج on 4-51 applies. The app treats it as a floor: Eq [4-66] lands under it at
/// f_cu 20, 25 and 30 by up to 2.8 percent, and the table is the code's own
/// tabulation for those grades.
const List<(double, double)> kTable49DeformedTension = [
  (20, 60),
  (25, 55),
  (30, 50),
  (35, 45),
  (40, 42),
  (45, 40),
];

/// Table (4-9)'s mild-steel column. It is here so the cross-check can say what
/// it does not reproduce: the table does not state the f_y behind this column,
/// and Eq [4-66] at f_y 400 does not reproduce it, so the app does not use it.
const List<(double, double)> kTable49MildTension = [
  (20, 38),
  (25, 36),
  (30, 35),
  (35, 35),
  (40, 35),
  (45, 35),
];

/// The two footnotes of Table (4-9): a hooked deformed bar takes 0.75 of the
/// table, and a plain bar without a hook is not permitted at all.
double table49Factor({required BarSurface surface, required BarEnd end}) {
  if (surface == BarSurface.plainWithRidges && end == BarEnd.straight) {
    throw ArgumentError(
      'a plain bar without a hook is not permitted in tension',
    );
  }
  final hooked = end != BarEnd.straight;
  return hooked ? 0.75 : 1.0;
}

// ---------------------------------------------------------------------------
// The lap table, printed p.4-53 table (4-9), "طول التماسك للأسياخ المفردة L_d
// مضاعف من قطر المَسيخ", and the floor of p.4-51 item (ج).
//
// This is the code's own source for a lap while fy <= 500, and the equation
// [4-66] is not: the table's footnote says the equation is used where the yield
// stress is above 500 N/mm2. The two paths were living in different files
// (`dxf/column_dxf.dart` and `bar_schedule.dart`) and giving two numbers for the
// same bar - 660 mm against 693 mm at fcu 25, fy 420, phi 12 - so the table is
// here now, one implementation, and the equation path says what it is for.
//
// gamma_c: the value this file's equation path uses is not the one the table
// stands on. `kGammaC` is recorded as unconfirmed in this file's own header, so
// a length that comes from the equation is a length whose factor nobody has
// read; a length that comes from the table is the printed number times the
// diameter.

/// The printed page of the lap table.
const String kLapTablePage = '4-53';

/// The table's factor, in bar diameters, or null where the cell is a dash: a
/// dash is not a zero and does not go on a sheet as a number.
double? lapFactorTable9(double fcu, double fy, {bool tension = true}) {
  if (fy >= 450) {
    if (!tension) return 40;
    if (fcu < 25) return null; // fy 500 is not permitted at fcu 20
    if (fcu < 30) return 67;
    if (fcu < 35) return 65;
    if (fcu < 40) return 57;
    if (fcu < 45) return 53;
    return 50;
  }
  if (fy >= 350) {
    if (!tension) return 40;
    if (fcu < 25) return 60;
    if (fcu < 30) return 55;
    if (fcu < 35) return 50;
    if (fcu < 40) return 45;
    if (fcu < 45) return 42;
    return 40;
  }
  // fy 240 and 280
  if (!tension) return 35;
  if (fcu < 25) return 38;
  if (fcu < 30) return 36;
  return 35;
}

/// The lap length the table prints, mm, with the floor of p.4-51 item (ج):
/// never under 40 phi or 300 mm.
double? lapLengthTable9Mm({
  required double fcu,
  required double fy,
  required double diaMm,
  bool tension = true,
}) {
  final factor = lapFactorTable9(fcu, fy, tension: tension);
  if (factor == null) return null;
  final printed = factor * diaMm;
  final floor = 40 * diaMm > 300 ? 40 * diaMm : 300.0;
  return printed > floor ? printed : floor;
}

/// True while the table governs a lap: the printed footnote sends the equation
/// to fy above 500 only.
bool lapTableGoverns(double fy) => fy <= 500;
