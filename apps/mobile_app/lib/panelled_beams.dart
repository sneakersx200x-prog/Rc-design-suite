/// Panelled beams (الكمرات المتقاطعة): a grid of beams in two directions, no
/// beam carrying another, and the slab load shared between the two directions.
///
/// What the code prints, and what it does not:
///   * 6-2-4 p.6-16 is the clause for this system and it is **qualitative**: it
///     asks for a rectangular, triangular or skew grid, a bay ratio between
///     1.0 and 1.5 (1.5 the better), an analysis of the interior forces by
///     yield-line theory with equilibrium and compatibility, and compliance
///     with 6-3-1-6 for the beams. It prints **no load-distribution
///     coefficients**.
///   * The distribution used here is therefore the lecture's (slide 7), the
///     Grashoff shares alpha = g^4/(1+g^4) and beta = 1/(1+g^4) with g the span
///     ratio. It is marked PRACTICE, never a clause, and the screen says so.
///   * The beam section is the code's: the effective flange width of 6-3-1-8
///     Eqs [6-27a] and [6-27b] pp.6-38 and 6-39.
///   * Shear is the code's: q_u = Q/(b d) Eq [4-24] p.4-17, the ceiling
///     q_umax = 0.70 sqrt(fcu/gammaC) Eq [4-27] p.4-18, and the concrete's own
///     q_cu = 0.16 sqrt(fcu/gammaC) Eq [4-29] p.4-19, and
///     q_cu(cracked) = 0.12 sqrt(fcu/gammaC) Eq [4-30] p.4-20, which is the
///     value the stirrups are designed against: q_su = q_u - q_cu(cracked),
///     Eq [4-33] p.4-20, and A_st/(b s) = q_su/(fy/gammaS), Eq [4-34] p.4-21.
///     The lecture's 0.24 sqrt(fcu/gammaC) is twice the printed cracked value
///     and is not carried.
///   * Load factors are 3-2-1-1 p.3-2: Eq (3-1) 1.40 dead + 1.60 live, and
///     Eq (3-2) 1.50 (dead + live) only while the live load is 75 % of the
///     dead or less.
///
/// Not in the code, and so not here: a maximum panel area (the lecture's
/// 400 m2), ts = short span/35, the beam depth L/16, and the 5 phi 8/m minimum
/// stirrups. Those are reported as practice by the caller when it shows them.
library;

import 'dart:math' as math;

import 'beam_engine.dart' show BeamMinSteel, beamAsMinMm2;
import 'slab_engine.dart' show flexureAs, maxOf2;

/// Where the effective depth comes from, in words for the sheet.
///
/// The code defines the symbol and prints no arithmetic for it. Appendix 3,
/// م-٣-٥, PDF 410 reads `d` = «العمق الفعال للقطاع» (effective depth of the
/// cross-section), and its clause column points at chapter 4 without naming a
/// clause that prints a formula. So the distance is geometry, not a clause:
/// from the compression face to the centroid of the tension steel - the cover
/// and half a bar in one layer, and the cover, a full bar and half the clear
/// distance between the layers in two.
///
/// The lecture measures it as t - cover (slide 17), which stops at the bar's
/// surface and knows nothing about layers. Where the two differ, the sheet
/// prints this basis beside the number with the word PRACTICE.
const String panelledDepthBasis =
    'PRACTICE | the symbol is the code: Appendix 3, م-٣-٥, PDF 410 reads '
    'd = العمق الفعال للقطاع, and no clause prints the arithmetic. '
    't - cover - link - phi/2 in one layer, and t - cover - link - phi - '
    'clear/2 in two. The cover is measured to the outside of the link, so the '
    'link is between the cover and the main steel. '
    'The lecture measures t - cover (slide 17).';

