import 'package:material_ui/material_ui.dart';

import '../family_verdict.dart';
import '../l10n.dart';
import 'tokens.dart';

/// One line of the design checks, as the deck draws it.
///
/// A row carries a value and a limit only when something computed them. A row
/// with neither says so: the deck's own habit, and the honest one, is to print
/// "not computed" rather than a zero that reads like a result.
class BoardCheck {
  const BoardCheck({
    required this.label,
    this.note,
    this.value,
    this.limit,
    this.utilisation,
  });

  final String label;
  final String? note;
  final String? value;
  final String? limit;

  /// 0..1.2 — above 1 is over the limit, which the bar shows in review amber.
  final double? utilisation;

  bool get computed => value != null;
}

/// The results board: the deck's Design checks card and its Quantity
/// indicators, drawn with the app's own tokens.
class ResultsBoard extends StatelessWidget {
  const ResultsBoard({
    super.key,
    required this.verdict,
    required this.checks,
  });

  final FamilyVerdict verdict;
  final List<BoardCheck> checks;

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
                            fontFamilyFallback: const ['NotoSansArabic'],
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: p.ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr('ECP 203 / 2025 · preliminary, not an execution approval'),
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['NotoSansArabic'],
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
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
      color: p.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(flex: 4, child: Text(tr('CHECK'), style: s)),
          Expanded(flex: 2, child: Text(tr('VALUE'), style: s)),
          Expanded(flex: 2, child: Text(tr('LIMIT'), style: s)),
          Expanded(flex: 3, child: Text(tr('UTILISATION'), style: s)),
          Expanded(flex: 2, child: Text(tr('STATUS'), style: s, textAlign: TextAlign.end)),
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
    final over = u != null && u > 1.0;
    final colour = !check.computed
        ? p.muted
        : (over ? p.review : p.pass);
    final label = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 13,
      color: p.ink,
    );
    final value = label.copyWith(fontWeight: FontWeight.w800);
    final small = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 3,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    check.value ?? tr('not computed'),
                    style: check.computed ? value : small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _Badge(
                text: !check.computed
                    ? tr('not computed')
                    : (over ? tr('Review') : tr('OK')),
                colour: colour,
                icon: !check.computed
                    ? Icons.remove_rounded
                    : (over ? Icons.priority_high_rounded : Icons.check_rounded),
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
                      ? '${tr(check.note!)} · ${check.limit ?? '—'}'
                      : (check.limit ?? '—'),
                  style: small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
              fontFamilyFallback: const ['NotoSansArabic'],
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
