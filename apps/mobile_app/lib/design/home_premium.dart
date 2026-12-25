import 'package:material_ui/material_ui.dart';

import 'sheet_scaffold.dart';
import '../app_route.dart';
import '../app_state.dart';
import '../l10n.dart';
import '../new_project_screen.dart';
import '../ownership.dart';
import '../project_store.dart';
import '../bar_schedules_screen.dart';
import '../inputs_screen.dart';
import '../settings_screen.dart';
import '../aggregate_screen.dart';
import '../building_screen.dart';
import '../combined_footing_screen.dart';
import '../ribbed_screen.dart';
import '../geotech_screen.dart';
import '../slab_screen.dart';
import 'app_bottom_bar.dart';
import 'module_done_mark.dart';
import 'module_glyphs.dart';
import 'modules_page.dart';
import 'module_drawer.dart';
import 'module_state.dart';
import 'home_project_plan.dart';
import '../climate_project.dart';
import '../climate_tables.dart';
import '../loads_screen.dart';
import '../seismic_screen.dart';
import '../wind_screen.dart';
import '../plan_screen.dart';
import 'tokens.dart';
import '../charts_screen.dart';
import '../tools_screen.dart';
import '../app_identity.dart';
import 'module_nav.dart';

// Home, drawn on the splash's sheet: the same hairlines, the same blueprint
// grid, the same dimension and bubble vocabulary. The project card carries a
// miniature of the saved plan, the tiles carry drawn marks, and every module
// says plainly whether it is built.
//
// Honesty rules that survive the styling: a module that is not built is dimmed
// and says NOT AVAILABLE, and the only verdict words on the screen are the
// sheet's own.

