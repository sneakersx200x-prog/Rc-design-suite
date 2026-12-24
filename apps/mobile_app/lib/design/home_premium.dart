import 'dart:io';
// Home, drawn on the splash's sheet: the same hairlines, the same blueprint
// grid, the same dimension and bubble vocabulary. The project card carries a
// miniature of the elevation, the tiles carry drawn marks, and every module
// says plainly whether it is built.
//
// Honesty rules that survive the styling: a module that is not built is dimmed
// and says NOT AVAILABLE, and the only verdict words on the screen are the
// sheet's own.

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../influence/influence_screen.dart';
import '../levels_screen.dart';
import '../load_chain_screen.dart';

import '../app_route.dart';
import '../project_verdict.dart';
import '../guide_steps.dart';
import '../app_state.dart';
import '../tools_screen.dart';
import '../model_3d_screen.dart';
import '../l10n.dart';
import '../beams_screen.dart';
import '../ownership.dart';
import '../project_store.dart';
import '../projects_screen.dart';
import '../bar_schedules_screen.dart';
import '../inputs_screen.dart';
import '../settings_screen.dart';
import '../column_screen.dart';
import '../schedule_screen.dart';
import '../stairs_screen.dart';
import '../walls_screen.dart';
import '../footing_screen.dart';
import '../aggregate_screen.dart';
import '../building_screen.dart';
import '../combined_footing_screen.dart';
import '../ribbed_screen.dart';
import '../geotech_screen.dart';
import '../pile_cap_screen.dart';
import '../slab_screen.dart';
import '../punching_screen.dart';
import '../portal_frame_screen.dart';
import 'module_glyphs.dart';
import '../loads_screen.dart';
import '../seismic_screen.dart';
import '../wind_screen.dart';
import '../plan_screen.dart';
import 'tokens.dart';
import '../reports_screen.dart';
import '../analysis_screen.dart';
import '../charts_screen.dart';
import '../app_identity.dart';

/// The screens that have not moved to the new design yet keep the reading
/// direction they were built in, so nothing half-migrated ships.
class _Legacy extends StatelessWidget {
  const _Legacy(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Directionality(textDirection: TextDirection.rtl, child: child);
}

/// Every module the app plans to carry, built or not. The denominator of the
/// built count comes from here and from nowhere else: counted from the tiles on
/// screen it grew with every module added, so "11 / 11" read as finished while
/// Mix, Chart, Warnings and the analysis module were still missing. It is top
/// level so the test can hold the counter to it instead of to a copy of 18.
const int kPlannedModules = 18;

class HomePremium extends StatefulWidget {
  const HomePremium({super.key, this.projectName, this.verdict});

  final String? projectName;
  final String? verdict;

  @override
  State<HomePremium> createState() => _HomePremiumState();
}

class _HomePremiumState extends State<HomePremium> {
  /// The open project, when one is loaded. Nothing is persisted here: the
  /// workbook stays the reference for every result.
  String? get projectName => widget.projectName;

  /// The sheet's own status word, verbatim, when a project is open.
  String? get verdict => widget.verdict;

  // The status word is what the code does, not what we hope it does. Only the
  // beam screen reads its numbers through the workbook's own formulas; the four
  // engines beside it are rebuilt in the app and checked against the sheet's
  // cached results, which is a different claim.

