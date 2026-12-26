// Is this slab's deflection controlled? One place answers it.
//
// The answer used to be the thickness verdict with a different name:
// TwoWayDesign.deflectionOk was `thicknessOk`, so a panel whose thickness
// passed was reported as having its deflection controlled whether or not the
// clause's exemption held and whether or not anything was calculated. The five
// conditions were computed and then dropped on the floor, which is worse than
// not computing them: a screen printed a pass that rested on a check nobody
// had run.
//
// The rule, as cl. 4-3-1-3-2 (p.4-66) prints it:
//
//   - the exemption from calculating deflection holds when the thickness is not
//     less than 100 mm or the value of Eq (4-82), whichever is greater, and the
//     clause's other conditions hold (spans under 6 m, live load up to 5 kN/m2,
//     ordinary uniformly loaded construction, non-structural elements that
//     tolerate deflection);
//   - the span/depth minimum of 6-2-1-3-2, a/35 · a/40 · a/45, holds «بأية
//     حال»: it is not a condition of the exemption and no exemption lifts it;
//   - where the exemption does not hold, the deflection is calculated, and a
//     panel whose deflection has not been calculated is PARTIAL - never a pass,
//     and never a failure either, because nothing has been measured.
//
// Pure Dart: no Flutter, no file.
library;

/// The four answers a deflection question can have.
enum SlabDeflectionState {
  /// The clause's exemption holds and the thickness meets it: the deflection
  /// need not be calculated.
  exempt,

  /// The exemption does not hold and the deflection was calculated, and it is
  /// inside its limit.
  calculated,

  /// The exemption does not hold and the deflection was not calculated. The
  /// panel is PARTIAL and [SlabDeflectionVerdict.reason] names what is missing.
  notCalculated,

  /// A number exists and it is over its limit.
  fails,
}

class SlabDeflectionVerdict {
  const SlabDeflectionVerdict({
    required this.state,
    required this.thicknessMm,
    required this.requiredMm,
    required this.reason,
  });

  final SlabDeflectionState state;
  final double thicknessMm;
  final double requiredMm;

  /// What is true of this panel, in one sentence, naming the condition that did
  /// not hold or the number that is missing.
  final String reason;

  bool get ok =>
      state == SlabDeflectionState.exempt ||
      state == SlabDeflectionState.calculated;

  /// The word a sheet prints. PARTIAL is its own word and not REVIEW: the
  /// element's other checks may all pass, and the reader is told the deflection
  /// was not measured, not that something failed.
  String get tag => switch (state) {
    SlabDeflectionState.exempt || SlabDeflectionState.calculated =>
      'CODE-VERIFIED',
    SlabDeflectionState.notCalculated => 'PARTIAL',
    SlabDeflectionState.fails => 'FAIL',
  };

  String get line => '$tag | $reason';
}

/// The verdict for one slab.
///
/// [requiredMm] is the thickness the panel's own route requires - Eq 4-82 with
/// the 100 mm of its sentence, or the span/depth floor, whichever governs - and
/// [requiredBasis] says which of them set it, with the clause. [exemptionApplies]
/// is whether every condition of the exemption holds; when it does not,
/// [exemptionReason] names the one that did not.
SlabDeflectionVerdict slabDeflectionVerdict({
  required double thicknessMm,
  required double requiredMm,
  required String requiredBasis,
  required bool exemptionApplies,
  required String exemptionReason,
  double? deflectionMm,
  double? limitMm,
}) {
  // The span/depth floor holds in any case, so a panel under its required
  // thickness cannot be exempt whatever its conditions say: the exemption is a
  // permission to skip a calculation, not a licence to go under the minimum.
  final thickEnough = requiredMm > 0 && thicknessMm + 1e-6 >= requiredMm;

  if (exemptionApplies && thickEnough) {
    return SlabDeflectionVerdict(
      state: SlabDeflectionState.exempt,
      thicknessMm: thicknessMm,
      requiredMm: requiredMm,
      reason:
          'deflection not calculated, and not needed: the exemption of '
          'cl. 4-3-1-3-2 (p.4-66) holds, and ${thicknessMm.toStringAsFixed(0)} '
          'mm is not less than the ${requiredMm.toStringAsFixed(0)} mm it asks '
          '($requiredBasis); the span/depth minimum of cl. 6-2-1-3-2 (p.6-7) '
          'holds under it بأية حال',
    );
  }

  // Not exempt. Either the deflection is calculated and speaks for itself, or
  // the panel is PARTIAL and the line says what stopped it.
  final why = !exemptionApplies
      ? 'the exemption does not hold: $exemptionReason'
      : 'the thickness ${thicknessMm.toStringAsFixed(0)} mm is under the '
            '${requiredMm.toStringAsFixed(0)} mm required ($requiredBasis), so '
            'the exemption cannot stand';

  if (deflectionMm == null || limitMm == null) {
    return SlabDeflectionVerdict(
      state: SlabDeflectionState.notCalculated,
      thicknessMm: thicknessMm,
      requiredMm: requiredMm,
      reason:
          'deflection not calculated, so it is not controlled: $why. '
          'slab_deflection.dart holds the calculation (Eq 4-70 effective '
          'inertia, Eq [4-73] creep, Eqs [4-74]-[4-79] limits) and it has not '
          'been run on this panel',
    );
  }

  final passes = deflectionMm <= limitMm + 1e-9;
  return SlabDeflectionVerdict(
    state: passes ? SlabDeflectionState.calculated : SlabDeflectionState.fails,
    thicknessMm: thicknessMm,
    requiredMm: requiredMm,
    reason:
        'deflection calculated: ${deflectionMm.toStringAsFixed(1)} mm against '
        'a limit of ${limitMm.toStringAsFixed(1)} mm, because $why',
  );
}
