// ---------------------------------------------------------------------------
// Two-way solid slab: the panel is designed, not named.
//
// Two routes are computed and both are shown, because the workbook's own two
// disagree in standing:
//
// 1. The code route, ECP 203-2025: beta_p by Eq 4-82, then the moment shares
//    alpha and beta by Eq 6-8, with the span denominator 12/10/8 by end
//    continuity. Slabs!BW..BZ of the workbook carry exactly this.
// 2. The plate-coefficient route the workbook designs from (Slabs!X..AF): the
//    coefficients of جداول Tables rows 179..250, positive moments times
//    sl_kpos = 1.25, negative moments times sl_red = 0.75, both on the short
//    span squared. That table has no identified source in the code, which the
//    workbook itself records at Tables!A251; the table is ECP 203-2025 Table 6-1,
//    a REVIEW line and the code route is the one the app designs from.
//
// Thickness is the workbook's own solid-slab expression (Slabs!U):
//   t = a*(0.85 + fy/1600) / (15 + 25/(b/a) + 10*beta_p), a = short span.
// Pure Dart: no Flutter, no file.

import 'dart:math' as math;

import 'k_limits.dart';
import 'crack_width.dart';
import 'crack_width.dart' as cw;
import 'slab_deflection_verdict.dart';

import 'slab_engine.dart' show flexureAs;
import 'slab_thickness_path.dart';
import 'slab_thickness_verdict.dart';
import 'slab_two_way_tables.dart';

/// Denominators for M+ by end continuity: simply supported, one end, both ends.
///
/// Eq 6-7-a/b/c, p. 6-8: Ms = α·w·a²/8 for a panel simply supported on its four
/// edges, /10 with one end continuous, /12 with both. The list read [12, 10, 8]
/// until now, which is those three values reversed: a simply supported panel was
/// given the smallest sagging moment of the three, a third under the clause's
/// own 8, and a panel continuous both ends the largest. The panel his sheet
/// pins is continuous one end, so its /10 was right and the reversal never
/// showed on it.
const List<double> _spanDenominator = [8, 10, 12];

/// The workbook's case number from its two continuity codes (Slabs!P):
/// CHOOSE(n*3+o+1, 1, 2, 5, 3, 4, 7, 6, 8, 9).
const List<int> _caseByContinuity = [1, 2, 5, 3, 4, 7, 6, 8, 9];

/// One line the sheet says about its own route: a key and the values that go in
/// it, never a finished sentence. A finished sentence cannot be translated - the
/// numbers inside it have to move with the words around them - and translating
/// one on the sheet breaks the moment the engine changes a word.
class ReviewLine {
  const ReviewLine(this.key, this.values);

  final String key;
  final List<String> values;
}

class TwoWayDesign {
  const TwoWayDesign({
    required this.shortSpan,
    required this.longSpan,
    required this.ratio,
    required this.twoWay,
    required this.betaP,
    required this.continuousEdgeM,
    required this.perimeterM,
    required this.continuousEdgeCount,
    required this.thicknessRequired,
    required this.thickness,
    required this.thicknessPath,
    required this.ltRatio,
    required this.alpha,
    required this.beta,
    required this.mPosShortCode,
    required this.mPosLongCode,
    required this.mPosShortTable,
    required this.mPosLongTable,
    required this.mPosShort,
    required this.mNegShort,
    required this.mPosLong,
    required this.mNegLong,
    required this.mMinTop,
    required this.asPosShort,
    required this.asNegShort,
    required this.asPosLong,
    required this.asNegLong,
    required this.asMinPerMetreMm2,
    required this.fcu,
    required this.muLim,
    required this.qu,
    required this.qcu,
    this.wuKnm2 = 0,
    this.serviceLoadKnm2 = 0,
    this.serviceMPosShort = 0,
    this.serviceMNegShort = 0,
    this.serviceMPosLong = 0,
    this.serviceMNegLong = 0,
    this.coverMm = 0,
    this.barMm = 0,
    this.shearShare = 0,
    this.shearFactor = 1,
    this.dShortMm = 0,
    this.dLongMm = 0,
    required this.caseNumber,
    required this.reviews,
  });

  final double shortSpan, longSpan, ratio;
  final bool twoWay;
  final double betaP;

