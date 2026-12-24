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

import 'aggregate_screen.dart';
import 'analysis_screen.dart';
import 'app_route.dart';
import 'charts_screen.dart';
import 'design/iso_frame.dart';
import 'design/module_glyphs.dart';
import 'design/tokens.dart';
import 'frame_actions_screen.dart';
import 'frame_loads_screen.dart';
import 'geotech_screen.dart';
import 'influence/influence_screen.dart';
import 'levels_screen.dart';
import 'load_chain_screen.dart';
import 'loads_screen.dart';
import 'l10n.dart';
import 'portal_frame_screen.dart';
import 'punching_screen.dart';
import 'seismic_screen.dart';
import 'source_ref.dart';
import 'wind_screen.dart';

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
    required this.source,
    required this.open,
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
  final SourceRef source;

  /// The screen behind the entry.
  final WidgetBuilder open;
}

class _Group {
  const _Group(this.label, this.note, this.entries);
  final String label;
  final String note;
  final List<ToolEntry> entries;
}

/// The section, in three groups: the analysis, the loads that feed it, and the
/// calculations and charts that stand on their own.
///
/// Built per build rather than held in a top-level final: a source reference is
/// the app's own words and follows the page's language, and a list built once
/// would keep the language it happened to be built in.
List<_Group> _toolGroups() => [
  _Group(
    'Structural analysis',
    'The frame, solved and drawn, before anything is designed on it.',
    [
      ToolEntry(
        id: 'analysis',
        title: 'Analysis',
        subtitle: 'The frame, line by line',
        glyph: GlyphKind.analysis,
        icon: Icons.account_tree_outlined,
        accent: 'other',
        source: SourceRef.method(tr('stiffness solution')),
        open: (_) => const AnalysisScreen(),
      ),
      ToolEntry(
        id: 'straining-actions',
        title: 'Straining actions',
        subtitle: 'M, Q and N on the frame',
        glyph: GlyphKind.diagram,
        icon: Icons.multiline_chart,
        accent: 'other',
        source: SourceRef.method(tr('the same solution')),
        open: (_) => const FrameActionsScreen(),
      ),
      ToolEntry(
        id: 'rigid-frame',
        title: 'Standalone rigid frame',
        subtitle: 'One bay, one storey, monolithic joint',
        glyph: GlyphKind.frame,
        icon: Icons.crop_portrait,
        accent: 'other',
        source: const SourceRef.code('6-6-1', page: '6-64'),
        open: (_) => const PortalFrameScreen(),
      ),
      ToolEntry(
        id: 'influence',
        title: 'Influence lines',
        subtitle: 'N, Q, M at a section, and the unit-load line',
        glyph: GlyphKind.influence,
        icon: Icons.timeline,
        accent: 'other',
        source: SourceRef.method(tr('unit-load theorem')),
        open: (_) => const InfluenceScreen(),
      ),
    ],
  ),
  _Group(
    'Loads',
    'What the building carries, before a member is sized for it.',
    [
      ToolEntry(
        id: 'frame-loads',
        title: 'Frame loads',
        subtitle: 'Every load, and the joint it lands on',
        glyph: GlyphKind.loads,
        icon: Icons.download_outlined,
        accent: 'beam',
        source: SourceRef.method(tr("the project's loads")),
        open: (_) => const FrameLoadsScreen(),
      ),
      ToolEntry(
        id: 'loads',
        title: 'Loads',
        subtitle: 'Self weight, finishes, live',
        glyph: GlyphKind.slab,
        icon: Icons.layers_outlined,
        accent: 'slab',
        source: SourceRef.entered(tr('the unit weights he enters')),
        open: (_) => const LoadsScreen(),
      ),
      ToolEntry(
        id: 'wind',
        title: 'Wind',
        subtitle: 'ECP 201-2012 ch. 7: V, q, k, pressure',
        glyph: GlyphKind.wind,
        icon: Icons.air,
        accent: 'wall',
        source: const SourceRef.code201('chapter 7'),
        open: (_) => const WindScreen(),
      ),
      ToolEntry(
        id: 'seismic',
        title: 'Seismic',
        subtitle: 'The zone to the base shear',
        glyph: GlyphKind.seismic,
        icon: Icons.vibration,
        accent: 'wall',
        source: const SourceRef.code201('chapter 8'),
        open: (_) => const SeismicScreen(),
      ),
      ToolEntry(
        id: 'load-chain',
        title: 'Load chain',
        subtitle: 'Slab to beam to column to soil',
        glyph: GlyphKind.chain,
        icon: Icons.link,
        accent: 'schedule',
        source: SourceRef.method(tr('the load path sum')),
        open: (_) => const LoadChainScreen(),
      ),
    ],
  ),
  _Group(
    'Calculations and charts',
    'The checks that stand on their own, and the diagrams they are read on.',
    [
      ToolEntry(
        id: 'punching',
        title: 'Punching',
        subtitle: 'Critical perimeter, both methods',
        glyph: GlyphKind.punch,
        icon: Icons.adjust,
        accent: 'footing',
        source: const SourceRef.code('4-2-2-3', page: '4-25'),
        open: (_) => const PunchingScreen(),
      ),
      ToolEntry(
        id: 'charts',
        title: 'Charts',
        subtitle: 'The interaction diagram, live',
        glyph: GlyphKind.chart,
        icon: Icons.insights,
        accent: 'column',
        source: SourceRef.method(tr('the design section')),
        open: (_) => const ChartsScreen(),
      ),
      ToolEntry(
        id: 'aggregate',
        title: 'Aggregate',
        subtitle: 'Size, type, clear spacing',
        glyph: GlyphKind.aggregate,
        icon: Icons.grain,
        accent: 'other',
        source: const SourceRef.code('7-3-3-1', page: '7-6'),
        open: (_) => const AggregateScreen(),
      ),
      ToolEntry(
        id: 'levels',
        title: 'Levels',
        subtitle: 'The benchmark and the survey',
        glyph: GlyphKind.levels,
        icon: Icons.height,
        accent: 'other',
        source: SourceRef.entered(tr('the benchmark and the readings')),
        open: (_) => const LevelsScreen(),
      ),
      ToolEntry(
        id: 'geotech',
        title: 'Geotech',
        subtitle: 'Boreholes and piles',
        glyph: GlyphKind.borehole,
        icon: Icons.terrain_outlined,
        accent: 'footing',
        source: SourceRef.entered(tr('the boreholes')),
        open: (_) => const GeotechScreen(),
      ),
    ],
  ),
];

