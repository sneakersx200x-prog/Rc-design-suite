// Redistribution of support moments in a continuous member, ECP 203-2025.
//
// The rule, as the reference workbook applies it on «تحليل Calc» rows 48 and
// 14697 (line X1: three 5.0 m spans, w_D 35.6052667 + w_L 5.3333333 kN/m):
//
//   * an interior support moment is reduced by the fraction;
//   * an end support moment is not touched, because the code leaves it alone;
//   * what a support gives up is added to the two spans beside it, half each,
//     so the sum of the moments over the member does not move.
//
// Read off that row: 104.5687222 at each interior support falls to 94.11185,
// a drop of 10.4568722; the middle span's 42.644375 rises by 10.4568722 to
// 53.1012472 and each end span's 84.5655794 rises by half of it, 5.2284361, to
// 89.7940155. Those are the acceptance numbers for this function.
//
// The fraction is the sheet's ten percent. The code allows up to 20 % where its
// quality requirements are met (p.4-7), and this app does not compute the
// section's own ceiling: the ten percent is a conservative choice inside that
// twenty, taken because the sheet takes it and because the clause's conditions
// have not been read at their heading (`beam_guide.dart` says so in the guide).
//
// `permittedFraction` is the seam where such a ceiling would arrive. No caller
// passes anything but its default today, so it can only lower the fraction and
// never does: `cappedBySection` is false on every run the app makes. It is kept
// because the alternative - a comment promising a cap nothing computes - is the
// thing this note is replacing.

/// One member's moments after redistribution.
class RedistributedMoments {
  const RedistributedMoments({
    required this.supportMoments,
    required this.spanMoments,
    required this.appliedFraction,
    required this.cappedBySection,
    required this.note,
  });

  /// Hogging moments at the supports, first to last. End supports unchanged.
  final List<double> supportMoments;

  /// Sagging moments in the spans, left to right.
  final List<double> spanMoments;

  /// The fraction actually applied to the interior supports.
  final double appliedFraction;

  /// True when the section's ratio, not the default, set [appliedFraction].
  final bool cappedBySection;

  /// One line saying what was applied and why, for the row to print.
  final String note;

  @override
  String toString() =>
      'redistribution ${(appliedFraction * 100).toStringAsFixed(2)} %'
      '${cappedBySection ? ' (capped by the section)' : ''}';
}

/// Redistribute [supportMoments] into [spanMoments].
///
/// [supportMoments] has one more entry than [spanMoments]: n spans, n+1
/// supports, both in kN.m and both taken as positive magnitudes. Returns null
/// when the two lists do not describe one member, so a caller cannot pair the
/// wrong span with the wrong support.
RedistributedMoments? redistributeMoments({
  required List<double> supportMoments,
  required List<double> spanMoments,
  double requestedFraction = 0.10,
  double permittedFraction = 0.10,
}) {
  if (spanMoments.isEmpty) return null;
  if (supportMoments.length != spanMoments.length + 1) return null;
  if (requestedFraction < 0 || permittedFraction < 0) return null;

  // The default is the sheet's, and the code's ceiling can only lower it.
  final cap = permittedFraction < requestedFraction
      ? permittedFraction
      : requestedFraction;
  final capped = permittedFraction < requestedFraction;

  final supports = List<double>.from(supportMoments);
  final spans = List<double>.from(spanMoments);

  for (var i = 1; i < supports.length - 1; i++) {
    final drop = supports[i] * cap;
    supports[i] = supports[i] - drop;
    // Half the drop to the span on each side, so the two spans and the support
    // between them keep their sum.
    spans[i - 1] = spans[i - 1] + drop / 2;
    spans[i] = spans[i] + drop / 2;
  }

  final pct = (cap * 100).toStringAsFixed(2);
  final note = capped
      ? 'redistribution $pct % - the section ratio allows no more, so the '
            'requested ${(requestedFraction * 100).toStringAsFixed(2)} % is '
            'reduced to it'
      : 'redistribution $pct % on the interior supports; the end supports and '
            'the sum of the moments are unchanged';

  return RedistributedMoments(
    supportMoments: supports,
    spanMoments: spans,
    appliedFraction: cap,
    cappedBySection: capped,
    note: note,
  );
}