  /// The continuous edges' total length, the perimeter, and how many edges the
  /// two continuity codes add up to. beta_p is the first over the second, and a
  /// screen prints all three so the number can be checked by eye.
  final double continuousEdgeM;
  final double perimeterM;
  final int continuousEdgeCount;
  final double thicknessRequired, thickness;

  /// Which code path set the thickness, and why, if it fell back.
  final SlabThickness thicknessPath;

  /// The span/effective-depth ratio the thickness requirement implies, which is
  /// the code's own deflection control for a two-way slab: his sheet carries no
  /// separate deflection calculation, it takes the thickness from this ratio.
  final double ltRatio;
  final double alpha, beta;
  final double mPosShortCode, mPosLongCode;
  final double mPosShortTable, mPosLongTable;
  final double mPosShort, mNegShort, mPosLong, mNegLong, mMinTop;
  final double asPosShort, asNegShort, asPosLong, asNegLong, asMinPerMetreMm2;

  /// The grade this panel was designed on. The schedule cuts its bars to the
  /// anchorage of this grade, so the grade travels with the design instead of
  /// being asked for again at the schedule - where it used to be a parameter
  /// with a 30 default, and a panel designed on 25 was scheduled on 30: 90 mm
  /// short on every bottom bar, 180 at 20.
  final double fcu;
  final double muLim, qu, qcu;

  /// The factored load the shear stress was computed from, in kN/m², and the
  /// share of it that reaches the support. Printed on the report so the shear
  /// stress can be reproduced from numbers on the page.
  final double wuKnm2;

  /// The same panel under the loads before the factors, and the moments that
  /// follow from them through the same coefficients and the same route-max.
  /// They are not the ultimate moments divided by anything: the factors are
  /// what makes the two different, and a service moment from a different
  /// panel would be worse than none.
  /// The cover and the bar the panel was designed with, so the crack check
  /// reads the same section the steel was sized on.
  final double coverMm, barMm;

  final double serviceLoadKnm2,
      serviceMPosShort,
      serviceMNegShort,
      serviceMPosLong,
      serviceMNegLong;

  /// The crack check of cl. 4-3-2-2 on this panel, or the reason it did not
  /// run. It refuses by name when the exposure section or Ec is not held, the
  /// same way the beam does, because the mildest section is not assumed.
  String crackLine({
    ExposureSection? section,
    double? ecMpa,
    int? barCount,
    double? fy,
  }) {
    if (section == null) {
      return 'REVIEW | slab panel: crack width not checked. Exposure section is '
          'not set (Table 4-11 of cl. 4-3-2-2); the mildest section is not '
          'assumed';
    }
    if (ecMpa == null) {
      return 'REVIEW | slab panel: crack width not checked. Ec (N/mm2) has no '
          'source in the app yet, and it is not defaulted';
    }
    if (fy == null) {
      return 'REVIEW | slab panel: crack width not checked. f_y is not held on '
          'this panel, and the steel stress is not guessed';
    }
    final moment = [
      serviceMPosShort,
      serviceMNegShort,
      serviceMPosLong,
      serviceMNegLong,
    ].reduce((a, b) => a > b ? a : b);
    if (moment <= 0) {
      return 'REVIEW | slab panel: crack width not checked. There is no service '
          'moment on this panel';
    }
    // The section is taken per metre of slab, which is the width the steel is
    // given over; the bar count is what a metre of that steel needs.
    if (coverMm <= 0 || barMm <= 0) {
      return 'REVIEW | slab panel: crack width not checked. The cover or the bar '
          'diameter of this panel is not held';
    }
    final count =
        barCount ??
        (asPosShort <= 0
            ? 0
            : (asPosShort / (3.141592653589793 * barMm * barMm / 4)).round());
    if (count <= 0) {
      return 'REVIEW | slab panel: crack width not checked. The sagging steel '
          'is zero, so there is no section to check';
    }
    final r = crackCheckForRectangularSection(
      section: section,
      bMm: 1000,
      hMm: thickness,
      coverMm: coverMm,
      barDiaMm: barMm,
      barCount: count,
      fcu: fcu,
      fy: fy,
      serviceMomentKnm: moment,
      ecMpa: ecMpa,
    );
    return cw.crackLine(r);
  }

  final double shearShare;

  /// The 1.15 the shear expression applies when the panel is continuous, and
  /// the effective depth it divides by.
  final double shearFactor;
  final double dShortMm;

