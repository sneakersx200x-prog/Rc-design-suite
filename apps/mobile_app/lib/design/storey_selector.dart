// The storey the drawings are of.
//
// A beam, a slab and a wall are the same element on every floor, and a level
// printed on their section is a claim about one floor. The selector is that
// claim made explicit: the engineer picks the floor, and the section prints the
// levels of the floor he picked instead of a number that belongs to no storey.

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import 'tokens.dart';

class StoreySelector extends StatelessWidget {
  const StoreySelector({super.key, this.label = 'Storey'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final app = AppState.instance;
    final floors = app.model.floors;
    if (floors <= 0) return const SizedBox.shrink();
    return ValueListenableBuilder<int>(
      valueListenable: app.storey,
      builder: (context, current, _) => Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 1; i <= floors; i++)
                  GestureDetector(
                    onTap: () => app.setStorey(i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: i == current
                            ? context.palette.ink.withValues(alpha: 0.14)
                            : Colors.transparent,
                        border: Border.all(
                          color: i == current
                              ? context.palette.ink.withValues(alpha: 0.5)
                              : context.palette.hairline,
                        ),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$i',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 11,
                          fontWeight: i == current
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: i == current
                              ? context.palette.ink
                              : context.palette.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
