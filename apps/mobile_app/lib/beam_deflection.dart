// Beam deflection: the calculation behind the four values the card has been
// refusing to produce a number without.
//
// Nothing here has a default. Every value the equations need is an argument,
// because the two ways this goes wrong are a value the app made up and a value
// the app read off a quantity that looks like it but is not: the live share of
// the factored load (his C37, 0.2490) is not the fraction of the live load that
// is sustained, and a deflection computed on the first while meaning the second
// is wrong in a way no test catches unless the test is written to catch it.
//
// The equations are in slab_deflection.dart and are not repeated here: Eq 4-70
// effective inertia, 4-71 cracking moment, 4-72 continuous-member inertia, 4-73
// creep factor, 4-74 to 4-79 the limits, 4-77 the instantaneous live part, 4-80
// the part added after the finishes. This file assembles them for one span of a
// beam and returns every intermediate value, so a hand calculation can be checked
// against each one and not only against the last.
//
// Pure Dart: no Flutter, no file.
library;

import 'dart:math' as math;

import 'slab_deflection.dart';

/// What one span of a beam needs, all of it supplied.
class BeamDeflectionInputs {
  const BeamDeflectionInputs({
    required this.widthMm,
    required this.depthMm,
    required this.effectiveDepthMm,
    required this.spanMm,
    required this.asMm2,
    required this.asDashMm2,
    required this.fcu,
    required this.fy,
    required this.eNmm2,
    required this.modularRatio,
    required this.wDeadKnm,
    required this.wLiveKnm,
    required this.sustainedLiveFraction,
    required this.zeta1,
    required this.zeta2,
    required this.supportFactor,
  });

  /// The section. [asDashMm2] is the compression steel at the section the page
  /// names - mid-span for a span, the support for a cantilever - because Eq 4-73
  /// takes the compression ratio there and not at the section with the most
  /// tension steel.
  final double widthMm, depthMm, effectiveDepthMm, asMm2, asDashMm2;

  /// The span the limit is measured on, and the length in the deflection
  /// expression. The page does not say clear, effective or centre to centre, so
  /// the caller passes one and says which; they are the same number here.
  final double spanMm;

  final double fcu, fy;

  /// The modulus of the concrete, N/mm2. An argument, not a constant in this
  /// file: the code's own expression is a project value and belongs where the
  /// grades are read.
  final double eNmm2;

  /// n = E_s / E_c for the cracked-section analysis, which is a section analysis
  /// and not a code value (see crackedInertiaMm4).
  final double modularRatio;

  /// The service loads, unfactored, in kN/m: dead, and live.
  final double wDeadKnm, wLiveKnm;

  /// The share of the live load that is sustained. Not his C37: that one is the
  /// live share of the *factored* load, which is a different quantity.
  final double sustainedLiveFraction;

  /// Eq 4-73's duration factor at the two times Eq 4-80 compares. The equation
  /// is written (alpha1 - alpha2), so alpha1 is the **later** of the two and
  /// alpha2 the earlier: zeta1 is the duration at the time the deflection is
  /// measured and zeta2 the duration at the time the non-structural elements go
  /// in. Reversing them makes the incremental term negative, which is the check
  /// that the order is the equation's and not the caller's habit.
  final double zeta1, zeta2;

  /// The share of w L^4 / (E I) the support condition gives, from structural
  /// analysis rather than from the code: 5/384 simply supported at both ends,
  /// 1/384 fixed at both. It is an argument so the caller states where it came
  /// from, and any screen that shows it says "from structural analysis".
  final double supportFactor;
}

/// Every number the calculation passed through, in the order it used them.
class BeamDeflection {
  const BeamDeflection({
    required this.igMm4,
    required this.icrMm4,
    required this.mCrKNm,
    required this.maDeadKNm,
    required this.maDeadLiveKNm,
    required this.ieDeadMm4,
    required this.ieDeadLiveMm4,
    required this.deltaDeadMm,
    required this.deltaDeadLiveMm,
    required this.deltaLiveMm,
    required this.deltaLiveSustainedMm,
    required this.deltaIncrementalMm,
    required this.alpha1,
    required this.alpha2,
    required this.totalCheck,
    required this.incrementalCheck,
  });

  final double igMm4, icrMm4, mCrKNm;
  final double maDeadKNm, maDeadLiveKNm;
  final double ieDeadMm4, ieDeadLiveMm4;
  final double deltaDeadMm, deltaDeadLiveMm, deltaLiveMm;
  final double deltaLiveSustainedMm, deltaIncrementalMm;
  final double alpha1, alpha2;

  /// Eq 4-74's limit on the total deflection under dead plus live.
  final DeflectionCheck totalCheck;

  /// Eq 4-78's limit on the part added after the finishes.
  final DeflectionCheck incrementalCheck;