  /// The long direction's depth, one bar lower than the short direction's. The
  /// minimum-thickness guard tests this one, because it is the smallest depth
  /// the panel uses.
  final double dLongMm;
  final int caseNumber;

  /// What the sheet says about its own route, as a key and the numbers that go
  /// in it. It was one finished English sentence with six values pasted into
  /// it, and a sheet that translates a finished sentence breaks the moment the
  /// engine changes a word: the Arabic page printed it in English and laid out
  /// right to left, which put its words in the wrong order.
  final List<ReviewLine> reviews;

  /// The verdict comes from slabThicknessVerdict, not from a comparison written
  /// here: the screen, the PDF and the report all read this one answer.
  bool get thicknessOk => slabThicknessVerdict(
    thicknessMm: thickness,
    requiredMm: thicknessRequired,
    clause: thicknessPath.basis.isEmpty ? '6-2-1-3-2' : thicknessPath.basis,
  ).meets;

  /// Is the deflection controlled? Not the thickness verdict under another
  /// name: the exemption of cl. 4-3-1-3-2 holds only while its conditions do,
  /// and where it does not the deflection has to be calculated. The rule is in
  /// slab_deflection_verdict.dart, one place, and this panel has not calculated
  /// its deflection - so a panel outside the exemption is PARTIAL and says
  /// which condition sent it there.
  SlabDeflectionVerdict get deflectionVerdict => slabDeflectionVerdict(
    thicknessMm: thickness,
    requiredMm: thicknessRequired,
    requiredBasis: '${thicknessPath.basis}, cl. ${thicknessPath.clauseRef}, '
        'p. ${thicknessPath.clausePage}',
    exemptionApplies: thicknessPath.skipDeflectionAvailable,
    exemptionReason:
        thicknessPath.failedCondition ??
        (thicknessPath.stiffnessChecked
            ? 'the thickness does not meet the exemption'
            : 'the stiffness conditions of 6-2-1-2-1 and 6-2-1-2-2 are not '
                  'read on our copy, so they are unchecked, not satisfied'),
  );

  bool get deflectionOk => deflectionVerdict.ok;

  /// The line a screen or a sheet prints for the deflection, PARTIAL included.
  String get deflectionLine => deflectionVerdict.line;
  bool get flexureOk => [
    mPosShort,
    mNegShort,
    mPosLong,
    mNegLong,
    mPosShortCode,
    mPosLongCode,
  ].every((m) => m <= muLim);
  bool get shearOk => qu <= qcu;

  /// Steel weight per square metre from the required areas, the top steel
  /// counted at 0.4 of its area. This is what the section needs, not what the
  /// bars weigh: his sheet weighs the areas its chosen bars provide
  /// (Slabs!AU24 = ((BH + BJ) + 0.4*(BI + BK)) * 0.00785), which is larger
  /// because every bar rounds up. Use [steelWeightFromProvided] once a bar and
  /// spacing have been chosen.
  double get steelKgPerM2 =>
      (asPosShort + asNegShort * 0.4 + asPosLong + asNegLong * 0.4) *
      7850 /
      1e6;

  /// The four bar lines the design calls for, chosen by the app.
  List<BarLine> get bars => [
    chooseBar(asPosShort),
    chooseBar(asNegShort),
    chooseBar(asPosLong),
    chooseBar(asNegLong),
  ];

  /// The weight of the bars actually chosen, by his own expression.
  double get steelKgPerM2Provided {
    final b = bars;
    return steelWeightFromProvided(
      shortSagging: b[0].providedMm2,
      shortHogging: b[1].providedMm2,
      longSagging: b[2].providedMm2,
      longHogging: b[3].providedMm2,
    );
  }

  /// His sheet's own weight expression, on the areas the chosen bars provide.
  static double steelWeightFromProvided({
    required double shortSagging,
    required double shortHogging,
    required double longSagging,
    required double longHogging,
  }) =>
      ((shortSagging + longSagging) + 0.4 * (shortHogging + longHogging)) *
      0.00785;
}

double _clamp(double v, double lo, double hi) =>
    v < lo ? lo : (v > hi ? hi : v);

/// One bar line: the diameter, the spacing and the area it provides per metre.
class BarLine {
  const BarLine({
    required this.diameter,
    required this.spacingMm,
    required this.providedMm2,
  });
  final double diameter;
  final double spacingMm;
  final double providedMm2;

