import 'package:material_ui/material_ui.dart';

import '../family_verdict.dart';
import '../l10n.dart';
import 'tokens.dart';

/// One line of the design checks, as the deck draws it.
///
/// A row carries a value and a limit only when something computed them. A row
/// with neither says so: the deck's own habit, and the honest one, is to print
/// "not computed" rather than a zero that reads like a result.
enum BoardState { ok, review, fail, notComputed, notApplicable }

/// Which side of a comparison the limit sits on. A floor says the provided
/// value must reach it; a ceiling says it must stay under it. The card draws
/// the two differently, because a ceiling drawn like a floor tells the reader
/// that a bigger number is better when the row says the opposite.
enum BoardRule { floor, ceiling }

class BoardCheck {
  const BoardCheck({
    required this.label,
    this.note,
    this.value,
    this.maxLimit,
    this.minLimit,
    this.utilisation,
    this.state,
    this.rule,
    this.providedValue,
    this.requiredValue,
    this.reason,
  });

  final String label;
  final String? note;
  final String? value;

  /// Why a row has no comparison to draw: the input it needs and does not
  /// have, or the table cell that prints nothing. A verdict with no why is a
  /// row the reader has to go and investigate himself, which is the work the
  /// card exists to save him.
  final String? reason;

  /// The limit as a word and a number, never as a sign: a "≤" turns over in an
  /// Arabic row, and a flipped sign is a wrong answer on the screen.
  final String? maxLimit;
  final String? minLimit;

  /// 0..1.2 — above 1 is over the limit, which the bar shows in review amber.
  final double? utilisation;

  /// The side the limit sits on, when the row declares one.
  final BoardRule? rule;

  /// The two sides of the comparison as numbers, when the row has them. The
  /// bar is computed from these and from [rule], here and nowhere else: two
  /// cards computing the same ratio in two files disagree the moment one of
  /// them is edited.
  final double? providedValue;
  final double? requiredValue;

  /// What the bar draws, 0..1.2: the pass boundary is 1.0 on both rules, so a
  /// passing row is always under a full bar and a failing one always over it.
  /// A floor fills with required over provided; a ceiling with provided over
  /// its limit.
  double? get bar {
    if (utilisation != null) return utilisation;
    final p = providedValue, r = requiredValue;
    if (p == null || r == null || p <= 0 || r <= 0) return null;
    return rule == BoardRule.ceiling ? p / r : r / p;
  }

  /// The row's own word for itself. A check that has not run is a review, not
  /// a pass: zero failures from an incomplete check reads as good news.
  final BoardState? state;

  bool get computed => value != null;

  BoardState get resolved {
    if (state != null) return state!;
    if (!computed) return BoardState.notComputed;
    final u = bar;
    if (u != null) return u > kAtCapacity ? BoardState.fail : BoardState.ok;
    return BoardState.ok;
  }
}

/// The utilisation a bar is full at: demand over capacity, so 1.0 is exactly
/// at the limit and anything above it is a fail. Not a tolerance - the ratio
/// is dimensionless and the limit is the definition.
const double kAtCapacity = 1.0;

/// The results board: the deck's Design checks card and its Quantity
/// indicators, drawn with the app's own tokens.
class ResultsBoard extends StatelessWidget {
  const ResultsBoard({
    super.key,
    required this.verdict,
    required this.checks,
    this.coverage,
  });

  final FamilyVerdict verdict;
  final List<BoardCheck> checks;

  /// What the set covers, in the set's own words: how many of the element's
  /// lines were designed, how many checks ran. A count of work done is not a
  /// check and never takes a limit column.
  final String? coverage;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title and badges on one line, then the two subtitle lines
              // across the card's full width: the caveat is a sentence, and
              // a sentence squeezed beside two badges wraps mid-phrase.
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      tr('Design checks'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ResultBadge(
                    text: '${tr('Review')} ${verdict.review}',
                    colour: p.review,
                    icon: Icons.priority_high_rounded,
                  ),
                  const SizedBox(width: 6),
                  ResultBadge(
                    text:
                        '${verdict.fail} '
                        '${tr(verdict.fail == 1 ? 'failure' : 'failures')}',
                    colour: verdict.fail == 0 ? p.pass : p.fail,
                    icon: verdict.fail == 0
                        ? Icons.check_rounded
                        : Icons.close_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(tr('ECP 203 / 2025'), style: _sub(p)),
              Text(
                tr('preliminary, not an execution approval'),
                style: _sub(p),
              ),
              if (coverage != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '${tr('Coverage')} ·',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.muted,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _fit(
                        Text(
                          _iso(coverage!),
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                          maxLines: 1,
                        ),
                        AlignmentDirectional.centerStart,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Divider(height: 1, color: p.hairline),
              _Head(p: p),
              Divider(height: 1, color: p.hairline),
              for (final c in checks) ...[
                _Row(check: c, p: p),
                Divider(height: 1, color: p.hairline),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.p});
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    TextStyle s = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
      color: p.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: _fit(
              Text(tr('CHECK'), style: s),
              AlignmentDirectional.centerStart,
            ),
          ),
          Expanded(
            flex: 4,
            child: _fit(
              Text(tr('VALUE'), style: s),
              AlignmentDirectional.centerEnd,
            ),
          ),
          Expanded(
            flex: 3,
            child: _fit(
              Text(tr('LIMIT'), style: s),
              AlignmentDirectional.centerEnd,
            ),
          ),
          Expanded(
            flex: 3,
            child: _fit(
              Text(tr('STATUS'), style: s),
              AlignmentDirectional.centerEnd,
            ),
          ),
        ],
      ),
    );
  }
}

