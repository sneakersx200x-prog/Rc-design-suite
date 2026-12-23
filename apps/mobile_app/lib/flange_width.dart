// The effective flange width of a T or L beam, as his workbook builds it.
//
// ECP 203 cl 6-3-1-8, p 6-42, printed 6-38, heading «العرض الفعال لشفة
// القطاعات على شكل حرف T أو L», Eqs 6-27-a and 6-27-b, read at 600 dpi with the
// digits in one frame.
//
// The clause was cited here as 6-1-3-8, which is a transposition: the number
// came from a note in his workbook (Inputs!L323) that itself reads the 2025
// print as 6-1-3-8. The page says 6-3-1-8, and the three other files that carry
// it were right.
//
// b_e = MIN(b + L2/5, b + 16 ts, b + s/2), with L2 chosen by how the span ends:
// 0.70 L both ends continuous, 0.80 L one end continuous, L simply supported.
// The slab thickness ts is checked against 80 mm and is never dropped: a flange
// thinner than that is not a flange this rule will lean on.
//
// Nothing here is a table. Every term is computed from the three inputs, and the
// term that governs is named, so a sheet can print which one decided b_e.

import 'dart:math' as math;

/// How the span ends, which picks the L2 factor.
enum FlangeEnds {
  /// 0.70 L
  bothContinuous,

  /// 0.80 L
  oneContinuous,

  /// L
  simplySupported,
}

/// The clause this rule comes from, printed on any sheet that uses it.
const String flangeClause =
    'ECP 203 cl 6-3-1-8, p 6-42 (printed 6-38), Eqs 6-27-a and 6-27-b';

/// What the flange width rule produced, and which term governed it.
class FlangeWidth {
  const FlangeWidth({
    required this.beMm,
    required this.l2Mm,
    required this.spanTermMm,
    required this.slabTermMm,
    required this.spacingTermMm,
    required this.governing,
    required this.tsOk,
    this.review,
  });

  /// b_e, the effective flange width.
  final double beMm;

  /// L2, after the three-case selector.
  final double l2Mm;

  final double spanTermMm;
  final double slabTermMm;
  final double spacingTermMm;

  /// Which of the three terms is the smallest: 'L2/5', '16 ts' or 's/2'.
  final String governing;

  /// ts >= 80 mm, checked rather than assumed.
  final bool tsOk;

  /// Set when the rule cannot be applied at all, in words that name the input.
  final String? review;
}

/// The three-case selector for L2, on its own so a test can hold each case.
double l2For(double spanMm, FlangeEnds ends) =>
    spanMm *
    switch (ends) {
      FlangeEnds.bothContinuous => 0.70,
      FlangeEnds.oneContinuous => 0.80,
      FlangeEnds.simplySupported => 1.0,
    };

/// The effective flange width. A missing or non-positive input comes back as a
/// review naming it; nothing is filled in.
FlangeWidth flangeWidthBe({
  required double webWidthMm,
  required double spanMm,
  required double slabThicknessMm,
  required double spacingMm,
  required FlangeEnds ends,
}) {
  if (webWidthMm <= 0) {
    return FlangeWidth(
      beMm: 0,
      l2Mm: 0,
      spanTermMm: 0,
      slabTermMm: 0,
      spacingTermMm: 0,
      governing: '-',
      tsOk: false,
      review: 'REVIEW: web width b not held',
    );
  }
  if (spanMm <= 0) {
    return FlangeWidth(
      beMm: 0,
      l2Mm: 0,
      spanTermMm: 0,
      slabTermMm: 0,
      spacingTermMm: 0,
      governing: '-',
      tsOk: false,
      review: 'REVIEW: span not held',
    );
  }
  if (slabThicknessMm <= 0) {
    return FlangeWidth(
      beMm: 0,
      l2Mm: 0,
      spanTermMm: 0,
      slabTermMm: 0,
      spacingTermMm: 0,
      governing: '-',
      tsOk: false,
      review: 'REVIEW: slab thickness ts not held',
    );
  }
  if (spacingMm <= 0) {
    return FlangeWidth(
      beMm: 0,
      l2Mm: 0,
      spanTermMm: 0,
      slabTermMm: 0,
      spacingTermMm: 0,
      governing: '-',
      tsOk: false,
      review: 'REVIEW: spacing input not held',
    );
  }

  final l2 = l2For(spanMm, ends);
  final spanTerm = webWidthMm + l2 / 5;
  final slabTerm = webWidthMm + 16 * slabThicknessMm;
  final spacingTerm = webWidthMm + spacingMm / 2;
  final be = math.min(spanTerm, math.min(slabTerm, spacingTerm));
  final governing = be == spanTerm
      ? 'L2/5'
      : (be == slabTerm ? '16 ts' : 's/2');

  return FlangeWidth(
    beMm: be,
    l2Mm: l2,
    spanTermMm: spanTerm,
    slabTermMm: slabTerm,
    spacingTermMm: spacingTerm,
    governing: governing,
    tsOk: slabThicknessMm >= 80,
    review: slabThicknessMm >= 80
        ? null
        : 'REVIEW: ts ${slabThicknessMm.toStringAsFixed(0)} mm is under 80 mm',
  );
}
