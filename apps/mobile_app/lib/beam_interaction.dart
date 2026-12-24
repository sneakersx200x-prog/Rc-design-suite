// The beam's two charts, from the beam engine's own arithmetic.
//
// Flexure: the moment a rectangular section carries against the steel in it,
// with the section's own minimum steel drawn on the same axis. The engine sizes
// steel from a moment and the chart reads the moment back from the steel, so the
// two have to agree - a curve drawn from one model with a point from another is
// a failure of the test, not a rounding difference.
//
// Shear: what the section carries against the stirrup spacing, concrete plus
// stirrups, under the same q_cu and the same ceiling Eq 4-27 puts on the
// section (q_umax).
//
// Every constant here is the engine's: fcd = 0.67 fcu / 1.5, fyd = fy / 1.15,
// As,min = max(0.225 sqrt(fcu)/fy, 1.1/fy) b d, q_cu = 0.16 or 0.12 sqrt(fcu/1.5),
// q_umax = min(0.70 sqrt(fcu/1.5), 4.4).
//
// Where those constants were read: the two reduction factors 1.50 and 1.15 are
// Eq [3-15-a] and [3-15-b] on p.3-5 (cl. 3-2-1-2-3); the block 0.67 f_cu/gamma_c
// and the steel f_y/gamma_s are Eq [4-1] on p.4-4 (cl. 4-2-1-2-ح); the shear
// ceiling is Eq [4-27] on p.4-18, with the 4.4 N/mm2 cap printed beside it.
//
// What is still the engine's own, and says so: As,min = max(0.225 sqrt(fcu)/fy,
// 1.1/fy) b d is the workbook's rule (beam_engine.dart, bm_k1/bm_k2), not a
// clause read on a page; and q_cu's 0.16 / 0.12 are the engine's two cases,
// carried here so the chart asks the same numbers the design did.

import 'dart:math' as math;

import 'beam_design.dart';

/// The moment a rectangular section carries against the steel in it.
class BeamFlexureCurve {
  BeamFlexureCurve({
    required this.widthMm,
    required this.depthMm,
    required this.grossDepthMm,
    required this.fcu,
    required this.fy,
    required this.asMinMm2,
    required this.flangeWidthMm,
  });

  /// From a designed beam, so the curve is the section the design used.
  /// [top] draws the curve for the top steel, which is measured at the top
  /// effective depth `dTopMm` - the engine sizes the hogging steel there, and a
  /// curve at the bottom depth would be a different section.
  factory BeamFlexureCurve.of(
    BeamDesign design,
    BeamDesignInputs inputs, {
    bool top = false,
  }) => BeamFlexureCurve(
    widthMm: design.widthMm,
    depthMm: top ? design.dTopMm : design.dBottomMm,
    grossDepthMm: design.depthMm,
    fcu: inputs.fcu,
    fy: inputs.fy,
    asMinMm2: design.asMinMm2,
    // The engine designs the section on the effective flange width when
    // there is one, so the curve has to as well or the two would be
    // different sections with the same name.
    flangeWidthMm: inputs.flangeWidthMm > design.widthMm
        ? inputs.flangeWidthMm
        : design.widthMm,
  );

  final double widthMm;

  /// The effective depth, the one the engine measures steel from.
  final double depthMm;

  /// The section's overall depth, for the steel percentage and nothing else.
  /// A percentage is steel over the gross section, and the gross section is
  /// b times h - not b times a depth with a cover guessed onto it.
  final double grossDepthMm;
  final double fcu;
  final double fy;
  final double asMinMm2;

  /// The width the compression block acts on: the effective flange width when
  /// the section has a flange, the web width otherwise. The engine's `bf`.
  final double flangeWidthMm;

  double get fcd => 0.67 * fcu / 1.5;
  double get fyd => fy / 1.15;

  /// The neutral axis at a steel area, from As fyd = fcd b x.
  double neutralAxisMm(double asMm2) =>
      math.min(depthMm, asMm2 * fyd / (fcd * flangeWidthMm));

  /// The moment that steel carries: Mu = fcd b x (d - x/2), kN·m.
  ///
  /// Past x = d the section cannot use more steel: the curve turns over there
  /// and the extra bars add nothing to the moment. The turnover is returned as
  /// it is rather than hidden, because it is the real ceiling on this section.
  double momentKNm(double asMm2) {
    final x = math.min(depthMm, asMm2 * fyd / (fcd * flangeWidthMm));
    return fcd * flangeWidthMm * x * (depthMm - x / 2) / 1e6;
  }

  /// The steel a moment needs: the engine's own relation, solved the other way.
  double steelMm2(double muKNm) {
    final m = math.max(0.0, muKNm) * 1e6;
    final disc = depthMm * depthMm - 2 * m / (fcd * flangeWidthMm);
    if (disc <= 0) return double.nan;
    final x = depthMm - math.sqrt(disc);
    return fcd * flangeWidthMm * x / fyd;
  }

