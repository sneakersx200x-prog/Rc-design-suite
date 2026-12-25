// The book on a module's row: the design guide for that module - every step,
// its clause and its page - opened from the module itself rather than from
// inside its own screen.
//
// It sat on the modules page's card until that page came off the bar. The
// registry's rule is that a guide which exists cannot be a guide nobody can
// open (guide_registry.dart), so the door moved to the list the module is
// named on everywhere: the drawer. The key is unchanged - module-guide-<id> -
// so the tests still tap the door a reader taps.
import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../l10n.dart';
import 'guide_registry.dart';
import 'module_nav.dart';
import 'tokens.dart';

/// The book on a module's row, for a module that has a guide.
class ModuleGuideDoor extends StatelessWidget {
  const ModuleGuideDoor({super.key, required this.entry});

  final NavEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final guide = guideForModule(entry.id)!;
    return GestureDetector(
      key: ValueKey('module-guide-${entry.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        // One guide opens straight away; a module that reads more than one
        // element (the hollow block reads the ribbed slab and the waffle) asks
        // which first, because a door that silently picked one would hide the
        // other as surely as having no door at all.
        if (guide.all.length == 1) {
          Navigator.of(context).push(appRoute<void>((_) => guide.screen()));
          return;
        }
        showModalBottomSheet<void>(
          context: context,
          backgroundColor: p.card,
          builder: (_) => _GuideChooser(guides: guide.all),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(Icons.menu_book_outlined, size: 14, color: p.mutedDeep),
      ),
    );
  }
}

/// The guides one module's row can open, when it has more than one.
class _GuideChooser extends StatelessWidget {
  const _GuideChooser({required this.guides});

  final List<ModuleGuide> guides;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              tr('Design guides'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 12,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
                color: p.mutedDeep,
              ),
            ),
          ),
          for (final g in guides)
            InkWell(
              key: ValueKey('guide-choice-${g.title}'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(appRoute<void>((_) => g.screen()));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_outlined,
                      size: 16,
                      color: p.mutedDeep,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(g.title),
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: const ['NotoSansArabic'],
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            trf('{0} steps', ['${g.count}']),
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: const ['NotoSansArabic'],
                              fontSize: 10.5,
                              color: p.mutedDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