  static final List<_Module> _modules = [
    // The reference's own order, tile by tile, right to left: the design
    // modules first, then the loads, then the analysis, then the drawings and
    // the outputs. One grid, and every tile carries a drawing of its element.
    _Module(
      'beams',
      'Beams',
      '',
      GlyphKind.beam,
      _Engine.ownEngine,
      (_) => const BeamsScreen(),
    ),
    _Module(
      'slabs',
      'Slabs',
      '',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const SlabScreen(),
    ),
    _Module(
      'punching',
      'Punching',
      '',
      GlyphKind.punch,
      _Engine.ownEngine,
      (_) => const PunchingScreen(),
    ),
    _Module(
      'columns',
      'Columns',
      '',
      GlyphKind.column,
      _Engine.ownEngine,
      (_) => const _Legacy(ColumnScreen()),
    ),
    _Module(
      'rigid-frame',
      'Rigid frame',
      '',
      GlyphKind.frame,
      _Engine.ownEngine,
      (_) => const PortalFrameScreen(),
    ),
    _Module(
      'walls',
      'Walls',
      '',
      GlyphKind.wall,
      _Engine.ownEngine,
      (_) => const WallsScreen(),
    ),
    _Module(
      'footings',
      'Footings',
      '',
      GlyphKind.footing,
      _Engine.ownEngine,
      (_) => const FootingScreen(),
    ),
    _Module(
      'pile-cap',
      'Pile cap',
      '',
      GlyphKind.pileCap,
      _Engine.ownEngine,
      (_) => const PileCapScreen(),
    ),
    _Module(
      'stairs',
      'Stairs',
      '',
      GlyphKind.stairs,
      _Engine.ownEngine,
      (_) => const StairsScreen(),
    ),
    _Module(
      'levels',
      'Levels',
      '',
      GlyphKind.levels,
      _Engine.ownEngine,
      (_) => const LevelsScreen(),
    ),
    _Module(
      'load-chain',
      'Load chain',
      '',
      GlyphKind.loadChain,
      _Engine.ownEngine,
      (_) => const LoadChainScreen(),
    ),
    _Module(
      'schedules',
      'Schedules',
      '',
      GlyphKind.schedule,
      _Engine.ownEngine,
      (_) => const ScheduleScreen(),
    ),
    _Module(
      'analysis',
      'Analysis',
      '',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const AnalysisScreen(),
      tool: true,
    ),
    _Module(
      'influence',
      'Influence',
      '',
      GlyphKind.influence,
      _Engine.ownEngine,
      (_) => const InfluenceScreen(),
      tool: true,
    ),
    _Module(
      'reports',
      'Reports',
      '',
      GlyphKind.reports,
      _Engine.ownEngine,
      (_) => const ReportsScreen(),
    ),
    _Module(
      'models',
      'Models',
      '',
      GlyphKind.model,
      _Engine.ownEngine,
      (_) => const Model3DScreen(),
    ),
    _Module(
      'loads',
      'Loads',
      '',
      GlyphKind.loads,
      _Engine.ownEngine,
      (_) => const LoadsScreen(),
    ),
    _Module(
      'wind',
      'Wind',
      '',
      GlyphKind.wind,
      _Engine.ownEngine,
      (_) => const WindScreen(),
    ),
    _Module(
      'seismic',
      'Seismic',
      '',
      GlyphKind.seismic,
      _Engine.ownEngine,
      (_) => const SeismicScreen(),
    ),
    _Module(
      'bars',
      'Bars',
      '',
      GlyphKind.steel,
      _Engine.ownEngine,
      (_) => const BarSchedulesScreen(),
    ),
    _Module(
      'inputs',
      'Inputs',
      '',
      GlyphKind.inputs,
      _Engine.ownEngine,
      (_) => const InputsScreen(),
    ),
    _Module(
      'plan',
      'Plan',
      '',
      GlyphKind.plan,
      _Engine.ownEngine,
      (_) => const PlanScreen(),
    ),
    _Module(
      'charts',
      'Charts',
      '',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const ChartsScreen(),
    ),
    _Module(
      'geotech',
      'Geotech',
      '',
      GlyphKind.borehole,
      _Engine.ownEngine,
      (_) => const GeotechScreen(),
    ),
    _Module(
      'aggregate',
      'Aggregate',
      '',
      GlyphKind.aggregate,
      _Engine.ownEngine,
      (_) => const AggregateScreen(),
    ),
    _Module(
      'building',
      'Building',
      '',
      GlyphKind.building,
      _Engine.ownEngine,
      (_) => const BuildingScreen(),
    ),
    _Module(
      'combined-footing',
      'Combined footing',
      '',
      GlyphKind.combinedFooting,
      _Engine.ownEngine,
      (_) => const CombinedFootingScreen(),
    ),
    _Module(
      'ribbed',
      'Ribbed',
      '',
      GlyphKind.ribbed,
      _Engine.ownEngine,
      (_) => const RibbedScreen(),
    ),
  ];

  /// The design pages he can enter now, two to a row. They are not part of his
  /// module grid, so the count on that grid stays his.

