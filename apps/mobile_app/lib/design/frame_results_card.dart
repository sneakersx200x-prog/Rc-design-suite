// The rigid frame's design checks, drawn as the app's results board.
//
// This is the frame's own ResultsBoard, and it is deliberately the same shape:
// the same constructor, the same row type, the same visual grammar - a card,
// a head row, one row per check with its value, its limit, its utilisation bar
// and its word. The frame screen draws this; when the shell's board lands, the
// screen swaps ResultsBoard for FrameResultsCard and nothing else changes.
//
// The row type below is a copy of design/results_board.dart's, made because
// that file is on the shell branch and not on this one. The swap is one import
// and the deletion of this block: the names, the fields and the constructor
// are the same, so no call site moves.
//
// The rows come from the engine's own check list, the same list the element's
// verification tab reads. A screen with two lists of checks for one member
// tells the reader two different things about one column, and only one of them
// can be true.

import 'package:material_ui/material_ui.dart';
import '../design/tokens.dart';

import '../family_verdict.dart';
import '../l10n.dart';
import 'tokens.dart';

/// What became of one row.
enum BoardState { ok, review, notComputed }

/// One line of the design checks.
class BoardCheck {
  const BoardCheck({
    required this.label,
    this.note,
    this.value,
    this.maxLimit,
    this.minLimit,
    this.utilisation,
    this.state,
  });

  final String label;
  final String? note;
  final String? value;

  /// The limit as a word and a number, never as a sign: a "≤" turns over in an
  /// Arabic row, and a flipped sign is a wrong answer on the screen.
  final String? maxLimit;
  final String? minLimit;

  /// 0..1.2 - above 1 is over the limit, which the row shows in review amber.
  final double? utilisation;

  final BoardState? state;

  bool get computed => value != null;

  /// The same row without its note, for a card that has printed the note once.
  BoardCheck withoutNote() => BoardCheck(
    label: label,
    value: value,
    maxLimit: maxLimit,
    minLimit: minLimit,
    utilisation: utilisation,
    state: state,
  );

  BoardState get resolved {
    if (state != null) return state!;
    if (!computed) return BoardState.notComputed;
    return (utilisation != null && utilisation! > 1.0)
        ? BoardState.review
        : BoardState.ok;
  }
}

/// The frame's results board.
class FrameResultsCard extends StatelessWidget {
  const FrameResultsCard({
    super.key,
    required this.verdict,
    required this.checks,
    this.caption,
  });

  final FamilyVerdict verdict;
  final List<BoardCheck> checks;

  /// The one sentence every row is saying. When four rows carry the same
  /// reason the cause is one thing - a frame with no ductility grade declared
  /// is not asked the adequate grade's four questions - and printing it four
  /// times buries it. The screen passes it once, here, above the rows it
  /// governs.
  final String? caption;

  String? get _sharedNote => caption;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Design checks'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(
                        'ECP 203 / 2025 · preliminary, not an execution approval',
                      ),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 11,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _Badge(
                text: '${tr('Review')} ${verdict.review}',
                colour: p.review,
                icon: Icons.priority_high_rounded,
              ),
              const SizedBox(width: 6),
              _Badge(
                text: '${verdict.fail} ${tr('failures')}',
                colour: verdict.fail == 0 ? p.pass : p.fail,
                icon: verdict.fail == 0
                    ? Icons.check_rounded
                    : Icons.close_rounded,
              ),
            ],
          ),
          if (_sharedNote != null) ...[
            const SizedBox(height: 8),
            // Four rows that all say the same sentence are one sentence, not
            // four: the cause is named once, above the rows it governs, and
            // each row keeps its own name and its own word.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: p.review.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.review.withValues(alpha: 0.30)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 13, color: p.review),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _sharedNote!,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 11,
                        height: lineHeight(1.45),
                        color: p.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: p.hairline),
          _Head(p: p),
          Divider(height: 1, color: p.hairline),
          for (final c in checks) ...[
            _Row(check: _sharedNote == null ? c : c.withoutNote(), p: p),
            Divider(height: 1, color: p.hairline),
          ],
        ],
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this.p});
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    final s = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: track(0.6),
      color: p.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(tr('CHECK'), style: s)),
          Expanded(flex: 2, child: Text(tr('VALUE'), style: s)),
          Expanded(flex: 2, child: Text(tr('LIMIT'), style: s)),
          Expanded(
            flex: 2,
            child: Text(tr('STATUS'), style: s, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.check, required this.p});
  final BoardCheck check;
  final SheetPalette p;

  @override
  Widget build(BuildContext context) {
    final u = check.utilisation;
    final st = check.resolved;
    final colour = switch (st) {
      BoardState.ok => p.pass,
      BoardState.review => p.review,
      BoardState.notComputed => p.muted,
    };
    final limitWord = check.maxLimit != null
        ? '${tr('up to')} ${check.maxLimit}'
        : (check.minLimit != null
              ? '${tr('at least')} ${check.minLimit}'
              : '—');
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
              Flexible(
                flex: 6,
                child: Text(
                  tr(check.label),
                  style: label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    // The badge already says the row was not computed; the
                    // value column says nothing rather than saying it twice.
                    check.computed ? tr(check.value!) : '—',
                    style: check.computed ? value : small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Badge(
                text: switch (st) {
                  BoardState.ok => tr('OK'),
                  BoardState.review => tr('Review'),
                  BoardState.notComputed => tr('not computed'),
                },
                colour: colour,
                icon: switch (st) {
                  BoardState.ok => Icons.check_rounded,
                  BoardState.review => Icons.priority_high_rounded,
                  BoardState.notComputed => Icons.remove_rounded,
                },
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Flexible(
                flex: 4,
                child: Text(
                  check.note != null
                      ? '${tr(check.note!)} · $limitWord'
                      : limitWord,
                  // A clause sentence that stops at "..." looks complete and
                  // is not: the note wraps as far as it needs to instead.
                  style: small,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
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
              Text(u == null ? '—' : '${(u * 100).round()}%', style: small),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text, required this.colour, required this.icon});
  final String text;
  final Color colour;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
