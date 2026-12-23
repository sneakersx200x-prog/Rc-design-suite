// Home, drawn on the splash's sheet: the same hairlines, the same blueprint
// grid, the same dimension and bubble vocabulary. The project card carries a
// miniature of the elevation, the tiles carry drawn marks, and every module
// says plainly whether it is built.
//
// Honesty rules that survive the styling: a module that is not built is dimmed
// and says NOT AVAILABLE, and the only verdict words on the screen are the
// sheet's own.

import 'package:material_ui/material_ui.dart';

import '../levels_screen.dart';
import '../load_chain_screen.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../l10n.dart';
import 'system/tokens.dart';
import '../beams_screen.dart';
import '../new_project_screen.dart';
import '../ownership.dart';
import '../project_store.dart';
import '../projects_screen.dart';
import '../bar_schedules_screen.dart';
import '../inputs_screen.dart';
import '../eval/workbook_source.dart';
import '../settings_screen.dart';
import '../column_screen.dart';
import '../schedule_screen.dart';
import '../stairs_screen.dart';
import '../walls_screen.dart';
import '../footing_screen.dart';
import '../pile_cap_screen.dart';
import '../slab_screen.dart';
import '../punching_screen.dart';
import 'iso_frame.dart';
import 'module_glyphs.dart';
import '../loads_screen.dart';
import '../layout_screen.dart';
import '../plan_screen.dart';
import 'tokens.dart';
import '../reports_screen.dart';
import '../analysis_screen.dart';
import '../charts_screen.dart';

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
    // The tile opens the app's own beam lines, so the tile says what it is. The
    // workbook comparison lives inside a line's screen when a file is open.
    _Module(
      'Beams',
      'Flexure, shear, stirrups',
      GlyphKind.beam,
      _Engine.ownEngine,
      (_) => const BeamsScreen(),
    ),
    _Module(
      'Slabs',
      'Solid, flat, panel tables',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const SlabScreen(),
    ),
    _Module(
      'Punching',
      'Critical perimeter, both methods',
      GlyphKind.punch,
      _Engine.ownEngine,
      (_) => const PunchingScreen(),
    ),
    _Module(
      'Columns',
      'Axial and biaxial',
      GlyphKind.column,
      _Engine.ownEngine,
      (_) => const _Legacy(ColumnScreen()),
    ),
    _Module(
      'Walls',
      'Shear walls, both routes',
      GlyphKind.wall,
      _Engine.ownEngine,
      (_) => const WallsScreen(),
    ),
    _Module(
      'Footings',
      'Isolated footings',
      GlyphKind.footing,
      _Engine.ownEngine,
      (_) => const _Legacy(FootingScreen()),
    ),
    _Module(
      'Pile cap',
      'Caps and anchorage',
      GlyphKind.pileCap,
      _Engine.ownEngine,
      (_) => const _Legacy(PileCapScreen()),
    ),
    _Module(
      'Stairs',
      'One flight, one-way slab',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const StairsScreen(),
    ),
    _Module(
      'Levels',
      'Benchmark and the survey',
      GlyphKind.slab,
      _Engine.ownEngine,
      (_) => const LevelsScreen(),
    ),
    _Module(
      'Load chain',
      'Slab to beam to column to soil',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const LoadChainScreen(),
    ),
    _Module(
      'Schedules',
      'Bars, counts, weights',
      GlyphKind.schedule,
      _Engine.ownEngine,
      (_) => const ScheduleScreen(),
    ),
    _Module(
      'Analysis',
      'The frame, line by line',
      GlyphKind.analysis,
      _Engine.ownEngine,
      (_) => const AnalysisScreen(),
    ),
    _Module(
      'Reports',
      'The set, as one PDF',
      GlyphKind.reports,
      _Engine.ownEngine,
      (_) => const ReportsScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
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
            const Positioned.fill(child: CustomPaint(painter: SheetGrid())),
            SafeArea(
              bottom: false,
              child: ListView(
                // The bottom padding clears the navigation bar and adds a
                // margin, so the last row of modules is reachable in full
                // instead of being cut off mid-title.
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 96),
                children: [
                  _Header(),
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
                  Row(
                    children: [
                      Expanded(
                        child: _DesignPage(
                          title: tr('Loads'),
                          subtitle: tr('Areal loads, computed'),
                          icon: Icons.calculate_outlined,
                          onTap: () => Navigator.of(context)
                              .push(appRoute<void>((_) => const LoadsScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DesignPage(
                          title: tr('Slabs'),
                          subtitle: tr('Panel by panel'),
                          icon: Icons.dashboard_customize_outlined,
                          onTap: () => Navigator.of(context)
                              .push(appRoute<void>((_) => const SlabScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DesignPage(
                          title: tr('Bars'),
                          subtitle: tr('A schedule per element'),
                          icon: Icons.table_rows_outlined,
                          onTap: () => Navigator.of(context).push(
                            appRoute<void>((_) => const BarSchedulesScreen()),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const SizedBox(width: 0),
                      Expanded(
                        child: _DesignPage(
                          title: tr('Inputs'),
                          subtitle: tr('Cover and fire'),
                          icon: Icons.tune_outlined,
                          onTap: () => Navigator.of(
                            context,
                          ).push(appRoute<void>((_) => const InputsScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DesignPage(
                          title: tr('Model'),
                          subtitle: tr('Grid, columns, floors'),
                          icon: Icons.grid_on_outlined,
                          onTap: () => Navigator.of(context)
                              .push(appRoute<void>((_) => const PlanScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DesignPage(
                          title: tr('Charts'),
                          subtitle: tr('Interaction, live'),
                          icon: Icons.show_chart,
                          onTap: () => Navigator.of(
                            context,
                          ).push(appRoute<void>((_) => const ChartsScreen())),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // The empty-model entry: a plot in, a suggested column
                      // grid out. It writes the pairs into the project and
                      // nothing else; no grid reaches his model without him
                      // accepting it.
                      Expanded(
                        child: _DesignPage(
                          title: tr('Site'),
                          subtitle: tr('Columns from the plot'),
                          icon: Icons.architecture_outlined,
                          onTap: () => Navigator.of(
                            context,
                          ).push(appRoute<void>((_) => const LayoutScreen())),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(child: SizedBox()),
                    ],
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
                              child: _Tile(module: m),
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
              tr('ASTRUCT'),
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
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        // The project card is the one raised surface on the page: the palette's
        // card, its hairline, and a shadow that is a shadow on paper too rather
        // than a black slab under a white sheet.
        color: context.palette.card,
        border: Border.all(color: context.palette.hairline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      child: Row(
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
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: MColors.blue500.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: MColors.blue500.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        tr('Create a project'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['NotoSansArabic'],
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: context.palette.ink,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            width: 92,
            height: 96,
            child: Opacity(
              opacity: open ? 0.95 : 0.55,
              child: const IsoFrame(showDimensions: false, compact: true),
            ),
          ),
        ],
      ),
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

/// The workbook the app is reading. No workbook is bundled: the file comes from
/// the device, is read as it was saved, and is remembered so the next launch
/// offers it again instead of asking every time.
class WorkbookCard extends StatefulWidget {
  const WorkbookCard({super.key});

  @override
  State<WorkbookCard> createState() => _WorkbookCardState();
}

class _WorkbookCardState extends State<WorkbookCard> {
  WorkbookSource? _source;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // A file opened earlier in this run shows immediately; the remembered one is
    // read from disk and fills in when it arrives.
    _source = WorkbookFiles.current;
    _remembered();
  }

  Future<void> _remembered() async {
    final s = await WorkbookFiles.rememberOnly();
    if (!mounted) return;
    if (s != null) setState(() => _source = s);
  }

  String? get _restoreError => WorkbookFiles.restoreError;

  Future<void> _open() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final path = await WorkbookFiles.pick();
      if (path == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final s = await WorkbookFiles.open(path);
      if (!mounted) return;
      setState(() {
        _source = s;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'That file could not be read: $e';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _source;
    final ms = WorkbookFiles.lastOpenMs;
    // Every colour here comes from the theme: in light this card is a light
    // panel, not white text on white.
    final p = Palette.of(Theme.of(context).brightness);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: p.surfaceAlt,
        border: Border.all(color: p.border),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('WORKBOOK'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9.5,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(child: HairRule()),
              const SizedBox(width: 10),
              Text(
                s == null ? tr('NONE OPEN') : tr('YOUR FILE'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                  color: p.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            s == null ? tr('No workbook open') : s.fileName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            s == null
                ? tr('Open your own .xlsx. Nothing is bundled with the app.')
                : '${s.sizeLabel} - read from your device; every value is the one the file stored'
                      '${ms == null ? '' : ', opened in ${(ms / 1000).toStringAsFixed(1)} s'}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 10.5,
              height: 1.45,
              color: p.textSecondary,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 6),
            Text(
              _error!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10.5,
                height: 1.4,
                color: p.error,
              ),
            ),
          ],
          if (_restoreError != null) ...[
            const SizedBox(height: 6),
            Text(
              _restoreError!,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10.5,
                height: 1.4,
                color: p.error,
              ),
            ),
          ],
          if (_source != null && WorkbookFiles.changedSinceLastRead) ...[
            const SizedBox(height: 6),
            Text(
              tr(
                'This file has changed since the app last read it. Open it again to read the new version.',
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10.5,
                height: 1.4,
                color: p.warning,
              ),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _busy ? null : _open,
              style: TextButton.styleFrom(
                backgroundColor: p.surface,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: Text(
                _busy
                    ? 'READING THE FILE...'
                    : (s == null
                          ? tr('OPEN WORKBOOK')
                          : tr('OPEN A DIFFERENT FILE')),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 10.5,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, {this.accent = false});
  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? const Color(0xFFC77700) : const Color(0xFF7E93AA);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.45)),
        color: color.withValues(alpha: 0.08),
      ),
      child: Text(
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
    );
  }
}

enum _Engine { evaluator, ownEngine, none }

class _Module {
  const _Module(
    this.title,
    this.subtitle,
    this.glyph,
    this.engine,
    this.builder,
  );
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
  Color get statusColor => switch (engine) {
    _Engine.evaluator => MColors.blue500,
    _Engine.ownEngine => const Color(0xFFC77700),
    _Engine.none => const Color(0xFF6F8298),
  };
}

class _Tile extends StatelessWidget {
  const _Tile({required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) {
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
                    color: context.palette.ground.withValues(alpha: 0.55),
                    border: Border.all(color: context.palette.hairline),
                  ),
                  child: ModuleGlyph(module.glyph, dim: !built, size: 40),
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

class _NoticeStrip extends StatelessWidget {
  const _NoticeStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.hairline),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 15, color: Color(0xFFC77700)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              tr('NOT VERIFIED - DO NOT USE FOR FINAL DESIGN'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 10,
                letterSpacing: 0.8,
                height: 1.4,
                color: Color(0xFFC7D4E4),
              ),
            ),
          ),
        ],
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
              // No screen sits behind Tools yet, so the item stays inert
              // rather than pretending to go somewhere.
              _BarItem(icon: Icons.build_outlined, label: tr('Tools')),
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
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              MColors.blue500.withValues(alpha: 0.18),
              MColors.blue500.withValues(alpha: 0.05),
            ],
          ),
          border: Border.all(color: MColors.blue500.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: MColors.blue500),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 15,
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