/// The panel's average factored load, built from the geometry.
///
/// The lecture builds W_av as the slab's own load over the panel plus the
/// grid's own weight over the same area (slides 9 and 10). The code prints no
/// such build-up for a grid - 6-2-4 p.6-16 stops at the shape of the grid - so
/// the build-up is the lecture's and is marked PRACTICE. The factors are the
/// code's: 3-2-1-1 p.3-2, Eq (3-1) 1.40 dead + 1.60 live, and Eq (3-2)
/// 1.50 (dead + live) while the live is 75 % of the dead or less. Which one
/// applied is printed on the line.
///
/// [totalBeamLengthM] is an input and not derived here, because the lecture
/// counts it two ways and both appear in its own examples: example 1 counts
/// the perimeter, 2L + 2Ls = 45 m on 10.5 x 12.0 and gets 13.87 kN/m2;
/// example 3 counts six 9.0 m beams, 54 m on 9.0 x 9.0, and gets 1.43 t/m2.
/// A length derived from the spacings would be a third convention, so the
/// engineer enters the one the drawing shows.
({
  double slabKnm2,
  double beamKN,
  double areaM2,
  double averageKnm2,
  String basis,
})?
panelledAverageLoad({
  required double shortSpanM,
  required double longSpanM,
  required double slabThicknessMm,
  required double coveringKnm2,
  required double liveKnm2,
  required double beamWidthMm,
  required double beamDepthMm,
  required double totalBeamLengthM,
  double concreteUnitWeightKnm3 = 25,
}) {
  if (!shortSpanM.isFinite ||
      !longSpanM.isFinite ||
      !slabThicknessMm.isFinite ||
      !coveringKnm2.isFinite ||
      !liveKnm2.isFinite ||
      !beamWidthMm.isFinite ||
      !beamDepthMm.isFinite ||
      !totalBeamLengthM.isFinite ||
      !concreteUnitWeightKnm3.isFinite) {
    return null;
  }
  if (shortSpanM <= 0 ||
      longSpanM <= 0 ||
      slabThicknessMm <= 0 ||
      coveringKnm2 < 0 ||
      liveKnm2 < 0 ||
      beamWidthMm <= 0 ||
      beamDepthMm <= slabThicknessMm ||
      totalBeamLengthM <= 0 ||
      concreteUnitWeightKnm3 <= 0) {
    return null;
  }
  final dead = slabThicknessMm / 1000 * concreteUnitWeightKnm3 + coveringKnm2;
  // Eq (3-2) applies while the live load is 75 % of the dead or less.
  final combined = liveKnm2 <= 0.75 * dead;
  final deadFactor = combined ? 1.50 : 1.40;
  final liveFactor = combined ? 1.50 : 1.60;
  final slab = deadFactor * dead + liveFactor * liveKnm2;
  final beam =
      deadFactor *
      beamWidthMm /
      1000 *
      (beamDepthMm - slabThicknessMm) /
      1000 *
      totalBeamLengthM *
      concreteUnitWeightKnm3;
  final area = longSpanM * shortSpanM;
  final factors = combined
      ? 'Eq (3-2) 1.50 (dead + live), the live at 75 % of the dead or less'
      : 'Eq (3-1) 1.40 dead + 1.60 live';
  return (
    slabKnm2: slab,
    beamKN: beam,
    areaM2: area,
    averageKnm2: slab + beam / area,
    basis:
        'PRACTICE | lecture 2 slides 9-10: W_av = the slab load plus the '
        'grid own weight over the panel area, with the beam length entered. '
        'The factors are 3-2-1-1 p.3-2: $factors. 6-2-4 p.6-16 prints no '
        'build-up.',
  );
}

/// The Grashoff shares of the panel load between the two directions.
class PanelledShares {
  const PanelledShares({
    required this.spanRatio,
    required this.alpha,
    required this.beta,
    required this.basis,
  });

  /// Long span over short span.
  final double spanRatio;

  /// The share the beams spanning the short direction take.
  final double alpha;

  /// The share the beams spanning the long direction take.
  final double beta;

  /// Where the numbers come from, in words for the sheet.
  final String basis;
}

/// The shares of the panel load, by the lecture's Grashoff formulas.
///
/// Null when a span is not positive: a share computed from a missing span is a
/// number nobody can trace.
PanelledShares? panelledShares({
  required double longSpanM,
  required double shortSpanM,
}) {
  if (longSpanM <= 0 || shortSpanM <= 0) return null;
  final ratio = longSpanM / shortSpanM;
  final g4 = math.pow(ratio, 4).toDouble();
  final alpha = g4 / (1 + g4);
  final beta = 1 / (1 + g4);
  return PanelledShares(
    spanRatio: ratio,
    alpha: alpha,
    beta: beta,
    basis:
        'PRACTICE | lecture 2 slide 7: alpha = g^4/(1+g^4), beta = '
        '1/(1+g^4), g = span ratio. 6-2-4 p.6-16 prints no distribution '
        'coefficients and sends the panel to a yield-line analysis '
        '(6-2-1-4 p.6-10).',
  );
}

/// One beam of the grid, designed on the share it takes.
class PanelledBeamDesign {
  const PanelledBeamDesign({
    required this.share,
    required this.spacingM,
    required this.spanM,
    required this.lineLoadKNm,
    required this.momentKNm,
    required this.angleDeg,
    required this.reduction,
    required this.designMomentKNm,
    required this.flangeWidthMm,
    required this.effectiveDepthMm,
    required this.barMm,
    required this.asMm2,
    required this.asFlexMm2,
    required this.asMinMm2,
    required this.governedByMinimum,
    required this.minNote,
    required this.bars,
    required this.layers,
    required this.shearKN,
    required this.qU,
    required this.qCu,
    required this.qCuCracked,
    required this.qSu,
    required this.stirrupSpacingMm,
    required this.qUmax,
    required this.refusal,
  });

  final double share;
  final double spacingM;
  final double spanM;

  /// w = wAverage * share * spacing, kN/m.
  final double lineLoadKNm;

  /// w L^2 / 8 before the deflection-shape reduction.
  final double momentKNm;

