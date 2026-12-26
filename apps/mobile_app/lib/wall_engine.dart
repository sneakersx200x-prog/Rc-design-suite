// Walls, as his workbook designs them.
//
// Ported from the sheet "الحوائط Walls" in build334, cell by cell, so the app and
// the sheet cannot drift: every number below names the cell it came from and the
// clause the sheet cites. The sheet's own notes say what it deliberately does
// not compute, and this engine does not compute those either:
//   - the biaxial moment (6-42, 6-43), because a wall bends in its own plane;
//   - the beta factor;
//   - the distribution of the steel along the length.
//
// Two routes, and the sheet keeps them separate:
//   - capacity (Eq 6-56, p 6-61): the axial capacity of the wall section, with
//     the effective length factor k the user enters, checked against Pu;
//   - moment (6-5-2-1-1(a), p 6-58): the section designed as a column by
//     6-4-2 to 6-4-6, with the minimum eccentricity, slenderness, the buckling
//     length and Madd, and the capacity from the same interaction the columns
//     use (Pb, Mcb, P0).
//
// A missing input is REVIEW and names the input, as the sheet does. FAIL comes
// only with a real shortfall and carries both numbers. Nothing is invented.

import 'dart:math' as math;

import 'l10n.dart';
// The seismic minimums of cl 6-8-3-3 are computed in one place, and this file
// reads them rather than computing a second version: two computations of one
// minimum would be two truths about one wall.
import 'walls_engine.dart'
    show WallSeismicMinimums, wallSeismicMinimums, SixFiveSteel, sixFiveSteel;

/// The inputs the walls sheet reads, with the units printed on its header row.
class WallInput {
  const WallInput({
    required this.id,
    this.level,
    this.x0,
    this.y0,
    this.x1,
    this.y1,
    this.t,
    this.length,
    this.height,
    this.lf,
    this.bracing,
    this.support,
    this.qU,
    this.exposureClass,
    this.fireMin,
    this.rhoPct,
    this.puKn,
    this.m2Knm,
    this.m1Knm,
    this.k,

    /// cl 6-8-1: whether this wall is part of the seismic-resisting system.
    /// Null is nobody having said, and it is not false - the two must not be
    /// told apart by the arithmetic, and null takes the seismic floor of
    /// cl 6-8-3-2 and says it did.
    this.seismicWall,

    /// The clear storey height hu, mm. The seismic thickness floor of cl 6-8-3-2
    /// is taken on this, not on the wall's total height: the two are different
    /// numbers for the same wall, and a 15 m wall floored on its total height
    /// would demand a 1.5 m thickness.
    this.huMm,

    /// The bar diameter and the spacing of the distributed steel, in each
    /// direction, in mm. cl 6-8-3-3-1 (ب) and 6-8-3-3-2 (ب) put a floor and a
    /// cap on them, and a steel percentage does not fix either: 0.30 % of a
    /// 200 mm wall is six 12 mm bars a metre or nine 10 mm ones. Null until
    /// typed, and the row for that requirement says what it needs.
    this.barDiaMm,
    this.barSpacingMm,
    this.hBarDiaMm,
    this.hBarSpacingMm,

    /// The concentrated bars at ONE end of the wall: how many, and how thick.
    /// cl 6-8-3-3-3 (أ) asks for them at every end, corner and intersection,
    /// and 6-5-2-2-1 (printed p.6-61) counts them in the total vertical steel
    /// whose floor is 0.40 % of Ac. The engine places no bars, so it asks what
    /// was placed rather than assuming none: a zero here would quietly drop
    /// steel the detail carries.
    this.endBarCount,
    this.endBarDiaMm,

    /// The drawing's layer this row sits on. Null on a row typed on the walls
    /// screen, which has no drawing to put it on.
    this.layer,
  });

  /// "W1", "W2" ... the wall's own name.
  final String id;

  /// The storey this wall is on, 0 for the lowest, or null on a row written
  /// before the drawing could say.
  final int? level;

  /// Where the wall stands, in plan and in metres: from (x0, y0) to (x1, y1).
  /// A wall is axis aligned, so one of the two differences is zero. Null when
  /// the row carries no place yet - and a wall with no place is not drawn in
  /// the 3D, because a wall in an invented place is worse than a wall missing.
  final double? x0, y0, x1, y1;

  /// True when the row says where the wall stands.
  bool get placed => x0 != null && y0 != null && x1 != null && y1 != null;

  /// True when the row carries a design: somebody has set its loads.
  ///
  /// A line drawn on the plan starts at zero loads, and a wall with zero loads
  /// has not been designed - it is a place, not a member. This is what tells a
  /// drawn wall from a designed one, and it is what a delete is refused on: the
  /// steel of a designed wall is in the schedule, and the steel of a drawn one
  /// is not.
  bool get carriesDesign =>
      (puKn ?? 0) != 0 || (m2Knm ?? 0) != 0 || (m1Knm ?? 0) != 0;

