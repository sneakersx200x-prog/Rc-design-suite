// The two anchorage-past-inflection rows, drawn on a card.
//
// One row per bar layer, in his sheet's own cell order: FJ8 then FK8. Each row
// prints the cell, the length the bar actually runs past the point of
// inflection, the requirement, and the verdict; under them, what moved against
// his sheet and the clause the requirement comes from.
//
// The verdict on these rows is provisional and the card says so, because the
// clause's third candidate value is not legible in our only copy of p 4-56.
import 'package:material_ui/material_ui.dart';
import '../design/tokens.dart';

import '../eq/eq_node.dart';
import '../pi_extension.dart';
import 'eq_view.dart';

/// Which requirement the rows are judged against. The sheet's factor is kept
/// only so the two can be shown side by side; nothing in the app decides on it.
enum PiRule { clause, sheet }

class PiExtensionRows extends StatelessWidget {
  const PiExtensionRows({
    super.key,
    required this.fj8,
    required this.fk8,
    this.rule = PiRule.clause,
    this.ink = const Color(0xFFE8EDF2),
    this.muted = const Color(0xFF9AA6B2),
    this.okColor = const Color(0xFF6FBF8B),
    this.failColor = const Color(0xFFE0857A),
  });

  /// His sheet's FJ8: the layer checked against the first available length.
  final PiExtension fj8;

  /// His sheet's FK8.
  final PiExtension fk8;

  final PiRule rule;

  final Color ink, muted, okColor, failColor;

  double _required(PiExtension r) =>
      rule == PiRule.sheet ? r.requiredSheetMm : r.requiredCodeMm;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.04),
        border: Border.all(color: ink.withValues(alpha: 0.14)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ANCHORAGE PAST P.I.  \u00B7  cl. $kPiClauseRef, p $kPiClausePage',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              letterSpacing: track(0.6),
              fontWeight: FontWeight.w700,
              color: muted,
            ),
          ),
          const SizedBox(height: 10),
          _row('FJ8', fj8),
          const SizedBox(height: 8),
          _row('FK8', fk8),
          const SizedBox(height: 10),
          EqView(
            EqSeq([
              EqText('His sheet:  0.3d + 20'),
              EqSym('d', sub: 'b'),
              EqText(' = ${fj8.requiredSheetMm.toStringAsFixed(0)} mm'),
            ]),
            size: 12,
            color: ink,
          ),
          const SizedBox(height: 4),
          EqView(
            EqSeq([
              EqText('The clause:  0.3d + 10'),
              EqSym('d', sub: 'b'),
              EqText(
                ',  and d  =  '
                '${fj8.requiredCodeMm.toStringAsFixed(0)} mm',
              ),
            ]),
            size: 12,
            color: ink,
          ),
          const SizedBox(height: 8),
          Text(
            'The clause asks the larger of its three values, and this uses the '
            'two that are legible on our copy. The third value is not legible on '
            'p $kPiClausePage, so a pass here is provisional.',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              height: lineHeight(1.45),
              color: muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String cell, PiExtension row) {
    final required = _required(row);
    final ok = row.availableMm >= required;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 38,
          child: Text(
            cell,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ),
        Expanded(
          child: Text(
            '${row.availableMm.toStringAsFixed(0)} mm '
            '${ok ? '\u2265' : '<'} ${required.toStringAsFixed(0)} mm',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 12.5,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: ink,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: (ok ? okColor : failColor).withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            ok ? 'OK' : 'FAIL',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: track(0.4),
              color: ok ? okColor : failColor,
            ),
          ),
        ),
      ],
    );
  }
}