  /// theta = (spacing / (span/2)) * 90, capped at 90 degrees.
  final double angleDeg;

  /// sin theta.
  final double reduction;

  final double designMomentKNm;

  /// The effective flange width of 6-3-1-8 Eq [6-27a] p.6-38, in mm.
  final double flangeWidthMm;
  final double effectiveDepthMm;

  /// The diameter the bars are, which the depth above was computed for.
  final double barMm;

  /// The steel the section is built with: the larger of the moment's steel and
  /// the clause's minimum.
  final double asMm2;

  /// The steel the moment alone asks for, before the minimum is compared.
  final double asFlexMm2;

  /// The minimum of cl ٤-٢-١-٢-٤-ج p.4-10 for this section, mm2.
  final double asMinMm2;

  /// True when the minimum, not the moment, set [asMm2].
  final bool governedByMinimum;

  /// The clause's own sentence for the minimum, with both floors in it.
  final String minNote;

  /// The bars that carry [asMm2], in words for the sheet.
  final String bars;

  /// How many layers those bars need inside the width.
  final int layers;

  final double shearKN;
  final double qU;
  final double qCu;
  final double qCuCracked;

  /// q_su of Eq [4-33] p.4-20, the stress the stirrups carry.
  final double qSu;

  /// The spacing Eq [4-34] p.4-21 asks for, or infinity when the concrete alone
  /// carries the shear. The minimum stirrups of the code still apply.
  final double stirrupSpacingMm;
  final double qUmax;

  /// Why the beam is not designed, or null.
  final String? refusal;

  bool get refused => refusal != null;
}