  /// t (mm), row C.
  final double? t;

  /// L (mm), row D.
  final double? length;

  /// H (mm), row E.
  final double? height;

  /// Lf (mm), row F. Its meaning depends on the support case in [support]:
  /// the clear distance between horizontal supports (Lf2, eq 6-54) when the
  /// wall has more than one, or the clear distance from the single support to
  /// the free edge of the wall (Lf1, eq 6-55) when it has one. The code does not
  /// compare the two; the case is a property of the wall, not of the number.
  final double? lf;

  /// Design shear qU (kN), from the analysis. His sheet's wall tab has no such
  /// column, so it is a new input, not a port, and it stays null until typed.
  final double? qU;

  /// Exposure class 1..4, table 4-13 p.4-72. Null until chosen: the sheet's
  /// cover is arithmetic with no class behind it.
  final int? exposureClass;

  /// Fire rating in minutes, one of 30/60/90/120/180/240, table 2-29 p.2-41.
  /// Null until chosen.
  final int? fireMin;

  /// Which support case the wall is in: 1 = more than one horizontal support
  /// (eq 6-54 on H/Lf2), 2 = a single support wall (eq 6-55 on H/Lf1). Null
  /// until the user chooses: nothing in the numbers can decide it, so it has no
  /// default.
  final int? support;

  /// تقييد 1/2, row G: 1 = restrained at both ends, 2 = free to rotate.
  final int? bracing;

  /// ρ %, row H, the vertical steel ratio the user enters.
  final double? rhoPct;

  /// Pu (kN), row I.
  final double? puKn;

  /// M2 (kN·m), row J, the larger end moment.
  final double? m2Knm;

  /// M1 (kN·m), row K, the smaller end moment.
  final double? m1Knm;

  /// k from Eq 6-56, row L: 0.8, 1.0 or 2.0 by restraint.
  final double? k;

  /// cl 6-8-1: null when nobody said, which is not the same as false.
  final bool? seismicWall;

  /// The clear storey height hu, mm. The seismic thickness floor of cl 6-8-3-2
  /// is taken on this, not on the wall's total height: the two are different
  /// numbers for the same wall, and a 15 m wall floored on its total height
  /// would demand a 1.5 m thickness.
  final double? huMm;

  /// Vertical distributed bar diameter (mm), cl 6-8-3-3-1 (ب).
  final double? barDiaMm;

  /// Vertical spacing of the distributed bars (mm), cl 6-8-3-3-1 (ب).
  final double? barSpacingMm;

  /// Horizontal distributed bar diameter (mm), cl 6-8-3-3-2 (ب).
  final double? hBarDiaMm;

  /// Horizontal spacing of the distributed bars (mm), cl 6-8-3-3-2 (ب).
  final double? hBarSpacingMm;

  /// Concentrated bars at one end of the wall, cl 6-8-3-3-3 (أ).
  final int? endBarCount;

  /// Diameter of the concentrated end bars (mm).
  final double? endBarDiaMm;

  /// The steel the two ends carry between them, mm², or null when the row has
  /// not said what the ends hold. Two ends, because a wall has two.
  double? get endSteelMm2 {
    final n = endBarCount, d = endBarDiaMm;
    if (n == null || d == null || n <= 0 || d <= 0) return null;
    return 2 * n * math.pi * d * d / 4.0;
  }

  /// The drawing's layer this wall is on, by the drawing's own name.
  final String? layer;
}

/// The design constants the sheet reads from other sheets.
class WallConfig {
  const WallConfig({
    required this.fcu,
    required this.fy,
    required this.fcd,
    required this.dc,
    required this.dcs,
    required this.ka,
    required this.cbd,
    required this.cover,
  });

  /// fcu (MPa), Inputs C27.
  final double fcu;

  /// fy (MPa), Loads C6.
  final double fy;

  /// fcd (MPa), Loads C5.
  final double fcd;

  /// d_c (mm), Inputs C44, the column bar diameter.
  final double dc;

  /// d_cs (mm), Inputs C45, the stirrup diameter.
  final double dcs;

  /// k_a, Tables C12.
  final double ka;

  /// cb_d, Loads C14.
  final double cbd;

  /// cov_w (mm), Walls C8, defaults to the column cover cov_c.
  final double cover;

  double get fyd => fy / 1.15;
}

