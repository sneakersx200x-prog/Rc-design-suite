/// A cantilevered ribbed (hollow-block) slab.
///
/// The code is silent on this one. 6-2-2-1, 6-2-2-2, 6-2-2-3 and 6-2-2-4
/// (pp.6-14, 6-15) say nothing about a cantilever, and the slab moment
/// coefficients of 6-2-1-2-2 (Eqs [6-2] to [6-5], pp.6-5 and 6-6) are written
/// for slabs on two supports. So the moment below is the statics of a
/// cantilever, not a code coefficient, and the screen says so.
///
/// What the code does still ask of a cantilevered ribbed slab is the solid part
/// at its support (6-2-2-4 p.6-15: the parts at the supports are solid, and the
/// blocks may not run over a support) and the dimensional limits of 6-2-2-1
/// p.6-14, which the caller checks through [RibbedDimensions.failures].
///
/// Two things this file refuses to invent:
///   * the depth. 6-2-1-2-1 p.6-4 prints t_min = L/30, L/35, L/40 for a slab on
///     two supports, which is not a cantilever; the depth is an input.
///   * the transverse rib of 6-2-2-2 p.6-14. The clause speaks of "the spans"
///     and does not exclude a cantilever, so the caller applies it to the
///     cantilever's length and prints which span the count was taken on. That
///     is a reading, and it is reported as one.
library;

import 'ribbed_slab.dart';

/// The least bearing 6-2-2-4 p.6-15 allows a ribbed slab to sit on, in mm.
const double kRibbedCantileverBearingMm = 200;

/// One cantilevered ribbed panel, designed at its support.
class RibbedCantileverDesign {
  const RibbedCantileverDesign({
    required this.spanM,
    required this.momentKNmPerM,
    required this.shearKNPerM,
    required this.topSteel,
    required this.notes,
    this.refusal,
  });

  final double spanM;

  /// w·L^2/2, the statics of a cantilever. No code coefficient prints it.
  final double momentKNmPerM;

  /// w·L, the shear at the support.
  final double shearKNPerM;

  /// The steel at the support, in the TOP face of the rib.
  final RibSteel? topSteel;

  /// What the sheet must say, in the order it matters.
  final List<String> notes;

  /// Why the panel is not designed, or null.
  final String? refusal;

  bool get refused => refusal != null;
}

/// Design a cantilevered ribbed panel.
///
/// Returns null when the span or a material is missing: a cantilever with no
/// length has no moment, and a zero would print as a design.
RibbedCantileverDesign? ribbedCantileverDesign({
  required double spanM,
  required double wuKnm2,
  required double ribSpacingM,
  required double ribWidthMm,
  required double depthMm,
  required double coverMm,
  required double stirrupMm,
  required double barMm,
  required double fcu,
  required double fy,
  double? bearingMm,
  double? solidPartWidthMm,
  bool transverseRibCounted = true,
}) {
  if (spanM <= 0 || wuKnm2 <= 0 || ribSpacingM <= 0 || ribWidthMm <= 0) {
    return null;
  }
  if (depthMm <= 0 || barMm <= 0 || fcu <= 0 || fy <= 0) return null;

  final moment = wuKnm2 * spanM * spanM / 2;
  final shear = wuKnm2 * spanM;
  final steel = ribSteelFor(
    momentKNmPerM: moment,
    ribSpacingM: ribSpacingM,
    ribWidthMm: ribWidthMm,
    depthMm: depthMm,
    coverMm: coverMm,
    stirrupMm: stirrupMm,
    barMm: barMm,
    fcu: fcu,
    fy: fy,
  );

  final notes = <String>[
    'The cantilever\'s main steel is in the TOP face of the rib.',
    'Cantilever moment w·L²/2 is the statics of a cantilever: 6-2-2 '
        '(pp.6-14, 6-15) is silent and the slab coefficients of 6-2-1-2-2 '
        '(pp.6-5, 6-6) are written for a slab on two supports.',
    'The depth is an input: the code prints no depth limit for a cantilevered '
        'ribbed slab (6-2-1-2-1 p.6-4 covers a slab on two supports).',
    if (transverseRibCounted)
      'The transverse rib of 6-2-2-2 p.6-14 is counted on the cantilever span '
          '${spanM.toStringAsFixed(2)} m. The clause says "the spans" and does '
          'not exclude a cantilever; that is a reading, not a printed rule.',
  ];

  String? refusal;
  if (bearingMm != null && bearingMm < kRibbedCantileverBearingMm) {
    refusal =
        'The bearing is ${bearingMm.toStringAsFixed(0)} mm. 6-2-2-4 '
        'p.6-15 asks for at least '
        '${kRibbedCantileverBearingMm.toStringAsFixed(0)} mm, so the '
        'cantilever is not designed on this one.';
  } else if (solidPartWidthMm == null) {
    refusal =
        'The solid part at the support is not entered. 6-2-2-4 p.6-15 '
        'requires it at every support, and a cantilever has no other support '
        'to fall back on.';
  } else if (solidPartWidthMm <= 0) {
    refusal =
        'The solid part at the support is '
        '${solidPartWidthMm.toStringAsFixed(0)} mm, which is not a width.';
  } else if (steel == null || steel.overStressed) {
    refusal =
        'The rib cannot carry the cantilever moment at this depth: the '
        'concrete is exhausted before the steel yields.';
  }

  return RibbedCantileverDesign(
    spanM: spanM,
    momentKNmPerM: moment,
    shearKNPerM: shear,
    topSteel: steel,
    notes: notes,
    refusal: refusal,
  );
}