/// Design one beam of the grid.
///
/// Returns null when a dimension or a material is missing.
PanelledBeamDesign? panelledBeamFor({
  required double wAverageKnm2,
  required double share,
  required double spacingM,
  required double spanM,
  required double otherSpacingM,
  required double slabThicknessMm,
  required double beamWidthMm,
  required double beamDepthMm,
  required double coverMm,
  required double barMm,
  required double fcu,
  required double fy,
  double stirrupMm = 8,

  /// Which steel the bars are, for the percentage floor of 4-2-1-2-4-ج item 1:
  /// 0.25 per cent of A_c for mild, 0.15 to 0.18 per cent for deformed. Null
  /// is the caller not having said, and the mild figure stands in - the larger
  /// of the two, so a beam designed as mild is heavier, never lighter.
  bool? mildSteel,

  /// The link's diameter, taken off the depth before the bar's half: the cover
  /// is measured to the link's surface, not to the bar's.
  double linkMm = 8,
}) {
  // A value that is not a finite number is not a dimension: NaN passes every
  // "<= 0" test below, so it is rejected here rather than carried into the
  // arithmetic.
  if (!wAverageKnm2.isFinite ||
      !share.isFinite ||
      !spacingM.isFinite ||
      !spanM.isFinite ||
      !otherSpacingM.isFinite ||
      !beamWidthMm.isFinite ||
      !beamDepthMm.isFinite ||
      !coverMm.isFinite ||
      !barMm.isFinite ||
      !fcu.isFinite ||
      !fy.isFinite) {
    return null;
  }
  if (wAverageKnm2 <= 0 ||
      share <= 0 ||
      share > 1 ||
      spacingM <= 0 ||
      spanM <= 0 ||
      otherSpacingM <= 0 ||
      beamWidthMm <= 0 ||
      beamDepthMm <= 0 ||
      fcu <= 0 ||
      fy <= 0) {
    return null;
  }
  final lineLoad = wAverageKnm2 * share * spacingM;
  final moment = lineLoad * spanM * spanM / 8;
  final thetaRaw = otherSpacingM / (spanM / 2) * 90;
  final theta = thetaRaw > 90 ? 90.0 : thetaRaw;
  final reduction = math.sin(theta * math.pi / 180);
  final designMoment = moment * reduction;

  // 6-3-1-8 Eq [6-27a] p.6-38: the least of 16 ts + b, the centre-to-centre
  // spacing, and b + L/5.
  final fromSlab = 16 * slabThicknessMm + beamWidthMm;
  final fromSpacing = spacingM * 1000;
  final fromSpan = beamWidthMm + spanM * 1000 / 5;
  var flange = fromSlab;
  if (fromSpacing < flange) flange = fromSpacing;
  if (fromSpan < flange) flange = fromSpan;

  // The effective depth is measured to the centroid of the tension steel, not
  // to the bar's surface: the first pass assumes one layer, the bars decide how
  // many layers there are, and the second pass moves the centroid down when
  // there are two. A beam whose bars need two layers and whose d still assumes
  // one is designed on a depth it does not have.
  //
  // The bar's own diameter moves d as well, so it is chosen from the steel and
  // fed back: a beam designed on phi 22 and built with phi 25 is designed on a
  // depth 1.5 mm too deep. The loop settles in two passes; three is the guard.
  var bar = barMm;
  var d = beamDepthMm - coverMm - linkMm - bar / 2;
  final fcd = 0.67 * fcu / 1.5;
  final fyd = fy / 1.15;
  // The clause's floor for a given flexural requirement, 4-2-1-2-4-ج p.4-10. It
  // is a function of the steel because part 2 of the clause is stated against
  // the calculated ratio, and of d because the ratio floor is taken on b·d.
  //
  // The width is the WEB width, and that is the clause's own instruction: the
  // note under item 1 reads that for T and L sections the minimum steel is
  // computed on the web width. The flange is passed only for A_c, the concrete
  // area the percentage floor is taken on.
  BeamMinSteel minAt(double effectiveDepthMm, double asFlexMm2) => beamAsMinMm2(
    widthMm: beamWidthMm,
    effectiveDepthMm: effectiveDepthMm,
    depthMm: beamDepthMm,
    fcu: fcu,
    fy: fy,
    asFlexMm2: asFlexMm2,
    flangeWidthMm: flange,
    flangeThicknessMm: slabThicknessMm,
    mildSteel: mildSteel,
  );
  var asFlex = flexureAs(designMoment, d, fcd, fyd, b: flange);
  var asMin = minAt(d, asFlex);
  var as = maxOf2(asFlex, asMin.mm2);
  var layers = barLayersFor(
    as,
    widthMm: beamWidthMm,
    coverMm: coverMm,
    barMm: bar,
  );
  for (var pass = 0; pass < 3; pass++) {
    // No diameter means the steel is not a number a bar can be chosen from.
    // The bar the caller asked for is kept, and the refusals below say why
    // there is no design; a size is never made up in its place.
    final chosen =
        barDiameterFor(as, widthMm: beamWidthMm, coverMm: coverMm) ?? bar;
    final nextD =
        beamDepthMm -
        coverMm -
        linkMm -
        (layers > 1 ? chosen + clearBetweenLayersMm / 2 : chosen / 2);
    final nextFlex = flexureAs(designMoment, nextD, fcd, fyd, b: flange);
    final nextMin = minAt(nextD, nextFlex);
    final nextAs = maxOf2(nextFlex, nextMin.mm2);
    final nextLayers = barLayersFor(
      nextAs,
      widthMm: beamWidthMm,
      coverMm: coverMm,
      barMm: chosen,
    );
    final settled = chosen == bar && nextLayers == layers;
    bar = chosen;
    d = nextD;
    asFlex = nextFlex;
    asMin = nextMin;
    as = nextAs;
    layers = nextLayers;
    if (settled) break;
  }

  final shear = lineLoad * spanM / 2;
  final qU = shear * 1000 / (beamWidthMm * d);
  final qCu = 0.16 * math.sqrt(fcu / 1.5);
  final qCuCracked = 0.12 * math.sqrt(fcu / 1.5);
  final qUmax = 0.70 * math.sqrt(fcu / 1.5);
  // Eq [4-33] p.4-20: what the stirrups have to carry.
  final qSu = qU > qCuCracked ? qU - qCuCracked : 0.0;
  // Eq [4-34] p.4-21: s = A_st (fy/gammaS) / (b q_su) for a two-leg stirrup.
  final stirrupArea = 2 * math.pi * stirrupMm * stirrupMm / 4;
  final stirrupSpacing = qSu <= 0
      ? double.infinity
      : stirrupArea * (fy / 1.15) / (beamWidthMm * qSu);

  String? refusal;
  if (d <= 0) {
    refusal = 'The cover and the bar leave no effective depth.';
  } else if (qU > qUmax) {
    // The ceiling is a limit on the section itself, so it is asked before the
    // steel is: a section over it is not made safe by more bars.
    refusal =
        'q_u = ${qU.toStringAsFixed(2)} N/mm2 is above the ceiling '
        'q_umax = ${qUmax.toStringAsFixed(2)} N/mm2 of Eq [4-27] p.4-18: the '
        'section has to be larger.';
  } else if (asFlex.isInfinite || asFlex.isNaN) {
    refusal =
        'The section cannot carry the moment at this depth: the concrete '
        'is exhausted before the steel yields.';
  }

  return PanelledBeamDesign(
    share: share,
    spacingM: spacingM,
    spanM: spanM,
    lineLoadKNm: lineLoad,
    momentKNm: moment,
    angleDeg: theta,
    reduction: reduction,
    designMomentKNm: designMoment,
    flangeWidthMm: flange,
    effectiveDepthMm: d,
    barMm: bar,
    asMm2: as,
    asFlexMm2: asFlex,
    asMinMm2: asMin.mm2,
    governedByMinimum: asFlex.isFinite && asMin.mm2 > asFlex,
    minNote: asMin.note,
    bars: barsFor(as, widthMm: beamWidthMm, coverMm: coverMm),
    layers: layers,
    shearKN: shear,
    qU: qU,
    qCu: qCu,
    qCuCracked: qCuCracked,
    qSu: qSu,
    stirrupSpacingMm: stirrupSpacing,
    qUmax: qUmax,
    refusal: refusal,
  );
}

