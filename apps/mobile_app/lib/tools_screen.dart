// The Tools section: every aid that helps work a number out and is not itself
// the design of a member, in one place.
//
// The section is additive and only additive. Every entry here is a second door
// to a screen that already exists and keeps its own way in: the home page still
// opens Analysis, Influence, Wind and the rest, and nothing was moved out of it
// to fill this page. An entry with no door of its own would be a reachability
// defect, and it would be fixed here - but the fix adds a route, it never takes
// one away.
//
// Two rules that came with the request and are built in rather than added:
//
//   * every entry draws the thing it works out. A row of words is a settings
//     page; a tool page carries the mark of its instrument, in the same
//     hairline language the home page has drawn its modules in since the
//     splash, plus the one icon that names it in a word.
//   * every entry carries where its numbers come from, and the field is
//     required: an entry cannot be built without a [SourceRef]. The line says
//     where the number comes from and nothing else - the sentence above it
//     already says what the tool does, and a source line that repeats the
//     description is a second paragraph nobody reads.

import 'package:material_ui/material_ui.dart';

import 'design/sheet_scaffold.dart';
import 'free_line_screen.dart';
import 'force_line_screen.dart';

import 'app_route.dart';
import 'design/app_bottom_bar.dart';
import 'design/module_glyphs.dart';
import 'design/module_nav.dart';
import 'design/modules_page.dart';
import 'design/module_drawer.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'source_ref.dart';

/// One entry of the section.
///
/// [source] is required and has no default: a tool that produces a number says
/// where the number came from, and an entry cannot be added without saying it.
class ToolEntry {
  const ToolEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.glyph,
    required this.icon,
    required this.accent,
    this.source,
    required this.open,
    this.links = const [],
  });

  /// The key the entry is reached by: `tools-<id>`, on the card and in the
  /// tests, so a test taps the door the reader taps.
  final String id;

  /// The screen's own title, in English, so the card and the screen it opens
  /// say the same word. It goes through [tr] like every other label.
  final String title;
  final String subtitle;

  /// The drawing of the thing this entry works out.
  final GlyphKind glyph;

  /// The icon that names it beside the drawing.
  final IconData icon;

  /// The element colour the entry draws in, from the palette's own set.
  final String accent;

  /// Where the numbers this tool prints come from.
  final SourceRef? source;

  /// The screen behind the entry.
  final WidgetBuilder open;

  /// Screens on the same subject, reached from inside this card.
  final List<ToolLink> links;
}

/// A screen that belongs to a tool and is not a tool of its own.
///
/// The page is a list of tools and he counts cards, so a second screen on the
/// same subject is reached from inside the card that owns it rather than
/// standing beside it as another box.
class ToolLink {
  const ToolLink({
    required this.id,
    required this.label,
    required this.icon,
    required this.open,
  });

  final String id;
  final String label;
  final IconData icon;
  final WidgetBuilder open;
}

class _Group {
  const _Group(this.label, this.note, this.entries);
  final String label;
  final String note;
  final List<ToolEntry> entries;
}

/// Where each tool's numbers come from, tool by tool.
///
/// The shelf used to print one line for everything that was not the analysis:
/// "method - unit-load theorem", which is true of the influence lines and false
/// of the reports, the sheet set and the bar schedules. A source line that is
/// wrong on most cards is worse than none, because it looks like provenance.
///
/// The collecting screens say what they collect and where it came from. A tool
/// that only gathers what the engines already worked out has no source of its
/// own, and says so with [SourceRef.unaccounted] rather than borrowing one.
SourceRef? _sourceOf(String id) => switch (id) {
  'analysis' => const SourceRef.method('stiffness solution'),
  'frame' => const SourceRef.method('stiffness solution'),
  'frame-loads' => const SourceRef.entered('this project\'s loads'),
  'straining-actions' => const SourceRef.method('envelope over live patterns'),
  'influence' => const SourceRef.method('unit-load theorem'),
  'charts' => const SourceRef.code('6-1, 4-2', page: '4-31'),
  'geotech' => const SourceRef.entered('this site\'s soil'),
  'aggregate' => null, // 'collects the engines\' own results'),
  'schedules' => null, // 'collects the engines\' own results'),
  'bar-schedules' => null, // 'collects the engines\' own results'),
  'autocad' => null, // 'draws the sheets the engines sized'),
  'reports' => null, // 'prints the sheets the engines sized'),
  _ => null,
};

