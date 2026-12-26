import 'package:material_ui/material_ui.dart';

import 'column_engine.dart';
import 'design/widgets.dart' show MStatusKind, statusKindOf;
import 'l10n.dart';

// A family verdict, counted in four classes and never collapsed into three.
//
// The classes are FAIL, REVIEW, OPEN and CLEAN. OPEN is a row that passed the
// checks it ran but disclaims its model, the way every footing row carries
// "footing code/model not otherwise verified" while nothing fails. OPEN is not
// CLEAN, it is not not-applicable, and it is not the same as an empty row: a
// family whose rows all disclaim their model is OPEN, and a family with one
// FAIL and ten OPEN rows is a FAIL that still says OPEN 10. The counts are
// always printed together so a failure can never hide the rows beside it.

class FamilyVerdict {
  const FamilyVerdict({
    required this.fail,
    required this.review,
    required this.open,
    required this.clean,
    required this.empty,
  });

  final int fail;
  final int review;
  final int open;
  final int clean;

  /// Rows with nothing to say. Counted, and never folded into CLEAN.
  final int empty;

  int get total => fail + review + open + clean + empty;

  static const FamilyVerdict none = FamilyVerdict(
    fail: 0,
    review: 0,
    open: 0,
    clean: 0,
    empty: 0,
  );

  /// Count a family from the status sentences its rows carry.
  static FamilyVerdict of(Iterable<String> statuses) {
    var f = 0, r = 0, o = 0, c = 0, e = 0;
    for (final s in statuses) {
      switch (statusKindOf(s)) {
        case MStatusKind.fail:
          f++;
        case MStatusKind.review:
          r++;
        case MStatusKind.open:
          o++;
        case MStatusKind.clean:
          c++;
        case MStatusKind.none:
          e++;
      }
    }
    return FamilyVerdict(fail: f, review: r, open: o, clean: c, empty: e);
  }

  /// The worst class the family holds. OPEN outranks CLEAN, because a row that
  /// disclaims its model has not been passed by anything.
  String get word {
    if (fail > 0) return 'FAIL';
    if (review > 0) return 'REVIEW';
    if (open > 0) return 'OPEN';
    if (clean > 0) return 'CLEAN';
    return 'EMPTY';
  }

  /// The class colour on a dark page. Fixed hexes on the light page wash out to
  /// almost nothing - the walls strip read OPEN: 0 REVIEW: 0 ... in a pale grey
  /// on a pale pill - so the light theme gets its own, darker set rather than the
  /// same six digits at a different opacity.
  Color get color => switch (word) {
    'FAIL' => const Color(0xFFE05B5B),
    'REVIEW' => const Color(0xFFE0A44A),
    'OPEN' => const Color(0xFF8C93A8),
    'CLEAN' => const Color(0xFF3FA96A),
    _ => const Color(0xFF8C93A8),
  };

  /// The same classes, dark enough to read on a light page.
  Color get colorOnLight => switch (word) {
    'FAIL' => const Color(0xFFB3261E),
    'REVIEW' => const Color(0xFF8A5A00),
    'OPEN' => const Color(0xFF44506B),
    'CLEAN' => const Color(0xFF1F6B3F),
    _ => const Color(0xFF44506B),
  };

  /// The colour this class wears in a tree of [brightness].
  Color colorFor(Brightness brightness) =>
      brightness == Brightness.light ? colorOnLight : color;

  /// Every class, every count, in one line. The four numbers always appear so
  /// that FAIL 1 · OPEN 10 cannot be read as FAIL 1.
  String get counts =>
      '${tr('FAIL')} $fail · ${tr('REVIEW')} $review · ${tr('OPEN')} $open · ${tr('CLEAN')} $clean${empty > 0 ? ' · ${tr('EMPTY')} $empty' : ''}';

  String get line => '${tr(word)} · $counts';

  /// The counts a header strip shows when it is the first thing on a screen:
  /// only the classes that carry something. A row of zeroes teaches nothing,
  /// and CLEAN at 0 says less than its absence. The written line keeps all
  /// four - a reader who needs the zeros is reading a report, not a header.
  List<(String, int)> get nonZeroChips => [
    for (final c in chips)
      if (c.$2 > 0) c,
  ];

  /// What a header strip prints beside the total: the non-zero classes, and
  /// nothing at all when one class holds every row - the word already names it
  /// and the total already counts it, so a chip would repeat the total.
  List<(String, int)> get headerChips {
    final nonZero = nonZeroChips;
    if (nonZero.length <= 1 &&
        nonZero.isNotEmpty &&
        nonZero.first.$2 == total) {
      return const [];
    }
    return nonZero;
  }

  /// The same counts as separate pairs, for a strip that must not let bidi put
  /// a number next to the wrong word.
  List<(String, int)> get chips => [
    (tr('FAIL'), fail),
    (tr('REVIEW'), review),
    (tr('OPEN'), open),
    (tr('CLEAN'), clean),
    if (empty > 0) (tr('EMPTY'), empty),
  ];
}