/// The clear distance between two layers of beam bars, in mm.
const double clearBetweenLayersMm = 25;

/// How many layers the bars of [asMm2] need inside the width, one or two.
int barLayersFor(
  double asMm2, {
  required double widthMm,
  required double coverMm,
  double linkMm = 8,
  double barMm = 22,
}) {
  if (asMm2.isNaN || asMm2.isInfinite || asMm2 <= 0 || widthMm <= 0) return 1;
  final area = math.pi * barMm * barMm / 4;
  final count = (asMm2 / area).ceil();
  final usable = widthMm - 2 * coverMm - 2 * linkMm + 25;
  final perLayer = (usable / (barMm + 25)).floor();
  if (perLayer < 1) return 2;
  return (count / perLayer).ceil() > 1 ? 2 : 1;
}

/// The fewest bars of one diameter that carry [asMm2], in words for the sheet.
///
/// The bars are laid out in one or two layers inside the width the caller
/// gives: a count that does not fit the width is not a layout, and the beam of
/// the lecture's worked example needs two layers at 250 mm. With no width the
/// layout is not checked, and the words say so rather than implying a fit.
String barsFor(
  double asMm2, {
  double widthMm = 0,
  double coverMm = 0,
  double linkMm = 8,
}) {
  if (asMm2.isNaN || asMm2.isInfinite || asMm2 <= 0) return 'not designed';
  const diameters = [16.0, 18.0, 20.0, 22.0, 25.0];
  const clearBetween = 25.0;
  for (final dia in diameters) {
    final area = math.pi * dia * dia / 4;
    final count = (asMm2 / area).ceil();
    if (widthMm <= 0) {
      if (count <= 8) return '$count phi ${dia.toStringAsFixed(0)}';
      continue;
    }
    final usable = widthMm - 2 * coverMm - 2 * linkMm + clearBetween;
    final perLayer = (usable / (dia + clearBetween)).floor();
    if (perLayer < 1) continue;
    final layers = (count / perLayer).ceil();
    if (layers > 2) continue;
    return layers == 1
        ? '$count phi ${dia.toStringAsFixed(0)}'
        : '$count phi ${dia.toStringAsFixed(0)} in $layers layers';
  }
  return 'does not fit two layers up to phi 25';
}

/// A perimeter beam of the grid, B3 or B4.
class PerimeterBeamDesign {
  const PerimeterBeamDesign({
    required this.selfWeightKNm,
    required this.extraKNm,
    required this.lineLoadKNm,
    required this.momentEdgeKNm,
    required this.momentInteriorKNm,
    required this.designMomentKNm,
    required this.asMm2,
    required this.asFromMomentMm2,
    required this.asMinMm2,
    required this.asMinClauseMm2,
    required this.asMinCodeMm2,
    required this.minNote,
    required this.governedByMinimum,
    required this.bars,
    required this.basis,
  });

  /// 1.4 b t gammaC, the beam's own factored weight, kN/m.
  final double selfWeightKNm;

  /// Any load the beam carries beyond the slab's share, kN/m.
  final double extraKNm;
  final double lineLoadKNm;

  /// w L^2 / 11 at the edge of the panel.
  final double momentEdgeKNm;

  /// w L^2 / 9 inside.
  final double momentInteriorKNm;
  final double designMomentKNm;

  /// The larger of the moment's steel and the minimum below.
  final double asMm2;
  final double asFromMomentMm2;

  /// 1.1 / fy * b * d, the lecture's minimum (slide 30). PRACTICE: the clause
  /// that asks for a minimum steel ratio is 4-2-1-2-4-ج p.4-10, and the number
  /// it gives is [asMinClauseMm2].
  final double asMinMm2;

  /// The clause's minimum, 4-2-1-2-4-ج p.4-10, mm2.
  final double asMinClauseMm2;

  /// The clause's own sentence for that minimum.
  final String minNote;

  /// AS8's max(0.225 sqrt(fcu)/fy, 1.1/fy) b d, the shape the sheet's own cell
  /// carries. Superseded by [asMinClauseMm2] and kept only so the sheet's
  /// number can still be read beside the clause's.
  final double asMinCodeMm2;
  final bool governedByMinimum;
  final String bars;
  final String basis;
}

