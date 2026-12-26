// The modules page: every module as a card, in the three groups, each card in
// its module's own ink.
//
// The drawer is for moving; this page is for finding. The drawer lists the
// names, which is what a reader needs when they already know where they are
// going. A page of cards says what each module is before it is read: the mark
// the module draws, the colour it answers to, and its name.
//
// Both read the one catalogue in module_nav.dart, so a module cannot be on the
// page and missing from the drawer, and the ink on a card is the ink on the
// drawer's row and on the screen's own header. A module whose screen is not
// built keeps its name, loses its mark and says "planned" in words.
import 'package:material_ui/material_ui.dart';
import '../design/tokens.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../new_project_screen.dart';
import '../project_store.dart';
import '../l10n.dart';
import 'module_drawer.dart';
import 'guide_registry.dart';
import 'module_done_mark.dart';
import 'module_glyphs.dart';
import 'module_nav.dart';
import 'tokens.dart';

class ModulesPage extends StatefulWidget {
  const ModulesPage({super.key});

  @override
  State<ModulesPage> createState() => _ModulesPageState();
}

class _ModulesPageState extends State<ModulesPage> {
  /// The drawer, over the page. The page is reachable from the drawer and the
  /// drawer from the page: a reader who came here looking for something else
  /// should not have to go back to the dashboard to move.
  bool _panelOpen = false;