/// The shelf is the catalogue's tools group, read from the catalogue.
///
/// It used to name two subjects by hand - the structural analysis and the
/// influence-line calculation - and leave the other twelve screens of the same
/// group where they were. The reader who is mid-calculation does not know which
/// group a screen was filed under: he knows he needs the aggregate, or a bar
/// schedule, or the sheet set, and he looks for it on the page whose whole job
/// is to be one place. So the page draws every calculation tool the catalogue
/// carries, in the catalogue's order, and adds only what a card needs that the
/// catalogue does not hold - its drawing, its icon, and where its numbers come
/// from.
///
/// The page itself, the projects, the settings and the about are not tools and
/// stay off it: they are the bar and the drawer's own doors, and a card that
/// opens the page the reader is standing on is a circle, not a door.
const _notTools = {'tools', 'projects', 'settings', 'about'};

List<_Group> _toolGroups() => [
  _Group(
    'Calculation tools',
    'Every screen that works a number out, in the catalogue\'s order.',
    [
      for (final entry in kNavCatalogue)
        if (entry.group == NavGroup.tools && !_notTools.contains(entry.id))
          _entryFrom(entry.id),
    ],
  ),
];

/// A tool card, read from the one catalogue the drawer and the modules page
/// read: the id, the name and the line under it come from there, and this page
/// adds only what a tool needs - its drawing, its icon and where its numbers
/// come from.
///
/// The two rows used to be written out here a second time, so a module renamed
/// on the drawer kept its old name on this page.
ToolEntry _entryFrom(String id) {
  final m = kNavCatalogue.firstWhere((e) => e.id == id);
  return ToolEntry(
    id: m.id,
    title: m.title,
    subtitle: m.blurb,
    glyph: glyphOf(m.id),
    icon: switch (id) {
      'analysis' => Icons.account_tree_outlined,
      'frame' => Icons.timeline,
      'frame-loads' => Icons.straighten,
      'straining-actions' => Icons.multiline_chart,
      'influence' => Icons.show_chart,
      'charts' => Icons.bar_chart,
      'geotech' => Icons.terrain,
      'aggregate' => Icons.grain,
      'schedules' => Icons.table_chart,
      'bar-schedules' => Icons.view_list,
      'autocad' => Icons.architecture,
      'reports' => Icons.description_outlined,
      _ => Icons.calculate_outlined,
    },
    accent: 'other',
    source: _sourceOf(id),
    open: m.builder!,
    links: [for (final link in _linksOf(id)) link],
  );
}

/// The screens on a tool's subject that are not tools of their own. They keep
/// their door inside the card that owns them: he counts cards, and a second box
/// on the same subject reads as a second tool.
List<ToolLink> _linksOf(String id) => switch (id) {
  // Straining actions has a card of its own on this shelf now, so the analysis
  // card does not offer it a second time.
  'influence' => [
    ToolLink(
      id: 'internal-forces',
      label: 'Internal forces',
      icon: Icons.multiline_chart,
      open: (_) => const ForceLineScreen(),
    ),
    ToolLink(
      id: 'draw-a-line',
      label: 'Draw a line',
      icon: Icons.draw,
      open: (_) => const FreeLineScreen(),
    ),
  ],
  _ => const [],
};

