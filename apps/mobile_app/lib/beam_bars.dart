// The bar call of a beam: how many bars of which diameter carry the steel the
// engine sized.
//
// The engine designs an area (As, mm2) and does not choose a bar. A drawing
// that prints "2 phi 16" because the layout looked tidy is a drawing that can
// put 402 mm2 where the design asked for 720. This file is the one place the
// count is worked out, and both the PDF sheet and the DXF read it, so the two
// cannot say different numbers.
//
// The rule is the obvious one: n = ceil(As / A_bar) on the diameter the input
// names, and never fewer than two, because a beam's bar row is a cage and one
// bar is not a cage.

import 'dart:math' as math;

import 'beam_design.dart';

/// One row of a beam's steel: how many bars, of which diameter, and the area
/// they provide.
class BeamBarRow {
  const BeamBarRow({
    required this.count,
    required this.diaMm,
    required this.requiredMm2,
  });

  final int count;
  final double diaMm;

  /// The As the engine asked for, so the drawing can print the requirement
  /// beside the call rather than instead of it.
  final double requiredMm2;

  double get barAreaMm2 => math.pi * diaMm * diaMm / 4;
  double get providedMm2 => count * barAreaMm2;

  /// What the sheet prints: "3 phi 16".
  String get label => '$count phi ${diaMm.toStringAsFixed(0)}';

  /// True when the row cannot be built from bars of this diameter inside the
  /// section, which the drawing has to say rather than draw anyway.
  bool fitsIn(double widthMm, double coverMm, double linkMm) =>
      count * diaMm + (count - 1) * diaMm >= widthMm - 2 * (coverMm + linkMm);
}

/// A beam's two rows.
class BeamBarCall {
  const BeamBarCall({required this.bottom, required this.top});

  final BeamBarRow bottom;
  final BeamBarRow top;

  /// The call the design and the inputs produce.
  factory BeamBarCall.of(BeamDesign d, BeamDesignInputs i) {
    BeamBarRow row(double asMm2, double diaMm) {
      final area = math.pi * diaMm * diaMm / 4;
      final n = asMm2 <= 0 ? 2 : math.max(2, (asMm2 / area).ceil());
      return BeamBarRow(count: n, diaMm: diaMm, requiredMm2: asMm2);
    }

    return BeamBarCall(
      bottom: row(d.asPosMm2, i.bottomBarMm),
      top: row(d.asNegMm2, i.topBarMm),
    );
  }
}