  @override
  Widget build(BuildContext context) {
    // The page prints the open project's name and, through the modules, its
    // numbers - and a project is opened, renamed or deleted on the Projects
    // list, which is pushed on top of this page. Coming back from that list
    // landed on a page that was built before the choice and was never built
    // again, so the card still carried the old name and read as the open not
    // having happened. revision is bumped on exactly those changes (a project
    // opened, created, renamed, deleted, a theme or a language), so the page
    // follows them without a restart.
    return ValueListenableBuilder<int>(
      valueListenable: AppState.instance.revision,
      builder: (context, _, _) => _page(context),
    );
  }

  Widget _page(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.ground,
      // Not const: a const child is the same instance on every rebuild, so the
      // element is never rebuilt and the bar kept the language it was first
      // built in - English labels under Arabic tiles.
      bottomNavigationBar: _Bar(),
      body: Container(
        // The gradient is the app's face. It is the palette's own three
        // grounds, so on paper it is a pale blue page shading into white and on
        // navy it is the blueprint: the same face, printed on the other stock.
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              context.palette.groundTop,
              context.palette.ground,
              context.palette.groundBottom,
            ],
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: ListView(
                // The bottom padding clears the navigation bar and adds a
                // margin, so the last row of modules is reachable in full
                // instead of being cut off mid-title.
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 132),
                children: [
                  _Header(),
                  if (AppState.instance.storageError != null) ...[
                    const SizedBox(height: 14),
                    _StorageBanner(message: AppState.instance.storageError!),
                  ],
                  const SizedBox(height: 22),
                  _Hero(
                    onTap: () =>
                        Navigator.of(context)
                            .push(appRoute<void>((_) => const Model3DScreen())),
                  ),
                  const SizedBox(height: 12),
                  _SettingsRow(),
                  const SizedBox(height: 20),
                  // The design pages he can enter now. They are not part of his
                  // eight-module grid, so the count on that grid stays his.
                  // Two to a row, the width of half the page less the gap: three
                  // and four to a row broke words in half ("Com bine d foo ting"),
                  // and a card whose title cannot be read is not a card.
                  const SizedBox(height: 26),
                  // Tools above the modules, in the same shape: his own words,
                  // "put a tools heading above the modules and the tools in the
                  // same format above them". It is one list with a flag, not a
                  // second list, so a module moved between the sections keeps
                  // its drawing, its key and its screen.
                  _Section(
                    title: tr('TOOLS'),
                    modules: [
                      for (final m in _modules)
                        if (m.tool) m,
                    ],
                  ),
                  const SizedBox(height: 22),
                  _Section(
                    title: tr('MODULES'),
                    modules: [
                      for (final m in _modules)
                        if (!m.tool) m,
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SizedBox(height: 12),
                  // The guide, then the project's verdict, last before his
                  // copyright - the order he asked for: "add the guide and
                  // pass, fail and review, right at the bottom", then "above
                  // the copyright".
                  const SizedBox(height: 16),
                  const _GuideTile(),
                  const SizedBox(height: 10),
                  const _ProjectVerdict(),
                  // His copyright closes the page. It used to sit between the
                  // settings row and the modules, where it read as a divider.
                  const SizedBox(height: 22),
                  const OwnershipNotice(compact: true),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when the app could not open its own folder. It says the step, the path
/// and what the platform said, because a silent fallback to memory is how three
/// defects turned into five rounds of guessing.
/// What the app says when it cannot keep the work, in the reader's language,
/// with the platform's own words one tap away.
///
/// The strip used to print the raw exception: an English sentence about a
/// MissingPluginException, in an Arabic app, in the place where a person needs
/// the least jargon and the most reassurance. The sentence is the app's; the
/// technical text is evidence for whoever fixes it, so it is behind a toggle.
class _StorageBanner extends StatefulWidget {
  const _StorageBanner({required this.message});

  final String message;

  @override
  State<_StorageBanner> createState() => _StorageBannerState();
}

class _StorageBannerState extends State<_StorageBanner> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final said = tr(
      'This device did not give the app a folder it can write to, so nothing you type now will be kept when the app closes. You can carry on working; the numbers are still computed.',
    );
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.card,
        border: Border.all(color: context.palette.fail.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 18,
                color: context.palette.fail,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  said,
                  style: MTypeOnNavy.of(context).caption
                      .copyWith(color: context.palette.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                _open ? tr('Hide the details') : tr('What exactly failed'),
                style: MTypeOnNavy.of(context).caption.copyWith(
                  color: MColors.blue500,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (_open) ...[
            const SizedBox(height: 4),
            SelectableText(
              widget.message,
              style: MTypeOnNavy.of(context).caption.copyWith(
                color: context.palette.ink.withValues(alpha: 0.75),
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            // His own mark, the file the app's icon and splash use, not a
            // redrawing of it. The file is white on transparent, so it is
            // tinted with the palette's ink: black on paper, white on navy,
            // which is the pair he asked for. One file, both themes.
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                context.palette.ink,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                'assets/brand/mark.png',
                width: 24,
                height: 24,
                filterQuality: FilterQuality.high,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              tr(kAppName),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
                letterSpacing: -0.2,
              ),
            ),
            const Spacer(),
            // The build, on the header itself: he can read it without hunting
            // through a menu, and a defect report names the build it came from.
            // Flexible, because the stamp made this row wider than a 360 dp
            // phone: it overflowed by 135 px and drew the yellow-and-black stripe
            // across the top of his home screen.
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tr('ECP 203/2025'),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 9.5,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                      color: context.palette.muted,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    Ownership.versionShort,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 9,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w500,
                      color: context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              onPressed: () =>
                  Navigator.of(context)
                      .push(appRoute<void>((_) => const SettingsScreen())),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              icon: Icon(
                Icons.settings_outlined,
                size: 18,
                color: context.palette.muted,
              ),
              tooltip: tr('Settings'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const HairRule(),
      ],
    );
  }
}

/// A hairline with the small ticks a sheet uses to close a zone.
class HairRule extends StatelessWidget {
  const HairRule({super.key, this.ticks = false});
  final bool ticks;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: ticks ? 7 : 1,
      child: CustomPaint(painter: _RulePainter(ticks, context.palette)),
    );
  }
}

class _RulePainter extends CustomPainter {
  _RulePainter(this.ticks, this.pal);
  final bool ticks;

  /// The palette the rule is painted in, handed in by the widget that builds
  /// it: a painter has no context to read one from.
  final SheetPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..strokeWidth = 1
      ..color = pal.hairline;
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      line,
    );
    if (!ticks) return;
    final tick = Paint()
      ..strokeWidth = 1
      ..color = pal.hairline;
    for (var x = 0.0; x <= size.width; x += 44) {
      canvas.drawLine(Offset(x, 1), Offset(x, 7), tick);
    }
  }

  @override
  bool shouldRepaint(covariant _RulePainter old) =>
      old.ticks != ticks || !identical(old.pal, pal);
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow();

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const SettingsScreen())),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.tune, size: 14, color: context.palette.muted),
            const SizedBox(width: 7),
            Text(
              tr('SETTINGS'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 9.5,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: context.palette.muted,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                tr('units, optional workbook comparison'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9.5,
                  color: context.palette.mutedDeep,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 14,
              color: context.palette.mutedDeep,
            ),
          ],
        ),
      ),
    ),
  );
}

