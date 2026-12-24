import 'package:material_ui/material_ui.dart';

import 'column_engine.dart';
import 'l10n.dart';

/// cl 6-4-2 on the screen: five rows, each with the clause's own words, and
/// the state they add up to. Ticking all five is what lets the column take the
/// braced limits; leaving any unticked keeps it on the unbraced ones and the
/// line underneath says which condition is still open.
///
/// The wording is the clause's, not a label of mine: a row that reads
/// "symmetric" gets ticked by someone who does not know what the clause means.
class ColumnBraceChecklist extends StatelessWidget {
  const ColumnBraceChecklist({
    super.key,
    required this.config,
    required this.onChanged,
  });

  final ColumnsConfig config;
  final void Function(String code, bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    final open = config.braceUnconfirmed;
    final braced = config.braceResolved == BraceState.braced;
    // Collapsed by default: the state is in the header, so the screen still
    // says at a glance which limits the column was designed on, and the five
    // conditions are one tap away rather than five rows of the card.
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      initiallyExpanded: false,
      title: Row(
        children: [
          Expanded(
            child: Text(
              tr('BRACED OR NOT - cl 6-4-2'),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          Text(
            tr(braced ? 'braced' : 'not braced'),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
      subtitle: Text(
        open.length == config.braceChecklist.length
            ? tr('no condition confirmed - unbraced limits')
            : open.isEmpty
            ? tr('all five confirmed - braced limits')
            : trf('still open: {0}', [
                open.map((c) => c.clause).join(' · '),
              ]),
        style: Theme.of(context).textTheme.bodySmall,
      ),
      children: [
        Text(
          tr(
            'The clause asks for these five. The code cannot check any of them '
            'from the model, so each is yours to confirm, and the wording is '
            "the clause's own. Until all five are confirmed the column is "
            'designed on the unbraced limits (the longer of the two).',
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        for (final c in config.braceChecklist)
          CheckboxListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: c.confirmed,
            title: Text(c.clause, style: const TextStyle(fontSize: 13)),
            subtitle: Text(
              tr(c.code),
              style: Theme.of(context).textTheme.labelSmall,
            ),
            onChanged: (v) => onChanged(c.code, v ?? false),
          ),
      ],
    );
  }
}