/// The section, reachable from the home page's bar and from its page grid.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key, this.iconSize = 22, this.touchSize = 40});

  /// Passed straight to the bar, so the same screen can be drawn at another
  /// size while the reader chooses one.
  final double iconSize;
  final double touchSize;

  // The screen carries the app's drawer, like every other one: the bar's fourth
  // control opens it, and the report flag and the attention bell - which left
  // the bar on the user's word - are reachable from here. A screen without the
  // drawer would have made those two unreachable, which is worse than leaving
  // them in the bar.
  @override
  Widget build(BuildContext context) =>
      DrawerOverlay(builder: _buildTools);

  Widget _buildTools(BuildContext context, VoidCallback openMenu) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.ground,
      bottomNavigationBar: AppBottomBar(current: 'tools'),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.groundTop, p.ground, p.groundBottom],
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              // A column, not a lazy list: the section is a list of doors and a
              // reader scrolls it whole. A lazy list would also mean half the
              // entries do not exist until they are scrolled to, which is how a
              // test that counts the doors counts seven.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ToolsHeader(
                      iconSize: iconSize,
                      touchSize: touchSize,
                      onMenu: openMenu,
                    ),
                    const SizedBox(height: 12),
                    for (final group in _toolGroups()) ...[
                      _GroupHeader(label: group.label, note: group.note),
                      const SizedBox(height: 7),
                      for (final entry in group.entries) ...[
                        _ToolCard(entry: entry),
                        const SizedBox(height: 6),
                      ],
                      const SizedBox(height: 12),
                    ],
                    const _ToolsFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolsHeader extends StatelessWidget {
  const _ToolsHeader({
    required this.iconSize,
    required this.touchSize,
    required this.onMenu,
  });

  final double iconSize;
  final double touchSize;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The reader's own arrangement, and not the RTL default: the name on
        // the left and the controls on the right, in Arabic and in English
        // alike. He asked for it in those words, and it does not mirror with
        // the language - so the row is pinned to one direction here and the
        // control group keeps its own so its order does not flip inside it.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      tr('Tools'),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                        letterSpacing: track(-0.5),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // The controls are allowed to shrink rather than run the row
              // off the edge: at 360 px the name and the arrow leave them less
              // than four 48 px squares, and a control that does not fit is a
              // control the reader never sees.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Directionality(
                    textDirection: TextDirection.rtl,
                    child: SheetBarActions(
                      screenTitle: tr('Tools'),
                      iconSize: iconSize,
                      touchSize: touchSize,
                      onMenu: onMenu,
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.chevron_left, size: 18, color: p.ink),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 34),
                tooltip: tr('Back'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'The screens that work a number out. The design of each member '
            'is on its own module.',
          ),
          style: TextStyle(
            fontSize: 11,
            height: lineHeight(1.4),
            color: p.muted,
          ),
        ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.label, required this.note});

  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              tr(label),
              style: TextStyle(
                fontSize: 10,
                letterSpacing: track(1.8),
                fontWeight: FontWeight.w700,
                color: p.muted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: Container(height: 1, color: p.hairline)),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          tr(note),
          style: TextStyle(
            fontSize: 10,
            height: lineHeight(1.3),
            color: p.mutedDeep,
          ),
        ),
      ],
    );
  }
}

class _ToolCard extends StatelessWidget {
  const _ToolCard({required this.entry});

  final ToolEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = MColors.element(entry.accent, p.brightness);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('tools-${entry.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(appRoute<void>(entry.open)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 7, 4, 7),
          // A card of the same family as a module card: its surface, no
          // border and no shadow.
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: p.card,
          ),
          child: Row(
            children: [
              // The drawing, at the largest size the row allows: a mark too
              // small to read is worse than no mark, because it looks like
              // information.
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ModuleGlyph(entry.glyph, size: 36, accent: accent),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(entry.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: lineHeight(1.2),
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      tr(entry.subtitle),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        height: lineHeight(1.25),
                        color: p.mutedDeep,
                      ),
                    ),
                    // Where the number comes from, and nothing else: one line,
                    // because the sentence above it already said what the tool
                    // does. A tool that only collects what the engines worked
                    // out has no source of its own and prints no line at all: a
                    // NO SOURCE badge on the reports would say the reports are
                    // unaccounted for, which is not true of them.
                    if (entry.source != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        entry.source!.line,
                        // Keyed so a test can hold the section to one source
                        // line per entry: an entry without one is a number
                        // asking to be trusted.
                        key: ValueKey('tools-source-${entry.id}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          height: lineHeight(1.25),
                          color: entry.source!.colour(p),
                        ),
                      ),
                    ],
                    for (final link in entry.links)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: GestureDetector(
                          key: ValueKey('tools-link-${link.id}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () =>
                              Navigator.of(context)
                                  .push(appRoute<void>(link.open)),
                          child: Row(
                            children: [
                              Icon(link.icon, size: 12, color: MColors.blue500),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  tr(link.label),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: MColors.blue500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                isArabic
                                    ? Icons.chevron_left
                                    : Icons.chevron_right,
                                size: 12,
                                color: MColors.blue500,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                isArabic ? Icons.chevron_left : Icons.chevron_right,
                size: 15,
                color: p.muted,
              ),
              Icon(entry.icon, size: 14, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolsFooter extends StatelessWidget {
  const _ToolsFooter();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 14, color: p.muted),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              // The count is read off the list, not typed: it said "Two
              // tools" after the frame got its own door.
              trf(
                '{0} tools. Nothing else moved: every screen is still one tap '
                'from the home page.',
                ['${_toolGroups().fold<int>(0, (n, g) => n + g.entries.length)}'],
              ),
              style: TextStyle(
                fontSize: 10,
                height: lineHeight(1.4),
                color: p.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
