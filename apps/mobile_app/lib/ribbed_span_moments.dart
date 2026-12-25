/// The span moment coefficients of 6-2-1-2-2 (pp.6-5 and 6-6), for a
/// continuous slab or a continuous rib strip.
///
/// This file is the second source of the same four coefficients the app already
/// carries in `SlabMomentCase`, and that is deliberate: the four are compared
/// here, case by case, against `slabMomentFactorFor`, and any difference is a
/// refusal rather than a choice between two numbers. The five cases below that
/// `SlabMomentCase` does not have are new, and they are the ones a multi-span
/// rib needs.
///
/// The coefficients are printed, not derived:
///   * +wL²/8  Eq [6-4-a] p.6-5, a single span.
///   * -wL²/16 Eq [6-2]   p.6-5, the end support of a slab on a masonry wall.
///   * -wL²/24 Eq [6-3]   p.6-5, the end of a slab partly fixed on a beam.
///   * +wL²/16 clause 3   p.6-5, the least positive moment of a continuous slab.
///   * +wL²/10 Eq [6-4-b] p.6-6 and -wL²/8 Eq [6-4-c] p.6-6, two equal spans.
///   * ±wL²/K  Eq [6-4-d] p.6-6 with K from Fig (6-2) p.6-6, more than two
///     equal spans: -24 at the end support, +10 in the end span, -10 at the
///     first interior support, +12 in an interior span, -12 at an interior
///     support.
///
/// The lecture's slide 16 puts wL²/10 on the interior support of a two-span
/// slab; the code prints -wL²/8 there (Eq [6-4-c]) and that is what this file
/// carries.
library;

import 'ribbed_slab.dart' show SlabMomentCase, slabMomentFactorFor;

/// One coefficient, its sign, and where it is printed.
class SpanMomentFactor {
  const SpanMomentFactor({
    required this.factor,
    required this.isHogging,
    required this.clause,
  });

  /// The signed coefficient: M = w·l²·factor.
  final double factor;
  final bool isHogging;

  /// The equation or figure and the printed page.
  final String clause;
}

/// Every span moment case the code prints a coefficient for.
enum RibbedSpanMomentCase {
  /// +wL²/8, Eq [6-4-a] p.6-5.
  singleSpan,

  /// -wL²/16, Eq [6-2] p.6-5: end support on a masonry or stone wall.
  endSupportOnWallHogging,

  /// -wL²/24, Eq [6-3] p.6-5: end of a slab partly fixed on a beam.
  partlyFixedEndHogging,

  /// +wL²/16, clause 3 p.6-5: the least positive moment of a continuous slab.
  continuousSaggingMinimum,

  /// +wL²/10, Eq [6-4-b] p.6-6: the span of a two-span slab.
  twoSpanSagging,

  /// -wL²/8, Eq [6-4-c] p.6-6: the middle support of a two-span slab.
  twoSpanSupportHogging,

  /// -wL²/24, Fig (6-2) p.6-6: the end support of a slab of more than two spans.
  multiSpanEndSupportHogging,

  /// +wL²/10, Fig (6-2) p.6-6: the end span.
  multiSpanEndSpanSagging,

  /// -wL²/10, Fig (6-2) p.6-6: the first interior support.
  multiSpanFirstSupportHogging,

  /// +wL²/12, Fig (6-2) p.6-6: an interior span.
  multiSpanInteriorSagging,

  /// -wL²/12, Fig (6-2) p.6-6: an interior support.
  multiSpanInteriorSupportHogging,
}