/// The family verdict as a strip above a list of rows.
class FamilyVerdictStrip extends StatelessWidget {
  const FamilyVerdictStrip({
    super.key,
    required this.verdict,
    required this.label,
    this.hideZeroCounts = false,
  });
  final FamilyVerdict verdict;
  final String label;

  /// Drop the classes at zero. Off by default: the strip is also used where a
  /// zero is the point (no failure, and the reader has to see it).
  final bool hideZeroCounts;

  @override
  Widget build(BuildContext context) {
    final tone = verdict.colorFor(Theme.of(context).brightness);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      // One row, one job: the label says what the row is about and the four
      // counts say how it stands. The verdict word lives in the header chip,
      // which is the one place a reader looks for it, so it is not repeated
      // here - repeated, it was the fifth thing in a row that fits four, and
      // it was pushed against the counts instead of moving.
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Each count is its own chip with a colon between the word and the
          // number, so bidi cannot reorder a label away from its count. One
          // string of them, separated by dots, read as «فاشل · فاشل 2».
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: tone,
            ),
          ),
          for (final c
              in (hideZeroCounts ? verdict.headerChips : verdict.chips))
            Text(
              '${c.$1}: ${c.$2}',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 11,
                height: 1.3,
                // The same weight as the label beside them: at 11 pt regular
                // on a light page the counts read as pale grey even in the
                // palette's own ink.
                fontWeight: FontWeight.w600,
                color: tone,
              ),
            ),
        ],
      ),
    );
  }
}

/// What one column group row claims, in the four classes: a utilisation over
/// 1.0 or a size that does not carry its own demand is a FAIL; a cover below
/// the fire requirement is a REVIEW; a row that passes the arithmetic but has
/// no verified code model is OPEN, never CLEAN.
String columnGroupStatus(ColumnGroupResult g, {required bool fireCoverPass}) {
  // The order is the rule: a failure first, then anything not computed, and a
  // pass last. A group with no axial demand and no size has nothing computed,
  // and it used to land on the pass at the bottom of this function because no
  // branch claimed it.
  if (g.axialUtil > 1.0 || g.bendingUtil > 1.0) {
    return 'FAIL: a utilisation over 1.0';
  }
  if (!g.publishedCarriesDemand) {
    return 'FAIL: the published size does not carry its own demand';
  }
  // Two numbers the engine computes and the badge did not read, so a column
  // whose steel is under the minimum, or over the ceiling for its position,
  // came back with the generic REVIEW sentence while the row's own check sheet
  // said FAIL. Same element, two answers, and the one on the strip is the one
  // that travels. The clauses are the check sheet's own.
  if (g.asMinMm2 > 0 && g.asProvidedMm2 < g.asMinMm2 - 1e-9) {
    return 'FAIL: the provided steel ${g.asProvidedMm2.toStringAsFixed(0)} mm² '
        'is under the minimum ${g.asMinMm2.toStringAsFixed(0)} mm² '
        '(cl. 6-4-7-أ, p.6-55)';
  }
  if (g.steelOverMax) {
    return 'FAIL: the longitudinal steel ${g.steelPct.toStringAsFixed(2)} % is '
        'over the ${g.steelMaxPct.toStringAsFixed(2)} % ceiling for this '
        'column\'s position (cl. 6-4-7-ب, p.6-55)';
  }
  if (g.puKN <= 0 || g.bMm <= 0 || g.hMm <= 0) {
    return 'REVIEW: no demand or no size on this group, so nothing was '
        'computed and nothing is claimed';
  }
  if (!g.axialUtil.isFinite || !g.bendingUtil.isFinite) {
    return 'REVIEW: a utilisation is not a number, so the row is not closed';
  }
  if (!fireCoverPass) {
    return 'REVIEW: cover below the fire requirement';
  }
  // A row whose arithmetic passes but whose model is not verified against a
  // clause is a review, not a pass. The sentence said both things at once and
  // the reader takes the first word, so the word is the one that is true.
  return 'REVIEW: the arithmetic passes, and the column model is not verified '
      'against a code clause';
}

/// What one slab sheet claims. The plate coefficient table is now identified in
/// the approved 2025 print (Table 6-1, clause 6-3-1-2) and the model's live
/// load is inside the clause limit, so the row is verified rather than OPEN.
String slabSheetStatus() =>
    'REVIEW: the minimum-steel rule is cited (cl 6-2-1-2-3) but two points of it are not applied as '
    'written, so the sheet is not clean until the workbook fix lands';

/// What one beam sheet claims: the after-finishes deflection row is stated with
/// its equations (Eqs 4-78/4-79, quantity Eq 4-80) and left open, because his
/// sheet marks it not yet checked. The clause that carries it is printed with
/// the same number as the creep clause on the facing page, so it is not cited.
/// So every beam sheet is a REVIEW.
String beamSheetStatus() =>
    'REVIEW: the after-finishes deflection row (Eqs 4-78/4-79, Eq 4-80) is marked not yet '
    'checked in his sheet, so no deflection number is claimed';
