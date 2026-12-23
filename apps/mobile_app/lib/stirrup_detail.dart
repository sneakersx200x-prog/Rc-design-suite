// The column tie, as a detail: its shape, its net dimensions, its cover, its
// hook and its cut length, worked out once and read by both the drawing and the
// quantities.
//
// One object, one set of numbers. The engine quantifies this object and the
// screen draws this object, so the drawing cannot print a dimension the design
// did not compute, and the schedule cannot print a length the tie does not have.
//
// Where each number comes from:
//   - The hook: a closed tie with a 135 degree bend and a 10 dia straight
//     return, ECP 203-2025, fig. 4-24, page 4-54. His workbook keeps a 75 mm
//     floor on that return as well; it does not bind at the dia 8 tie these
//     columns use (10 x 8 = 80), and it is carried so this cut length is the
//     number his own cell holds and not a different one.
//   - The cover: his cover cell for this member (25 mm on this model), which
//     the screen checks against Table 2-28 for the fire rating.
//   - The net width and depth: the section less two covers, measured to the
//     OUTSIDE face of the tie. That is a detailing convention (اصل تفصيل), not
//     a code clause, and it is the convention his cut-length cell uses: the
//     centreline would be 4 dia shorter. Measured outside, a cut length is long
//     rather than short, which is the safe direction for a bar that has to
//     close and be hooked.
//   - The count and the two spacings: the column engine's, from the code's
//     spacing limits, not re-derived here.

import 'dart:math' as math;

import 'bar_schedule.dart' show barKgPerM;

/// The three tie shapes the detail can draw. A section that is as wide as it is
/// deep is a square tie; otherwise a rectangle. The column engine designs
/// rectangular sections only, so [circle] is reached by a circular section if
/// one is ever designed, and the painter draws it without a second code path.
enum TieShape { square, rectangle, circle }

extension TieShapeText on TieShape {
  String get label => switch (this) {
        TieShape.square => 'square',
        TieShape.rectangle => 'rectangle',
        TieShape.circle => 'circular',
      };
}

/// The closed tie's bend and return, drawn and measured from one place.
///
/// [bendRadiusMm] is the centreline radius of the bend, and it is taken from the
/// bar the hook wraps: half that bar plus half the tie. A bend smaller than the
/// bar it turns around cannot be made, and a hook drawn off the bar would be a
/// picture of something that does not exist, so the two are tied together here
/// rather than chosen independently by the painter.
class TieHook {
  const TieHook({
    required this.angleDeg,
    required this.returnMm,
    required this.bendRadiusMm,
    required this.barDiaMm,
  });

  factory TieHook.onBar({required double tieDiaMm, required double barDiaMm}) =>
      TieHook(
        angleDeg: tieHookAngleDeg,
        returnMm: tieHookReturnMm(tieDiaMm),
        bendRadiusMm: barDiaMm / 2 + tieDiaMm / 2,
        barDiaMm: barDiaMm,
      );

  final double angleDeg;
  final double returnMm;
  final double bendRadiusMm;
  final double barDiaMm;

  /// The bend clears the bar it turns around, so the drawn hook is wrapped on
  /// the bar and not standing in the air beside it.
  bool get wrapsTheBar => bendRadiusMm + 1e-9 >= barDiaMm / 2;
}

/// ECP 203-2025, fig. 4-24, page 4-54: the closed tie's hook.
const double tieHookAngleDeg = 135;

/// 10 dia, with his workbook's 75 mm floor. At the dia 8 tie the columns use
/// the return is 80 mm, so the floor does not bind.
double tieHookReturnMm(double tieDiaMm) => math.max(10 * tieDiaMm, 75);

/// His workbook's allowance for the inner ties that tie an intermediate
/// longitudinal bar: each one counts as 0.6 of the outer tie's weight. It is a
/// weight allowance, not a length, and the schedule says so where it prints it.
const double innerTieWeightFactor = 0.6;

class StirrupDetail {
  const StirrupDetail({
    required this.shape,
    required this.bMm,
    required this.hMm,
    required this.coverMm,
    required this.diaMm,
    required this.barDiaMm,
    required this.spacingMidMm,
    required this.spacingEndMm,
    required this.count,
    required this.widthNetMm,
    required this.depthNetMm,
    required this.perimeterMm,
    required this.hook,
    required this.cutLengthMm,
    required this.outerKg,
    required this.innerTieCount,
    required this.innerKg,
    this.confineLengthMm = 0,
    this.storeyHeightMm = 0,
    this.storeys = 0,
    this.endZoneTies = 0,
    this.midZoneTies = 0,
  });

  /// A rectangular or square tie on a section [bMm] by [hMm].
  factory StirrupDetail.of({
    required double bMm,
    required double hMm,
    required double coverMm,
    required double diaMm,
    required double barDiaMm,
    required double spacingMidMm,
    required double spacingEndMm,
    required int count,
    required int innerTieCount,
  }) =>
      StirrupDetail._build(
        shape: bMm == hMm ? TieShape.square : TieShape.rectangle,
        bMm: bMm,
        hMm: hMm,
        coverMm: coverMm,
        diaMm: diaMm,
        barDiaMm: barDiaMm,
        spacingMidMm: spacingMidMm,
        spacingEndMm: spacingEndMm,
        count: count,
        innerTieCount: innerTieCount,
      );

