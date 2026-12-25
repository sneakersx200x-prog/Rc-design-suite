// Home, drawn on the splash's sheet: the same hairlines, the same blueprint
// grid, the same dimension and bubble vocabulary. The project card carries a
// miniature of the elevation, the tiles carry drawn marks, and every module
// says plainly whether it is built.
//
// Honesty rules that survive the styling: a module that is not built is dimmed
// and says NOT AVAILABLE, and the only verdict words on the screen are the
// sheet's own.

import 'package:material_ui/material_ui.dart';

import 'sheet_scaffold.dart';

import '../influence/influence_screen.dart';
import '../levels_screen.dart';
import '../load_chain_screen.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../beams_screen.dart';
import '../new_project_screen.dart';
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
import '../panelled_screen.dart';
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
import '../tools_screen.dart';
import '../app_identity.dart';

/// The screens that have not moved to the new design yet follow the language he
/// chose, like every other screen.
///
/// This used to hand them a fixed right-to-left box, on the reasoning that they
/// were built in that direction. Their words are already bilingual through
/// `tr()`, so the fixed box printed English inside a mirrored layout: a reader
/// who chose English got an Arabic-shaped screen with English words in it. The
/// direction belongs to the language, and the language is his choice.
class _Legacy extends StatelessWidget {
  const _Legacy(this.child);
  final Widget child;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
    child: child,
  );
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
    // The tile opens the app's own beam lines, so the tile says what it is. The
    // workbook comparison lives inside a line's screen when a file is open.
    _Module(
      'beams',
      'Beams',
      'Flexure, shear, stirrups',
      GlyphKind.beam,
      _Engine.ownEngine,
      (_) => const BeamsScreen(),
    ),
    _Module(
      'slabs',
      'Slabs',
      'Solid, flat, panel tables',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const SlabScreen(),
    ),
    _Module(
      'punching',
      'Punching',
      'Critical perimeter, both methods',
      GlyphKind.punch,
      _Engine.ownEngine,
      (_) => const PunchingScreen(),
    ),
    _Module(
      'columns',
      'Columns',
      'Axial and biaxial',
      GlyphKind.column,
      _Engine.ownEngine,
      (_) => const _Legacy(ColumnScreen()),
    ),
    _Module(
      'rigid-frame',
      'Rigid frame',
      'One bay, monolithic joint',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const PortalFrameScreen(),
    ),
    _Module(
      'walls',
      'Walls',
      'Shear walls, both routes',
      GlyphKind.wall,
      _Engine.ownEngine,
      (_) => const WallsScreen(),
    ),
    _Module(
      'footings',
      'Footings',
      'Isolated footings',
      GlyphKind.footing,
      _Engine.ownEngine,
      (_) => const _Legacy(FootingScreen()),
    ),
    _Module(
      'pile-cap',
      'Pile cap',
      'Caps and anchorage',
      GlyphKind.pileCap,
      _Engine.ownEngine,
      (_) => const _Legacy(PileCapScreen()),
    ),
    _Module(
      'stairs',
      'Stairs',
      'One flight, one-way slab',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const StairsScreen(),
    ),
    _Module(
      'levels',
      'Levels',
      'Benchmark and the survey',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const LevelsScreen(),
    ),
    _Module(
      'load-chain',
      'Load chain',
      'Slab to beam to column to soil',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const LoadChainScreen(),
    ),
    _Module(
      'schedules',
      'Schedules',
      'Bars, counts, weights',
      GlyphKind.schedule,
      _Engine.ownEngine,
      (_) => const ScheduleScreen(),
    ),
    _Module(
      'analysis',
      'Analysis',
      'The frame, line by line',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const AnalysisScreen(),
    ),
    // The internal actions and influence lines: N, Q, M at a section of a beam,
    // a truss or the project's own frame, and the unit-load line that goes with
    // them. It reads the open project, so it sits beside Analysis.
    _Module(
      'influence',
      'Influence',
      'N, Q, M and influence lines',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const InfluenceScreen(),
    ),
    _Module(
      'reports',
      'Reports',
      'The set, as one PDF',
      GlyphKind.reports,
      _Engine.ownEngine,
      (_) => const ReportsScreen(),
    ),
  ];

  /// The design pages he can enter now, two to a row. They are not part of his
  /// module grid, so the count on that grid stays his.
  List<Widget> _designPages(BuildContext context) => [
    // The tools section he asked for. It leads the grid because it is the page
    // he reaches for when he wants to work a number out rather than design an
    // element, and the bar below carries the same door for a thumb.
    _DesignPage(
      key: const ValueKey('home-page-tools'),
      title: tr('Tools'),
      subtitle: tr('Analysis, loads, checks, charts'),
      icon: Icons.calculate_outlined,
      glyph: GlyphKind.tools,
      accent: MColors.blue500,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const ToolsScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-loads'),
      title: tr('Loads'),
      subtitle: tr('Areal loads, computed'),
      icon: Icons.calculate_outlined,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const LoadsScreen())),
    ),
    // Wind sits beside Loads because it is one: the same chapter of the code
    // that gives the gravity load gives the lateral one, and the engineer
    // looking for a load looks here.
    _DesignPage(
      key: const ValueKey('home-page-wind'),
      title: tr('Wind'),
      subtitle: tr('V to q to the pressure'),
      icon: Icons.air,
      onTap: () =>
          Navigator.of(context).push(appRoute<void>((_) => const WindScreen())),
    ),
    // Seismic sits beside Wind: both are the lateral load the chapter gives
    // the building, and the engineer looking for one looks here.
    _DesignPage(
      key: const ValueKey('home-page-seismic'),
      title: tr('Seismic'),
      subtitle: tr('Zone to the base shear'),
      icon: Icons.vibration,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const SeismicScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-slabs'),
      title: tr('Slabs'),
      subtitle: tr('Panel by panel'),
      icon: Icons.dashboard_customize_outlined,
      glyph: GlyphKind.slab,
      accent: MColors.element('slab', Theme.of(context).brightness),
      onTap: () =>
          Navigator.of(context).push(appRoute<void>((_) => const SlabScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-bars'),
      title: tr('Bars'),
      subtitle: tr('A schedule per element'),
      icon: Icons.table_rows_outlined,
      glyph: GlyphKind.schedule,
      accent: MColors.element('schedule', Theme.of(context).brightness),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const BarSchedulesScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-inputs'),
      title: tr('Inputs'),
      subtitle: tr('Cover and fire'),
      icon: Icons.tune_outlined,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const InputsScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-model'),
      title: tr('Model'),
      subtitle: tr('Grid, columns, floors'),
      icon: Icons.grid_on_outlined,
      glyph: GlyphKind.column,
      accent: MColors.element('column', Theme.of(context).brightness),
      onTap: () =>
          Navigator.of(context).push(appRoute<void>((_) => const PlanScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-charts'),
      title: tr('Charts'),
      subtitle: tr('Interaction, live'),
      icon: Icons.show_chart,
      glyph: GlyphKind.analysis,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const ChartsScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-geotech'),
      title: tr('Geotech'),
      subtitle: tr('Boreholes, piles'),
      icon: Icons.terrain_outlined,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const GeotechScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-aggregate'),
      title: tr('Aggregate'),
      subtitle: tr('Size, type, clear spacing'),
      icon: Icons.grain_outlined,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const AggregateScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-building'),
      title: tr('Building'),
      subtitle: tr('Elevation, floors, loads'),
      icon: Icons.apartment_outlined,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const BuildingScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-combined-footing'),
      title: tr('Combined footing'),
      subtitle: tr('Two columns, one base'),
      icon: Icons.crop_landscape_outlined,
      glyph: GlyphKind.footing,
      accent: MColors.element('combined', Theme.of(context).brightness),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const CombinedFootingScreen())),
    ),
    // A hollow block is a slab, so its tile carries the slab's colour; the
    // other tools are not elements and stay neutral.
    _DesignPage(
      key: const ValueKey('home-page-ribbed'),
      title: tr('Hollow block'),
      subtitle: tr('Ribbed slab, 6-2-2'),
      icon: Icons.grid_on_outlined,
      glyph: GlyphKind.slab,
      accent: MColors.element('slab', Theme.of(context).brightness),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const RibbedScreen())),
    ),
    // Panelled beams are beams, not a slab: the tile stays neutral like the
    // other tools, and the subtitle names the clause it designs to.
    _DesignPage(
      key: const ValueKey('home-page-panelled'),
      title: tr('Panelled beams'),
      subtitle: tr('Grid, 6-2-4'),
      icon: Icons.grid_4x4_outlined,
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const PanelledScreen())),
    ),
  ];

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
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 96),
                children: [
                  _Header(),
                  const SizedBox(height: 14),
                  const _PreviewBanner(),
                  if (AppState.instance.storageError != null) ...[
                    const SizedBox(height: 14),
                    _StorageBanner(message: AppState.instance.storageError!),
                  ],
                  const SizedBox(height: 22),
                  _ProjectCard(
                    projectName: projectName ?? AppState.instance.projectName,
                    verdict: verdict,
                    onCreate: () async {
                      final p = await Navigator.of(context).push<Project>(
                        appRoute<Project>((_) => const NewProjectScreen()),
                      );
                      if (p != null) setState(() {});
                    },
                  ),
                  const SizedBox(height: 12),
                  _SettingsRow(),
                  const SizedBox(height: 20),
                  // The design pages he can enter now. They are not part of his
                  // eight-module grid, so the count on that grid stays his.
                  // Two to a row, the width of half the page less the gap: three
                  // and four to a row broke words in half ("Com bine d foo ting"),
                  // and a card whose title cannot be read is not a card.
                  LayoutBuilder(
                    builder: (context, c) {
                      const gap = 12.0;
                      final w = (c.maxWidth - gap) / 2;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final page in _designPages(context))
                            SizedBox(width: w, child: page),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Text(
                        tr('MODULES'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['NotoSansArabic'],
                          fontSize: 10.5,
                          letterSpacing: 2.4,
                          fontWeight: FontWeight.w700,
                          color: context.palette.muted,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(child: HairRule()),
                      SizedBox(width: 10),
                      Text(
                        // The numerator is counted from the tiles, so a module
                        // that gains a screen moves it without anyone
                        // remembering to. The denominator is the plan, fixed in
                        // one place, so it does not grow with the numerator.
                        trf('{0} BUILT / {1}', [
                          '${_modules.where((m) => m.built).length}',
                          '$kPlannedModules',
                        ]),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['NotoSansArabic'],
                          fontSize: 10,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w600,
                          color: context.palette.mutedDeep,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, c) {
                      const gap = 12.0;
                      final w = (c.maxWidth - gap) / 2;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final m in _modules)
                            SizedBox(
                              width: w,
                              // A tile carries a name a test can hold: the
                              // audit that asks "can he get to this screen"
                              // taps the tile, and a tile found by its title
                              // text is ambiguous where two tiles share a
                              // title (the Slabs module and the Slabs page).
                              child: _Tile(
                                key: ValueKey<String>('home-module-${m.id}'),
                                module: m,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const _Legend(),
                  const SizedBox(height: 12),
                  const _NoticeStrip(),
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

/// The strip that says this binary is a preview, first thing on the page and
/// in both languages whatever language the app is in. A preview that reads like
/// a release is the one thing this build must not be: the numbers on these
/// screens are still being checked against his sheet, and a person who takes one
/// of them to site has to see on the page itself that he must not.
class _PreviewBanner extends StatelessWidget {
  const _PreviewBanner();

  @override
  Widget build(BuildContext context) {
    final accent = context.palette.review;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: accent.withValues(alpha: 0.55)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'نسخة تجريبية، مش للاستخدام في التنفيذ',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                    color: accent,
                  ),
                ),
                Text(
                  'PREVIEW BUILD · NOT FOR CONSTRUCTION USE',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    height: 1.45,
                    color: accent,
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
            // The mark is a white-on-transparent PNG, so on a light page it was
            // invisible. Tinted with the palette's ink it is the same mark in both
            // themes: white on navy, dark on paper, and never a blank gap.
            ColorFiltered(
              colorFilter: ColorFilter.mode(
                context.palette.ink,
                BlendMode.srcIn,
              ),
              child: Image.asset(
                'assets/brand/mark_small.png',
                width: 22,
                height: 22,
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
        const HairRule(ticks: true),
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

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({this.projectName, this.verdict, this.onCreate});
  final String? projectName;
  final String? verdict;
  final Future<void> Function()? onCreate;

  @override
  Widget build(BuildContext context) {
    final open = projectName != null;
    // No box. The spec's one rule for the home screen: the project is the page,
    // not a card on it - no background, no border, no shadow, no padding. A
    // raised surface here said "a panel inside a screen", and the screen is
    // the thing he opens.
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('CURRENT PROJECT'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9.5,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                  color: context.palette.muted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                open ? projectName! : tr('No project yet'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 26,
                  height: 1.1,
                  letterSpacing: -0.5,
                  fontWeight: FontWeight.w700,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  _Chip(
                    open && verdict != null ? verdict! : tr('NO RESULTS YET'),
                    accent: open && verdict != null,
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                tr('Computed by the app, in the app'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9.5,
                  color: context.palette.muted,
                ),
              ),
              if (!open && onCreate != null) ...[
                const SizedBox(height: 10),
                // No project, no numbers, and nothing to open: this is the way in.
                GestureDetector(
                  onTap: () => onCreate!(),
                  // The one filled control on the page: brand ground, dark
                  // text, 48 high, radius 12, no border and no shadow.
                  child: Container(
                    height: 48,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: context.palette.brand,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      tr('Create a project'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: ['NotoSansArabic'],
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: context.palette.ground,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One quiet line to settings. The workbook lives in there, as an optional
/// comparison, because the app does not need it to work and must never say it
/// does.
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

class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.accent = false});
  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? const Color(0xFFC77700) : context.palette.mutedDeep;
    // The spec: no frame and no background on the home screen's status line.
    // A coloured dot and the word in the status colour says the same thing
    // without drawing a box around it.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 9,
            letterSpacing: 0.9,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

enum _Engine { evaluator, ownEngine, none }

class _Module {
  const _Module(
    this.id,
    this.title,
    this.subtitle,
    this.glyph,
    this.engine,
    this.builder,
  );

  /// A name the code and the tests hold, separate from the title he reads.
  ///
  /// The tile's key is built from this, not from the title: a key built from a
  /// title breaks the moment the title is reworded, and the test that walks to
  /// the screen would then fail for a reason that has nothing to do with
  /// whether he can open it.
  final String id;
  final String title, subtitle;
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

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) {
    final built = module.built;
    final tileColour = MColors.element(
      module.element,
      Theme.of(context).brightness,
    );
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
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          // A tile is a card: the palette's surface and hairline, with the
          // built ones raised and the unbuilt ones flat, in both themes.
          color: built
              ? context.palette.card
              : context.palette.card.withValues(alpha: 0.55),
          border: Border.all(color: context.palette.hairline),
          boxShadow: built
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.32),
                    blurRadius: 22,
                    offset: const Offset(0, 12),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: tileColour.withValues(alpha: built ? 0.16 : 0.07),
                    border: Border.all(
                      color: tileColour.withValues(alpha: built ? 0.45 : 0.18),
                    ),
                  ),
                  child: ModuleGlyph(
                    module.glyph,
                    dim: !built,
                    size: 40,
                    accent: tileColour,
                  ),
                ),
                const Spacer(),
                if (built)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: module.statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tr(module.title),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 16,
                height: 1.15,
                letterSpacing: -0.2,
                fontWeight: FontWeight.w700,
                color: built ? context.palette.ink : context.palette.muted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              tr(module.subtitle),
              maxLines: 2,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10.5,
                height: 1.35,
                color: built
                    ? const Color(0xFF9FB3C8)
                    : const Color(0xFF6F8298),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              tr(module.status),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 8.5,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w700,
                color: module.statusColor.withValues(alpha: built ? 1 : 0.75),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the two words on the tiles actually mean, in one place, so nobody has
/// to take EVALUATOR or OWN ENGINE on trust.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _legendLine(
            MColors.blue500,
            'EVALUATOR',
            'numbers computed by the workbook\'s own formulas, cell by cell',
          ),
          const SizedBox(height: 8),
          _legendLine(
            const Color(0xFFC77700),
            'OWN ENGINE',
            'rebuilt in the app and checked against the sheet\'s cached results, not the evaluator',
          ),
        ],
      ),
    );
  }

  Widget _legendLine(Color c, String word, String meaning) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        margin: const EdgeInsets.only(top: 5),
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$word  ',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 8.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: c,
                ),
              ),
              TextSpan(
                text: meaning,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9.5,
                  height: 1.35,
                  color: Color(0xFF9FB3C8),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// The barrier on the home screen. It is the shared notice strip in its
/// severe tone, not a second hand-built copy of it: two copies of the line that
/// stops a number being used are two chances for one of them to soften.
class _NoticeStrip extends StatelessWidget {
  const _NoticeStrip();

  @override
  Widget build(BuildContext context) =>
      const NoticeStrip(tone: NoticeTone.severe);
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
              // The tools section: every aid that helps work a number out.
              // The item was inert until the section existed; a bar item with
              // no screen behind it is a label, and this one has a screen now.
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
class _DesignPage extends StatelessWidget {
  const _DesignPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.accent,
    this.glyph,
  });

  /// The element's colour, when this page is about an element. A tool page has
  /// none and draws in the palette's own ink.
  final Color? accent;

  /// The drawing of the thing this page designs, when it designs an element.
  /// The module grid above has drawn its marks since the splash; the page grid
  /// beside it drew a Material icon, which is the vocabulary of a settings
  /// menu. A tool page keeps its icon: a drawing of a load is not a load.
  final GlyphKind? glyph;
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
        // The card is paper and a hairline; the colour belongs to the element
        // it names, and to nothing else on the card. A blue wash behind every
        // tile is colour spent where it says nothing.
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: context.palette.card,
          border: Border.all(color: context.palette.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (glyph != null) ...[
              // The drawing sits in a chip of its own element's colour: at 24 px
              // the glyph's hairline alone reads as a faint mark, and the chip is
              // what gives the row a head without changing the card's height.
              Container(
                width: 24,
                height: 24,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: (accent ?? MColors.blue500).withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: ModuleGlyph(
                  glyph!,
                  size: 19,
                  accent: accent ?? MColors.blue500,
                ),
              ),
              const SizedBox(height: 6),
            ] else ...[
              Icon(icon, size: 20, color: accent ?? MColors.blue500),
              const SizedBox(height: 10),
            ],
            Text(
              title,
              // Two lines, cut with three dots. A word broken in the middle is
              // worse than a word cut short: 'Geot ech' is read twice.
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                // 13.5, not 15: at 15 the longest single word in the row
                // ('Aggregate') is wider than the slot it is given, and Flutter
                // breaks a word it cannot fit. A word is the unit; the size is
                // what moves.
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 9.5,
                height: 1.35,
                color: context.palette.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The three groups the drawer shows the modules in.
enum ModuleGroup {
  design('DESIGN'),
  analysis('ANALYSIS'),
  project('PROJECT');

  const ModuleGroup(this.label);
  final String label;
}

/// One module as the drawer needs it: the same id and title the home grid
/// draws, so the two lists cannot drift apart.
class ModuleEntry {
  const ModuleEntry(
    this.id,
    this.title,
    this.group,
    this.builder,
    this.engineWord,
  );
  final String id;
  final String title;
  final ModuleGroup group;

  /// The word the grid prints under the tile: which engine answers.
  final String engineWord;

  /// The screen this module opens, or null when the module is planned and not
  /// built. The drawer shows the difference instead of hiding it: a row that
  /// looks tappable and does nothing is the dead button this app must not have.
  final WidgetBuilder? builder;

  bool get built => builder != null;
}

/// The drawer's list, built from the catalogue above rather than written out a
/// second time: a module added to the grid appears in the drawer on the same
/// commit, and a module that exists in neither place cannot appear in one.
final List<ModuleEntry> kModuleCatalogue = [
  for (final m in _HomePremiumState._modules)
    ModuleEntry(m.id, m.title, _groupOf(m.id), m.builder, m.status),
];

ModuleGroup _groupOf(String id) => switch (id) {
  'load-chain' || 'analysis' || 'influence' => ModuleGroup.analysis,
  'levels' || 'schedules' || 'reports' => ModuleGroup.project,
  _ => ModuleGroup.design,
};