/// One wall, designed, with the sheet's own words for its state.
class WallDesign {
  WallDesign({
    required this.input,
    required this.r,
    required this.k2,
    required this.he,
    required this.lambda,
    required this.shortLimit,
    required this.kind,
    required this.lambdaLimit,
    required this.slendernessCheck,
    required this.delta,
    required this.madd,
    required this.mi,
    required this.emin,
    required this.md,
    required this.ac,
    required this.areq,
    required this.asMinTotalMm2,
    required this.asMax,
    required this.capacityKn,
    required this.utilisation,
    required this.capacityCheck,
    required this.dPrime,
    required this.z,
    required this.asProvided,
    required this.asPerFace,
    required this.pb,
    required this.mcb,
    required this.p0,
    required this.mCap,
    required this.momentCheck,
    required this.steelMaxCheck,
    required this.barDiaMm,
    required this.barSpacingMm,
    required this.barSpacingCapMm,
    required this.asProvidedPerFaceMm2,
    required this.steelSpacingCheck,
    required this.seismic,
    required this.seismicVerticalCheck,
    required this.seismicVerticalBarCheck,
    required this.seismicHorizontalCheck,
    required this.seismicHorizontalBarCheck,
    required this.seismicTieCheck,
    required this.seismicTotalVerticalCheck,
    required this.seismicConcentratedCheck,
  });

  final WallInput input;

  /// r = H / Lf, M.
  final double? r;

  /// k from 6-54/55, N.
  final double? k2;

  /// He (mm), O.
  final double? he;

  /// λ, P.
  final double? lambda;

  /// حد الحائط القصير, Q.
  final double? shortLimit;

  /// حائط قصير or حائط نحيف, R.
  final String? kind;

  /// حد λ, S.
  final double? lambdaLimit;

  /// فحص النحافة, T.
  final String slendernessCheck;

  /// δ (mm), U.
  final double? delta;

  /// Madd (kN·m), V.
  final double? madd;

  /// Mi (kN·m), W.
  final double? mi;

  /// emin (mm), X.
  final double? emin;

  /// Md (kN·m), Y.
  final double? md;

  /// Ac (mm²), Z.
  final double? ac;

  /// Areq (mm²), AA.
  final double? areq;

  /// As,min (mm²), AB.
  final double? asMinTotalMm2;

  /// As,max (mm²), AC.
  final double? asMax;

  /// سعة 6-56 (kN), AD.
  final double? capacityKn;

  /// الاستغلال, AE.
  final double? utilisation;

  /// فحص السعة, AF.
  final String capacityCheck;

  /// d′ (mm), AH.
  final double? dPrime;

  /// z (mm), AI.
  final double? z;

  /// As,prov (mm²), AJ.
  final double? asProvided;

  /// As/face (mm²), AK.
  final double? asPerFace;

  /// Pb (kN), AL.
  final double? pb;

  /// Mcb (kN·m), AM.
  final double? mcb;

  /// P0 (kN), AN.
  final double? p0;

  /// Mcap (kN·m), AO.
  final double? mCap;

  /// حكم مسار العزم, AQ.
  final String momentCheck;

  /// فحص الحد الأقصى للتسليح, AC against AJ — 6-5-2-2-1, printed p.6-61.
  ///
  /// The clause caps the vertical steel at 4 % of the actual concrete section.
  /// The maximum was computed, carried on this object and printed beside the
  /// steel, and compared with nothing: a wall at 6 % printed its 4 % maximum
  /// and read as if it passed. A printed limit with no check behind it is worse
  /// than no limit, because it stops the reader asking.
  final String steelMaxCheck;

  /// The bar the engine chose for the wall's vertical steel, mm, and its
  /// spacing along the wall, mm. Null when no arrangement meets the spacing
  /// rules - the check says so rather than a spacing being rounded to fit.
  final double? barDiaMm, barSpacingMm;

  /// min(3t, 300) mm: the cap the arrangement's spacing was held against, and
  /// the limit the tab prints beside it.
  final double? barSpacingCapMm;

  /// The steel that arrangement actually provides on one face, mm². It is at or
  /// above [asPerFace]: a wall is never detailed under the area it was designed
  /// for.
  final double? asProvidedPerFaceMm2;

  /// The spacing rule and the arrangement's verdict, in words.
  final String steelSpacingCheck;

  /// The seismic minimums of cl 6-8-3-3, with the governing comparison against
  /// 6-5 inside them. Carried as numbers as well as sentences so a schedule or
  /// a report can read the value without parsing the words.
  final WallSeismicMinimums? seismic;

  /// 6-8-3-3-1 (أ): the vertical distributed steel against the larger of the
  /// 6-5 minimum and the 0.25 % seismic floor.
  final String seismicVerticalCheck;

  /// 6-8-3-3-1 (ب): bar ≥ 10 mm and spacing ≤ 200 mm.
  final String seismicVerticalBarCheck;

  /// 6-8-3-3-2 (أ): the horizontal steel the wall has to carry, and which
  /// clause produced that number.
  final String seismicHorizontalCheck;

  /// 6-8-3-3-2 (ب).
  final String seismicHorizontalBarCheck;

  /// 6-8-3-3-2 (ج): the ties and the 1 % line that turns them on.
  final String seismicTieCheck;