  /// The steel at which the section is full: x = d.
  double get fullSteelMm2 => fcd * flangeWidthMm * depthMm / fyd;

  /// The most moment this section can take at all.
  double get maxMomentKNm => momentKNm(fullSteelMm2);

  /// The steel as a percentage of the gross section.
  /// Steel over the gross section: b times the overall depth the design
  /// carries. It used to be b times (effective depth + 60), with the 60 written
  /// into the expression: a number on the screen built on a guess at the cover,
  /// which is the one kind of constant this file should never hold.
  double steelPct(double asMm2) =>
      grossDepthMm <= 0 ? 0 : asMm2 / (widthMm * grossDepthMm) * 100;

  /// The moment at the minimum steel, which is the smallest a beam may be.
  double get momentAtMinSteelKNm => momentKNm(asMinMm2);

  /// Is this steel area inside the two limits the engine enforces: at least the
  /// minimum, and no more than the section can use?
  bool steelInRange(double asMm2) =>
      asMm2 >= asMinMm2 - 1e-6 && asMm2 <= fullSteelMm2 + 1e-6;

  /// A point on the curve, for a beam the project already designed.
  ///
  /// The positive steel is sized for the sagging moment, not for the governing
  /// one: the engine hands `designBeam` the sagging moment for the bottom bars
  /// and the hogging for the top, and `design.muKNm` is whichever governs. A
  /// point drawn against the governing moment would be a point for a bar that
  /// was never sized for it.
  BeamPoint pointFor(BeamDesign design, {bool top = false}) => BeamPoint(
    asMm2: top ? design.asNegMm2 : design.asPosMm2,
    momentKNm: momentKNm(top ? design.asNegMm2 : design.asPosMm2),
    demandKNm: top ? design.hoggingKNm : design.saggingKNm,
    inRange: steelInRange(top ? design.asNegMm2 : design.asPosMm2),
  );
}

/// One designed beam, read against its own section's curve.
class BeamPoint {
  const BeamPoint({
    required this.asMm2,
    required this.momentKNm,
    required this.demandKNm,
    required this.inRange,
  });

  final double asMm2;

  /// What the steel provided carries.
  final double momentKNm;

  /// What the beam is asked to carry.
  final double demandKNm;

  final bool inRange;

  bool get carries => momentKNm + 1e-9 >= demandKNm;

  double get utilisation =>
      momentKNm <= 1e-9 ? double.nan : demandKNm / momentKNm;
}

/// What the section carries against the stirrup spacing.
class BeamShearCurve {
  BeamShearCurve({
    required this.widthMm,
    required this.depthMm,
    required this.fcu,
    required this.fys,
    required this.stirrupLegs,
    required this.stirrupBarMm,
    required this.qcuMPa,
    required this.qUmaxMPa,
  });

  /// [fys] is the stirrup steel's own grade. The beam engine passes 240 by
  /// default and no screen changes it, so it is 240 here for the same reason:
  /// the curve must be the section the engine designed, not one beside it.
  factory BeamShearCurve.of(
    BeamDesign design,
    BeamDesignInputs inputs, {
    double fys = 240,
  }) => BeamShearCurve(
    widthMm: design.widthMm,
    depthMm: design.dBottomMm,
    fcu: inputs.fcu,
    fys: fys,
    stirrupLegs: design.stirrupLegs,
    stirrupBarMm: design.stirrupBarMm,
    qcuMPa: design.qcuMPa,
    qUmaxMPa: design.qUmaxMPa,
  );

  final double widthMm;
  final double depthMm;
  final double fcu;

  /// The stirrup steel's own strength, which the engine takes as fys / 1.15
  /// with fys the mild-steel grade, not the main bars'.
  final double fys;
  final double stirrupLegs;
  final double stirrupBarMm;
  final double qcuMPa;
  final double qUmaxMPa;

  double get fyds => fys / 1.15;

  double get asvMm2 => stirrupLegs * math.pi * stirrupBarMm * stirrupBarMm / 4;

  /// What the concrete carries on its own, kN.
  double get concreteKN => qcuMPa * widthMm * depthMm / 1000;

  /// What the section may carry at all, kN: Eq 4-27's ceiling on the stress.
  double get ceilingKN => qUmaxMPa * widthMm * depthMm / 1000;

  /// What the section carries at a spacing: concrete plus stirrups, held to the
  /// ceiling the code puts on the stress.
  double capacityKN(double spacingMm) {
    if (spacingMm <= 0) return ceilingKN;
    final steel = asvMm2 * fyds * depthMm / spacingMm / 1000;
    return math.min(ceilingKN, concreteKN + steel);
  }

  /// The spacing that carries a shear: the engine's own relation, solved the
  /// other way. Null when the concrete alone cannot and no spacing would help.
  double? spacingFor(double shearKN) {
    if (shearKN > ceilingKN) return null;
    final steel = shearKN - concreteKN;
    if (steel <= 0) return null;
    return asvMm2 * fyds * depthMm / (steel * 1000);
  }
}
