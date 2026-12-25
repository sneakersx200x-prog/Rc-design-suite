// The module state is separate from the colour that identifies its module.
// Complete is green, partial is an amber ring, and not started is red.
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'dashboard_palette.dart';
import 'module_state.dart';
import 'tokens.dart';

class ModuleDoneMark extends StatelessWidget {
  const ModuleDoneMark({super.key, required this.state, this.size = 9});

  /// The module's own state, from [NavEntry.state].
  final ModuleState state;
  final double size;

  /// The mark keeps the same deck ink on paper and dark ground.
  static Color redFor(BuildContext context) => DeckLight.rose;
  static Color greenFor(BuildContext context) => DeckLight.green;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state) {
      ModuleState.built => (tr('COMPLETE'), greenFor(context)),
      ModuleState.inProgress => (tr('PARTIAL'), context.palette.review),
      ModuleState.notStarted => (tr('Not started'), redFor(context)),
    };
    final partial = state == ModuleState.inProgress;
    return Semantics(
      label: label,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: partial ? null : color,
          border: partial ? Border.all(color: color, width: 1.4) : null,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}
