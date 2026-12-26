// Slab deflection: the check that stands in when the thickness exemption does
// not apply.
//
// Eq 4-82 is cl. 4-3-1-3-2 (p. 4-66), "the case of two-way slabs supported on
// stiff beams", and it is an exemption from computing deflection that holds
// only while its five conditions do. A panel outside them has no exemption, and
// this is the calculation it then needs: the effective moment of inertia of
// cl. 4-3-1-3-1-2 (p. 4-62), the creep factor (Eq [4-73]), and the
// allowable limits of Eqs [4-74] L/250 total, [4-75] L/450 on a cantilever and
// [4-76] L/360 instantaneous, p. 4-63 with p. 4-64 for the rest - the print
// gives two clauses the same number on these two pages, so this cites the
// equations, which are neither duplicated nor mirrored.
//
// Every constant here is quoted with its clause and page. Where a page gives a
// value the app does not have yet, the value is an argument with no default:
// the caller has to supply it, and a screen says it is missing rather than
// printing a number this file made up.
//
// Pure Dart: no Flutter, no file.
library;

import 'dart:math' as math;

/// The deflection limits of pp. 4-63 and 4-64, each with the equation that
/// states it. The limit is the span divided by the divisor.
class DeflectionLimit {
  const DeflectionLimit(this.name, this.divisor, this.eq);

  final String name;

  /// L over this. 250 means L/250.
  final double divisor;

  /// The equation number as the page prints it.
  final String eq;

  double of(double spanMm) => spanMm / divisor;
}

/// Total deflection, beams and slabs, Eq 4-74.
const DeflectionLimit kLimitTotal = DeflectionLimit('total', 250, '4-74');

/// Total deflection of a cantilever, Eq 4-75.
const DeflectionLimit kLimitCantilever = DeflectionLimit(
  'cantilever',
  450,
  '4-75',
);

/// The instantaneous part under live load, where the non-structural elements
/// do not tolerate deflection, Eq 4-76.
const DeflectionLimit kLimitLiveInstant = DeflectionLimit(
  'live, instantaneous',
  360,
  '4-76',
);

/// The part after the finishes, where adjoining elements do tolerate
/// deflection, Eq 4-78.
const DeflectionLimit kLimitAfterFinishesAffected = DeflectionLimit(
  'after finishes, affected elements',
  480,
  '4-78',
);

/// The part after the finishes, where adjoining elements do not tolerate
/// deflection, Eq 4-79.
const DeflectionLimit kLimitAfterFinishesFree = DeflectionLimit(
  'after finishes, unaffected elements',
  240,
  '4-79',
);

/// Eq 4-71-b and 4-71-c: the tensile strength the cracking moment is built on.
///
/// 0.6 sqrt(fcu) for fy up to 500, and 0.37 sqrt(fcu) above it. N/mm2.
///
/// The only copy of it: the crack check calls this rather than writing the
/// branch again. Both branches are printed on p.4-61, read on the page:
/// Eq [4-71-b] 0.6 sqrt(fcu) N/mm2 for f_y <= 500 N/mm2, and Eq [4-71-c]
/// 0.37 sqrt(fcu) N/mm2 for f_y > 500 N/mm2. The 500 is the clause's own
/// boundary between them, not a figure this code chose.
double fctrNmm2({required double fcu, required double fy}) =>
    (fy <= 500 ? 0.6 : 0.37) * math.sqrt(fcu);

/// Eq 4-71-a: the cracking moment, in N.mm, from a section whose second moment
/// of area is [igMm4] and whose tension fibre is [ytMm] from the centroid.
double mCrNmm({
  required double fcu,
  required double fy,
  required double igMm4,
  required double ytMm,
}) => fctrNmm2(fcu: fcu, fy: fy) * igMm4 / ytMm;

/// Eq 4-70: the effective moment of inertia.
///
/// Below the cracking moment the section is whole and the ratio is 1, which
/// gives I_g. The bracket is never negative: a section that has cracked keeps
/// at least its cracked inertia.
double effectiveInertiaMm4({
  required double mCrNmmValue,
  required double maNmm,
  required double igMm4,
  required double icrMm4,
}) {
  if (maNmm <= 0) return igMm4;
  final ratio = mCrNmmValue / maNmm;
  final r = ratio > 1 ? 1.0 : ratio;
  final cubed = r * r * r;
  return cubed * igMm4 + (1 - cubed) * icrMm4;
}

