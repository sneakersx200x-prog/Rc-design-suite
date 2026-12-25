import 'package:flutter/material.dart';

import '../plan_editor/plan_canvas.dart';
import '../plan_editor/plan_doc.dart';
import '../plan_editor/plan_geometry.dart';
import '../plan_editor/plan_to_model.dart';
import '../app_route.dart';
import 'app_bottom_bar.dart';
import 'module_drawer.dart';
import 'modules_page.dart';
import '../materials/quantity_board.dart';
import 'material_tokens.dart';
import 'tokens.dart';

/// One line of the checks panel: the check's own name, the number that decides
/// it, and its utilisation against the limit.
///
/// The values come from the engine that printed them, never from here: a
/// utilisation typed into a screen is a claim nobody computed.
class CheckRow {
  const CheckRow({
    required this.name,
    required this.detail,
    required this.utilisation,
  });

  /// The element's own code, as the engine and the sheet name it.
  final String name;

  /// What the check is measured on, with its unit, already formatted by the
  /// caller from the engine's numbers.
  final String detail;

  /// The ratio against the limit: 1.00 is the limit itself.
  final double utilisation;

  /// The state as a word. Two states, not three: the sheet decides a check by
  /// whether the utilisation is over 1.00 or not, and the report prints exactly
  /// that pair. A third band invented here would be a state the sheet never
  /// named, and the numbers would not say why.
  String get status => utilisation > 1.0 ? 'FAIL' : 'PASS';

  int get _rank => status == 'FAIL' ? 0 : 1;
}