/// A perimeter beam of the grid, from the lecture's two coefficients.
///
/// The coefficients are the lecture's (slides 20 and 21) and the code prints
/// no such thing for a perimeter beam: 6-2-4 p.6-16 describes the grid and
/// stops. They are marked PRACTICE and the screen carries the basis.
///
/// [areaFactorM] is the panel area per metre of beam the lecture uses to carry
/// the slab load onto the perimeter beam. It is an input: the lecture's own
/// 2.625 m on its worked example is not derivable from a printed rule, and a
/// guessed factor is a guessed load.
PerimeterBeamDesign? perimeterBeamFor({
  required double wAverageKnm2,
  required double areaFactorM,
  required double spanM,
  required double beamWidthMm,
  required double beamDepthMm,
  required double coverMm,
  required double barMm,
  required double fcu,
  required double fy,
  double concreteUnitWeightKnm3 = 25,
  double extraKNm = 0,
  bool? mildSteel,
  double linkMm = 8,
}) {
  if (wAverageKnm2 <= 0 ||
      areaFactorM <= 0 ||
      spanM <= 0 ||
      beamWidthMm <= 0 ||
      beamDepthMm <= 0 ||
      fcu <= 0 ||
      fy <= 0) {
    return null;
  }
  final self =
      1.4 * beamWidthMm / 1000 * beamDepthMm / 1000 * concreteUnitWeightKnm3;
  // The lecture's B4 carries a further 12.0 kN/m beside the slab's share
  // (slide 31). It is entered, never assumed: a load nobody typed is a load
  // nobody can check.
  final w = self + areaFactorM * wAverageKnm2 + extraKNm;
  final mEdge = w * spanM * spanM / 11;
  final mInterior = w * spanM * spanM / 9;
  final mDesign = mInterior > mEdge ? mInterior : mEdge;
  final d = beamDepthMm - coverMm - linkMm - barMm / 2;
  if (d <= 0) return null;
  final asMoment = flexureAs(
    mDesign,
    d,
    0.67 * fcu / 1.5,
    fy / 1.15,
    b: beamWidthMm,
  );
  // The clause's minimum, 4-2-1-2-4-ج p.4-10, from the same function the beam
  // engine uses: one rule for every beam in the app. The width is the web
  // width, which is what the clause's note asks for on a T or L section, and
  // the flange is not held on a perimeter beam, so A_c is the rectangle b·h and
  // the percentage floor is taken on it. The lecture's 1.1/fy b d (slide 30)
  // sits beside it as the practice value it is.
  final asMinClause = beamAsMinMm2(
    widthMm: beamWidthMm,
    effectiveDepthMm: d,
    depthMm: beamDepthMm,
    fcu: fcu,
    fy: fy,
    asFlexMm2: asMoment,
    mildSteel: mildSteel,
  );
  // The sheet's own cell AS8, kept as a display number so the sheet's value
  // can be read beside the clause's. It is NOT part of the floor any more: it
  // is Eq [4-9] on b·d with none of the clause's other two parts, and where it
  // is larger than the clause's the clause governs.
  final asMinSheet =
      math.max(0.225 * math.sqrt(fcu) / fy, 1.1 / fy) * beamWidthMm * d;
  final asMinLecture = 1.1 / fy * beamWidthMm * d;
  var as = asMoment.isFinite ? asMoment : 0.0;
  var minGoverns = false;
  if (asMinClause.mm2 > as) {
    as = asMinClause.mm2;
    minGoverns = true;
  }
  if (asMinLecture > as) {
    as = asMinLecture;
    minGoverns = true;
  }
  return PerimeterBeamDesign(
    selfWeightKNm: self,
    extraKNm: extraKNm,
    lineLoadKNm: w,
    momentEdgeKNm: mEdge,
    momentInteriorKNm: mInterior,
    designMomentKNm: mDesign,
    asMm2: as,
    asFromMomentMm2: asMoment,
    asMinMm2: asMinLecture,
    asMinClauseMm2: asMinClause.mm2,
    asMinCodeMm2: asMinSheet,
    minNote: asMinClause.note,
    governedByMinimum: minGoverns,
    bars: barsFor(as, widthMm: beamWidthMm, coverMm: coverMm),
    basis:
        'PRACTICE | lecture 2 slides 20-21: w = 1.4 b t gammaC + '
        '(area/span) W_av, M = wL^2/11 at the edge and wL^2/9 inside. '
        '6-2-4 p.6-16 prints no coefficient for a perimeter beam. The '
        'minimum is the clause\'s: 4-2-1-2-4-ج p.4-10.',
  );
}

/// The hanger steel where a beam crosses another, in mm2.
///
/// The lecture's 0.1 to 0.2 of the crossing beam's steel (slide 19). The code
/// prints no such fraction for this system: 6-2-4 p.6-16 stops at the grid.
/// Marked PRACTICE, and the screen carries that word.
({double low, double high, String basis}) hangerSteelFor(double asMm2) => (
  low: 0.1 * asMm2,
  high: 0.2 * asMm2,
  basis:
      'PRACTICE | lecture 2 slide 19: hangers = (0.1 to 0.2) As of the '
      'crossing beam. Not printed in 6-2-4 p.6-16.',
);