  void _open(NavEntry entry) {
    setState(() => _panelOpen = false);
    Navigator.of(context).push(appRoute<void>(entry.builder!));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final built = kNavCatalogue.where((e) => e.built).length;
    return Scaffold(
      backgroundColor: p.ground,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Container(
                  height: 60,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: p.hairline)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      IconButton(
                        key: const ValueKey('modules-menu'),
                        icon: Icon(Icons.menu, size: 18, color: p.ink),
                        onPressed: () =>
                            setState(() => _panelOpen = !_panelOpen),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tr('Modules'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$built / ${kNavCatalogue.length}',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 9,
                          letterSpacing: track(1.2),
                          fontWeight: FontWeight.w700,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<int>(
                    valueListenable: AppState.instance.revision,
                    builder: (context, _, _) {
                      final project = AppState.instance.project;
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                        children: [
                          if (project == null)
                            _NoProject(
                              onAdd: () => Navigator.of(context).push(
                                appRoute<void>((_) => const NewProjectScreen()),
                              ),
                            )
                          else
                            _ProjectHeader(project: project),
                          const SizedBox(height: 20),
                          for (final group in NavGroup.values) ...[
                            _GroupHeader(
                              group: group,
                              count: navEntriesIn(group).length,
                            ),
                            const SizedBox(height: 10),
                            _CardGrid(
                              entries: navEntriesIn(group),
                              onOpen: _open,
                            ),
                            const SizedBox(height: 22),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          if (_panelOpen) ...[
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _panelOpen = false),
                child: ColoredBox(color: Colors.black.withValues(alpha: 0.45)),
              ),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              left: 0,
              child: ModuleDrawerPanel(
                onPick: _open,
                // The page is where the drawer's own header row leads, so on
                // this screen the row closes the drawer instead of pushing a
                // second copy of the page. The row stays: a drawer that grows
                // and loses an entry as the reader moves reads as two lists.
                onOpenModules: () => setState(() => _panelOpen = false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The project the reader has open, at the head of the page: its name, its
/// state, when it was last written and how many modules it holds.
///
/// Every number here comes from the project itself - the name, `modified` and
/// the modules map the workbook wrote. A count typed into a screen is a number
/// nobody computed, and the first thing a reader does with it is trust it.
class _ProjectHeader extends StatelessWidget {
  const _ProjectHeader({required this.project});

  final Project project;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final edited =
        '${project.modified.year}-'
        '${project.modified.month.toString().padLeft(2, '0')}-'
        '${project.modified.day.toString().padLeft(2, '0')}';
    return Container(
      key: const ValueKey('modules-project-header'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 20,
                padding: const EdgeInsetsDirectional.only(start: 6, end: 9),
                decoration: BoxDecoration(
                  color: p.hairline.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: p.muted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tr('NO RESULTS YET'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${trf('Last edited {0}', [edited])} · '
            '${trf('{0} modules', ['${project.modules.length}'])}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              color: p.mutedDeep,
            ),
          ),
        ],
      ),
    );
  }
}

/// No project open: one line that says so, and the way to start one. Not an
/// empty page under a header that says nothing.
class _NoProject extends StatelessWidget {
  const _NoProject({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      key: const ValueKey('modules-no-project'),
      children: [
        Expanded(
          child: Text(
            tr('No project open'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 12,
              color: p.muted,
            ),
          ),
        ),
        const SizedBox(width: 10),
        GestureDetector(
          key: const ValueKey('modules-add-project'),
          onTap: onAdd,
          child: Container(
            height: 36,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: p.brand,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              tr('Add project'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.ground,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The book on a card whose module has a design guide: every step, its clause
/// and its page, opened from the module rather than from inside the screen.
class _GuideButton extends StatelessWidget {
  const _GuideButton({required this.entry});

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

/// The guides one module's card can open, when it has more than one.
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
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 12,
                letterSpacing: track(0.8),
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
                              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
                              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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

/// A group's name, and how many modules it holds.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group, required this.count});

  final NavGroup group;
  final int count;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Text(
          group.label(context),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9,
            letterSpacing: track(1.6),
            fontWeight: FontWeight.w700,
            color: p.mutedDeep,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Container(height: 1, color: p.hairline)),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9,
            fontWeight: FontWeight.w700,
            color: p.mutedDeep,
          ),
        ),
      ],
    );
  }
}

/// The cards in two columns, the way the app lays out its material cards: an
/// odd last card keeps its half width rather than stretching across the screen.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.entries, required this.onOpen});

  final List<NavEntry> entries;
  final ValueChanged<NavEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < entries.length; i += 2) {
      final left = entries[i];
      final right = i + 1 < entries.length ? entries[i + 1] : null;
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
      rows.add(
        SizedBox(
          height: 92,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ModuleCard(entry: left, onOpen: onOpen),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: right == null
                    ? const SizedBox.shrink()
                    : _ModuleCard(entry: right, onOpen: onOpen),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

/// One module: the mark it draws, its name, and the ink it answers to.
///
/// The mark is the module's own glyph, drawn in the module's ink, so the card
/// says what the module works out and not only what it is called. The name is
/// the card's meaning; the ink is how the same module is found again on its
/// screen. A card whose screen is not built says "planned" in words, because a
/// dimmed card alone would leave the reader guessing.
class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.entry, required this.onOpen});

  final NavEntry entry;
  final ValueChanged<NavEntry> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final built = entry.built;
    final ink = built ? ModuleInk.on(entry.ink, p) : p.mutedDeep;
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: ValueKey('module-card-${entry.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: built ? () => onOpen(entry) : null,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
          // The module card carries its surface and nothing else: no border,
          // no shadow. The project header above it keeps its own hairline,
          // because that one is a panel rather than one of thirty-four cards.
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: built ? ink.withValues(alpha: 0.12) : p.ground,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: built ? ink.withValues(alpha: 0.28) : p.hairline,
                      ),
                    ),
                    child: Center(
                      child: ModuleGlyph(
                        glyphOf(entry.id),
                        size: 28,
                        dim: !built,
                        accent: built ? ink : null,
                      ),
                    ),
                  ),
                  const Spacer(),
                  ModuleDoneMark(
                    key: ValueKey('module-done-${entry.id}'),
                    state: entry.state,
                  ),
                  if (guideForModule(entry.id) != null) ...[
                    const SizedBox(width: 2),
                    _GuideButton(entry: entry),
                  ],
                  if (!built) ...[
                    const SizedBox(width: 6),
                    Text(
                      tr('planned'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 8,
                        letterSpacing: track(0.6),
                        fontWeight: FontWeight.w700,
                        color: p.mutedDeep,
                      ),
                    ),
                  ],
                ],
              ),
              const Spacer(),
              Text(
                tr(entry.title),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11.5,
                  height: lineHeight(1.15),
                  fontWeight: FontWeight.w600,
                  color: built ? p.ink : p.mutedDeep,
                ),
              ),
              const SizedBox(height: 7),
              // The ink, as a bar the eye can find in the list and on the
              // screen it belongs to. Never the only thing the card says.
              Container(
                width: 20,
                height: 3,
                decoration: BoxDecoration(
                  color: built ? ink : p.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mark a module draws, by id.
///
/// A table, not a fallback: the glyph is the module's subject, so a module with
/// no mark would be a card with a stranger's picture on it. The default is the
/// generic diagram, which is what an unlisted module is.
GlyphKind glyphOf(String id) => switch (id) {
  'beams' => GlyphKind.beam,
  'slabs' => GlyphKind.slab,
  'punching' => GlyphKind.punch,
  'columns' => GlyphKind.column,
  'walls' => GlyphKind.wall,
  'footings' => GlyphKind.footing,
  'pile-cap' => GlyphKind.pileCap,
  'combined-footing' => GlyphKind.footing,
  'stairs' => GlyphKind.slab,
  'ribbed' => GlyphKind.slab,
  'rigid-frame' => GlyphKind.frame,
  'inputs' => GlyphKind.diagram,
  'loads' => GlyphKind.loads,
  'wind' => GlyphKind.wind,
  'seismic' => GlyphKind.seismic,
  'building' => GlyphKind.frame,
  'plan' => GlyphKind.diagram,
  'layout' => GlyphKind.diagram,
  'levels' => GlyphKind.levels,
  'load-chain' => GlyphKind.chain,
  'analysis' => GlyphKind.analysis,
  'frame-loads' => GlyphKind.loads,
  'straining-actions' => GlyphKind.analysis,
  'influence' => GlyphKind.influence,
  'charts' => GlyphKind.chart,
  'geotech' => GlyphKind.borehole,
  'aggregate' => GlyphKind.aggregate,
  'schedules' => GlyphKind.schedule,
  'bar-schedules' => GlyphKind.schedule,
  'reports' => GlyphKind.reports,
  'tools' => GlyphKind.tools,
  'projects' => GlyphKind.tools,
  'settings' => GlyphKind.tools,
  'about' => GlyphKind.tools,
  _ => GlyphKind.diagram,
};