/// The dashboard: the drawer, the top bar, the six material cards, the plan and
/// the checks.
///
/// Every panel here shows a value the app already computes or a widget the app
/// already has. Nothing on this screen is a mock and nothing is typed by hand.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.concreteM3,
    required this.steelKg,
    required this.formworkM2,
    required this.footings,
    required this.checks,
    required this.plan,
    required this.projectLabel,
    required this.floors,
    required this.widthM,
    required this.depthM,
    required this.steelByElement,
    required this.concreteByElement,
    required this.board,
    this.checksNote,
  });

  final double concreteM3;
  final double steelKg;
  final double formworkM2;
  final int footings;
  final List<CheckRow> checks;

  /// The project's own plan, drawn by the editor's painter.
  final PlanDoc plan;

  /// What the top bar calls the open project, and what the header line says
  /// about the building - all read from the model.
  final String projectLabel;
  final int floors;
  final double widthM;
  final double depthM;

  /// Quantities per element, in each material's own unit. Empty when nothing
  /// has been scheduled yet: the donut then says so instead of drawing a ring.
  final Map<String, double> steelByElement;
  final Map<String, double> concreteByElement;

  /// Cement, sand, gravel and bricks, from the project's own inputs and the
  /// sheet's own arithmetic. When an input is missing the card names it instead
  /// of printing a zero that was never computed.
  /// The six quantities, engine-sourced, with the rate beside each and the
  /// cement split by use. Null only before the board has been built.
  final QuantityBoard? board;

  /// Why the check list is empty, in the engine's own words, when the design
  /// refused. "0 checks, 0 failing" over a project whose footings were never
  /// designed reads as a clean building, which is the opposite of the truth.
  final String? checksNote;

  /// The dashboard is the app's home screen. The flag stays as an escape
  /// hatch to the old module grid - `--dart-define=DASHBOARD_ONLY=false` - and
  /// defaults to on, so the screen the app opens on is this one.
  static const bool enabled = bool.fromEnvironment(
    'DASHBOARD_ONLY',
    defaultValue: true,
  );

  /// Opens the module panel on the first frame, so the panel can be
  /// photographed from a real build.
  static const bool openDrawerOnStart = bool.fromEnvironment('DRAWER_OPEN');

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// The module panel, opened over the screen. Not a Material Drawer: this
  /// panel is a widget of our own, laid over the content, so the screen does
  /// not depend on a DrawerController - and it is the shape the direction's
  /// own sidebar has.
  bool _panelOpen = false;

  @override
  void initState() {
    super.initState();
    if (DashboardScreen.openDrawerOnStart) {
      // After the first frame and a beat: opening it during the frame that
      // lays the screen out is what threw on the web build, and the drawer is
      // only being photographed here, so a short wait costs nothing.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future<void>.delayed(const Duration(milliseconds: 400), () {
          if (mounted) setState(() => _panelOpen = true);
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final concreteM3 = widget.concreteM3;
    final steelKg = widget.steelKg;
    final footings = widget.footings;
    final checks = widget.checks;
    final plan = widget.plan;
    final projectLabel = widget.projectLabel;
    final floors = widget.floors;
    final widthM = widget.widthM;
    final depthM = widget.depthM;
    final steelByElement = widget.steelByElement;
    final concreteByElement = widget.concreteByElement;
    final board = widget.board;
    QuantityTile? tile(String key) => board?.tile(key);
    final note = '$footings footings, from the engine';
    final cards = <Widget>[
      // The six cards his page carries, in its order. Four of them have no
      // engine behind them yet, and they say so in place instead of holding
      // the shape of the page hostage to a number nobody can source: a card
      // that prints "not computed" is a to-do, a card that prints 0 is a lie.
      MaterialCard(
        name: 'RC concrete',
        colour: MaterialTokens.concrete,
        icon: Icons.view_in_ar_outlined,
        value: board?.concreteM3 ?? concreteM3,
        parts: [for (final e in concreteByElement.values) e],
        // The board's own rate: cubic metres per square metre built. It falls
        // back to per-footing only when the board has no built area to divide
        // by, which is a project with no floors yet.
        secondary:
            tile('concrete')?.rate ??
            (footings > 0
                ? '${(concreteM3 / footings).toStringAsFixed(2)} m³ per footing'
                : null),
        unit: 'm³',
        note: note,
      ),
      MaterialCard(
        name: 'Reinforcing steel',
        colour: MaterialTokens.steel,
        icon: Icons.blur_on_outlined,
        value: board?.steelKg ?? steelKg,
        parts: [for (final e in steelByElement.values) e],
        secondary:
            tile('steel')?.rate ??
            (concreteM3 > 0
                ? '${(steelKg / concreteM3).toStringAsFixed(1)} kg / m³ concrete'
                : null),
        unit: 'kg',
        note: note,
      ),
      // The four below are the takeoff's, not a number typed here: the cement
      // in bags with its tonnes and the mix's own kg per cubic metre, the sand
      // with its volume per cubic metre of concrete, the gravel with the
      // sand-to-gravel ratio the mix gives, and the bricks with the wall the
      // count came from. A tile whose input is missing names that input.
      _materialCard(
        context,
        name: 'Cement',
        colour: MaterialTokens.cement,
        icon: Icons.inventory_2_outlined,
        value: tile('cement')?.value,
        unit: 'bag',
        secondary: tile('cement')?.rate,
        reason: tile('cement')?.missing,
      ),
      _materialCard(
        context,
        name: 'Sand',
        colour: MaterialTokens.aggregate,
        icon: Icons.grain_outlined,
        value: tile('sand')?.value,
        unit: 'm³',
        secondary: tile('sand')?.rate,
        reason: tile('sand')?.missing,
      ),
      _materialCard(
        context,
        name: 'Gravel / dolomite',
        colour: MaterialTokens.aggregate,
        icon: Icons.landscape_outlined,
        value: tile('gravel')?.value,
        unit: 'm³',
        secondary: tile('gravel')?.rate,
        reason: tile('gravel')?.missing,
      ),
      _materialCard(
        context,
        name: 'Bricks',
        colour: MaterialTokens.formwork,
        icon: Icons.grid_view_outlined,
        value: tile('brick')?.value,
        unit: 'pcs',
        secondary: tile('brick')?.rate,
        reason: tile('brick')?.missing,
      ),
    ];
    final sorted = [...checks]
      ..sort((a, b) {
        final r = a._rank.compareTo(b._rank);
        if (r != 0) return r;
        return b.utilisation.compareTo(a.utilisation);
      });
    final panel = ModuleDrawerPanel(
      onPick: (entry) {
        final open = entry.builder!;
        setState(() => _panelOpen = false);
        Navigator.of(context).push(appRoute<void>(open));
      },
      onOpenModules: () {
        setState(() => _panelOpen = false);
        Navigator.of(context).push(appRoute<void>((_) => const ModulesPage()));
      },
    );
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
                        icon: Icon(Icons.menu, size: 18, color: p.ink),
                        onPressed: () =>
                            setState(() => _panelOpen = !_panelOpen),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Dashboard',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['NotoSansArabic'],
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        projectLabel,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: ['NotoSansArabic'],
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700,
                          color: p.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      _Header(
                        label: projectLabel,
                        floors: floors,
                        widthM: widthM,
                        depthM: depthM,
                        checks: checks,
                      ),
                      const SizedBox(height: 12),
                      _CardGrid(cards: cards),
                      const SizedBox(height: 12),
                      _LivePlanPanel(plan: plan),
                      const SizedBox(height: 12),
                      _QuantitiesCard(
                        steel: steelByElement,
                        concrete: concreteByElement,
                      ),
                      if (board != null && board.cementByUse.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _CementByUseCard(byUse: board.cementByUse),
                      ],
                      const SizedBox(height: 12),
                      _ChecksPanel(rows: sorted, note: widget.checksNote),
                    ],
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
            Positioned(top: 0, bottom: 0, left: 0, child: panel),
          ],
        ],
      ),
      // Not const: a const bar is canonicalised, so a rebuild from a language
      // change compares the identical instance and skips the subtree, and the
      // words on the bar stay in the language they were built in. The other
      // three sites were fixed in 4324458f; this one was missed.
      bottomNavigationBar: AppBottomBar(current: 'home'),
    );
  }
}

