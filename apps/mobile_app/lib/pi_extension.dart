// Anchorage past the point of inflection: his sheet's two checks FJ8 and FK8.
//
// His beam sheet checks both bar layers against cl. 4-2-5-3-2-a, p 4-56, and it
// states the requirement as MAX(0.3*d + 20*d_b, d). The user's answer on the
// difference: the code is the reference, so the app follows the clause, not the
// sheet's factor. The clause gives three candidate values and the requirement is
// the largest of them; two of the three are legible in our only copy of the page
// (0.3*d + 10*d_b, and d itself), and the third is not. So the requirement here
// is the larger of the two that are, the row says the third could not be read,
// and a pass on this row is provisional until the page is read again. That is
// better than quietly using the two and printing a verdict the page might not
// support.
//
// The bar diameter is the one the design selected, never a constant, so a 16 mm
// bar and a 25 mm bar do not get the same extension.
//
// Pure Dart: no Flutter import, so the engine stays testable and the report can
// carry the same numbers the screen does.
library;

import 'dart:math' as math;

/// Where the clause and its page sit, printed on every row.
const String kPiClauseRef = '4-2-5-3-2-a';
const String kPiClausePage = '4-56';

enum PiVerdict {
  /// The available length clears the requirement the app can state.
  ok,

  /// It does not clear it.
  fail,

  /// The app has not been given the two lengths the check needs.
  noInputs,
}

class PiExtension {
  const PiExtension({
    required this.availableMm,
    required this.dMm,
    required this.barMm,
  });

  /// How far the bar runs past the point of inflection, in mm.
  final double availableMm;

  /// The effective depth the beam was designed at, in mm.
  final double dMm;

  /// The diameter the design selected, in mm.
  final double barMm;

  /// The requirement under the clause as far as the page is legible: the larger
  /// of 0.3d + 10d_b and d.
  double get requiredCodeMm => math.max(0.3 * dMm + 10 * barMm, dMm);

  /// The same row under his sheet's factor, kept only so the two can be printed
  /// side by side. Nothing in the app decides on this number.
  double get requiredSheetMm => math.max(0.3 * dMm + 20 * barMm, dMm);

  bool get provisional => true;

  PiVerdict get verdict =>
      availableMm >= requiredCodeMm ? PiVerdict.ok : PiVerdict.fail;

  /// What moved against his sheet, in mm, for the divergence line.
  double get sheetMinusCodeMm => requiredSheetMm - requiredCodeMm;

  String get verdictText => switch (verdict) {
    PiVerdict.ok => 'OK',
    PiVerdict.fail => 'FAIL',
    PiVerdict.noInputs => 'REVIEW',
  };

  /// The row, with the cell it answers, the numbers and the clause.
  String rowText({required String cell}) {
    final req = requiredCodeMm.toStringAsFixed(0);
    final have = availableMm.toStringAsFixed(0);
    final sheet = requiredSheetMm.toStringAsFixed(0);
    return '$cell  $have mm past P.I. '
        '${verdict == PiVerdict.ok ? '≥' : '<'} $req mm '
        '(cl. $kPiClauseRef, p $kPiClausePage). '
        'His sheet asks $sheet mm with 0.3d + 20d_b; the clause asks the larger '
        'of its three values, and this uses the two that are legible on our copy '
        '(0.3d + 10d_b and d). The third is not legible, so a pass here is '
        'provisional.';
  }
}