enum _Engine { evaluator, ownEngine, none }

class _Module {
  const _Module(
    this.id,
    this.title,
    this.subtitle,
    this.glyph,
    this.engine,
    this.builder, {
    this.tool = false,
  });

  /// A name the code and the tests hold, separate from the title he reads: the
  /// tile's key is built from it, so rewording a title cannot break the walk
  /// that proves the screen is reachable.
  final String id;
  final String title, subtitle;

  /// True for a module that belongs under TOOLS. It is the only thing that
  /// decides which section a tile lands in.
  final bool tool;
  final GlyphKind glyph;
  final _Engine engine;
  final WidgetBuilder? builder;

  bool get built => engine != _Engine.none;
  String get status => switch (engine) {
    _Engine.evaluator => 'EVALUATOR',
    _Engine.ownEngine => 'OWN ENGINE',
    _Engine.none => 'NOT AVAILABLE',
  };

  /// Which element this module is about, so its tile carries that element's
  /// colour instead of the one blue every tile used to have.
  String get element => switch (glyph) {
    GlyphKind.slab => 'slab',
    GlyphKind.beam => 'beam',
    GlyphKind.column => 'column',
    GlyphKind.footing => 'footing',
    GlyphKind.wall => 'wall',
    GlyphKind.pileCap => 'cap',
    GlyphKind.schedule => 'schedule',
    _ => 'other',
  };