/// The header the direction puts under the top bar: what the building is, then
/// the three counts as chips. The counts come from the checks themselves, so a
/// chip cannot disagree with the list below it.
class _Header extends StatelessWidget {
  const _Header({
    required this.label,
    required this.floors,
    required this.widthM,
    required this.depthM,
    required this.checks,
  });

  final String label;
  final int floors;
  final double widthM;
  final double depthM;
  final List<CheckRow> checks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pass = checks.where((c) => c.status == 'PASS').length;
    final fail = checks.where((c) => c.status == 'FAIL').length;
    final review = checks.length - pass - fail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '$floors floors · ${widthM.toStringAsFixed(1)} × '
          '${depthM.toStringAsFixed(1)} m · ECP 203/2025',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 11.5,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${checks.length} checks computed · ${pass} pass',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 10,
            color: p.muted,
          ),
        ),
        const SizedBox(height: 6),
        // Two chips, the way his page carries them: what still asks a question
        // and what came out numerically wrong. A third chip for the passes was
        // a count nobody acts on, and it pushed the two that matter apart.
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Chip(
              word: 'Review required ·',
              count: review,
              colour: MColors.review,
              countFirst: false,
            ),
            _Chip(
              word: fail == 1 ? 'numeric failure' : 'numeric failures',
              count: fail,
              colour: fail == 0 ? MColors.pass : MColors.fail,
              countFirst: true,
            ),
          ],
        ),
      ],
    );
  }
}

/// One status chip: a dot in the state's colour, the count, and the word.
class _Chip extends StatelessWidget {
  const _Chip({
    required this.word,
    required this.count,
    required this.colour,
    this.countFirst = true,
  });

  final String word;
  final int count;
  final Color colour;

  /// "0 numeric failures" reads count first; "Review required · 4" reads the
  /// words first. One chip cannot have both orders, so the caller says which.
  final bool countFirst;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsetsDirectional.only(start: 7, end: 10),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colour.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            countFirst ? '$count $word' : '$word $count',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: colour,
            ),
          ),
        ],
      ),
    );
  }
}