/// The coefficient of [c]. Every case has one; there is no default and no zero.
SpanMomentFactor ribbedSpanMomentFactor(RibbedSpanMomentCase c) => switch (c) {
  RibbedSpanMomentCase.singleSpan => const SpanMomentFactor(
    factor: 1 / 8,
    isHogging: false,
    clause: 'Eq 6-4-a p.6-5',
  ),
  RibbedSpanMomentCase.endSupportOnWallHogging => const SpanMomentFactor(
    factor: -1 / 16,
    isHogging: true,
    clause: 'Eq 6-2 p.6-5',
  ),
  RibbedSpanMomentCase.partlyFixedEndHogging => const SpanMomentFactor(
    factor: -1 / 24,
    isHogging: true,
    clause: 'Eq 6-3 p.6-5',
  ),
  RibbedSpanMomentCase.continuousSaggingMinimum => const SpanMomentFactor(
    factor: 1 / 16,
    isHogging: false,
    clause: 'clause 3 p.6-5',
  ),
  RibbedSpanMomentCase.twoSpanSagging => const SpanMomentFactor(
    factor: 1 / 10,
    isHogging: false,
    clause: 'Eq 6-4-b p.6-6',
  ),
  RibbedSpanMomentCase.twoSpanSupportHogging => const SpanMomentFactor(
    factor: -1 / 8,
    isHogging: true,
    clause: 'Eq 6-4-c p.6-6',
  ),
  RibbedSpanMomentCase.multiSpanEndSupportHogging => const SpanMomentFactor(
    factor: -1 / 24,
    isHogging: true,
    clause: 'Eq 6-4-d and Fig 6-2 p.6-6, K = 24',
  ),
  RibbedSpanMomentCase.multiSpanEndSpanSagging => const SpanMomentFactor(
    factor: 1 / 10,
    isHogging: false,
    clause: 'Eq 6-4-d and Fig 6-2 p.6-6, K = 10',
  ),
  RibbedSpanMomentCase.multiSpanFirstSupportHogging => const SpanMomentFactor(
    factor: -1 / 10,
    isHogging: true,
    clause: 'Eq 6-4-d and Fig 6-2 p.6-6, K = 10',
  ),
  RibbedSpanMomentCase.multiSpanInteriorSagging => const SpanMomentFactor(
    factor: 1 / 12,
    isHogging: false,
    clause: 'Eq 6-4-d and Fig 6-2 p.6-6, K = 12',
  ),
  RibbedSpanMomentCase.multiSpanInteriorSupportHogging =>
    const SpanMomentFactor(
      factor: -1 / 12,
      isHogging: true,
      clause: 'Eq 6-4-d and Fig 6-2 p.6-6, K = 12',
    ),
};

/// The coefficient M = w·l²·factor, in kN.m per metre for w in kN/m² and l in
/// metres.
double ribbedSpanMoment({
  required RibbedSpanMomentCase momentCase,
  required double wKnm2,
  required double spanM,
}) => wKnm2 * spanM * spanM * ribbedSpanMomentFactor(momentCase).factor;

/// The four cases both files carry, paired by value of the case they mean.
const Map<RibbedSpanMomentCase, SlabMomentCase> kSharedSpanMomentCases = {
  RibbedSpanMomentCase.singleSpan: SlabMomentCase.simplySupported,
  RibbedSpanMomentCase.endSupportOnWallHogging:
      SlabMomentCase.continuousSupportHogging,
  RibbedSpanMomentCase.partlyFixedEndHogging:
      SlabMomentCase.partiallyFixedEndHogging,
  RibbedSpanMomentCase.continuousSaggingMinimum:
      SlabMomentCase.continuousSaggingMinimum,
};

/// Every shared case where the two files print a different number, in one line
/// each. Empty means the two sources agree on all four.
///
/// A difference here is not a choice: the caller refuses and prints the two
/// numbers rather than picking one.
List<String> spanMomentCrossCheck() {
  final out = <String>[];
  for (final entry in kSharedSpanMomentCases.entries) {
    final mine = ribbedSpanMomentFactor(entry.key);
    final theirs = slabMomentFactorFor(entry.value);
    if ((mine.factor - theirs.factor).abs() > 1e-12 ||
        mine.isHogging != theirs.isHogging) {
      out.add(
        '${entry.key.name}: ${mine.factor} from ${mine.clause} vs '
        '${theirs.factor} from ${theirs.clause}',
      );
    }
  }
  return out;
}