/// The diameter the bars of [asMm2] would be, from the same list [barsFor]
/// prints, so the depth is computed for the bar the sheet names.
///
/// Null when the steel, the width or the cover is not a number a bar can be
/// chosen from. A diameter invented here would be a size on the sheet that no
/// steel asked for, so there is no fallback: the caller reports the input.
double? barDiameterFor(
  double asMm2, {
  required double widthMm,
  required double coverMm,
  double linkMm = 8,
}) {
  if (asMm2.isNaN ||
      asMm2.isInfinite ||
      asMm2 <= 0 ||
      widthMm.isNaN ||
      widthMm.isInfinite ||
      widthMm <= 0 ||
      coverMm.isNaN ||
      coverMm.isInfinite) {
    return null;
  }
  const diameters = [16.0, 18.0, 20.0, 22.0, 25.0];
  const clearBetween = 25.0;
  for (final dia in diameters) {
    final area = math.pi * dia * dia / 4;
    final count = (asMm2 / area).ceil();
    final usable = widthMm - 2 * coverMm - 2 * linkMm + clearBetween;
    final perLayer = (usable / (dia + clearBetween)).floor();
    if (perLayer < 1) continue;
    if ((count / perLayer).ceil() <= 2) return dia;
  }
  return diameters.last;
}

/// The shares by Dr Shaker El-Beheiry's table (p.178, lecture 2 slide 45).
///
/// The reference order the engineer set is the code first, then Dr Shaker,
/// then Dr Yasser: 6-2-4 p.6-16 prints no coefficients, so the table is the
/// next reference in that order and it is the default. The three printed rows
/// are r = 1.05, 1.20 and 1.37; between them the value is interpolated
/// linearly and the basis says so. Outside 1.05 to 1.37 there is no value:
/// extrapolating past the printed rows is a guess, so the call returns a
/// refusal that names the range.
///
/// alpha and beta here are **not shares**: each multiplies W_av for the beams
/// of its direction, so they do not add to one (0.45 + 0.25 at r = 1.20).
({PanelledShares? shares, String? refusal}) panelledSharesTable({
  required double longSpanM,
  required double shortSpanM,
}) {
  if (longSpanM <= 0 || shortSpanM <= 0) {
    return (shares: null, refusal: 'a span is missing');
  }
  final r = longSpanM / shortSpanM;
  const rows = [(1.05, 0.35, 0.35), (1.20, 0.45, 0.25), (1.37, 0.54, 0.19)];
  if (r < rows.first.$1 || r > rows.last.$1) {
    return (
      shares: null,
      refusal:
          'r = ${r.toStringAsFixed(2)} is outside the table\'s range '
          '(1.05 to 1.37): enter a ratio the table prints',
    );
  }
  for (var i = 0; i < rows.length - 1; i++) {
    final lo = rows[i];
    final hi = rows[i + 1];
    if (r >= lo.$1 && r <= hi.$1) {
      final t = (r - lo.$1) / (hi.$1 - lo.$1);
      final alpha = lo.$2 + t * (hi.$2 - lo.$2);
      final beta = lo.$3 + t * (hi.$3 - lo.$3);
      final exact = r == lo.$1 || r == hi.$1;
      return (
        shares: PanelledShares(
          spanRatio: r,
          alpha: alpha,
          beta: beta,
          basis:
              'PRACTICE | Dr Shaker El-Beheiry p.178 (lecture 2 slide 45): '
              'alpha and beta multiply W_av, they are not shares and do not '
              'add to one. '
              '${exact ? "The printed row r = ${r.toStringAsFixed(2)}." : "Interpolated linearly between r = ${lo.$1.toStringAsFixed(2)} and r = ${hi.$1.toStringAsFixed(2)}."}',
        ),
        refusal: null,
      );
    }
  }
  return (shares: null, refusal: 'r is outside the table');
}

