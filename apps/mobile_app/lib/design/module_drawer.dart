// The drawer: the app's module list, in the three groups, each module with its
// own ink.
//
// It is a list to navigate by, not a page to read: a name, a colour and a tap.
// The dashboard it used to double as is a screen of its own, reached from here
// like every other one.
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import 'module_nav.dart';
import 'tokens.dart';

class ModuleDrawerPanel extends StatelessWidget {
  const ModuleDrawerPanel({super.key, required this.onPick, this.width = 280});

  /// What to do with the row that was tapped. The panel does not push anything
  /// itself: the shell that shows it owns the navigation and the closing.
  final ValueChanged<NavEntry> onPick;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: width,
      color: p.ground,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
          children: [
            Text(
              'ASTRUCT',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 22),
            for (final group in NavGroup.values) ...[
              Text(
                group.label(context),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w700,
                  color: p.mutedDeep,
                ),
              ),
              const SizedBox(height: 8),
              for (final m in navEntriesIn(group))
                _DrawerRow(entry: m, onTap: m.built ? () => onPick(m) : null),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

/// One module in the drawer: its own ink, its name, and nothing that depends on
/// the ink to be understood.
///
/// The bar at the start of the row is the colour the module carries on its tab
/// and its card. The name is the row's meaning; the bar is how a reader finds
/// the same module in two places. A row whose screen is not built keeps the
/// name, loses the bar and says so in words, because a colour alone would be
/// the only thing left to read.
class _DrawerRow extends StatelessWidget {
  const _DrawerRow({required this.entry, this.onTap});

  final NavEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final built = entry.built;
    return InkWell(
      key: ValueKey('drawer-${entry.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 14,
              decoration: BoxDecoration(
                color: built ? ModuleInk.on(entry.ink, p) : p.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                tr(entry.title),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: built ? p.ink : p.mutedDeep,
                ),
              ),
            ),
            if (!built)
              Text(
                tr('planned'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 8,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                  color: p.mutedDeep,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