/// Eq 4-72-a and 4-72-b: the effective inertia of a continuous member, from
/// the mid-span value and the values at the ends.
///
/// [end1] and [end2] are the two ends; a member continuous at both takes
/// 0.70 mid + 0.15 (end1 + end2), and one continuous at a single end takes
/// 0.85 mid + 0.15 end1.
double continuousInertiaMm4({
  required double midMm4,
  required double end1Mm4,
  double? end2Mm4,
}) => end2Mm4 == null
    ? 0.85 * midMm4 + 0.15 * end1Mm4
    : 0.70 * midMm4 + 0.15 * (end1Mm4 + end2Mm4);

/// Eq 4-73: the creep factor, from the duration factor and the compression
/// reinforcement ratio at the section the page names (mid-span for beams, the
/// support for cantilevers).
double creepFactor({required double zeta, required double muDash}) =>
    zeta / (1 + 50 * muDash);

/// The duration factor zeta of p. 4-62, by how long the load acts.
enum LoadDuration {
  threeMonths(1.00),
  sixMonths(1.20),
  twelveMonths(1.40),
  fiveYearsOrMore(2.00);

  const LoadDuration(this.zeta);
  final double zeta;
}

/// Eq 4-77: the instantaneous deflection under live load is the deflection
/// under dead plus live, less the deflection under dead alone.
double instantLiveDeflectionMm({
  required double deadPlusLiveMm,
  required double deadMm,
}) => deadPlusLiveMm - deadMm;

/// Eq 4-80, p. 4-64: the deflection added after the non-structural elements
/// are in place.
///
///   delta_incr = [delta_D + delta_Ls] (alpha1 - alpha2) + (delta_L - delta_Ls)
///
/// The creep difference multiplies the dead plus the sustained part of the
/// live load only; the term for the live load that arrives later is added, not
/// multiplied. The dimensions are then mm times a factor, plus mm.
double deltaIncrementalMm({
  required double deltaDeadMm,
  required double deltaLiveSustainedMm,
  required double deltaLiveMm,
  required double alpha1,
  required double alpha2,
}) =>
    (deltaDeadMm + deltaLiveSustainedMm) * (alpha1 - alpha2) +
    (deltaLiveMm - deltaLiveSustainedMm);

/// The elastic deflection of a uniformly loaded span, in mm.
///
/// [factor] is the share of w L^4 / (E I) the support condition gives: 5/384
/// for a span simply supported at both ends, 1/384 for one fixed at both. **The
/// code does not print these coefficients**: 5/384 is structural analysis, not
/// a code value, and any screen that shows it must say "from structural
/// analysis" rather than citing a clause. It is an argument rather than a
/// default so the caller states where its number came from.
double elasticDeflectionMm({
  required double wKnm2,
  required double spanMm,
  required double eNmm2,
  required double inertiaMm4,
  required double factor,
}) {
  if (eNmm2 <= 0 || inertiaMm4 <= 0) return double.nan;
  // w in kN/m2 over a 1 m strip is w N/mm per mm of width: kN/m2 = 1e-3 N/mm2,
  // and the strip is 1000 mm wide, so w N/mm is wKnm2 itself.
  final w = wKnm2;
  return factor * w * math.pow(spanMm, 4) / (eNmm2 * inertiaMm4);
}

/// The cracked inertia, by transformed-section analysis.
///
/// **ECP 2025 uses I_cr in Eq 4-70 and never defines it**: it is not in
/// chapter four and not in its index. The value is therefore a section
/// analysis, and it must never be labelled as a code value. This is the
/// standard transformed cracked section: the neutral axis from
/// `b x^2 / 2 = n As (d - x)`, and the inertia about it.
double crackedInertiaMm4({
  required double bMm,
  required double dMm,
  required double asMm2,
  required double modularRatio,
}) {
  final n = modularRatio;
  final nAs = n * asMm2;
  if (bMm <= 0 || nAs <= 0) return double.nan;
  // b x^2 / 2 + nAs x - nAs d = 0
  final a = bMm / 2;
  final b = nAs;
  final c = -nAs * dMm;
  final disc = b * b - 4 * a * c;
  if (disc < 0) return double.nan;
  final x = (-b + math.sqrt(disc)) / (2 * a);
  return bMm * math.pow(x, 3) / 3 + nAs * math.pow(dMm - x, 2);
}

/// The span the limit is measured on, per p. 4-64.
///
/// The page says the span of the beam or slab, and for a two-way slab it is the
/// **short** span. It does not say whether that span is clear, effective or
/// centre to centre, so the caller states which one it passed.
double limitSpanMm({required double shortSpanMm}) => shortSpanMm;