  Color get statusColor => switch (engine) {
    _Engine.evaluator => MColors.blue500,
    _Engine.ownEngine => const Color(0xFFC77700),
    _Engine.none => const Color(0xFF6F8298),
  };
}

/// The design guide, one row: the steps this app designs by, opened from the
/// bottom of the home screen. It prints no count of clauses, because a clause
/// number is a claim about a document, and a claim this screen cannot stand
/// behind is worse than no number at all.
class _GuideTile extends StatelessWidget {
  const _GuideTile();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        appRoute<void>(
          (_) => GuideStepsScreen(
            title: tr('The design guide'),
            subtitle: tr('ECP 203/2025 · every step, its clause and its page'),
            // The steps are the four guides the app already carries, read
            // through the functions that build them - not a list written here.
            steps: [
              ...beamGuideStepData(),
              ...columnGuideStepData(),
              ...footingGuideStepData(),
              ...capGuideStepData(),
            ],
          ),
        ),
      ),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3.3),
          color: p.card,
          border: Border.all(color: p.hairline, width: 0.5),
        ),
        child: Row(
          children: [
            Icon(Icons.menu_book_outlined, size: 18, color: p.ink),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('The design guide'),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    // The count is the guides' own steps, added up at build
                    // time. It is the number the app can stand behind; a fixed
                    // "47" would be a claim nobody checked.
                    trf('{0} steps', [
                      '${beamGuideStepData().length + columnGuideStepData().length + footingGuideStepData().length + capGuideStepData().length}',
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 10.5,
                      color: p.muted,
                    ),
                  ),
                ],
              ),
            ),
            // The arrow points the way the page reads: right in English, left
            // in Arabic. A left arrow in an English page points backwards.
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left
                  : Icons.chevron_right,
              size: 18,
              color: p.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// The open project's verdict: how many of its elements passed, need a review,
/// or failed.
///
/// One source, not two. The tally is the same stored result the module screens
/// print, and until that result holds a computed element this block prints a
/// dash and says there is nothing computed yet. It does not print zeros: zero
/// passed means every element was checked and none passed, which is a
/// different thing from nothing having been checked. It also does not run an
/// engine of its own to fill the gap - two sources for one number are two
/// numbers a month later.
class _ProjectVerdict extends StatelessWidget {
  const _ProjectVerdict();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // The tally is one store for the whole app: the screens write what they
    // computed, and this reads it. Opening another project empties it, so a
    // number can never sit under a project it was not computed for.
    final v = ProjectVerdict.instance;
    v.openProject(AppState.instance.project?.id);
    final nothingComputed = v.isEmpty;
    final pass = v.passed;
    final review = v.review;
    final fail = v.failed;