TextStyle _sub(SheetPalette p) => TextStyle(
  fontFamily: 'Manrope',
  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
  fontSize: 11,
  color: p.muted,
);

/// Wraps a cell's text in a first-strong isolate: the cell's own direction
/// follows its content, so a mixed value like «0 من 12» keeps the reading
/// order the string was written in, whatever the column's direction is.
String _iso(String text) => '\u2068$text\u2069';

/// Shrinks a cell's text to fit its column instead of cutting it off: a
/// column that ends in an ellipsis reads as work that stopped halfway.
Widget _fit(Widget child, AlignmentGeometry align) =>
    FittedBox(fit: BoxFit.scaleDown, alignment: align, child: child);

class _Row extends StatelessWidget {
  const _Row({required this.check, required this.p});
  final BoardCheck check;
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    final u = check.bar;
    final st = check.resolved;
    final colour = switch (st) {
      BoardState.ok => p.pass,
      BoardState.review => p.review,
      BoardState.fail => p.fail,
      BoardState.notComputed || BoardState.notApplicable => p.muted,
    };
    final rawLimit = check.maxLimit ?? check.minLimit;
    final limitWord = rawLimit == null
        ? null
        : check.rule == null
        ? rawLimit
        // The figure and its unit are one left-to-right run inside the
        // Arabic word, so a limit never reads "kN·m 112.5".
        : '${tr(check.rule == BoardRule.floor ? 'min' : 'max')} '
              '\u2066$rawLimit\u2069';
    final label = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 13,
      color: p.ink,
    );
    final value = label.copyWith(fontWeight: FontWeight.w800);
    final small = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 11,
      color: p.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // The label wraps to as many lines as it needs. A check names
              // its own comparison, and a name shrunk to fit a column is a row
              // the reader cannot identify - which is worse than a taller row.
              Expanded(flex: 6, child: Text(tr(check.label), style: label)),
              const SizedBox(width: 6),
              Expanded(
                flex: 4,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: _fit(
                    Text(
                      _iso(tr(check.value ?? 'not computed')),
                      style: check.computed ? value : small,
                      maxLines: 1,
                    ),
                    AlignmentDirectional.centerEnd,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // The limit in its own column, as the figure it is: the prose
              // under the row is a reason, not a limit.
              Expanded(
                flex: 3,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: _fit(
                    Text(
                      _iso(limitWord ?? tr('no limit')),
                      style: small,
                      maxLines: 1,
                    ),
                    AlignmentDirectional.centerEnd,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ResultBadge(
                text: switch (st) {
                  BoardState.ok => tr('OK'),
                  BoardState.review => tr('Review'),
                  // A status, not a count: the header's badge counts
                  // failures, and a single row is one of them.
                  BoardState.fail => tr('fail'),
                  BoardState.notComputed => tr('not computed'),
                  BoardState.notApplicable => tr('not applicable'),
                },
                colour: colour,
                icon: switch (st) {
                  BoardState.ok => Icons.check_rounded,
                  BoardState.review => Icons.priority_high_rounded,
                  BoardState.fail => Icons.close_rounded,
                  BoardState.notComputed => Icons.remove_rounded,
                  BoardState.notApplicable => Icons.remove_rounded,
                },
              ),
            ],
          ),
          const SizedBox(height: 5),
          // A row with no comparison says why it has none, across the width of
          // the card. There is no bar to sit beside, and the sentence that
          // explains the empty cell is the row's whole content: squeezed into
          // the bar's column it would be cut off at the first clause.
          if (u == null && (check.reason != null || check.note != null))
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (check.reason != null)
                  Text(
                    tr(check.reason!),
                    style: small.copyWith(color: p.mutedDeep),
                    maxLines: 3,
                  ),
                if (check.note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      tr(check.note!),
                      style: small,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
              ],
            )
          else
            Row(
              children: [
                // The bar takes the width the note used to share, and the note
                // moves to its own line under it: a source that does not fit
                // beside the bar paints over it, and a citation printed across a
                // progress bar is unreadable twice over.
                const SizedBox(width: 4),
                Expanded(
                  flex: 5,
                  child: u == null
                      ? const SizedBox.shrink()
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: u.clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: p.hairline,
                            valueColor: AlwaysStoppedAnimation<Color>(colour),
                          ),
                        ),
                ),
                const SizedBox(width: 6),
                // What the bar is a share of, in the row's own words: a bare
                // percentage over a floor row reads as capacity used, which is
                // not what it is.
                //
                // The two rules do not share a denominator, so they cannot share
                // a label. A floor bar is the required value over the provided
                // one, so it is a share of what is provided: 60% under a floor
                // row means the demand takes 60% of the capacity, not that the
                // capacity is 60% of the demand. The ceiling bar is the provided
                // value over its limit, which is a share of what is allowed.
                Text(
                  u == null
                      ? ''
                      : '${(u * 100).round()}%'
                            '${check.rule == null ? '' : ' ${tr(check.rule == BoardRule.ceiling ? 'of allowed' : 'of available')}'}',
                  style: small,
                ),
              ],
            ),
          // Where the number comes from, on its own line: the clause and page,
          // or the sentence that says the engine carries none. It wraps to two
          // lines and is never squeezed beside the bar.
          if (u != null && check.note != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                tr(check.note!),
                style: small.copyWith(fontSize: 10),
                maxLines: 2,
              ),
            ),
        ],
      ),
    );
  }
}

class ResultBadge extends StatelessWidget {
  const ResultBadge({
    required this.text,
    required this.colour,
    required this.icon,
  });
  final String text;
  final Color colour;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colour.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: colour),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colour,
            ),
          ),
        ],
      ),
    );
  }
}