/// The slab of a panelled grid: its thickness, its own load, and the two
/// effective depths the lecture gives it.
///
/// The lecture (slides 6-8) sizes the thickness as the short span over 35, 40
/// or 45, and measures the two depths with a 20 mm cover in the short
/// direction and 30 mm in the long one. Neither is a clause: 6-2-4 p.6-16
/// describes the grid and stops, so both are the lecture's and the line says
/// so. The 100 mm floor is not the lecture's: it is **4-3-1-3-2 p.4-66**
/// (PDF 146), the clause on the minimum thickness of a slab, which the lecture
/// repeats on slide 2. The cover itself is table (4-13) p.4-72, and that table
/// is a better answer than a slide when the exposure class is known - so the
/// two covers are inputs, not constants.
///
/// The thickness is the engineer's: the call returns the range the lecture
/// allows and the load for the thickness entered, and refuses a thickness
/// under the floor rather than silently raising it.
({
  double tsLowMm,
  double tsHighMm,
  double wsKnm2,
  double dShortMm,
  double dLongMm,
  String basis,
})?
panelledSlabFor({
  required double shortSpanM,
  required double slabThicknessMm,
  required double coveringKnm2,
  required double liveKnm2,
  double concreteUnitWeightKnm3 = 25,
  double shortCoverMm = 20,
  double longCoverMm = 30,
  double floorMm = panelledSlabFloorMm,
}) {
  if (!shortSpanM.isFinite ||
      !slabThicknessMm.isFinite ||
      !coveringKnm2.isFinite ||
      !liveKnm2.isFinite ||
      !concreteUnitWeightKnm3.isFinite ||
      !shortCoverMm.isFinite ||
      !longCoverMm.isFinite ||
      !floorMm.isFinite) {
    return null;
  }
  if (shortSpanM <= 0 ||
      coveringKnm2 < 0 ||
      liveKnm2 < 0 ||
      concreteUnitWeightKnm3 <= 0 ||
      shortCoverMm < 0 ||
      longCoverMm < 0) {
    return null;
  }
  final tsLow = shortSpanM * 1000 / 45;
  final tsHigh = shortSpanM * 1000 / 35;
  if (slabThicknessMm < floorMm) return null;
  final dShort = slabThicknessMm - shortCoverMm;
  final dLong = slabThicknessMm - longCoverMm;
  if (dShort <= 0 || dLong <= 0) return null;
  final dead = slabThicknessMm / 1000 * concreteUnitWeightKnm3 + coveringKnm2;
  final combined = liveKnm2 <= 0.75 * dead;
  final deadFactor = combined ? 1.50 : 1.40;
  final liveFactor = combined ? 1.50 : 1.60;
  final ws = deadFactor * dead + liveFactor * liveKnm2;
  final factors = combined
      ? 'Eq (3-2) 1.50 (dead + live), the live at 75 % of the dead or less'
      : 'Eq (3-1) 1.40 dead + 1.60 live';
  return (
    tsLowMm: tsLow,
    tsHighMm: tsHigh,
    wsKnm2: ws,
    dShortMm: dShort,
    dLongMm: dLong,
    basis:
        'The thickness ratios are the lecture (slides 6-8): ts = Ls/(35 to '
        '45), d = ts - $shortCoverMm in the short direction and ts - '
        '$longCoverMm in the long, none of them a clause. The $floorMm mm '
        'floor is the code: 4-3-1-3-2 p.4-66. The cover is table (4-13) '
        'p.4-72. The load factors are 3-2-1-1 p.3-2: $factors.',
  );
}

/// The thinnest slab the code allows, in mm: 4-3-1-3-2 p.4-66 (PDF 146), the
/// clause on the minimum thickness of a slab. The lecture prints the same
/// 100 mm on slide 2 as a note.
const double panelledSlabFloorMm = 100;

/// The slab's main steel in the lecture: 5 phi 10 per metre, in both
/// directions (slide 19, and slides 48-49 on the second example).
///
/// 393 mm2/m. The code's own minimum for a slab is a ratio, not a bar count
/// (6-2-1-2-3 pp.6-6 to 6-7, the rule the app already applies in
/// slab_engine.dart), and this is heavier than it in ordinary concrete. It is
/// therefore a detailing practice and is printed as PRACTICE beside the code
/// minimum, never in place of it.
const double panelledSlabSteelMm2PerM = 392.7;

/// Where [panelledSlabSteelMm2PerM] comes from, in words for the sheet.
const String panelledSlabSteelBasis =
    'PRACTICE | lecture 2 slide 19: 5 phi 10/m in both directions. '
    'The code minimum is the ratio of 6-2-1-2-3 pp.6-6 to 6-7, which the app '
    'applies in slab_engine.dart.';

/// Which reference supplies the distribution coefficients, and why.
///
/// The lecture's rule (slide 7) is the live load: at 5.0 kN/m2 or less the
/// C.P. coefficients of Dr Shaker El-Beheiry's table apply, above it the
/// Grashoff formulas. 6-2-4 p.6-16 prints no such rule - it is qualitative and
/// sends the panel to a yield-line analysis - so the threshold is the
/// lecture's and both methods are marked PRACTICE wherever they are used.
///
/// The call returns the method, the number it decided on and the threshold it
/// compared it with, so a screen can say which equation it used and why
/// instead of showing a switch with no reason beside it.
({String method, double liveKnm2, double thresholdKnm2, String reason})?
panelledMethodFor({required double liveKnm2}) {
  if (!liveKnm2.isFinite || liveKnm2 < 0) return null;
  const threshold = 5.0;
  final table = liveKnm2 <= threshold;
  final live = liveKnm2.toStringAsFixed(1);
  return (
    method: table ? 'table' : 'grashoff',
    liveKnm2: liveKnm2,
    thresholdKnm2: threshold,
    reason: table
        ? 'live $live kN/m2 is at or under the lecture 5.0 (slide 7), so the '
              'C.P. table of Dr Shaker El-Beheiry p.178 supplies the '
              'coefficients. 6-2-4 p.6-16 prints no rule.'
        : 'live $live kN/m2 is above the lecture 5.0 (slide 7), so the '
              'Grashoff formulas apply. 6-2-4 p.6-16 prints no rule.',
  );
}