/// The section, reachable from the home page's bar and from its page grid.
class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.ground,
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
            Positioned.fill(
              child: CustomPaint(painter: SheetGrid(color: p.grid)),
            ),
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
                    const _ToolsHeader(),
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
                    _ToolsFooter(count: _count()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _count() =>
      _toolGroups().fold(0, (sum, group) => sum + group.entries.length);
}

class _ToolsHeader extends StatelessWidget {
  const _ToolsHeader();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            BackButton(color: p.ink),
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                tr('Tools'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            Container(
              width: 32,
              height: 32,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: MColors.blue500.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const ModuleGlyph(GlyphKind.tools, size: 26),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'Everything that helps work a number out, and is not the design of '
            'a member.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 11,
            height: 1.4,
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
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                letterSpacing: 1.8,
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
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 10,
            height: 1.3,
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
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: p.card,
            border: Border.all(color: p.hairline),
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
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      tr(entry.subtitle),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 10,
                        height: 1.25,
                        color: p.mutedDeep,
                      ),
                    ),
                    const SizedBox(height: 2),
                    // Where the number comes from, and nothing else: one line,
                    // because the sentence above it already said what the tool
                    // does.
                    Text(
                      entry.source.line,
                      // Keyed so a test can hold the section to one source
                      // line per entry: an entry without one is a number
                      // asking to be trusted.
                      key: ValueKey('tools-source-${entry.id}'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 9.5,
                        height: 1.25,
                        color: entry.source.colour(p),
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
  const _ToolsFooter({required this.count});

  final int count;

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
              trf(
                '{0} tools. Each one opens its own screen, and every screen '
                'keeps its own way in from the home page: this section is a '
                'second door, not a move.',
                ['$count'],
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                height: 1.4,
                color: p.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
