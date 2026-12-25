// Clause 7-3-3-1 item ب, printed p.7-6: the clear gap between two single bars
// in a row is not less than the greater of the bar's own diameter and one and a
// half times the nominal maximum aggregate size. The requirement is
// [spacingRequirement] in aggregate_engine.dart - one rule, one reader - and
// this file is what an element's schedule asks before it prints the bars.
//
// Nothing here designs. An element's engine has already chosen the steel; what
// this answers is whether that steel can be poured, and when it cannot, which
// move makes it pourable and what each move costs: a larger bar at the same
// area per metre, then two layers. Every move carries the effective depth it
// leaves, because a second layer is a shallower section and every check that
// read d has to be read again at the new one.
//
// The aggregate is the project's own and has no default here. A spacing checked
// against a 20 mm aggregate nobody entered is a check about another building.
import 'dart:math' as math;

import 'aggregate_engine.dart';

/// A length as the schedules print it: whole millimetres, one decimal below.
String mmText(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

/// One row of bars, or one mesh direction, checked against the clause.
class ClearSpacingCheck {
  const ClearSpacingCheck({
    required this.clearMm,
    required this.barMm,
    required this.aggregateMm,
  });

  /// The clear gap the steel actually leaves, mm.
  final double clearMm;
  final double barMm;
  final double aggregateMm;

  SpacingRequirement get requirement =>
      spacingRequirement(barDiaMm: barMm, nominalMaxAggMm: aggregateMm);

  /// The 1e-9 is a comparison tolerance, not a length: two doubles that are
  /// the same millimetre do not compare equal, and a gap that is exactly the
  /// required one must not fail on the last bit. The register carries it as a
  /// unit, for the same reason - a reader who finds "9" in a table of
  /// engineering numbers will take it for a dimension unless this says so.
  bool get pass =>
      !requirement.review && clearMm + 1e-9 >= requirement.requiredMm;

  /// The numbers as a template and its slots.
  ///
  /// The print site translates the sentence rather than the numbers: the words
  /// are the same on every row, and only the five values move. [numbers] stays
  /// the English sentence for the callers that read it directly.
  String get numbersTemplate => 'clear {0} mm against {1} mm required '
      '({2}, Ø{3}, aggregate {4} mm)';

  /// The five values [numbersTemplate] fills, in its slot order.
  List<String> get numberArgs => <String>[
        mmText(clearMm),
        mmText(requirement.requiredMm),
        requirement.governing,
        mmText(barMm),
        mmText(aggregateMm),
      ];

  /// The verdict as a template, so the Arabic page can print it in Arabic:
  /// a verdict left in English is a line the reader has to translate himself.
  String get lineTemplate => pass
      ? 'PASS cl. 7-3-3-1 item ب: {0}'
      : 'FAIL cl. 7-3-3-1 item ب: {0} - the bars as detailed cannot be '
            'poured at this spacing';

  /// The numbers, in the words the row prints.
  String get numbers =>
      'clear ${mmText(clearMm)} mm against '
      '${mmText(requirement.requiredMm)} mm required '
      '(${requirement.governing}, Ø${mmText(barMm)}, '
      'aggregate ${mmText(aggregateMm)} mm)';

  /// The sentence a row carries: PASS with its numbers, or FAIL with them and
  /// the reason. Never REVIEW: a requirement that could not be computed is the
  /// caller's to name, not a verdict to hide behind.
  String get line => pass
      ? 'PASS cl. 7-3-3-1 item ب: $numbers'
      : 'FAIL cl. 7-3-3-1 item ب: $numbers - the bars as detailed cannot be '
            'poured at this spacing';
}

/// The clear gap between [bars] bars of [diaMm] across [widthMm], with [coverMm]
/// to the outside of the link and [linkMm] inside it. A single bar has no
/// neighbour and cannot fail the rule, so its gap is the whole width inside the
/// links.
double rowClearMm({
  required double widthMm,
  required double coverMm,
  required double linkMm,
  required double diaMm,
  required int bars,
}) {
  final usable = widthMm - 2 * (coverMm + linkMm);
  if (bars < 2) return usable - diaMm;
  return (usable - bars * diaMm) / (bars - 1);
}

/// The clear gap a mesh at [spacingMm] centres leaves: the pitch less one bar.
double meshClearMm({required double spacingMm, required double diaMm}) =>
    spacingMm - diaMm;

/// A layout the element could be built at, and the section it leaves.
class ClearSpacingMove {
  const ClearSpacingMove({
    required this.barMm,
    required this.spacingMm,
    required this.layers,
    required this.clearMm,
    required this.effectiveDepthMm,
  });

  final double barMm;

  /// The pitch the move lands on, mm; 0 when the move is a bar call (a column's
  /// bars round a face) rather than a mesh.
  final double spacingMm;
  final int layers;

  /// The clear gap the move leaves, mm.
  final double clearMm;

  /// The depth from the tension face to the steel of the outermost layer, mm.
  final double effectiveDepthMm;

  String get line =>
      'Ø${mmText(barMm)}'
      '${spacingMm > 0 ? '@${mmText(spacingMm)}' : ''}'
      '${layers > 1 ? ' in $layers layers' : ''}: '
      '${mmText(clearMm)} mm clear, d = ${mmText(effectiveDepthMm)} mm';
}

/// The area of one bar, mm².
double barAreaMm2(double diaMm) => math.pi * diaMm * diaMm / 4;

/// The moves a mesh has, in the order a designer tries them: a larger bar at the
/// same area per metre (the same steel in fewer bars, so a wider gap), then two
/// layers of half the area each. [thicknessMm] is the element's own thickness
/// and [coverMm] its cover to the outside of the steel, so every move carries
/// the effective depth it leaves.
List<ClearSpacingMove> meshMoves({
  required double asPerMetreMm2,
  required double thicknessMm,
  required double coverMm,
  required double aggregateMm,
  required List<double> ladder,
  required double fromBarMm,
  int maxLayers = 2,
}) {
  final moves = <ClearSpacingMove>[];
  if (asPerMetreMm2 <= 0 || thicknessMm <= 0) return moves;
  for (final layers in [1, maxLayers]) {
    if (layers > 1 && maxLayers < 2) break;
    final perLayer = asPerMetreMm2 / layers;
    for (final d in ladder) {
      if (d <= fromBarMm) continue;
      final n = (perLayer / barAreaMm2(d)).ceil();
      if (n <= 0) continue;
      final pitch = 1000 / n;
      final clear = meshClearMm(spacingMm: pitch, diaMm: d);
      final check = ClearSpacingCheck(
        clearMm: clear,
        barMm: d,
        aggregateMm: aggregateMm,
      );
      if (!check.pass) continue;
      // The outermost layer sits inside the cover; a second layer sits one bar
      // plus the clause's own gap behind it.
      final depth = layers == 1
          ? thicknessMm - coverMm - d / 2
          : thicknessMm - coverMm - d - check.requirement.requiredMm - d / 2;
      // A move that leaves no section is not a move: a 140 mm slab cannot carry
      // 300 mm of stone however the bars are arranged, and printing a negative d
      // beside it would be a number nobody could build.
      if (depth <= 0) continue;
      moves.add(
        ClearSpacingMove(
          barMm: d,
          spacingMm: pitch,
          layers: layers,
          clearMm: clear,
          effectiveDepthMm: depth,
        ),
      );
      break;
    }
  }
  return moves;
}

/// The moves a column's bars have along one face: a larger diameter (the same
/// area in fewer bars), then two layers of half the bars each, whose outermost
/// steel sits one bar plus the clause's own gap deeper.
///
/// A mesh never needs the second layer - a larger bar at the same area always
/// widens the pitch - but a column face does: the bars round a face stop
/// shrinking once the face itself is the limit, and splitting them in two is the
/// only move left that is not a bigger column.
List<ClearSpacingMove> faceMoves({
  required double asTotalMm2,
  required double faceMm,
  required double sectionMm,
  required double coverMm,
  required double linkMm,
  required double aggregateMm,
  required List<double> ladder,
  required double fromBarMm,
  int maxLayers = 2,
}) {
  final moves = <ClearSpacingMove>[];
  if (asTotalMm2 <= 0 || faceMm <= 0 || sectionMm <= 0) return moves;
  for (final layers in [1, maxLayers]) {
    if (layers > 1 && maxLayers < 2) break;
    // A quarter of the section's steel is one face's share, and half of that
    // again when the face is split.
    final perFace = asTotalMm2 / 4 / layers;
    for (final d in ladder) {
      if (d <= fromBarMm) continue;
      final n = math.max(2, (perFace / barAreaMm2(d)).ceil());
      final check = ClearSpacingCheck(
        clearMm: rowClearMm(
          widthMm: faceMm,
          coverMm: coverMm,
          linkMm: linkMm,
          diaMm: d,
          bars: n,
        ),
        barMm: d,
        aggregateMm: aggregateMm,
      );
      if (!check.pass) continue;
      final depth = layers == 1
          ? sectionMm - coverMm - linkMm - d / 2
          : sectionMm -
                coverMm -
                linkMm -
                d -
                check.requirement.requiredMm -
                d / 2;
      // A second layer that leaves no section is not a move.
      if (depth <= 0) continue;
      moves.add(
        ClearSpacingMove(
          barMm: d,
          spacingMm: 0,
          layers: layers,
          clearMm: check.clearMm,
          effectiveDepthMm: depth,
        ),
      );
      break;
    }
  }
  return moves;
}