  /// 6-5-2-2-1, p.6-61: the 0.40 % floor on the TOTAL vertical steel.
  final String seismicTotalVerticalCheck;

  /// 6-8-3-3-3: the concentrated steel at the ends, corners and intersections.
  final String seismicConcentratedCheck;
}

String _n(double v) => v.toStringAsFixed(0);

/// Designs one wall exactly as the sheet does. Pure: no state, no I/O.
WallDesign designWall(WallInput w, WallConfig c) {
  // M: r = H / Lf
  final r = (w.height != null && w.lf != null && w.lf! > 0)
      ? w.height! / w.lf!
      : null;

  // N: k from 6-54/55, piecewise in r and in the bracing class.
  double? k2;
  if (r != null) {
    if (w.bracing == 1) {
      k2 = r < 0.5 ? 1.0 : (r <= 1 ? 1.5 - r : 1 / math.sqrt(1 + r * r));
    } else {
      k2 = r < 1
          ? 1.0
          : (r <= 2 ? 1 - 0.423 * (r - 1) : 1 / math.sqrt(1 + 0.5 * r * r));
    }
  }

  // O, P
  final he = (k2 != null && w.height != null) ? k2 * w.height! : null;
  final lambda = (he != null && w.t != null && w.t! > 0) ? he / w.t! : null;

  // Q: the short-wall limit, 15 for class 1 and 10 for class 2.
  final shortLimit = (w.bracing == 1 || w.bracing == 2)
      ? (w.bracing == 1 ? 15.0 : 10.0)
      : null;

  // R: short wall or slender wall.
  final kind = lambda == null
      ? null
      : (lambda < (shortLimit ?? double.negativeInfinity)
            ? 'حائط قصير'
            : 'حائط نحيف');

  // S: the lambda limit, 40, or 45 when rho is at least 1 %.
  double? lambdaLimit;
  if (w.bracing == 1) {
    lambdaLimit = (w.rhoPct != null && w.rhoPct! >= 1) ? 45 : 40;
  } else if (w.bracing == 2) {
    lambdaLimit = 30;
  }

  // T: the slenderness check, in the sheet's own words.
  String slendernessCheck;
  if (lambda == null) {
    slendernessCheck = 'REVIEW: ادخل t و H و Lf | enter t, H and Lf';
  } else if (lambdaLimit == null) {
    slendernessCheck = 'REVIEW: تقييد 1 أو 2 | bracing 1 or 2';
  } else if (lambda <= lambdaLimit) {
    slendernessCheck = 'OK λ ${lambda.toStringAsFixed(2)} ≤ ${_n(lambdaLimit)}';
  } else {
    slendernessCheck =
        'FAIL λ ${lambda.toStringAsFixed(2)} > ${_n(lambdaLimit)} (Table 6-1)';
  }

  // U, V: delta and Madd, zero for a short wall.
  double? delta;
  if (lambda != null && shortLimit != null) {
    delta = lambda <= shortLimit ? 0.0 : lambda * lambda * w.t! / 2000;
  }
  final madd = (w.puKn != null && delta != null)
      ? w.puKn! * delta / 1000
      : null;

  // W: Mi, the larger of the two end moments, with the 0.4 floor.
  double? mi;
  if (w.m2Knm != null && w.m1Knm != null) {
    mi = math.max(0.4 * w.m1Knm! + 0.6 * w.m2Knm!, 0.4 * w.m1Knm!);
  }

  // X: emin, 0.05 of the length or 20 mm, whichever is larger.
  final emin = w.length != null ? math.max(0.05 * w.length!, 20.0) : null;

  // Y: Md, the largest of the four moments.
  double? md;
  if (w.puKn != null &&
      w.m2Knm != null &&
      w.m1Knm != null &&
      madd != null &&
      mi != null &&
      emin != null) {
    md = [
      w.m2Knm!,
      mi + madd,
      w.m1Knm! + madd / 2,
      w.puKn! * emin / 1000,
    ].reduce(math.max);
  }

  // Z: Ac.
  final ac = (w.t != null && w.length != null) ? w.t! * w.length! : null;

  // AA: Areq from Eq 6-56, with the kH/32t term the equation needs.
  final k = w.k;
  double? kFactor;
  if (k != null && w.height != null && w.t != null && w.t! > 0) {
    kFactor = 1 - math.pow(k * w.height! / (32 * w.t!), 2).toDouble();
  }
  double? areq;
  if (w.t != null &&
      w.t! > 0 &&
      w.height != null &&
      w.puKn != null &&
      k != null &&
      (k == 0.8 || k == 1 || k == 2) &&
      kFactor != null &&
      kFactor > 0) {
    // Pu is in kN and 0.8 x 0.35 x fcu is N/mm2, so the quotient is in
    // thousands of mm2 until the kN becomes N. Without the x1000 the wall sheet
    // printed As,min = 0.2 mm2 where the 0.5 % floor on A_creq is 131 mm2.
    areq = w.puKn! * 1000.0 / (0.8 * 0.35 * c.fcu * kFactor);
  }

  // AB, AC: the steel limits, 0.50 % and 4 %.
  final asMinTotalMm2 = areq != null ? 0.005 * areq : null;
  final asMax = ac != null ? 0.04 * ac : null;

  // AD: the capacity of Eq 6-56 in kN.
  double? capacityKn;
  if (w.t != null &&
      w.t! > 0 &&
      w.height != null &&
      ac != null &&
      k != null &&
      (k == 0.8 || k == 1 || k == 2) &&
      kFactor != null &&
      kFactor > 0) {
    capacityKn = 0.8 * 0.35 * c.fcu * ac * kFactor / 1000;
  }

  // AE: utilisation.
  final utilisation = (w.puKn != null && capacityKn != null && capacityKn > 0)
      ? w.puKn! / capacityKn
      : null;

  // AF: the capacity check, with the sheet's REVIEW wording for each gap.
  String capacityCheck;
  if (w.t == null || w.t! <= 0) {
    capacityCheck = 'REVIEW: ادخل t | enter t (mm)';
  } else if (w.height == null) {
    capacityCheck = 'REVIEW: ادخل H | enter H (mm)';
  } else if (k == null) {
    capacityCheck = 'REVIEW: ادخل k | enter k';
  } else if (w.puKn == null) {
    capacityCheck = 'REVIEW: ادخل Pu | enter Pu (kN)';
  } else if (kFactor != null && kFactor <= 0) {
    capacityCheck =
        'REVIEW: kH/(32t) ≥ 1 خارج نطاق 6-56 | kH/(32t) ≥ 1, outside Eq 6-56';
  } else if (utilisation == null) {
    capacityCheck = 'REVIEW: ادخل Pu و t و L و H و k | enter Pu, t, L, H and k';
  } else if (utilisation <= 1) {
    capacityCheck = 'OK ${utilisation.toStringAsFixed(2)} (Eq 6-56, p 6-61)';
  } else {
    capacityCheck =
        'FAIL ${_n(w.puKn!)} > ${_n(capacityKn ?? 0)} kN (Eq 6-56, p 6-61)';
  }

  // AH, AI: the effective depth and the lever arm.
  final dPrime = c.cover + c.dcs + c.dc / 2;
  final zArm = w.length != null ? w.length! - 2 * dPrime : null;

  // AJ, AK: the steel the user entered, and half of it per face.
  final asProvided = (w.rhoPct != null && ac != null)
      ? w.rhoPct! / 100 * ac
      : null;
  final asPerFace = asProvided != null ? asProvided / 2 : null;

  // AC against AJ: the 4 % maximum of 6-5-2-2-1 (printed p.6-61), on the
  // actual concrete section. Percentages of two different areas are kept
  // apart: the floor is a percentage of A_creq, this ceiling of Ac.
  String steelMaxCheck;
  if (asMax == null) {
    steelMaxCheck = 'REVIEW: ادخل t و L | enter t and L (mm)';
  } else if (asProvided == null) {
    steelMaxCheck = 'REVIEW: ادخل rho | enter rho %';
  } else if (asProvided <= asMax) {
    steelMaxCheck =
        'OK ${(asProvided / asMax * 4).toStringAsFixed(2)} of 4 % '
        '(6-5-2-2-1, p 6-61)';
  } else {
    steelMaxCheck =
        'FAIL ${_n(asProvided)} > ${_n(asMax)} mm2 — '
        '${(asProvided / ac! * 100).toStringAsFixed(2)} % of Ac over 4 % '
        '(6-5-2-2-1, p 6-61)';
  }

  // 6-8-3-3: the seismic minimums, and the governing comparison against 6-5.
  //
  // The wall is designed by 6-5 and carries these minimums: 6-8-3-1 (b) on
  // printed 6-90 lets the provisions of 6-5 be used only within the limits of
  // 6-8. Nothing here replaces the numbers above - the larger of the two
  // governs, and each row says which one it was. The walls this changes are
  // the ones whose Table 6-14 row is under a quarter of a per cent, which is
  // where high-strength steel lands at 0.15 % to 0.18 %.
  // 6-5's own minimum, from the same function the guide asks, so the
  // comparison is between two numbers in one unit. The engine's own
  // asMinTotalMm2 is NOT used here: it carries 0.005 × areq with areq in the
  // sheet's units (kN over MPa), which is a thousandth of the square-millimetre
  // figure, and comparing a wall's steel against it would make every wall look
  // governed by the seismic floor.
  final SixFiveSteel? sixFive =
      (w.t != null &&
          w.t! > 0 &&
          w.length != null &&
          w.length! > 0 &&
          w.puKn != null &&
          w.m2Knm != null &&
          w.height != null &&
          k != null)
      ? sixFiveSteel(
          t: w.t!,
          lw: w.length!,
          n: w.puKn!,
          m: w.m2Knm!,
          fcu: c.fcu,
          fy: c.fy,
          k: k,
          hw: w.height!,
        )
      : null;
  final WallSeismicMinimums? seismic =
      (ac != null && asProvided != null && sixFive != null)
      ? wallSeismicMinimums(
          acMm2: ac,
          verticalProvidedMm2: asProvided,
          vertical65Mm2: sixFive.asMinTotalMm2,
          // 6-5-2-2, printed p.6-62: 0.30 % for mild steel, 0.25 % for
          // high-strength, which is the same split the guide's step 10 uses.
          horizontal65Pct: c.fy >= 350 ? 0.25 : 0.30,
          verticalBarMm: w.barDiaMm,
          verticalSpacingMm: w.barSpacingMm,
          horizontalBarMm: w.hBarDiaMm,
          horizontalSpacingMm: w.hBarSpacingMm,
        )
      : null;

  String seismicVerticalCheck;
  if (seismic == null) {
    seismicVerticalCheck = 'REVIEW: enter t, L and rho | 6-8-3-3-1, p.6-91';
  } else {
    final governs = seismic.verticalFromSeismic ? '6-8-3-3-1' : '6-5';
    seismicVerticalCheck =
        '${seismic.verticalOk ? 'OK' : 'FAIL'} ${_n(asProvided!)} vs '
        '${_n(seismic.verticalRequiredMm2)} mm2 - $governs governs; 6-5 asks '
        '${_n(seismic.vertical65Mm2)} mm2 ('
        '${sixFive!.floorGoverns ? 'the 0.5 % floor on A_creq' : 'the Table 6-14 row'}), '
        '6-8-3-3-1 asks 0.25 % = ${_n(seismic.verticalSeismicMm2)} mm2 (p.6-91)';
  }

  final vBar = w.barDiaMm, vSpace = w.barSpacingMm;
  final String seismicVerticalBarCheck;
  if (vBar == null || vSpace == null) {
    seismicVerticalBarCheck =
        'REVIEW: enter the vertical bar diameter and spacing (mm) - '
        '6-8-3-3-1, p.6-91: bar >= 10 mm, spacing <= 200 mm';
  } else {
    final ok = vBar >= 10 && vSpace <= 200;
    seismicVerticalBarCheck =
        '${ok ? 'OK' : 'FAIL'} bar ${_n(vBar)} mm, spacing ${_n(vSpace)} mm - '
        '6-8-3-3-1, p.6-91: >= 10 mm and <= 200 mm';
  }

  final String seismicHorizontalCheck;
  if (seismic == null) {
    seismicHorizontalCheck = 'REVIEW: enter t and L | 6-8-3-3-2, p.6-91';
  } else {
    final governs = seismic.horizontalFromSeismic ? '6-8-3-3-2' : '6-5-2-2';
    seismicHorizontalCheck =
        'As,h >= ${_n(seismic.horizontalRequiredMm2)} mm2 - $governs governs; '
        '6-5-2-2 asks ${seismic.horizontal65Pct.toStringAsFixed(2)} % (p 6-62), '
        '6-8-3-3-2 asks 0.25 % (p.6-91). Not checked against a provided area: '
        'the wall row carries no horizontal steel';
  }

  final hBar = w.hBarDiaMm, hSpace = w.hBarSpacingMm;
  final String seismicHorizontalBarCheck;
  if (hBar == null || hSpace == null) {
    seismicHorizontalBarCheck =
        'REVIEW: enter the horizontal bar diameter and spacing (mm) - '
        '6-8-3-3-2, p.6-91: bar >= 10 mm, spacing <= 200 mm';
  } else {
    final ok = hBar >= 10 && hSpace <= 200;
    seismicHorizontalBarCheck =
        '${ok ? 'OK' : 'FAIL'} bar ${_n(hBar)} mm, spacing ${_n(hSpace)} mm - '
        '6-8-3-3-2, p.6-91: >= 10 mm and <= 200 mm';
  }

  final String seismicTieCheck;
  if (seismic == null) {
    seismicTieCheck = 'REVIEW: enter t, L and rho | 6-8-3-3-2, p.6-91';
  } else if (!seismic.tieApplies) {
    seismicTieCheck =
        'not required: the vertical distributed steel is '
        '${(asProvided! / ac! * 100).toStringAsFixed(2)} % of Ac, not over '
        '1 % - 6-8-3-3-2 (ties item), p.6-91';
  } else {
    seismicTieCheck =
        'REQUIRED: closed ties >= ${_n(seismic.tieMinMm)} mm '
        '${seismic.tieFromBar ? '(0.25 d_b, above the 8 mm floor)' : '(the 8 mm floor; 0.25 d_b needs the bar)'}, '
        'crossing the wall thickness, >= ${seismic.tiePointsPerM2} points per '
        'm2 - the vertical steel is over 1 % (6-8-3-3-2, p.6-91)';
  }

  // 6-5-2-2-1, printed p.6-61: «على ألا تقل نسبة التسليح الرأسي الكلي عن
  // 0.40٪» - a floor on the TOTAL vertical steel, the distributed bars plus the
  // concentrated ones at the ends. It is not a floor on the distributed steel,
  // so the two are separate rows: the distributed steel has its own minimum
  // (Table 6-14 and the seismic floor of 6-8-3-3-1), and this one is on their
  // sum with the concentrated steel.
  final double? totalVerticalMinMm2 = ac != null ? 0.004 * ac : null;
  final double? endSteelMm2 = w.endSteelMm2;
  final String seismicTotalVerticalCheck;
  if (totalVerticalMinMm2 == null || asProvided == null) {
    seismicTotalVerticalCheck =
        'REVIEW: enter t, L and rho | 6-5-2-2-1, p.6-61';
  } else if (asProvided >= totalVerticalMinMm2) {
    seismicTotalVerticalCheck =
        'OK the distributed steel alone is ${_n(asProvided)} mm2, over the '
        '${_n(totalVerticalMinMm2)} mm2 that 0.40 % of Ac asks for the whole '
        'vertical steel (6-5-2-2-1, p.6-61)';
  } else if (endSteelMm2 == null) {
    seismicTotalVerticalCheck =
        'REVIEW: the distributed steel is ${_n(asProvided)} mm2 of the '
        '${_n(totalVerticalMinMm2)} mm2 that 0.40 % of Ac asks for the total '
        'vertical steel (6-5-2-2-1, p.6-61). Enter the concentrated bars at the '
        'ends: they count toward it, and nothing here assumes the ends hold none';
  } else {
    final total = asProvided + endSteelMm2;
    seismicTotalVerticalCheck =
        '${total >= totalVerticalMinMm2 ? 'OK' : 'FAIL'} distributed '
        '${_n(asProvided)} + the two ends ${_n(endSteelMm2)} = ${_n(total)} mm2 '
        'against ${_n(totalVerticalMinMm2)} mm2, 0.40 % of Ac for the total '
        'vertical steel (6-5-2-2-1, p.6-61)';
  }

  // 6-8-3-3-3 prints no ratio and no diameter: it points at figure (6-43). The
  // engine places no bars and the row has no plan to read corners and
  // intersections from, so this is a requirement the reader has to detail, and
  // it says so instead of printing a number nothing derives.
  const seismicConcentratedCheck =
      'REVIEW: concentrated vertical steel at every wall end, at corners and '
      'where walls intersect, per figure 6-43, with its ties per 6-8-2-3-2 - '
      '6-8-3-3-3, p.6-91. The clause prints no ratio for it and the engine '
      'places no bars';

  // AL, AM, AN: the interaction points, on the section as a column.
  final kaCbd = c.ka * c.cbd;
  double? pb;
  double? mcb;
  double? p0;
  if (w.t != null && w.t! > 0 && w.length != null) {
    pb = c.fcd * w.t! * kaCbd * (w.length! - dPrime) / 1000;
    final blockDepth = kaCbd * (w.length! - dPrime);
    mcb = c.fcd * w.t! * blockDepth * (w.length! - blockDepth) / 2 / 1000000;
  }
  if (ac != null && asProvided != null) {
    p0 = (c.fcd * ac + (c.fyd - c.fcd) * asProvided) / 1000;
  }

  // AO: Mcap, by the same interaction the columns use.
  double? mCap;
  if (ac != null &&
      asProvided != null &&
      pb != null &&
      w.puKn != null &&
      pb > 0 &&
      p0 != null &&
      mcb != null &&
      asPerFace != null &&
      zArm != null) {
    final steelMoment = asPerFace * c.fyd * zArm / 1000000;
    if (w.puKn! <= pb) {
      mCap = steelMoment + w.puKn! / pb * mcb;
    } else {
      final drop = math.max(0, p0 - w.puKn!);
      final span = math.max(p0 - pb, 0.02 * p0);
      mCap = (mcb + steelMoment) * drop / span;
    }
  }

  // The bar and the spacing, chosen from the area the design already holds.
  //
  // The engine computed As/face above; it never said which bar provides it. The
  // rules are the wall's own: the spacing may not exceed min(3t, 300) - the
  // 6-5 limit on the vertical steel of a wall - and may not be tighter than the
  // bar itself, because a spacing under the diameter is not a wall anyone can
  // build. The smallest diameter that meets both wins, and the steel it provides
  // is never under the area required: n is the ceiling of the division, so the
  // arrangement rounds up and not down.
  double? barDiaMm;
  double? barSpacingMm;
  double? asProvidedPerFace;
  // The cap the spacing was held against, min(3t, 300), kept as a number: the
  // row that says OK on the spacing has to show the limit it passed, and a
  // verdict with no limit is a claim a reader cannot check.
  double? barSpacingCapMm;
  String steelSpacingCheck;
  final tMm = w.t;
  final lengthMm = w.length;
  if (asPerFace == null || asPerFace <= 0) {
    steelSpacingCheck = 'REVIEW: ادخل rho | enter rho %';
  } else if (tMm == null || tMm <= 0 || lengthMm == null || lengthMm <= 0) {
    steelSpacingCheck = 'REVIEW: ادخل t و L | enter t and L';
  } else {
    final cap = math.min(3 * tMm, 300.0);
    barSpacingCapMm = cap;
    const candidates = [10.0, 12.0, 16.0, 20.0, 25.0, 32.0];
    (double, double, double)? chosen;
    for (final d in candidates) {
      final aBar = math.pi * d * d / 4;
      final n = (asPerFace / aBar).ceil();
      if (n <= 0) continue;
      // A spacing is a whole millimetre: the division is floored, so the bars
      // sit at a number a fixer can set, and the comparison against the cap and
      // the bar needs no tolerance.
      final sMm = (lengthMm / n).floorToDouble();
      if (sMm > cap) continue;
      if (sMm <= d) continue;
      chosen = (d, sMm, n * aBar);
      break;
    }
    if (chosen == null) {
      steelSpacingCheck =
          'FAIL no arrangement meets ${_n(cap)} mm spacing and a spacing over '
          'the bar for ${_n(asPerFace)} mm2 per face — the wall needs a thicker '
          'section or a larger rho';
    } else {
      final (d, sMm, provided) = chosen;
      barDiaMm = d;
      barSpacingMm = sMm;
      asProvidedPerFace = provided;
      steelSpacingCheck =
          'OK T${_n(d)}@${_n(sMm)} — '
          '${_n(provided)} >= ${_n(asPerFace)} mm2 per face, '
          'spacing ${_n(sMm)} <= ${_n(cap)} (min(3t, 300))';
    }
  }

  // AQ: the moment route's verdict, with the sheet's REVIEW wording.
  String momentCheck;
  if (ac == null) {
    momentCheck = 'REVIEW: ادخل t و L | enter t and L';
  } else if (md == null) {
    momentCheck = tr('REVIEW: enter Pu, M2 and M1');
  } else if (w.rhoPct == null) {
    momentCheck = tr('REVIEW: enter ρ %');
  } else if (mCap == null) {
    momentCheck = tr('REVIEW: capacity undefined');
  } else if (md <= mCap) {
    momentCheck = '';
  } else {
    momentCheck =
        'FAIL Mcap ${_n(mCap)} < Md ${_n(md)} kN·m (6-4-4; the design moments '
        'are 6-38 and 6-39, p.6-46)';
  }

  return WallDesign(
    input: w,
    r: r,
    k2: k2,
    he: he,
    lambda: lambda,
    shortLimit: shortLimit,
    kind: kind,
    lambdaLimit: lambdaLimit,
    slendernessCheck: slendernessCheck,
    delta: delta,
    madd: madd,
    mi: mi,
    emin: emin,
    md: md,
    ac: ac,
    areq: areq,
    asMinTotalMm2: asMinTotalMm2,
    asMax: asMax,
    capacityKn: capacityKn,
    utilisation: utilisation,
    capacityCheck: capacityCheck,
    dPrime: dPrime,
    z: zArm,
    asProvided: asProvided,
    asPerFace: asPerFace,
    pb: pb,
    mcb: mcb,
    p0: p0,
    mCap: mCap,
    momentCheck: momentCheck,
    steelMaxCheck: steelMaxCheck,
    barDiaMm: barDiaMm,
    barSpacingMm: barSpacingMm,
    barSpacingCapMm: barSpacingCapMm,
    asProvidedPerFaceMm2: asProvidedPerFace,
    steelSpacingCheck: steelSpacingCheck,
    seismic: seismic,
    seismicVerticalCheck: seismicVerticalCheck,
    seismicVerticalBarCheck: seismicVerticalBarCheck,
    seismicHorizontalCheck: seismicHorizontalCheck,
    seismicHorizontalBarCheck: seismicHorizontalBarCheck,
    seismicTieCheck: seismicTieCheck,
    seismicTotalVerticalCheck: seismicTotalVerticalCheck,
    seismicConcentratedCheck: seismicConcentratedCheck,
  );
}

/// Every wall in a project, in order, the way the sheet lists them.
/// Design every wall, or none.
///
/// A null config is the project's answer when it has not entered its grades: a
/// wall designed on the app's own 30/400 is a wall for another building, so the
/// call returns no rows and the caller says which input is missing.
List<WallDesign> designWalls(List<WallInput> walls, WallConfig? config) => [
  if (config != null)
    for (final w in walls) designWall(w, config),
];
