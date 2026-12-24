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
//     required: an entry cannot be built without a [SourceRef]. A tool that
//     prints a number with no clause beside it asks to be trusted; the ones
//     here either cite the code they implement or say plainly that they are
//     the app's own arithmetic and not a clause.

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
final List<_Group> _toolGroups = [
  _Group(
    'Structural analysis',
    'The frame, solved and drawn, before anything is designed on it.',
    [
      ToolEntry(
        id: 'analysis',
        title: 'Analysis',
        subtitle: 'The frame, line by line, storey by storey',
        glyph: GlyphKind.analysis,
        icon: Icons.account_tree_outlined,
        accent: 'other',
        // A stiffness solution is mechanics, not a clause: there is no code
        // number to cite for it and inventing one would be worse than saying
        // what it is.
        source: SourceRef.office(
          "the app's own plane-frame stiffness solution, one plane frame per "
          'grid line, solved storey by storey',
        ),
        open: (_) => const AnalysisScreen(),
      ),
      ToolEntry(
        id: 'straining-actions',
        title: 'Straining actions',
        subtitle: 'M, Q and N on the frame, enveloped over the live patterns',
        glyph: GlyphKind.diagram,
        icon: Icons.multiline_chart,
        accent: 'other',
        source: SourceRef.office(
          'the same solver, enveloped over the live-load patterns: no clause '
          'prints an envelope, the combinations are the code and the diagram '
          'is the solution',
        ),
        open: (_) => const FrameActionsScreen(),
      ),
      ToolEntry(
        id: 'rigid-frame',
        title: 'Standalone rigid frame',
        subtitle: 'One bay, one storey, monolithic joint',
        glyph: GlyphKind.frame,
        icon: Icons.crop_portrait,
        accent: 'other',
        source: const SourceRef.code(
          '6-6-1',
          page: '6-64',
          note: 'the joint: k_j from table (6-15)',
        ),
        open: (_) => const PortalFrameScreen(),
      ),
      ToolEntry(
        id: 'influence',
        title: 'Influence lines',
        subtitle: 'N, Q and M at a section, and the unit-load line for each',
        glyph: GlyphKind.influence,
        icon: Icons.timeline,
        accent: 'other',
        source: SourceRef.office(
          'the unit-load theorem: an influence line is mechanics, not a code '
          'check, and no clause of the code prints one',
        ),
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
        subtitle: 'Every load on its own line, and the joint it lands on',
        glyph: GlyphKind.loads,
        icon: Icons.download_outlined,
        accent: 'beam',
        source: SourceRef.office(
          "the project's own loads and the code's factors, printed line by "
          'line: the arithmetic is this app\'s',
        ),
        open: (_) => const FrameLoadsScreen(),
      ),
      ToolEntry(
        id: 'loads',
        title: 'Loads',
        subtitle: 'Areal loads: self weight, finishes, partitions, live',
        glyph: GlyphKind.slab,
        icon: Icons.layers_outlined,
        accent: 'slab',
        source: SourceRef.office(
          'computed from the densities and thicknesses the project holds, not '
          'read from a table',
        ),
        open: (_) => const LoadsScreen(),
      ),
      ToolEntry(
        id: 'wind',
        title: 'Wind',
        subtitle: 'ECP 201-2012 ch. 7: V, q, k, the pressure',
        glyph: GlyphKind.wind,
        icon: Icons.air,
        accent: 'wall',
        source: const SourceRef.code201(
          'chapter 7',
          note: 'tables (7-2), (7-3)',
        ),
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
        subtitle:
            'Slab to beam to column to soil, one graph read from two ends',
        glyph: GlyphKind.chain,
        icon: Icons.link,
        accent: 'schedule',
        source: SourceRef.office(
          'the sum along the path the project draws: every edge is a number '
          'the screens above produced',
        ),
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
        subtitle: 'Critical perimeter, both methods, with the moment',
        glyph: GlyphKind.punch,
        icon: Icons.adjust,
        accent: 'footing',
        source: const SourceRef.code('4-2-2-3', page: '4-25'),
        open: (_) => const PunchingScreen(),
      ),
      ToolEntry(
        id: 'charts',
        title: 'Charts',
        subtitle: 'The interaction diagram, drawn from the design engine',
        glyph: GlyphKind.chart,
        icon: Icons.insights,
        accent: 'column',
        source: SourceRef.office(
          "the section model the design path carries: the curve is computed "
          'from the same block and steel as the column row',
        ),
        open: (_) => const ChartsScreen(),
      ),
      ToolEntry(
        id: 'aggregate',
        title: 'Aggregate',
        subtitle: 'Size, type and the clear spacing between bars',
        glyph: GlyphKind.aggregate,
        icon: Icons.grain,
        accent: 'other',
        source: const SourceRef.code('7-3-3-1', page: '7-6'),
        open: (_) => const AggregateScreen(),
      ),
      ToolEntry(
        id: 'levels',
        title: 'Levels',
        subtitle: 'The benchmark and the survey every elevation hangs off',
        glyph: GlyphKind.levels,
        icon: Icons.height,
        accent: 'other',
        source: SourceRef.office(
          'the survey arithmetic: instrument height and reduced levels from '
          'the readings he enters',
        ),
        open: (_) => const LevelsScreen(),
      ),
      ToolEntry(
        id: 'geotech',
        title: 'Geotech',
        subtitle: 'The boreholes and the piles the capacity is read from',
        glyph: GlyphKind.borehole,
        icon: Icons.terrain_outlined,
        accent: 'footing',
        source: SourceRef.entered(
          'the boreholes he enters: a capacity is a geotechnical input, not a '
          'code value',
        ),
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
              // A column, not a lazy list: the section is fourteen cards and a
              // reader scrolls it whole. A lazy list would also mean half the
              // entries do not exist until they are scrolled to, which is how a
              // test that counts the doors counts seven.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _ToolsHeader(),
                    const SizedBox(height: 18),
                    for (final group in _toolGroups) ...[
                      _GroupHeader(label: group.label, note: group.note),
                      const SizedBox(height: 10),
                      for (final entry in group.entries) ...[
                        _ToolCard(entry: entry),
                        const SizedBox(height: 9),
                      ],
                      const SizedBox(height: 16),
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
      _toolGroups.fold(0, (sum, group) => sum + group.entries.length);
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
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            Container(
              width: 34,
              height: 34,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: MColors.blue500.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const ModuleGlyph(GlyphKind.tools, size: 26),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'Everything that helps work a number out, and is not the design of '
            'a member: the analysis, the loads that feed it, the checks and the '
            'charts.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 11.5,
            height: 1.45,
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
                fontSize: 10.5,
                letterSpacing: 2.0,
                fontWeight: FontWeight.w700,
                color: p.muted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Container(height: 1, color: p.hairline)),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          tr(note),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 10.5,
            height: 1.35,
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
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).push(appRoute<void>(entry.open)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 11, 9, 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: p.card,
            border: Border.all(color: p.hairline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The drawing, in a chip of the entry's own colour: at 34 px the
              // hairline alone reads as a faint mark, and the chip is what
              // gives the row a head without making the card taller.
              Container(
                width: 46,
                height: 46,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ModuleGlyph(entry.glyph, size: 34, accent: accent),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            tr(entry.title),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: const ['NotoSansArabic'],
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                              color: p.ink,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(entry.icon, size: 15, color: accent),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tr(entry.subtitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 10.5,
                        height: 1.35,
                        color: p.mutedDeep,
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Where the numbers come from. Required on the entry, so a
                    // tool cannot be added to the section without it.
                    SourceLine(entry.source, dense: true),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4, top: 13),
                child: Icon(
                  // The arrow points the way the page reads: towards the next
                  // screen on the right in English, on the left in Arabic.
                  isArabic ? Icons.chevron_left : Icons.chevron_right,
                  size: 16,
                  color: p.muted,
                ),
              ),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 15, color: p.muted),
          const SizedBox(width: 8),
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
