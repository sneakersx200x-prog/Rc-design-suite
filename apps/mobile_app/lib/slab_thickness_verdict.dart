// One place decides whether a slab is thick enough.
//
// Three engines answered it separately - slab_two_way (thickness >=
// thicknessRequired), slab_engine (minThickness.passes(thickness)) and
// layout_engine (tReq <= thickness) - and three renderers printed their own
// words for the answer (CODE-VERIFIED / FAIL in the PDF and the report, a
// colour and a word on the two screens). Same panel, four answers possible,
// and the one that leaves the building is the sheet.
//
// The comparison is one line, and that is exactly why it spread: every caller
// could write it and none of them had to agree with the others. It lives here
// now, and the callers read a verdict rather than a boolean they computed.
//
// Pure Dart: no Flutter, no file.
library;

/// The three answers a thickness question can have. `cannotBeChecked` is not a
/// fourth kind of pass: it means nothing was computed to compare against.
enum SlabThicknessState { meets, fails, cannotBeChecked }

class SlabThicknessVerdict {
  const SlabThicknessVerdict({
    required this.state,
    required this.thicknessMm,
    required this.requiredMm,
    required this.clause,
    required this.reason,
  });

  final SlabThicknessState state;
  final double thicknessMm;

  /// Null when no requirement was computed - never zero, which would read as
  /// "nothing is required".
  final double? requiredMm;

  /// The clause the requirement came from, named so a reader can go and read it.
  final String clause;

  final String reason;

  bool get meets => state == SlabThicknessState.meets;
  bool get fails => state == SlabThicknessState.fails;
  bool get cannotBeChecked => state == SlabThicknessState.cannotBeChecked;

  /// The word a sheet prints. One place, so a sheet cannot say CODE-VERIFIED
  /// about a panel the engine refused.
  String get tag => switch (state) {
    SlabThicknessState.meets => 'CODE-VERIFIED',
    SlabThicknessState.fails => 'FAIL',
    SlabThicknessState.cannotBeChecked => 'REVIEW',
  };
}

/// The verdict for one slab, from the numbers the caller already holds.
SlabThicknessVerdict slabThicknessVerdict({
  required double thicknessMm,
  required double? requiredMm,
  required String clause,
  String reason = '',
}) {
  if (requiredMm == null || requiredMm <= 0) {
    return SlabThicknessVerdict(
      state: SlabThicknessState.cannotBeChecked,
      thicknessMm: thicknessMm,
      requiredMm: null,
      clause: clause,
      reason: reason.isEmpty
          ? 'no required thickness was computed, so there is nothing to '
                'compare against'
          : reason,
    );
  }
  final meets = thicknessMm + 1e-6 >= requiredMm;
  return SlabThicknessVerdict(
    state: meets ? SlabThicknessState.meets : SlabThicknessState.fails,
    thicknessMm: thicknessMm,
    requiredMm: requiredMm,
    clause: clause,
    reason: reason.isEmpty
        ? '${thicknessMm.toStringAsFixed(0)} mm against the '
              '${requiredMm.toStringAsFixed(0)} mm $clause requires'
        : reason,
  );
}