  String get line =>
      'I_g ${igMm4.toStringAsFixed(0)} mm4, I_cr ${icrMm4.toStringAsFixed(0)}, '
      'M_cr ${mCrKNm.toStringAsFixed(1)} kN.m, I_e ${ieDeadLiveMm4.toStringAsFixed(0)}; '
      'delta ${deltaDeadLiveMm.toStringAsFixed(2)} mm (${totalCheck.line}), '
      'incremental ${deltaIncrementalMm.toStringAsFixed(2)} mm (${incrementalCheck.line})';
}

/// The deflection of one span, computed from the equations and nothing else.
BeamDeflection beamDeflection(BeamDeflectionInputs i) {
  // Eq 4-71-a: the cracking moment, from I_g and the distance to the tension
  // fibre. The section is a rectangle here, so y_t is half the depth.
  final ig = i.widthMm * math.pow(i.depthMm, 3) / 12;
  final yt = i.depthMm / 2;
  final mCrNmmValue = mCrNmm(fcu: i.fcu, fy: i.fy, igMm4: ig, ytMm: yt);
  final mCrKNm = mCrNmmValue / 1e6;
  final icr = crackedInertiaMm4(
    bMm: i.widthMm,
    dMm: i.effectiveDepthMm,
    asMm2: i.asMm2,
    modularRatio: i.modularRatio,
  );

  // The service moments, from the elastic span under each load. w is kN/m, which
  // is N/mm, so w L^2 / 8 is already N.mm - the units are carried through rather
  // than converted twice.
  final maDeadNmm = i.wDeadKnm * i.spanMm * i.spanMm / 8;
  final maDeadLiveNmm = (i.wDeadKnm + i.wLiveKnm) * i.spanMm * i.spanMm / 8;
  final maDead = maDeadNmm / 1e6;
  final maDeadLive = maDeadLiveNmm / 1e6;

  // Eq 4-70: the effective inertia at each service moment. A section that has
  // not cracked keeps I_g; one that has keeps at least I_cr.
  final ieDead = effectiveInertiaMm4(
    mCrNmmValue: mCrNmmValue,
    maNmm: maDeadNmm,
    igMm4: ig,
    icrMm4: icr,
  );
  final ieDeadLive = effectiveInertiaMm4(
    mCrNmmValue: mCrNmmValue,
    maNmm: maDeadLiveNmm,
    igMm4: ig,
    icrMm4: icr,
  );

  final deltaDead = elasticDeflectionMm(
    wKnm2: i.wDeadKnm,
    spanMm: i.spanMm,
    eNmm2: i.eNmm2,
    inertiaMm4: ieDead,
    factor: i.supportFactor,
  );
  final deltaDeadLive = elasticDeflectionMm(
    wKnm2: i.wDeadKnm + i.wLiveKnm,
    spanMm: i.spanMm,
    eNmm2: i.eNmm2,
    inertiaMm4: ieDeadLive,
    factor: i.supportFactor,
  );
  // Eq 4-77: the instantaneous part under live load is dead plus live, less
  // dead alone.
  final deltaLive = instantLiveDeflectionMm(
    deadPlusLiveMm: deltaDeadLive,
    deadMm: deltaDead,
  );
  final deltaLiveSustained = deltaLive * i.sustainedLiveFraction;

  // Eq 4-73 at the two times, with the compression ratio at this section.
  final muDash = i.asDashMm2 / (i.widthMm * i.effectiveDepthMm);
  final alpha1 = creepFactor(zeta: i.zeta1, muDash: muDash);
  final alpha2 = creepFactor(zeta: i.zeta2, muDash: muDash);

  // Eq 4-80: the part added after the non-structural elements are in place.
  final deltaIncr = deltaIncrementalMm(
    deltaDeadMm: deltaDead,
    deltaLiveSustainedMm: deltaLiveSustained,
    deltaLiveMm: deltaLive,
    alpha1: alpha1,
    alpha2: alpha2,
  );

  return BeamDeflection(
    igMm4: ig,
    icrMm4: icr,
    mCrKNm: mCrKNm,
    maDeadKNm: maDead,
    maDeadLiveKNm: maDeadLive,
    ieDeadMm4: ieDead,
    ieDeadLiveMm4: ieDeadLive,
    deltaDeadMm: deltaDead,
    deltaDeadLiveMm: deltaDeadLive,
    deltaLiveMm: deltaLive,
    deltaLiveSustainedMm: deltaLiveSustained,
    deltaIncrementalMm: deltaIncr,
    alpha1: alpha1,
    alpha2: alpha2,
    totalCheck: DeflectionCheck(
      deltaMm: deltaDeadLive,
      limit: kLimitTotal,
      spanMm: i.spanMm,
    ),
    incrementalCheck: DeflectionCheck(
      deltaMm: deltaIncr,
      limit: kLimitAfterFinishesAffected,
      spanMm: i.spanMm,
    ),
  );
}