    Widget cell(String label, Color tone, int? n) => Expanded(
      child: Column(
        children: [
          Text(
            n == null ? '\u2014' : '$n',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: nothingComputed ? p.mutedDeep : p.ink,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10.5,
                  color: p.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3.3),
        color: p.card,
        border: Border.all(color: p.hairline, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr("The project's verdict"),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              cell(tr('Failed'), p.fail, nothingComputed ? null : fail),
              cell(tr('Review'), p.review, nothingComputed ? null : review),
              cell(tr('Passed'), p.pass, nothingComputed ? null : pass),
            ],
          ),
          if (nothingComputed) ...[
            const SizedBox(height: 10),
            Text(
              tr('Nothing computed yet'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10.5,
                color: p.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The hero: the project's own picture, its name, and the line under it.
///
/// The picture is the way into the 3D - a tap opens [Model3DScreen] - and the
/// name is the project's, not a fixed title: the screen is about his building,
/// not about the app.
class _Hero extends StatelessWidget {
  const _Hero({this.onTap});

  final VoidCallback? onTap;

  /// The two dimensions drawn over the picture, in metres, or null when the
  /// project has not been given a grid: a project with no bays has no size, and
  /// a size printed on it would be the app's own arithmetic, not his building.
  static ({double along, double across})? _size(Project? project) {
    if (project == null) return null;
    if (!project.has('model', 'xSpans') || !project.has('model', 'ySpans')) {
      return null;
    }
    final xs = project.numbers('model', 'xSpans', const <double>[]);
    final ys = project.numbers('model', 'ySpans', const <double>[]);
    if (xs.isEmpty || ys.isEmpty) return null;
    final along = xs.fold<double>(0, (a, b) => a + b);
    final across = ys.fold<double>(0, (a, b) => a + b);
    if (along <= 0 || across <= 0) return null;
    return (along: along, across: across);
  }

  /// The engineer's own picture when he chose one, the app's otherwise. A path
  /// that no longer resolves falls back to the app's picture instead of a
  /// blank card, because a file he moved is not a project without a picture.
  static ImageProvider _picture(Project? project) {
    final path = project?.imagePath;
    if (path != null && path.isNotEmpty) return FileImage(File(path));
    return const AssetImage('assets/brand/hero_reference.png');
  }

  Future<void> _choosePicture(BuildContext context) async {
    final project = AppState.instance.project;
    if (project == null) return;
    final picked = await FilePicker.pickFiles(type: FileType.image);
    final path = picked.isEmpty ? null : picked.first.path;
    if (path == null) return;
    project.imagePath = path;
    await AppState.instance.store.save(project);
    AppState.instance.revision.value++;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final project = AppState.instance.project;
    final name = project?.name;
    // The reference picture carries its own dimension annotations - 8.00 m and
    // 10.00 m across the top, 6.50 m down the right - so the app's computed
    // figures are drawn only over a picture he chose himself. Two numbers for
    // one dimension is a card that contradicts itself, and his own photograph
    // carries none.
    final size = project?.imagePath == null ? null : _size(project);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 5,
          child: GestureDetector(
            onTap: onTap,
            // A long press on the picture chooses the project's own picture.
            // The short press stays the way into the 3D, which is what the
            // picture is for; the long one is the only way to change it.
            onLongPress: () => _choosePicture(context),
            behavior: HitTestBehavior.opaque,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image(
                      image: _picture(project),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => ColoredBox(color: p.card),
                    ),
                    if (size != null) ..._dimensions(p, size),
                    Positioned(
                      left: 4,
                      bottom: 4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: p.hairline, width: 0.5),
                        ),
                        child: Icon(
                          Icons.threed_rotation,
                          size: 13,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          flex: 6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name ?? tr('Concrete design'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 24,
                  height: 1.12,
                  letterSpacing: -0.4,
                  fontWeight: FontWeight.w800,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _heroLine(project),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10.5,
                  height: 1.4,
                  color: p.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The plan's two overall dimensions, drawn the way a sheet draws them: the
  /// length along the top and the width down the side, each on its own
  /// dimension line with a tick at both ends. They are the sums of the project's
  /// own bays, computed here rather than typed, so a bay he edits moves them.
  ///
  /// Each figure sits on a chip: a number printed straight onto a photograph is
  /// unreadable wherever the picture is busy.
  List<Widget> _dimensions(
    SheetPalette p,
    ({double along, double across}) size,
  ) {
    final label = TextStyle(
      fontFamily: 'Manrope',
      fontSize: 8.5,
      height: 1,
      color: p.ink,
    );
    Widget chip(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: p.card.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(text, style: label),
    );
    return [
      Positioned(
        top: 2,
        left: 14,
        right: 14,
        child: Column(
          children: [
            chip(_metres(size.along)),
            const SizedBox(height: 1),
            Container(height: 0.7, color: p.ink.withValues(alpha: 0.55)),
          ],
        ),
      ),
      Positioned(
        top: 16,
        bottom: 16,
        right: 3,
        child: RotatedBox(
          quarterTurns: 3,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              chip(_metres(size.across)),
              const SizedBox(height: 1),
              Container(
                height: 0.7,
                width: 34,
                color: p.ink.withValues(alpha: 0.55),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  static String _metres(double v) => '${v.toStringAsFixed(2)} ${tr('m')}';
}

String _heroLine(Project? project) {
  final parts = <String>[tr('ECP 2025 · analysis, design and drawings')];
  return parts.join(' · ');
}

/// One titled grid: the heading, a hairline, the count, and the four-column
/// grid of tiles. The count is the list it was handed, so it cannot disagree
/// with the tiles drawn under it.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.modules});

  final String title;
  final List<_Module> modules;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10.5,
                letterSpacing: 2.4,
                fontWeight: FontWeight.w700,
                color: p.muted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: HairRule()),
            const SizedBox(width: 10),
            Text(
              trf('{0}', ['${modules.length}']),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
                color: p.mutedDeep,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            // Four to a row, the approved sheet's own grid: 75 dp tiles with
            // 6.3 dp between them, measured off it.
            const gap = 6.3;
            final w = (c.maxWidth - gap * 3) / 4;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final m in modules)
                  SizedBox(
                    key: ValueKey<String>('home-module-${m.id}'),
                    width: w,
                    child: _Tile(module: m),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.module});
  final _Module module;

  // The approved sheet's tile, measured off it: a four-column grid of
  // 75 x 54.7 dp tiles, 6.3 dp between them, a 3.3 dp corner, a 0.5 dp
  // hairline, the drawing centred in ink and the name centred under it. A tile
  // carries no state of its own: the states are the project card's chips and
  // the verdict block, which is where he asked to read them.
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final built = module.built;
    return GestureDetector(
      onTap: built
          ? () {
              // A module opened with nothing open used to run on a demo model
              // whose every edit was dropped. It starts a project instead, and
              // the screen it opens says so.
              AppState.instance.startProjectIfNone(tr('Untitled project'));
              Navigator.of(context).push(appRoute(module.builder!));
            }
          : null,
      child: Container(
        height: 54.7,
        padding: const EdgeInsets.only(top: 8.7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3.3),
          color: p.card,
          border: Border.all(color: p.hairline, width: 0.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            SizedBox(
              height: 22,
              child: Center(
                child: ModuleGlyph(
                  module.glyph,
                  dim: !built,
                  size: 22,
                  accent: p.ink,
                ),
              ),
            ),
            const SizedBox(height: 2.3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                tr(module.title),
                // Two lines, not one: at a quarter of a 360 dp page "Rigid
                // frame" and "Combined footing" do not fit on one, and a
                // title cut to "Combine..." is a title nobody can read.
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.0,
                  height: 0.95,
                  // The reference's tile names are heavy. Manrope.ttf is a
                  // variable font, so w700 is a real weight on its wght axis,
                  // not a stroke faked over a 500.
                  fontWeight: FontWeight.w700,
                  color: built ? p.ink : p.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.groundTop,
        border: Border(top: BorderSide(color: context.palette.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BarItem(
                icon: Icons.home_rounded,
                label: tr('Home'),
                active: true,
              ),
              _BarItem(
                icon: Icons.folder_outlined,
                label: tr('Projects'),
                onTap: () =>
                    Navigator.of(context)
                        .push(appRoute<void>((_) => const ProjectsScreen())),
              ),
              // The tools page exists, so the tab opens it. An inert tab is a
              // door painted on a wall.
              _BarItem(
                icon: Icons.build_outlined,
                label: tr('Tools'),
                onTap: () =>
                    Navigator.of(context)
                        .push(appRoute<void>((_) => const ToolsScreen())),
              ),
              _BarItem(
                icon: Icons.settings_outlined,
                label: tr('Settings'),
                onTap: () =>
                    Navigator.of(context)
                        .push(appRoute<void>((_) => const SettingsScreen())),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.icon,
    required this.label,
    this.active = false,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? MColors.blue500 : const Color(0xFF7C8FA6);
    // A bar item with no screen behind it is a label, not a button: it is
    // inert and it does not swallow a tap that would otherwise do nothing.
    final body = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 9.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
    if (onTap == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: body,
    );
  }
}

/// A page the app can already open. Two of them exist and they are the ones
/// that compute rather than read, so they sit above his module grid.