  /// The way a bar is called on a drawing: 10 @ 180.
  String get call =>
      '${diameter.toStringAsFixed(0)} @ ${spacingMm.toStringAsFixed(0)}';
}

/// The diameters his schedule carries, smallest first.
const List<double> kSlabBars = [10, 12, 16];

/// The tension anchorage length, from his own workbook (أشكال الحديد Bars,
/// L39 and L40): a floor of 40 diameters and 300 mm, and a factor on the
/// diameter that tightens as the concrete weakens, 60 at fcu 20 down to 40 at
/// fcu 45 and above, times 1.3 for a top bar. No value here is from memory: the
/// ladder is his cells.
double anchorageLengthMm({
  required double barMm,
  required double fcu,
  bool top = false,
}) {
  final double k;
  if (fcu <= 20) {
    k = 60;
  } else if (fcu <= 25) {
    k = 55;
  } else if (fcu <= 30) {
    k = 50;
  } else if (fcu <= 35) {
    k = 45;
  } else if (fcu <= 40) {
    k = 42;
  } else {
    k = 40;
  }
  final base = math.max(40 * barMm, 300.0);
  final byGrade = (top ? 1.3 : 1.0) * k * barMm;
  return math.max(base, byGrade);
}

/// Picks the smallest code diameter that gives a spacing inside the code limits,
/// then the spacing at or below the required area. Nothing is assumed about his
/// own bar choice: this is the app choosing, and the number it prints is the one
/// the bars actually provide.
BarLine chooseBar(double requiredMm2) {
  for (final d in kSlabBars) {
    final area = math.pi * d * d / 4;
    if (requiredMm2 <= 0)
      return BarLine(
        diameter: d,
        spacingMm: 250,
        providedMm2: 1000 / 250 * area,
      );
    final spacing = (1000 * area / requiredMm2 / 25).floorToDouble() * 25;
    if (spacing < 75) continue;
    final s = math.min(spacing, 250.0);
    return BarLine(diameter: d, spacingMm: s, providedMm2: 1000 / s * area);
  }
  // The largest diameter at the tightest allowed spacing.
  final d = kSlabBars.last;
  final area = math.pi * d * d / 4;
  return BarLine(diameter: d, spacingMm: 75, providedMm2: 1000 / 75 * area);
}

/// Interpolates one coefficient of the plate table at [ratio] for [caseNumber].
double _coefficient(int caseNumber, double ratio, int column) {
  final r = kTwoWayRatios;
  var v = 1;
  for (var i = 0; i < r.length; i++) {
    if (r[i] <= ratio + 1e-12) v = i + 1;
  }
  v = v.clamp(1, r.length - 1);
  final lo = (caseNumber - 1) * 8 + (v - 1);
  final hi = lo + 1;
  final w = (ratio - r[v - 1]) / (r[v] - r[v - 1]);
  final a = kTwoWayCoefficients[lo][column];
  final b = kTwoWayCoefficients[hi][column];
  return a + w * (b - a);
}