/// The material cards in two columns, each 124 tall, the way the direction
/// lays them out on a phone: an odd last card keeps its half width rather than
/// stretching across the screen.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += 2) {
      final left = cards[i];
      final right = i + 1 < cards.length ? cards[i + 1] : null;
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 12));
      rows.add(
        SizedBox(
          height: 124,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: left),
              const SizedBox(width: 12),
              Expanded(child: right ?? const SizedBox.shrink()),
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

/// The plan, drawn by the plan editor's own painter.
///
/// The widget is the editor's, not a second drawing built for this screen: a
/// plan drawn by anything other than the thing that edits it is a picture of a
/// plan. With no project open the canvas is empty, and it says so.
class _LivePlanPanel extends StatelessWidget {
  const _LivePlanPanel({required this.plan});

  final PlanDoc plan;

  /// The same numbers the painter is given, so the axes sit on the grid they
  /// name and not near it.
  static const double _pxPerM = 10;
  static const Offset _origin = Offset(42, 168);

  List<(double, double, String)> get _axes {
    final g = DrawnGrid.of(plan);
    if (g == null) return const [];
    return [
      for (var i = 0; i < g.xs.length; i++)
        (_origin.dx + g.xs[i] * _pxPerM, 0, String.fromCharCode(65 + i)),
    ];
  }

  List<(double, double, String)> get _rows {
    final g = DrawnGrid.of(plan);
    if (g == null) return const [];
    return [
      for (var i = 0; i < g.ys.length; i++)
        (0, _origin.dy - g.ys[i] * _pxPerM, '${i + 1}'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.hairline),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Text(
                  'LIVE PLAN',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 9,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                    color: p.muted,
                  ),
                ),
                const Spacer(),
                Text(
                  'N.T.S.',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 9,
                    color: p.mutedDeep,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 214,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: PlanPainter(
                          doc: plan,
                          viewport: const PlanViewport(
                            pxPerM: 10,
                            origin: Offset(42, 168),
                          ),
                          settings: const SnapSettings(),
                          tool: PlanTool.select,
                          palette: SheetPalette.cad,
                          wallThicknessM: 0.25,
                          columnSizeM: 0.4,
                        ),
                      ),
                    ),
                    // The axes the direction draws: letters across the top,
                    // numbers down the side, read from the drawing's own
                    // column grid rather than typed here.
                    for (final axis in _axes)
                      Positioned(
                        left: axis.$1 - 4,
                        top: 30,
                        child: Text(
                          axis.$3,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: p.muted,
                          ),
                        ),
                      ),
                    for (final row in _rows)
                      Positioned(
                        left: 4,
                        top: row.$2 - 6,
                        child: Text(
                          row.$3,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: p.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final layer in const [
                  'Grid',
                  'Columns',
                  'Walls',
                  'Dimensions',
                ])
                  Container(
                    height: 20,
                    padding: const EdgeInsetsDirectional.only(start: 7, end: 9),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.hairline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, size: 10, color: p.muted),
                        const SizedBox(width: 4),
                        Text(
                          layer,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
            child: Text(
              '${plan.columns.length} columns, ${plan.runs.length} walls',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 9.5,
                color: p.mutedDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The checks, worst first: what fails is at the top, because the person
/// opening this screen is looking for the problem, not for the passes.
class _ChecksPanel extends StatelessWidget {
  const _ChecksPanel({required this.rows, this.note});

  final List<CheckRow> rows;

  /// The engine's reason there is nothing to check, when it refused.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final failing = rows.where((r) => r.status == 'FAIL').length;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: p.hairline),
        borderRadius: BorderRadius.circular(10),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (note != null && rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                note!,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11,
                  height: 1.4,
                  color: p.mutedDeep,
                ),
              ),
            ),
          Row(
            children: [
              Text(
                'CHECKS',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
              const Spacer(),
              Text(
                '${rows.length} checks, $failing failing',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9,
                  color: p.mutedDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final r in rows) ...[
            _CheckCard(row: r),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({required this.row});

  final CheckRow row;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final colour = switch (row.status) {
      'FAIL' => MaterialTokens.excavation,
      'REVIEW' => MaterialTokens.cement,
      _ => MaterialTokens.steel,
    };
    // The bar runs from 0.50 to the limit at 1.00, not from zero: every
    // footing in a real design sits between 0.9 and 1.0, and a bar drawn from
    // zero shows those rows as identical. Below 0.50 the bar is empty, and the
    // number beside it is still the truth.
    final fill = ((row.utilisation - 0.5) / 0.5).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: p.ground,
        border: Border.all(color: p.hairline),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.name,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
              Text(
                row.status,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 8.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                  color: colour,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '${row.detail} · utilisation ${row.utilisation.toStringAsFixed(2)}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 9.5,
              color: p.mutedDeep,
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: fill,
              minHeight: 4,
              backgroundColor: p.hairline,
              valueColor: AlwaysStoppedAnimation<Color>(colour),
            ),
          ),
        ],
      ),
    );
  }
}

/// The quantities card: two tabs, one material each, and a ring split by the
/// element the quantity came from.
///
/// Steel and concrete are never in the same ring: kilograms and cubic metres do
/// not add up, and a ring that mixed them would be a picture of nothing. Each
/// ring is one material, one unit, and the elements that carry it.
class _QuantitiesCard extends StatefulWidget {
  const _QuantitiesCard({required this.steel, required this.concrete});

  final Map<String, double> steel;
  final Map<String, double> concrete;

  @override
  State<_QuantitiesCard> createState() => _QuantitiesCardState();
}

class _QuantitiesCardState extends State<_QuantitiesCard> {
  late bool _steel = widget.steel.isNotEmpty || widget.concrete.isEmpty;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final parts = _steel ? widget.steel : widget.concrete;
    final unit = _steel ? 'kg' : 'm³';
    final colour = _steel ? MaterialTokens.steel : MaterialTokens.concrete;
    final total = parts.values.fold<double>(0, (a, b) => a + b);
    final rows = parts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'QUANTITIES',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
              const Spacer(),
              Text(
                'by element',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 9,
                  color: p.mutedDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 30,
            decoration: BoxDecoration(
              color: p.ground,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: p.hairline),
            ),
            child: Row(
              children: [
                for (final isSteel in const [true, false])
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _steel = isSteel),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: _steel == isSteel ? p.card : null,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          isSteel ? 'Steel' : 'Concrete',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: ['NotoSansArabic'],
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _steel == isSteel ? p.ink : p.muted,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (total <= 0)
            Text(
              'nothing scheduled yet',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 11,
                color: p.mutedDeep,
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 104,
                  height: 104,
                  child: CustomPaint(
                    painter: _DonutPainter(
                      values: [for (final r in rows) r.value],
                      colour: colour,
                      track: p.hairline,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            total >= 100
                                ? total.toStringAsFixed(0)
                                : total.toStringAsFixed(1),
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: ['NotoSansArabic'],
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              height: 1,
                              color: p.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            unit,
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontFamilyFallback: ['NotoSansArabic'],
                              fontSize: 9,
                              color: p.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colour.withValues(
                                  alpha: 1.0 - (i / (rows.length * 1.8)),
                                ),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                rows[i].key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontFamilyFallback: ['NotoSansArabic'],
                                  fontSize: 10.5,
                                  color: p.muted,
                                ),
                              ),
                            ),
                            Text(
                              '${rows[i].value.toStringAsFixed(0)} '
                              '${(rows[i].value / total * 100).toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontFamily: 'Manrope',
                                fontFamilyFallback: ['NotoSansArabic'],
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          // What the total covers. The numbers come from the elements the app
          // has designed, and on a project whose footings are the only designed
          // element that is not the whole building: a total that does not say
          // what it totals is a number the reader will use for the wrong thing.
          if (total > 0) ...[
            const SizedBox(height: 10),
            Text(
              'computed elements only: '
              '${rows.map((r) => r.key).join(' · ')}',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 9.5,
                color: p.mutedDeep,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The ring: one arc per element, in the material's colour, on the hairline
/// track. Nothing is drawn for a quantity of zero.
/// Where the cement goes: the takeoff's own four lines - structural concrete,
/// masonry, plaster and floors - in tonnes, with each line's share of the
/// total. Nothing here is a percentage somebody chose: the share is the line
/// over the sum of the lines.
class _CementByUseCard extends StatelessWidget {
  const _CementByUseCard({required this.byUse});

  /// Tonnes of cement, keyed by where it goes.
  final Map<String, double> byUse;

  static String _label(String key) => switch (key) {
    'structural concrete' => 'Structural concrete',
    'masonry' => 'Masonry',
    'plaster' => 'Plaster',
    'floors' => 'Floors',
    _ => key,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = byUse.values.fold<double>(0, (a, b) => a + b);
    final rows = byUse.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'CEMENT BY USE',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w700,
                  color: p.muted,
                ),
              ),
              const Spacer(),
              Text(
                '${total.toStringAsFixed(1)} t',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _label(row.key),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 11,
                        color: p.muted,
                      ),
                    ),
                  ),
                  Text(
                    '${row.value.toStringAsFixed(1)} t',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      total > 0
                          ? '${(100 * row.value / total).toStringAsFixed(0)} %'
                          : '—',
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 11,
                        color: p.muted,
                      ),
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

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colour,
    required this.track,
  });

  final List<double> values;
  final Color colour;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 5;
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final stroke = 12.0;
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    final total = values.fold<double>(0, (a, b) => a + b);
    if (total <= 0) return;
    var start = -1.5707963267948966;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 6.283185307179586;
      if (sweep <= 0) continue;
      canvas.drawArc(
        rect,
        start,
        sweep - 0.02,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..color = colour.withValues(alpha: 1.0 - (i / (values.length * 1.8))),
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.values != values || old.colour != colour || old.track != track;
}

/// One material card, with the state the page must show instead of a zero.
///
/// A number nobody computed prints the design's dash and the input that is
/// missing, named: "not computed" on its own tells him nothing he can act on.
/// The colour and the unit come from the design's tokens and from the engine,
/// so cement is the cement colour and carries tonnes with the bag count under
/// it, not a bag count alone.
Widget _materialCard(
  BuildContext context, {
  required String name,
  required Color colour,
  required IconData icon,
  required double? value,
  required String unit,
  String? secondary,
  String? reason,
}) => MaterialCard(
  name: name,
  colour: colour,
  icon: icon,
  value: value,
  unit: unit,
  secondary: secondary,
  note: value == null ? (reason ?? 'needs an input') : null,
);
