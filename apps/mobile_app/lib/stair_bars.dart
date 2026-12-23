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

  /// The design's area per metre this call provides for, mm2/m.
  final double fromAreaMm2;

  String get call => 'phi ${diaMm.toStringAsFixed(0)} @ '
      '${spacingMm.toStringAsFixed(0)} c/c';

  String get withArea => '$call  (${fromAreaMm2.toStringAsFixed(0)} mm2/m)';
}

/// The area one bar of [dia] has, mm2.
double _barArea(double dia) => 3.141592653589793 * dia * dia / 4;

/// A spacing for [areaMm2] using bars of [dia]: the area needs one bar per
/// `1000 * Abar / area` mm, rounded up to 25 mm (a bar is placed on a 25 mm
/// grid, not at 183.4 mm) and capped at [capMm].
double spacingFor(double areaMm2, double dia, {required double capMm}) {
  if (areaMm2 <= 0) return capMm;
  final raw = 1000 * _barArea(dia) / areaMm2;
  final rounded = (raw / 25).ceil() * 25.0;
  return rounded > capMm ? capMm : rounded;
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