  /// A circular tie on a section of diameter [diameterMm]. Same convention as
  /// the rectangular one: the circumference is measured on the outside face,
  /// and the two hook returns are added.
  factory StirrupDetail.circular({
    required double diameterMm,
    required double coverMm,
    required double diaMm,
    required double barDiaMm,
    required double spacingMidMm,
    required double spacingEndMm,
    required int count,
    required int innerTieCount,
  }) =>
      StirrupDetail._build(
        shape: TieShape.circle,
        bMm: diameterMm,
        hMm: diameterMm,
        coverMm: coverMm,
        diaMm: diaMm,
        barDiaMm: barDiaMm,
        spacingMidMm: spacingMidMm,
        spacingEndMm: spacingEndMm,
        count: count,
        innerTieCount: innerTieCount,
      );

  /// A column's tie: the count is not passed in, it is what the zones give -
  /// so many at each end of a storey, so many in the middle, over this many
  /// storeys, plus the closing tie.
  factory StirrupDetail.forColumn({
    required double bMm,
    required double hMm,
    required double coverMm,
    required double diaMm,
    required double barDiaMm,
    required double spacingMidMm,
    required double spacingEndMm,
    required double confineLengthMm,
    required double storeyHeightMm,
    required int storeys,
    required int innerTieCount,
  }) {
    final endZone = (confineLengthMm / spacingEndMm).ceil();
    final middle = math.max(
        0,
        ((storeyHeightMm - 2 * confineLengthMm) / spacingMidMm).ceil());
    final count = storeys * (2 * endZone + middle) + 1;
    return StirrupDetail._build(
      shape: bMm == hMm ? TieShape.square : TieShape.rectangle,
      bMm: bMm,
      hMm: hMm,
      coverMm: coverMm,
      diaMm: diaMm,
      barDiaMm: barDiaMm,
      spacingMidMm: spacingMidMm,
      spacingEndMm: spacingEndMm,
      count: count,
      innerTieCount: innerTieCount,
      confineLengthMm: confineLengthMm,
      storeyHeightMm: storeyHeightMm,
      storeys: storeys,
      endZoneTies: endZone,
      midZoneTies: middle,
    );
  }

  factory StirrupDetail._build({
    required TieShape shape,
    required double bMm,
    required double hMm,
    required double coverMm,
    required double diaMm,
    required double barDiaMm,
    required double spacingMidMm,
    required double spacingEndMm,
    required int count,
    required int innerTieCount,
    double confineLengthMm = 0,
    double storeyHeightMm = 0,
    int storeys = 0,
    int endZoneTies = 0,
    int midZoneTies = 0,
  }) {
    final widthNet = bMm - 2 * coverMm;
    final depthNet = hMm - 2 * coverMm;
    final hook = TieHook.onBar(tieDiaMm: diaMm, barDiaMm: barDiaMm);
    final perimeter = shape == TieShape.circle
        ? math.pi * widthNet
        : 2 * (widthNet + depthNet);
    final cut = perimeter + 2 * hook.returnMm;
    final outer = count * (cut / 1000) * barKgPerM(diaMm);
    return StirrupDetail(
      shape: shape,
      bMm: bMm,
      hMm: hMm,
      coverMm: coverMm,
      diaMm: diaMm,
      barDiaMm: barDiaMm,
      spacingMidMm: spacingMidMm,
      spacingEndMm: spacingEndMm,
      count: count,
      widthNetMm: widthNet,
      depthNetMm: depthNet,
      perimeterMm: perimeter,
      hook: hook,
      cutLengthMm: cut,
      outerKg: outer,
      innerTieCount: innerTieCount,
      innerKg: outer * innerTieWeightFactor * innerTieCount,
      confineLengthMm: confineLengthMm,
      storeyHeightMm: storeyHeightMm,
      storeys: storeys,
      endZoneTies: endZoneTies,
      midZoneTies: midZoneTies,
    );
  }

  final TieShape shape;

  /// The section, as designed.
  final double bMm, hMm;

  /// The cover to the outside face of the tie, and the two bar sizes.
  final double coverMm, diaMm, barDiaMm;

  /// The engine's spacings: the middle of the storey, and the confinement zone
  /// at each end.
  final double spacingMidMm, spacingEndMm;

  /// How many of these ties the group takes.
  final int count;

  /// The tie's outside dimensions: the section less two covers.
  final double widthNetMm, depthNetMm;

  /// The run of bar around the section, before the hooks.
  final double perimeterMm;

  final TieHook hook;

  /// One tie, end to end, including both hooks.
  final double cutLengthMm;

  /// The closed ties alone, kg.
  final double outerKg;

  /// The inner ties that tie an intermediate bar, and their weight allowance.
  final int innerTieCount;
  final double innerKg;

  double get cutLengthM => cutLengthMm / 1000;

  /// Everything the group takes: the closed ties plus the inner-tie allowance.
  double get totalKg => outerKg + innerKg;

  /// The tie runs at one spacing in the middle of the storey and closer at each
  /// end; where the two are equal the detail says one number, not two.
  bool get oneSpacing => spacingMidMm == spacingEndMm;

  // ---- where the ties sit down a storey -----------------------------------
  // A column's ties are closer over the confinement length at each end of a
  // storey than they are in the middle. The lap zone is the bottom one: that is
  // where the longitudinal bars are spliced, and the code's confinement length
  // covers it. The counts below are the engine's own, so the elevation's zones
  // and the schedule's count are the same arithmetic.

  /// The length tied at each end of a storey.
  final double confineLengthMm;

  /// One storey's clear height, and how many storeys this group covers.
  final double storeyHeightMm;
  final int storeys;

  /// Ties in one end zone, and in the middle of one storey.
  final int endZoneTies;
  final int midZoneTies;

  int get tiesPerStorey => 2 * endZoneTies + midZoneTies;

  /// The count the zones add up to: every storey, plus the closing tie.
  int get countFromZones => storeys * tiesPerStorey + 1;

  bool get hasZones => storeys > 0 && storeyHeightMm > 0;
}