/// Whether a computed deflection passes a limit.
class DeflectionCheck {
  const DeflectionCheck({
    required this.deltaMm,
    required this.limit,
    required this.spanMm,
  });

  final double deltaMm;
  final DeflectionLimit limit;
  final double spanMm;

  double get allowedMm => limit.of(spanMm);

  bool get ok => deltaMm <= allowedMm;

  String get line =>
      'delta ${deltaMm.toStringAsFixed(1)} mm against '
      '${allowedMm.toStringAsFixed(1)} mm (L/${limit.divisor.toStringAsFixed(0)}, '
      'Eq ${limit.eq})';
}

/// One slab panel's deflection, assembled from the pieces above.
///
/// This is the check that closes a panel: Eq 4-70 for the effective inertia,
/// Eq 4-74 for the total limit and Eq 4-76 for the instantaneous live part.
/// Everything it needs is an argument - the effective depth, the steel the
/// panel actually carries, the service moment, the two service loads - because
/// a deflection computed from a value this file invented would be a number
/// about another building.
///
/// Two of the inputs are not code values and the result carries them as notes:
/// the elastic coefficient (5/384 simply supported, 1/384 fixed at both ends is
/// structural analysis, not a clause) and the concrete modulus, which is the
/// 4400 sqrt(fcu) this app's frame engines already use.
class SlabPanelDeflectionInput {
  const SlabPanelDeflectionInput({
    required this.shortSpanMm,
    required this.thicknessMm,
    required this.effectiveDepthMm,
    required this.fcu,
    required this.fy,
    required this.asProvidedMm2,
    required this.momentServiceKnm,
    required this.wDeadKnm2,
    required this.wLiveKnm2,
    required this.zeta,
    required this.muDash,
    required this.elasticFactor,
    required this.elasticFactorBasis,
    this.sustainedLiveFraction,
    this.zeta1,
    this.zeta2,
  });

  /// The short span the limit is measured on, and the depth the section is
  /// built on, both mm.
  final double shortSpanMm, thicknessMm, effectiveDepthMm;

  final double fcu, fy;

  /// Steel provided in the short direction, mm2 per metre.
  final double asProvidedMm2;

  /// The service moment in the short direction, kN.m per metre.
  final double momentServiceKnm;

  /// The service loads, kN/m2.
  final double wDeadKnm2, wLiveKnm2;

  /// The creep factor's two terms: the duration factor (Eq 4-73) and the
  /// compression-steel ratio at the section the page names.
  final double zeta, muDash;

  /// The part of the live load that stays on the member, and the two duration
  /// factors of Eq 4-80: the long-term one and the one at the age the finishes
  /// went on. The print gives no value for the fraction - 2-1-1-3-4, p.4-62,
  /// names "the permanent part of the live loads" and leaves it to the
  /// designer - so it is an argument with no default, and while it is null the
  /// long-term part of the deflection is not computed and the element is not
  /// closed by this file.
  final double? sustainedLiveFraction;
  final double? zeta1, zeta2;

  /// The share of w L^4 / (E I) the support condition gives, and where it came
  /// from. Required: it has no default, because it is not a code value.
  final double elasticFactor;
  final String elasticFactorBasis;
}

class SlabPanelDeflection {
  const SlabPanelDeflection({
    required this.deltaTotalMm,
    required this.limitTotalMm,
    required this.deltaLiveInstantMm,
    required this.limitLiveInstantMm,
    required this.inertiaMm4,
    required this.crackedInertiaMm4,
    required this.crackingMomentKnm,
    required this.notes,
    required this.deltaIncrementalMm,
  });

  final double deltaTotalMm, limitTotalMm;
  final double deltaLiveInstantMm, limitLiveInstantMm;
  final double inertiaMm4, crackedInertiaMm4, crackingMomentKnm;
  final List<String> notes;

  /// The part added after the finishes, Eq 4-80, mm. Null while the sustained
  /// share of the live load is not entered: the print leaves that number to the
  /// designer, so there is no value to compute it from.
  final double? deltaIncrementalMm;

  bool get longTermComputed => deltaIncrementalMm != null;

  bool get totalOk => deltaTotalMm <= limitTotalMm;
  bool get liveOk => deltaLiveInstantMm <= limitLiveInstantMm;
  bool get ok => totalOk && liveOk && longTermComputed;

  String get line =>
      'delta ${deltaTotalMm.toStringAsFixed(1)} mm against '
      '${limitTotalMm.toStringAsFixed(1)} mm (L/250, Eq 4-74)';
}

