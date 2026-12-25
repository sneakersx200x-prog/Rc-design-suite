// The module state is separate from the colour that identifies its module.
// Complete is green, partial is an amber ring, and not started is red.
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'module_state.dart';
import 'tokens.dart';

class ModuleDoneMark extends StatelessWidget {
  const ModuleDoneMark({super.key, required this.state, this.size = 9});

  /// The module's own state, from [NavEntry.state].
  final ModuleState state;
  final double size;

  /// Red for a module nobody has started.
  static Color redFor(BuildContext context) =>
      context.palette.ground.computeLuminance() < 0.2
      ? const Color(0xFFF07167)
      : const Color(0xFFB3261E);

  /// The green a mark needs: readable on both stocks. Measured on the light
  /// page #F6F6F4 and the dark one #09090B.
  static Color greenFor(BuildContext context) =>
      context.palette.ground.computeLuminance() < 0.2
      ? const Color(0xFF57D68D)
      : const Color(0xFF1B7F45);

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