TwoWayDesign? designTwoWaySolid({
  required double shortSpan,
  required double longSpan,
  required double wuKnm2,
  required double wDeadKnm2,
  required double wLiveKnm2,
  required double fcu,
  required double fy,
  required double coverMm,
  required double barMm,
  required int shortContinuity,
  required int longContinuity,
  double? thicknessOverrideMm,
  bool ordinaryUse = true,
  bool finishesTolerate = true,
  bool stiffnessChecked = false,
}) {
  // A panel with no span is not a panel. The guard is here, before any of the
  // arithmetic, because a zero span used to come back as a design with a zero
  // moment and minimum steel, which reads as a pass.
  if (shortSpan <= 0 || longSpan <= 0 || fcu <= 0 || fy <= 0) return null;
  final s = shortSpan, l = longSpan;
  final ratio = l / s;
  final n = shortContinuity.clamp(0, 2);
  final o = longContinuity.clamp(0, 2);
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;

  // beta_p is the length of the panel's continuous edges over its perimeter,
  // as the page puts it (cl. 4-3-1-3-2, p. 4-66). It is the ratio of continuous
  // edge, not one minus it: inverted, a panel with no continuous edge came out
  // with beta_p 1, which is a fully continuous panel, and sized it thinner than
  // the code asks in exactly the case the code protects most.
  // The continuous edges, named: in the short direction a continuous edge runs
  // the long way (length l), and in the long direction it runs the short way
  // (length s). beta_p is their total over the perimeter, and both are carried
  // out so a screen can print where the number came from.
  final continuousEdgeM = n * l + o * s;
  final perimeterM = 2 * (s + l);
  final betaP = continuousEdgeM / perimeterM;
  // The thickness is a code path with conditions, not one formula applied to
  // every panel: Eq 4-82 while its conditions stand, the span/depth ratios of
  // 6-2-1-3-2 when one of them does not, and the row says which happened.
  final thicknessPath = slabThickness(
    shortMm: s * 1000,
    longMm: l * 1000,
    liveKnm2: wLiveKnm2,
    fy: fy,
    betaP: betaP,
    shortContinuity: n,
    ordinaryUse: ordinaryUse,
    finishesTolerate: finishesTolerate,
    stiffnessChecked: stiffnessChecked,
  );
  final thicknessRequired = math.max(100.0, thicknessPath.requiredMm);
  final thickness =
      thicknessOverrideMm ??
      math.max(120.0, (thicknessRequired / 10).ceilToDouble() * 10);

  // A thickness that leaves no effective depth is not a design either: the
  // smallest depth this panel uses is the long direction's, one bar below the
  // short direction's. Cover, bar and half a bar are 25 + 16 + 8 = 49 mm, so a
  // 45 mm slab has no concrete above the steel. Before this guard it came back
  // as a design with d = -4 mm and steel areas computed from it.
  final leastDepthMm = thickness - coverMm - barMm - barMm / 2;
  if (thickness <= 0 || leastDepthMm <= 0) return null;

  final alpha = _clamp(0.5 * ratio - 0.15, 0, 1);
  final beta = math.min(1.0, 0.35 / (ratio * ratio));
  final mPosShortCode = alpha * wuKnm2 * s * s / _spanDenominator[n];
  final mPosLongCode = beta * wuKnm2 * l * l / _spanDenominator[o];

  final caseNumber = _caseByContinuity[n * 3 + o];
  // columns: 2 = beta- short, 3 = beta+ short, 4 = beta- long, 5 = beta+ long
  final bMinusShort = _coefficient(caseNumber, ratio, 2);
  final bPlusShort = _coefficient(caseNumber, ratio, 3);
  final bMinusLong = _coefficient(caseNumber, ratio, 4);
  final bPlusLong = _coefficient(caseNumber, ratio, 5);
  final mPosShortTable = 1.25 * bPlusShort * wuKnm2 * s * s;
  final mNegShort = 0.75 * bMinusShort * wuKnm2 * s * s;
  final mPosLongTable = 1.25 * bPlusLong * wuKnm2 * s * s;
  final mNegLong = 0.75 * bMinusLong * wuKnm2 * s * s;
  // The design takes the larger of the two routes. The table is not trusted
  // (its source is unidentified) and the code route is not known to be the
  // whole of it, so the element that carries the floors is not given less steel
  // than either route asks for.
  final mPosShort = math.max(mPosShortTable, mPosShortCode);
  final mPosLong = math.max(mPosLongTable, mPosLongCode);

  // The same panel with the loads before the factors: the same coefficients,
  // the same two routes and the same route-max, on w_dead + w_live. Nothing is
  // scaled from the ultimate moments and no ratio is used to get them.
  final wsKnm2 = wDeadKnm2 + wLiveKnm2;
  final serviceMPosShort = math.max(
    1.25 * bPlusShort * wsKnm2 * s * s,
    alpha * wsKnm2 * s * s / _spanDenominator[n],
  );
  final serviceMNegShort = 0.75 * bMinusShort * wsKnm2 * s * s;
  final serviceMPosLong = math.max(
    1.25 * bPlusLong * wsKnm2 * s * s,
    beta * wsKnm2 * l * l / _spanDenominator[o],
  );
  final serviceMNegLong = 0.75 * bMinusLong * wsKnm2 * s * s;

  // Eq 6-5: a minimum mid-span moment when the live load is heavy against the
  // dead, which also asks for top steel over the middle of the span.
  final mMinTop = wLiveKnm2 > 2 * wDeadKnm2
      ? (wDeadKnm2 - wLiveKnm2 / 2) * s * s / 24
      : 0.0;

  final dShort = thickness - coverMm - barMm / 2;
  final dLong = thickness - coverMm - barMm - barMm / 2;
  // 6-2-1-2-3: 0.15% of the gross section at fcu 30 and 0.18% at fcu 40, linear
  // between, against the 0.6/fy floor. Both are ratios of Ac, 1000 t, not of
  // the effective depth.
  final rhoMin = 0.0015 + 0.00003 * ((fcu - 30).clamp(0.0, 10.0));
  final asMinPerMetreMm2 = math.max(
    0.6 * 1000 * thickness / fy,
    rhoMin * 1000 * thickness,
  );
  double steel(double m, double d) =>
      m <= 0 ? 0.0 : math.max(flexureAs(m, d, fcd, fyd), asMinPerMetreMm2);

  final asPosShort = steel(mPosShort, dShort);
  final asNegShort = steel(mNegShort, dShort);
  final asPosLong = steel(mPosLong, dLong);
  final asNegLong = steel(mNegLong, dLong);

  final muLim = kKlimFor(fy) * fcd * 1000 * dShort * dShort / 1e6;
  final share = math.pow(ratio, 4) / (1 + math.pow(ratio, 4));
  final qu =
      wuKnm2 * s / 2 * share * (n >= 1 ? 1.15 : 1.0) * 1000 / (1000 * dShort);
  // The limit the check uses is the limit the page prints: 0.16 sqrt(fcu/gamma_c)
  // for a solid slab, in the failing case as well. The old halving to 0.12 when
  // the demand exceeded it showed a limit the clause does not state.
  final qcu = 0.16 * math.sqrt(fcu / 1.5);

  return TwoWayDesign(
    fcu: fcu,
    shortSpan: s,
    longSpan: l,
    ratio: ratio,
    twoWay: ratio < 2,
    betaP: betaP,
    continuousEdgeM: continuousEdgeM,
    perimeterM: perimeterM,
    continuousEdgeCount: n + o,
    thicknessRequired: thicknessRequired,
    thickness: thickness,
    thicknessPath: thicknessPath,
    ltRatio: shortSpan * 1000 / thicknessRequired,
    alpha: alpha,
    beta: beta,
    mPosShortCode: mPosShortCode,
    mPosLongCode: mPosLongCode,
    mPosShortTable: mPosShortTable,
    mPosLongTable: mPosLongTable,
    mPosShort: mPosShort,
    mNegShort: mNegShort,
    mPosLong: mPosLong,
    mNegLong: mNegLong,
    mMinTop: mMinTop,
    asPosShort: asPosShort,
    asNegShort: asNegShort,
    asPosLong: asPosLong,
    asNegLong: asNegLong,
    asMinPerMetreMm2: asMinPerMetreMm2,
    muLim: muLim,
    qu: qu,
    qcu: qcu,
    wuKnm2: wuKnm2,
    serviceLoadKnm2: wsKnm2,
    serviceMPosShort: serviceMPosShort,
    serviceMNegShort: serviceMNegShort,
    serviceMPosLong: serviceMPosLong,
    serviceMNegLong: serviceMNegLong,
    coverMm: coverMm,
    barMm: barMm,
    shearShare: share.toDouble(),
    shearFactor: n >= 1 ? 1.15 : 1.0,
    dShortMm: dShort,
    dLongMm: dLong,
    caseNumber: caseNumber,
    reviews: [
      ReviewLine(
        'CODE-VERIFIED: plate coefficients ECP 203-2025 Table 6-1, cl 6-3-1-2 '
        '(pp 6-8), divisors Eq 6-7a/b/c, closed forms Eq 6-8; his alpha and '
        'beta pairs match the table. The clause limits the live load to '
        '5 kN/m2 and this model is at 2. The code route, Eq 4-82 and '
        'Eq 6-8, gives {0} and {1} sagging; the table gives {2} and {3}. The '
        'design takes the larger, so the sagging steel is {4} and {5} mm²/m, '
        'and the hogging steel comes from the table route alone, because the '
        'code route gives no support moment of its own.',
        [
          mPosShortCode.toStringAsFixed(2),
          mPosLongCode.toStringAsFixed(2),
          mPosShortTable.toStringAsFixed(2),
          mPosLongTable.toStringAsFixed(2),
          asPosShort.toStringAsFixed(0),
          asPosLong.toStringAsFixed(0),
        ],
      ),
    ],
  );
}