/// Null when a value the calculation needs is not there: the caller says which
/// rather than printing a deflection it made up.
SlabPanelDeflection? slabPanelDeflection(SlabPanelDeflectionInput i) {
  if (i.shortSpanMm <= 0 ||
      i.thicknessMm <= 0 ||
      i.effectiveDepthMm <= 0 ||
      i.fcu <= 0 ||
      i.fy <= 0 ||
      i.asProvidedMm2 <= 0 ||
      i.momentServiceKnm <= 0 ||
      i.wDeadKnm2 < 0 ||
      i.wLiveKnm2 < 0 ||
      i.elasticFactor <= 0) {
    return null;
  }
  final notes = <String>[];
  final ec = 4400 * math.sqrt(i.fcu);
  final modularRatio = 200000 / ec;
  const b = 1000.0;
  final ig = b * math.pow(i.thicknessMm, 3) / 12;
  final yt = i.thicknessMm / 2;
  final mcrN = mCrNmm(fcu: i.fcu, fy: i.fy, igMm4: ig, ytMm: yt);
  final icr = crackedInertiaMm4(
    bMm: b,
    dMm: i.effectiveDepthMm,
    asMm2: i.asProvidedMm2,
    modularRatio: modularRatio,
  );
  final ie = effectiveInertiaMm4(
    mCrNmmValue: mcrN,
    maNmm: i.momentServiceKnm * 1e6,
    igMm4: ig,
    icrMm4: icr,
  );
  final deadPlusLive = elasticDeflectionMm(
    wKnm2: i.wDeadKnm2 + i.wLiveKnm2,
    spanMm: i.shortSpanMm,
    eNmm2: ec,
    inertiaMm4: ie,
    factor: i.elasticFactor,
  );
  final dead = elasticDeflectionMm(
    wKnm2: i.wDeadKnm2,
    spanMm: i.shortSpanMm,
    eNmm2: ec,
    inertiaMm4: ie,
    factor: i.elasticFactor,
  );
  if (deadPlusLive.isNaN || dead.isNaN) return null;
  notes.add(
    'E_c = 4400 sqrt(f_cu) = ${ec.toStringAsFixed(0)} N/mm2, the value this '
    'app\'s frame engines use; the print is not cited for it',
  );
  if (i.muDash <= 0) {
    notes.add(
      'the creep factor is computed with no compression steel (mu-dash = 0): '
      'the design carries none at the section Eq 4-73 names',
    );
  }
  notes.add('elastic coefficient: ${i.elasticFactorBasis}');
  notes.add(
    'the instantaneous part is the dead-plus-live deflection less the dead '
    'alone, Eq 4-77; the creep factor of Eq 4-73 is not applied to it',
  );
  double? incremental;
  final f = i.sustainedLiveFraction;
  final z1 = i.zeta1, z2 = i.zeta2;
  if (f == null || z1 == null || z2 == null) {
    notes.add(
      'the long-term part is not computed: the sustained share of the live load '
      'is a project input the code leaves to the designer (2-1-1-3-4, p.4-62) '
      'and it is not entered',
    );
  } else {
    final deadSustained = elasticDeflectionMm(
      wKnm2: i.wDeadKnm2 + f * i.wLiveKnm2,
      spanMm: i.shortSpanMm,
      eNmm2: ec,
      inertiaMm4: ie,
      factor: i.elasticFactor,
    );
    final liveSustained = deadSustained - dead;
    final alpha1 = creepFactor(zeta: z1, muDash: i.muDash);
    final alpha2 = creepFactor(zeta: z2, muDash: i.muDash);
    incremental = deltaIncrementalMm(
      deltaDeadMm: dead,
      deltaLiveSustainedMm: liveSustained,
      deltaLiveMm: deadPlusLive - dead,
      alpha1: alpha1,
      alpha2: alpha2,
    );
  }
  return SlabPanelDeflection(
    deltaTotalMm: deadPlusLive,
    limitTotalMm: kLimitTotal.of(i.shortSpanMm),
    deltaLiveInstantMm: instantLiveDeflectionMm(
      deadPlusLiveMm: deadPlusLive,
      deadMm: dead,
    ),
    limitLiveInstantMm: kLimitLiveInstant.of(i.shortSpanMm),
    inertiaMm4: ie,
    crackedInertiaMm4: icr,
    crackingMomentKnm: mcrN / 1e6,
    notes: notes,
    deltaIncrementalMm: incremental,
  );
}
