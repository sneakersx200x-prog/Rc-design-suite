// The completion mark on a module's card: a filled green dot when the module is
// finished, a hollow ring when it is not.
//
// It replaced a dot in the engine's own colour, which said nothing a reader
// could act on: two cards carried a dot and the rest did not, and the dot's
// colour changed with the engine rather than with the work. One mark, one
// meaning, read from the catalogue: a module is complete when it has a screen
// behind it, and the default is incomplete until that is proven.
//
// The shape carries the meaning as well as the colour - filled against hollow -
// because a reader who does not separate green from grey still sees a ring and
// a disc.
import 'package:material_ui/material_ui.dart';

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
    final p = context.palette;
    switch (state) {
      case ModuleState.built:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: greenFor(context),
            shape: BoxShape.circle,
          ),
        );
      case ModuleState.notStarted:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: redFor(context),
            shape: BoxShape.circle,
          ),
        );
      case ModuleState.inProgress:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: p.mutedDeep, width: 1.4),
          ),
        );
    }
  }
}
