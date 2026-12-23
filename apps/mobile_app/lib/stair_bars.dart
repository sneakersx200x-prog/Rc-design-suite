// The stair's bar calls, in one place.
//
// The engine gives areas per metre and one spacing: the main bars' own, already
// capped at 200 and rounded up to 25. Everything else on the sheet - the
// distribution bars, the top mesh, the bars over the supports - is an area, and
// an area becomes a bar call only when a diameter and a spacing are chosen. That
// choice is made here once, so the drawing and any report that comes later print
// the same call instead of each choosing its own.
//
// Each call carries the area it came from, so a reader can check the number on
// the sheet against the design rather than trusting the drawing.

import 'stair_engine.dart';

/// One bar call: what it is, the bar, the spacing, and the area it came from.
class StairBarCall {
  const StairBarCall({
    required this.what,
    required this.diaMm,
    required this.spacingMm,
    required this.fromAreaMm2,
  });

  final String what;
  final double diaMm;
  final double spacingMm;

  /// The design's area per metre this call has to carry, mm2/m.
  final double fromAreaMm2;

  String get call => 'phi ${diaMm.toStringAsFixed(0)} @ '
      '${spacingMm.toStringAsFixed(0)} c/c';

  /// The area this call actually puts in the section, mm2/m: one bar's area
  /// over its spacing. It is computed from the bar and the spacing, never
  /// copied from the required area - a bracket beside a bar call is read as
  /// what the call provides, and the required area can be larger than what the
  /// call provides.
  double get providedMm2 => 1000 * _barArea(diaMm) / spacingMm;

  /// True when the call carries at least the area it was made for.
  bool get satisfiesDesign => providedMm2 + 1e-9 >= fromAreaMm2;

  String get withArea => '$call  (${providedMm2.toStringAsFixed(0)} mm2/m '
      'provided, ${fromAreaMm2.toStringAsFixed(0)} required)';
}

/// The area one bar of [dia] has, mm2.
double _barArea(double dia) => 3.141592653589793 * dia * dia / 4;

/// A spacing for [areaMm2] using bars of [dia]: the area needs one bar per
/// `1000 * Abar / area` mm, placed on the 25 mm grid a bar is actually set out
/// on - rounded DOWN, never up. Rounding up widens the spacing and puts less
/// steel in the section than the design asked for: phi 8 for 452 mm2/m is
/// 111 mm, and rounding that to 125 provides 402, eleven per cent short. The
/// spacing is capped at [capMm] and floored at 50 mm, the tightest a bar can be
/// set by hand.
double spacingFor(double areaMm2, double dia, {required double capMm}) {
  if (areaMm2 <= 0) return capMm;
  final raw = 1000 * _barArea(dia) / areaMm2;
  final rounded = (raw / 25).floor() * 25.0;
  final capped = rounded > capMm ? capMm : rounded;
  return capped < 50 ? 50 : capped;
}

/// The stair's calls, from the engine's own numbers.
class StairBars {
  const StairBars._();

  /// The main bars: the engine already chose this spacing for the diameter the
  /// input holds, so the call is the engine's, not this file's.
  static StairBarCall main(StairInput input, StairResult design) => StairBarCall(
    what: 'MAIN',
    diaMm: input.barMm,
    spacingMm: design.spacingMm,
    fromAreaMm2: design.asProvided,
  );

  /// The distribution bars: the engine's area, carried on a bar one size down
  /// from the main steel (8 mm when the main steel is 10 or more), at no more
  /// than 300 mm - the width a distribution bar has to hold.
  static StairBarCall distribution(StairInput input, StairResult design) {
    final dia = input.barMm > 10 ? 8.0 : input.barMm;
    return StairBarCall(
      what: 'DIST',
      diaMm: dia,
      spacingMm: spacingFor(design.distribution, dia, capMm: 300),
      fromAreaMm2: design.distribution,
    );
  }

  /// The top mesh, when the waist is deep enough for the engine to ask for one.
  static StairBarCall? topMesh(StairInput input, StairResult design) {
    if (design.topMesh <= 0) return null;
    return StairBarCall(
      what: 'TOP MESH',
      diaMm: 8,
      spacingMm: spacingFor(design.topMesh, 8, capMm: 300),
      fromAreaMm2: design.topMesh,
    );
  }

  /// The extra bottom steel the engine asks for over the supports.
  static StairBarCall? overSupports(StairInput input, StairResult design) {
    if (design.bottomAtSupports <= 0) return null;
    return StairBarCall(
      what: 'BOTTOM OVER SUPPORTS',
      diaMm: input.barMm,
      spacingMm: spacingFor(design.bottomAtSupports, input.barMm, capMm: 200),
      fromAreaMm2: design.bottomAtSupports,
    );
  }
}
