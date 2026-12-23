// A beam's effective span, cl. 6-3-1-2, p. 6-34.
//
// The span a beam is designed on is not the distance between grid lines. The
// page gives the effective span as the least of a few measures that depend on
// how the beam meets its supports, and the app was designing every beam on the
// centre-to-centre distance, which is the largest of them: every moment, every
// bar and every schedule came out slightly heavier than the code asks.
//
// Pure Dart: no Flutter, no file.
library;

/// How a beam meets its supports, because the clause gives a different list of
/// measures for each.
enum BeamSupport {
  /// Simply supported at both ends.
  simple,

  /// Continuous, cast with its supports.
  continuousCast,

  /// Continuous on masonry supports.
  continuousMasonry,

  /// A cantilever.
  cantilever,
}

/// The effective span in millimetres, as the least of the measures the clause
/// lists for this support condition.
///
/// [centreToCentreMm] is the distance between support centres,
/// [clearMm] the clear distance between the supports' faces, [depthMm] the
/// member's overall depth, and for a cantilever [clearMm] is the clear length
/// from the support face and [centreToCentreMm] the length from the support
/// centre.
double beamEffectiveSpanMm({
  required BeamSupport support,
  required double centreToCentreMm,
  required double clearMm,
  required double depthMm,
}) {
  final byClearPlusDepth = clearMm + depthMm;
  final byOnePointZeroFive = 1.05 * clearMm;
  final candidates = switch (support) {
    BeamSupport.simple => [
      centreToCentreMm,
      byClearPlusDepth,
      byOnePointZeroFive,
    ],
    BeamSupport.continuousCast => [centreToCentreMm, byOnePointZeroFive],
    BeamSupport.continuousMasonry => [centreToCentreMm, byClearPlusDepth],
    BeamSupport.cantilever => [centreToCentreMm, clearMm + depthMm],
  };
  return candidates.reduce((a, b) => a < b ? a : b);
}

/// The difference an effective span makes, for a report that shows the effect
/// rather than claiming it: the two spans, and the bending moment each gives
/// for a uniform load, since moment goes with the square of the span.
class BeamSpanEffect {
  const BeamSpanEffect({
    required this.centreToCentreMm,
    required this.effectiveMm,
    required this.wKnm,
  });

  final double centreToCentreMm;
  final double effectiveMm;
  final double wKnm;

  double get _spanM => centreToCentreMm / 1000;
  double get _effM => effectiveMm / 1000;

  double get momentCentreToCentre => wKnm * _spanM * _spanM / 8;

  double get momentEffective => wKnm * _effM * _effM / 8;

  /// The share the moment falls by, 0 to 1.
  double get momentReduction => momentCentreToCentre == 0
      ? 0
      : 1 - momentEffective / momentCentreToCentre;

  String get line =>
      '${_spanM.toStringAsFixed(3)} m to '
      '${_effM.toStringAsFixed(3)} m: '
      'M ${momentCentreToCentre.toStringAsFixed(1)} to '
      '${momentEffective.toStringAsFixed(1)} kN.m '
      '(${(momentReduction * 100).toStringAsFixed(2)}% less)';
}