/// The screens that have not moved to the new design yet keep the reading
/// direction they were built in, so nothing half-migrated ships.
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

  /// The home screen's grid, read from the one catalogue the drawer and the
  /// modules page read: same names, same order, same count.
  ///
  /// It used to be a second hand-written list, and it drifted: the grid had 28
  /// tiles while the drawer had 34, and the count above it read 15 of a plan of
  /// 18 that nothing kept. A number on the home screen that does not count the
  /// thing under it is worse than no number.
  List<_Module> _modulesFor(NavGroup group) => [
    for (final e in navEntriesIn(group))
      _Module(
        e.id,
        e.title,
        e.blurb,
        e.built ? _Engine.ownEngine : _Engine.none,
        e.builder,
        e.state,
      ),
  ];

  /// The design pages he can enter now, as compact shortcuts. They are not part of his
  /// module grid, so the count on that grid stays his.
  List<Widget> _designPages(BuildContext context) => [
    // The tools section he asked for. It leads the grid because it is the page
    // he reaches for when he wants to work a number out rather than design an
    // element, and the bar below carries the same door for a thumb.
    _DesignPage(
      key: const ValueKey('home-page-tools'),
      title: tr('Tools'),
      subtitle: tr('Analysis, loads, checks, charts'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const ToolsScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-loads'),
      title: tr('Loads'),
      subtitle: tr('Areal loads, computed'),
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
      onTap: () =>
          Navigator.of(context).push(appRoute<void>((_) => const WindScreen())),
    ),
    // Seismic sits beside Wind: both are the lateral load the chapter gives
    // the building, and the engineer looking for one looks here.
    _DesignPage(
      key: const ValueKey('home-page-seismic'),
      title: tr('Seismic'),
      subtitle: tr('Zone to the base shear'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const SeismicScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-slabs'),
      title: tr('Slabs'),
      subtitle: tr('Panel by panel'),
      onTap: () =>
          Navigator.of(context).push(appRoute<void>((_) => const SlabScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-bars'),
      title: tr('Bars'),
      subtitle: tr('A schedule per element'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const BarSchedulesScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-inputs'),
      title: tr('Inputs'),
      subtitle: tr('Cover and fire'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const InputsScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-model'),
      title: tr('Model'),
      subtitle: tr('Grid, columns, floors'),
      onTap: () =>
          Navigator.of(context).push(appRoute<void>((_) => const PlanScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-charts'),
      title: tr('Charts'),
      subtitle: tr('Interaction, live'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const ChartsScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-geotech'),
      title: tr('Geotech'),
      subtitle: tr('Boreholes, piles'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const GeotechScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-aggregate'),
      title: tr('Aggregate'),
      subtitle: tr('Size, type, clear spacing'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const AggregateScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-building'),
      title: tr('Building'),
      subtitle: tr('Elevation, floors, loads'),
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const BuildingScreen())),
    ),
    _DesignPage(
      key: const ValueKey('home-page-combined-footing'),
      title: tr('Combined footing'),
      subtitle: tr('Two columns, one base'),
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
      onTap: () =>
          Navigator.of(context)
              .push(appRoute<void>((_) => const RibbedScreen())),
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
      builder: (context, _, _) => DrawerOverlay(builder: _page),
    );
  }

  Widget _page(BuildContext context, VoidCallback openMenu) {
    return Scaffold(
      backgroundColor: context.palette.ground,
      // Not const: a const child is the same instance on every rebuild, so the
      // element is never rebuilt and the bar kept the language it was first
      // built in - English labels under Arabic tiles.
      bottomNavigationBar: AppBottomBar(current: 'home'),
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
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
                children: [
                  _Header(onMenu: openMenu),
                  const SizedBox(height: 14),
                  if (AppState.instance.storageError != null) ...[
                    const SizedBox(height: 14),
                    _StorageBanner(message: AppState.instance.storageError!),
                  ],
                  const SizedBox(height: 22),
                  ValueListenableBuilder<int>(
                    valueListenable: AppState.instance.valueRevision,
                    builder: (context, _, _) => _ProjectCard(
                      project: AppState.instance.project,
                      projectName: projectName ?? AppState.instance.projectName,
                      verdict: verdict,
                      onOpen: () => Navigator.of(context)
                          .push(appRoute<void>((_) => const BuildingScreen())),
                      onCreate: () async {
                        final p = await Navigator.of(context).push<Project>(
                          appRoute<Project>((_) => const NewProjectScreen()),
                        );
                        if (p != null && mounted) setState(() {});
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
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
                        // The count says what the marks under it say. It used
                        // to read "15 BUILT / 18" against a plan nothing kept,
                        // and then "34 / 34" beside thirty-four hollow rings:
                        // a number that contradicts the mark beside it teaches
                        // the reader to believe neither.
                        trf('{0} modules · {1} verified', [
                          '${kNavCatalogue.length}',
                          '${kNavCatalogue.where((e) => e.state == ModuleState.built).length}',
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
                  for (final group in NavGroup.values) ...[
                    const SizedBox(height: 16),
                    if (group != NavGroup.modules) ...[
                      Text(
                        group.label(context),
                        key: ValueKey('home-group-${group.name}'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['NotoSansArabic'],
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.palette.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _HomeGrid(
                      children: [
                        for (final m in _modulesFor(group))
                          _Tile(
                            key: ValueKey<String>('home-module-${m.id}'),
                            module: m,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                  _HomeGrid(children: _designPages(context)),

                  const SizedBox(height: 22),
                  _SettingsRow(),
                  const SizedBox(height: 14),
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
  const _Header({required this.onMenu});

  final VoidCallback onMenu;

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
            // Let the stamp use all the room left between the name and the
            // buttons, without squeezing the code onto a clipped line.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    tr('ECP 203/2025'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                    overflow: TextOverflow.ellipsis,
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
            IconButton(
              key: const ValueKey('home-drawer-button'),
              tooltip: tr('Modules'),
              onPressed: onMenu,
              icon: Icon(Icons.menu, size: 18, color: context.palette.ink),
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
  const _ProjectCard({
    required this.project,
    required this.projectName,
    required this.verdict,
    required this.onCreate,
    required this.onOpen,
  });

  final Project? project;
  final String? projectName, verdict;
  final Future<void> Function() onCreate;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final saved = project;
    final p = context.palette;
    final climate = decodeClimateInput(
      saved?.value<String>(kClimateModule, kClimateInputKey),
    );
    final governorate = governorateOf(climate?.governorate);
    final region =
        governorate?.label(isArabic) ??
        climate?.governorate ??
        tr('not chosen');
    final modified = saved?.modified;
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(13, 14, 13, 8),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Project data'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: p.brand,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  projectName ?? tr('No project yet'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                if (saved != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    '${tr('Project region')}: $region',
                    style: TextStyle(fontSize: 12, color: p.ink),
                  ),
                  if (modified != null) ...[
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 3,
                      children: [
                        Text(
                          trf('Last edited {0}', ['']).trim(),
                          style: TextStyle(fontSize: 10, color: p.muted),
                        ),
                        Text(
                          '${modified.year}-'
                          '${modified.month.toString().padLeft(2, '0')}-'
                          '${modified.day.toString().padLeft(2, '0')}',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(fontSize: 10, color: p.muted),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      ModuleGlyph(GlyphKind.diagram, size: 17, accent: p.ink),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          tr('Open in 3D'),
                          style: TextStyle(
                            color: p.brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (saved != null) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: SizedBox(
                height: 108,
                child: HomeProjectPlan(project: saved),
              ),
            ),
          ],
        ],
      ),
    );
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (saved == null)
            body
          else
            InkWell(
              key: const ValueKey('home-open-project'),
              onTap: onOpen,
              child: body,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                if (saved != null)
                  _HomeButton(
                    key: const ValueKey('home-open-project-button'),
                    label: tr('Open project'),
                    filled: true,
                    onTap: onOpen,
                  ),
                _HomeButton(
                  key: const ValueKey('home-add-project'),
                  label: tr('Add project'),
                  filled: saved == null,
                  onTap: () => onCreate(),
                ),
                _Chip(
                  verdict ?? tr('NO RESULTS YET'),
                  accent: saved != null && verdict != null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One button on the home screen: filled for the thing to do first, outlined
/// for the one beside it. Two ways in, one shape.
class _HomeButton extends StatelessWidget {
  const _HomeButton({
    super.key,
    required this.label,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStateProperty.resolveWith(
        (state) => state.contains(WidgetState.disabled)
            ? p.fill
            : (filled ? p.ink : p.card),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (state) => state.contains(WidgetState.disabled)
            ? p.muted
            : (filled ? p.ground : p.ink),
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (state) =>
            state.contains(WidgetState.pressed) ||
                state.contains(WidgetState.focused)
            ? (filled ? p.ground : p.ink).withValues(alpha: 0.13)
            : Colors.transparent,
      ),
      side: WidgetStatePropertyAll(
        BorderSide(color: filled ? Colors.transparent : p.hairline),
      ),
    );
    return filled
        ? FilledButton(onPressed: onTap, style: style, child: Text(label))
        : OutlinedButton(onPressed: onTap, style: style, child: Text(label));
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
    this.engine,
    this.builder,
    this.state,
  );

  /// A name the code and the tests hold, separate from the title he reads.
  ///
  /// The tile's key is built from this, not from the title: a key built from a
  /// title breaks the moment the title is reworded, and the test that walks to
  /// the screen would then fail for a reason that has nothing to do with
  /// whether he can open it.
  final String id;
  final String title, subtitle;
  final _Engine engine;
  final WidgetBuilder? builder;

  /// The module's own state, from the catalogue.
  final ModuleState state;

  bool get built => engine != _Engine.none;
  String get status => switch (engine) {
    _Engine.evaluator => 'EVALUATOR',
    _Engine.ownEngine => 'OWN ENGINE',
    _Engine.none => 'NOT AVAILABLE',
  };
}

class _HomeGrid extends StatelessWidget {
  const _HomeGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const gap = 12.0;
      // 77 logical pixels per card at 360, or two columns when the reader
      // enlarges the text enough to need room for the same full words.
      final scale = MediaQuery.textScalerOf(context).scale(11.5) / 11.5;
      final columns = bounds.maxWidth < 300 || scale > 1.6 ? 1 : 2;
      final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: width, child: child),
        ],
      );
    },
  );
}

class _HomeTileFace extends StatelessWidget {
  const _HomeTileFace({
    required this.title,
    required this.detail,
    required this.art,
    required this.ink,
    this.mark,
    this.onTap,
    this.dim = false,
  });

  final String title, detail;
  final Widget art;

  /// The element's own colour, used for the halo behind the drawing.
  final Color ink;
  final Widget? mark;
  final VoidCallback? onTap;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: detail,
      child: Material(
        color: dim ? p.card.withValues(alpha: 0.65) : p.card,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.hairline),
            ),
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The mark sits on the card itself. A wash of its own hue
                    // behind it was tried and dropped: the drawing carries the
                    // colour on its own, and the square around it read as a
                    // second object on the card.
                    SizedBox(width: 52, height: 52, child: Center(child: art)),
                    const Spacer(),
                    if (mark != null) mark!,
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 14.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: dim ? p.muted : p.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 11.5,
                    height: 1.35,
                    fontWeight: FontWeight.w400,
                    color: dim ? p.muted : p.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.module});
  final _Module module;

  @override
  Widget build(BuildContext context) {
    return _HomeTileFace(
      title: tr(module.title),
      detail: '${tr(module.subtitle)} · ${tr(module.status)}',
      ink: deckInkOf(module.id),
      // The deck draws a module's mark inside a ruled square, not on the card
      // bare: the rule is the mark's own colour at low alpha, never a fill, so
      // the drawing keeps the white and the black of its own details.
      art: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: deckInkOf(module.id).withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        child: ModuleGlyph(
          glyphOf(module.id),
          dim: !module.built,
          size: 22,
          weight: 2,
          accent: deckInkOf(module.id),
        ),
      ),
      mark: ModuleDoneMark(
        key: ValueKey<String>('home-done-${module.id}'),
        state: module.state,
        size: 8,
      ),
      dim: !module.built,
      onTap: !module.built
          ? null
          : () {
              AppState.instance.startProjectIfNone(tr('Untitled project'));
              Navigator.of(context).push(appRoute(module.builder!));
            },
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

/// A page the app can already open. Two of them exist and they are the ones
/// that compute rather than read, so they sit above his module grid.
class _DesignPage extends StatelessWidget {
  const _DesignPage({
    required super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final id = (key as ValueKey<String>).value.substring('home-page-'.length);
    return _HomeTileFace(
      title: title,
      detail: subtitle,
      ink: deckInkOf(id),
      art: ModuleGlyph(
        glyphOf(id),
        size: 40,
        weight: 2,
        accent: deckInkOf(id),
      ),
      onTap: onTap,
    );
  }
}
