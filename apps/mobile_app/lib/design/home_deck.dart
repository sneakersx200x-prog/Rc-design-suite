// The home screen, drawn the way his deck draws it: the model in its panel,
// the project, the one number that decides the design, the four counts, and
// every module in its group with its number.
//
// Nothing on this screen is typed in. The counts and the utilisation come from
// the engine that already answers for them, and a value the engine does not
// have prints the dash the deck leaves for it - never a zero, because a zero is
// a number and "no value" is not.
import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../app_version.dart';
import '../building_model.dart';
import '../footing_engine.dart';
import '../l10n.dart';
import 'app_bottom_bar.dart';
import 'dashboard_palette.dart';
import 'module_glyphs.dart';
import 'module_drawer.dart';
import 'sheet_scaffold.dart';
import 'tokens.dart';
import 'module_nav.dart';
import 'modules_page.dart';
import 'project_data_screen.dart';

/// Everything the deck prints, worked out once by the caller.
///
/// A nullable number is a value the engine did not give: the slot prints the
/// dash. A zero is a value it gave.
class HomeDeckData {
  const HomeDeckData({
    required this.projectName,
    required this.subtitle,
    required this.utilisation,
    required this.checks,
    required this.review,
    required this.floors,
    required this.bays,
    required this.columns,
    required this.footings,
    required this.widthM,
    required this.depthM,
  });

  final String projectName;
  final String subtitle;

  /// The worst utilisation the engine reported, or null when it reported none.
  final double? utilisation;
  final int checks;

  /// Checks the engine could not finish. The chip only appears when this is
  /// above zero: a REVIEW badge on a finished design is a badge that means
  /// nothing.
  final int review;

  final int floors;
  final int bays;
  final int columns;
  final int footings;
  final double widthM;
  final double depthM;

  /// The same figures the app's own dashboard reads, from the same engine.
  static HomeDeckData fromEngine() {
    final m = BuildingModel();
    final design = footingsForModel(m, config: sampleFootingsConfig).results;
    final w = m.xSpans.fold<double>(0, (a, s) => a + s);
    final d = m.ySpans.fold<double>(0, (a, s) => a + s);
    double? worst;
    var review = 0;
    for (final r in design) {
      final u = r.utilisation;
      if (u.isFinite) {
        if (worst == null || u > worst) worst = u;
      } else {
        review++;
      }
    }
    return HomeDeckData(
      projectName: AppState.instance.project?.name ?? tr('Untitled project'),
      subtitle: 'ECP 203-2025',
      utilisation: worst,
      checks: design.length,
      review: review,
      floors: m.floors,
      bays: m.xSpans.length * m.ySpans.length,
      columns: (m.xSpans.length + 1) * (m.ySpans.length + 1),
      footings: design.length,
      widthM: w,
      depthM: d,
    );
  }
}

/// One module on the deck: the id the catalogue knows it by, and the number it
/// carries on his page.
class DeckModule {
  const DeckModule(this.id, this.number);
  final String id;
  final String number;

  NavEntry? get entry {
    for (final e in kNavCatalogue) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// The deck's own word for a module the catalogue does not carry yet. It is
  /// named rather than printed as an id, and it draws unbuilt: a card that
  /// looks like a door and opens nothing is the dead button this app forbids.
  static const _deckOnly = {'model': ('Model', 'الموديل')};

  String get label {
    final e = entry;
    if (e != null) return tr(e.title);
    final own = _deckOnly[id];
    if (own == null) return id;
    return isArabic ? own.$2 : own.$1;
  }

  bool get built => entry?.builder != null;
}

class DeckGroup {
  const DeckGroup(this.titleEn, this.titleAr, this.modules);
  final String titleEn, titleAr;
  final List<DeckModule> modules;

  String get title => isArabic ? titleAr : titleEn;
}

/// The deck's own catalogue: 28 modules, in his order, in his four groups.
final List<DeckGroup> kDeckGroups = [
  DeckGroup('STRUCTURE', 'الهيكل', const [
    DeckModule('beams', '01'),
    DeckModule('slabs', '02'),
    DeckModule('punching', '03'),
    DeckModule('columns', '04'),
    DeckModule('rigid-frame', '05'),
    DeckModule('walls', '06'),
    DeckModule('footings', '07'),
    DeckModule('pile-cap', '08'),
    DeckModule('combined-footing', '09'),
    DeckModule('ribbed', '10'),
    DeckModule('stairs', '11'),
  ]),
  DeckGroup('LOADS & ANALYSIS', 'الأحمال والتحليل', const [
    DeckModule('loads', '12'),
    DeckModule('load-chain', '13'),
    DeckModule('wind', '14'),
    DeckModule('seismic', '15'),
    DeckModule('analysis', '16'),
    DeckModule('influence', '17'),
    DeckModule('levels', '18'),
  ]),
  DeckGroup('MODEL & DRAWINGS', 'الموديل والرسومات', const [
    DeckModule('plan', '19'),
    DeckModule('model', '20'),
    DeckModule('building', '21'),
    DeckModule('geotech', '22'),
    DeckModule('aggregate', '23'),
    DeckModule('inputs', '24'),
  ]),
  DeckGroup('OUTPUT', 'المخرجات', const [
    DeckModule('schedules', '25'),
    DeckModule('bar-schedules', '26'),
    DeckModule('charts', '27'),
    DeckModule('reports', '28'),
  ]),
];

int get kDeckModuleCount =>
    kDeckGroups.fold(0, (a, g) => a + g.modules.length);

class HomeDeck extends StatefulWidget {
  const HomeDeck({super.key, this.data, this.barCurrent = 'modules'});

  /// The figures. Null reads them from the engine, which is what the app does.
  final HomeDeckData? data;

  /// Which item of the bar reads as the screen the reader is on.
  final String barCurrent;

  @override
  State<HomeDeck> createState() => _HomeDeckState();
}

class _HomeDeckState extends State<HomeDeck> {
  /// The module panel, laid over the screen the way the app's own dashboard
  /// lays it. Not a Material Drawer: the home has to keep the same panel the
  /// rest of the app opens, and the panel is a widget of our own.
  bool _panelOpen = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data ?? HomeDeckData.fromEngine();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? DeckDark.text : DeckLight.text;
    final muted = dark ? DeckDark.muted : DeckLight.muted;
    final faint = dark ? DeckDark.faint : DeckLight.faint;
    final border = dark ? DeckDark.border : DeckLight.border;
    final surface = dark ? DeckDark.surface : DeckLight.surface;
    final ground = dark ? DeckDark.background : DeckLight.background;

    // The app's own palette scope, so the bar's controls read at full ink in
    // the light theme too: without it the bar falls back to the dark tokens and
    // its icons and the EN chip draw pale grey on white.
    return SheetScope(
      palette: dark ? SheetPalette.dark : SheetPalette.light,
      child: Scaffold(
      backgroundColor: ground,
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 22),
          children: [
            _TopBar(ink: ink, faint: faint),
            // The app's own bar, not a second one drawn for this screen: the
            // menu, the assistant, the notification count, the theme and the
            // language switch are the same controls every other sheet carries,
            // with the same handlers. The brand line above it is the deck's.
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SheetBarActions(
                onMenu: () => setState(() => _panelOpen = !_panelOpen),
                attention: d.review,
                screenTitle: tr('Home'),
              ),
            ),
            const SizedBox(height: 10),
            _ModelPanel(d: d, border: border, faint: faint, muted: muted),
            const SizedBox(height: 16),
            Text(
              d.projectName,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 21,
                height: 1.15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              d.subtitle,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 11,
                color: muted,
              ),
            ),
            const SizedBox(height: 14),
            _Kpi(
              d: d,
              ink: ink,
              muted: muted,
              faint: faint,
              dark: dark,
            ),
            const SizedBox(height: 14),
            _OpenProjectButton(dark: dark, ink: ink, ground: ground),
            const SizedBox(height: 12),
            _Stats(d: d, border: border, ink: ink, faint: faint),
            for (final g in kDeckGroups) ...[
              const SizedBox(height: 22),
              _GroupHeader(group: g, faint: faint, dark: dark),
              const SizedBox(height: 10),
              _GroupGrid(group: g, surface: surface, border: border, ink: ink),
            ],
            const SizedBox(height: 22),
            _Footer(faint: faint),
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
            PositionedDirectional(
              top: 0,
              bottom: 0,
              start: 0,
              child: ModuleDrawerPanel(
                onPick: (entry) {
                  final open = entry.builder;
                  setState(() => _panelOpen = false);
                  if (open == null) return;
                  Navigator.of(context).push(appRoute<void>(open));
                },
                onOpenModules: () {
                  setState(() => _panelOpen = false);
                  Navigator.of(context).push(
                    appRoute<void>((_) => const ModulesPage()),
                  );
                },
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: AppBottomBar(current: widget.barCurrent),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.ink, required this.faint});

  final Color ink, faint;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
      children: [
        Text(
          'A',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: ink,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          'ASTRUCT',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 3.4,
            color: ink,
          ),
        ),
        const Spacer(),
        Text(
          buildStampShort,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 9.5,
            letterSpacing: 0.4,
            color: faint,
          ),
        ),
      ],
      ),
    );
  }
}

/// The building, in its panel: the label the model gives it and the wireframe
/// drawn from the same five floors and the same grid.
class _ModelPanel extends StatelessWidget {
  const _ModelPanel({
    required this.d,
    required this.border,
    required this.faint,
    required this.muted,
  });

  final HomeDeckData d;
  final Color border, faint, muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                isArabic
                    ? 'الموديل · ${d.floors} ${d.floors == 1 ? 'دور' : 'أدوار'}'
                    : 'MODEL · ${d.floors} ${d.floors == 1 ? 'FLOOR' : 'FLOORS'}',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.3,
                  color: faint,
                ),
              ),
              const Spacer(),
              Text(
                '${d.widthM.toStringAsFixed(2)} × ${d.depthM.toStringAsFixed(2)} m',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 9,
                  letterSpacing: 0.6,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 176,
            width: double.infinity,
            child: ClipRect(
              child: CustomPaint(
              painter: _WireframePainter(
                floors: d.floors,
                widthM: d.widthM,
                depthM: d.depthM,
                line: muted,
                faint: faint,
              ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The building as a wireframe: every floor's outline and the four corners,
/// drawn from the model's own floor count and its own plan. No shading and no
/// hidden-line removal - a wireframe is what the deck draws, and a hidden face
/// removed would be a solid the app has not built yet.
class _WireframePainter extends CustomPainter {
  _WireframePainter({
    required this.floors,
    required this.widthM,
    required this.depthM,
    required this.line,
    required this.faint,
  });

  final int floors;
  final double widthM, depthM;
  final Color line, faint;

  @override
  void paint(Canvas canvas, Size size) {
    const cos30 = 0.8660254, depthK = 0.25;
    // The plan as the model gives it, and the height as the floors give it. The
    // vertical axis is drawn taller than scale on purpose: at five storeys a
    // true isometric of a 12 x 15 m plan is wider than it is tall, and the deck
    // draws a building, not a plan box. The floors and the corners are the
    // model's own; only the vertical stretch is the drawing's.
    final planW = widthM <= 0 ? 8.0 : widthM;
    final planD = depthM <= 0 ? 10.0 : depthM;
    final n = floors < 1 ? 1 : floors;
    final storey = 3.0;
    const stretch = 1.9;
    final storeyH = storey * stretch;
    final totalH = n * storeyH;

    final spanX = (planW + planD) * cos30;
    final spanY = (planW + planD) * depthK + totalH;
    final s = [
      size.width * 0.78 / spanX,
      size.height * 0.86 / spanY,
    ].reduce((a, b) => a < b ? a : b);

    final halfW = planW / 2, halfD = planD / 2;
    Offset p(double x, double y, double z) {
      final dx = x - halfW, dy = y - halfD;
      final cx = (dx - dy) * cos30 * s;
      final cy = (dx + dy) * depthK * s - z * s;
      // The box is centred on the middle of the panel, not on z = 0: the
      // floors run upward from the base, so half the building is above the
      // baseline and the drawing would otherwise sit high in its panel.
      return Offset(
        size.width / 2 + cx,
        size.height / 2 + cy + totalH * s / 2,
      );
    }

    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = line.withValues(alpha: 0.75);
    final floorEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = faint.withValues(alpha: 0.55);

    // The two faces turned to the reader are the ones at x = W and y = D; the
    // corner nearest him is (W, D). Those are drawn solid and the far edges
    // faint, which is the prism the deck draws. A floor outline all the way
    // round read as a cage of crossing lines at five storeys.
    final far = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = faint.withValues(alpha: 0.35);

    // The far vertical, behind the building.
    canvas.drawLine(p(0, 0, 0), p(0, 0, totalH), far);

    for (var f = 0; f <= n; f++) {
      final z = f * storeyH;
      final paint = f == n ? edge : floorEdge;
      canvas.drawLine(p(planW, 0, z), p(planW, planD, z), paint);
      canvas.drawLine(p(0, planD, z), p(planW, planD, z), paint);
      if (f == n) {
        // The roof: the far half of the diamond, so the top reads as a solid.
        canvas.drawLine(p(0, 0, z), p(planW, 0, z), paint);
        canvas.drawLine(p(0, 0, z), p(0, planD, z), paint);
      }
    }
    for (final c in [
      Offset(planW, 0),
      Offset(planW, planD),
      Offset(0, planD),
    ]) {
      canvas.drawLine(p(c.dx, c.dy, 0), p(c.dx, c.dy, totalH), edge);
    }
  }

  @override
  bool shouldRepaint(_WireframePainter old) =>
      old.floors != floors ||
      old.widthM != widthM ||
      old.depthM != depthM ||
      old.line != line;
}

/// The one number that decides the design, its caption, the check count, and
/// the REVIEW chip only when something is still open.
class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.d,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.dark,
  });

  final HomeDeckData d;
  final Color ink, muted, faint;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final u = d.utilisation;
    final number = u == null ? '—' : u.toStringAsFixed(2);
    final word = u == null
        ? (isArabic ? 'مش محسوب' : 'not computed')
        : (u > 1.0
              ? (isArabic ? 'فوق الحد' : 'over the limit')
              : (isArabic ? 'قريب من الحد' : 'near the limit'));
    final amber = dark ? DeckDark.amber : DeckLight.amber;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              number,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 42,
                height: 1,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.5,
                color: ink,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                word,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 10.5,
                  height: 1.3,
                  color: muted,
                ),
              ),
            ),
            const Spacer(),
            if (d.review > 0)
              Container(
                height: 20,
                padding: const EdgeInsetsDirectional.only(start: 7, end: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: amber.withValues(alpha: 0.35)),
                  color: amber.withValues(alpha: 0.12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: amber,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      tr('REVIEW'),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: amber,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${isArabic ? 'أقصى استغلال' : 'max utilisation'} · '
          '${d.checks} ${isArabic ? 'فحص' : (d.checks == 1 ? 'check' : 'checks')}',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 10,
            color: faint,
          ),
        ),
      ],
    );
  }
}

class _OpenProjectButton extends StatelessWidget {
  const _OpenProjectButton({
    required this.dark,
    required this.ink,
    required this.ground,
  });

  final bool dark;
  final Color ink, ground;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      width: double.infinity,
      child: Material(
        color: dark ? DeckDark.text : DeckLight.text,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            AppState.instance.startProjectIfNone(tr('Untitled project'));
            Navigator.of(context).push(
              appRoute<void>((_) => const ProjectDataScreen()),
            );
          },
          child: Center(
            child: Text(
              tr('Open project'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: dark ? DeckDark.background : DeckLight.surface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({
    required this.d,
    required this.border,
    required this.ink,
    required this.faint,
  });

  final HomeDeckData d;
  final Color border, ink, faint;

  @override
  Widget build(BuildContext context) {
    final cells = <(String, String)>[
      (isArabic ? 'الأدوار' : 'FLOORS', '${d.floors}'),
      (isArabic ? 'البحور' : 'BAYS', '${d.bays}'),
      (isArabic ? 'الأعمدة' : 'COLUMNS', '${d.columns}'),
      (isArabic ? 'القواعد' : 'FOOTINGS', '${d.footings}'),
    ];
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          for (final c in cells)
            Expanded(
              child: Column(
                children: [
                  Text(
                    c.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.1,
                      color: faint,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    c.$2,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 15,
                      height: 1,
                      fontWeight: FontWeight.w700,
                      color: ink,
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

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({
    required this.group,
    required this.faint,
    required this.dark,
  });

  final DeckGroup group;
  final Color faint;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final accent = dark ? DeckDark.blue : DeckLight.blue;
    return Row(
      children: [
        Text(
          group.title,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
            color: accent,
          ),
        ),
        const Spacer(),
        Text(
          group.modules.length.toString().padLeft(2, '0'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 9.5,
            letterSpacing: 0.8,
            color: faint,
          ),
        ),
      ],
    );
  }
}

class _GroupGrid extends StatelessWidget {
  const _GroupGrid({
    required this.group,
    required this.surface,
    required this.border,
    required this.ink,
  });

  final DeckGroup group;
  final Color surface, border, ink;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final m = group.modules;
    for (var i = 0; i < m.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
      rows.add(
        SizedBox(
          height: 92,
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _ModuleCard(m[i], surface, border, ink)),
            const SizedBox(width: 10),
            Expanded(
              child: i + 1 < m.length
                  ? _ModuleCard(m[i + 1], surface, border, ink)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard(this.module, this.surface, this.border, this.ink);

  final DeckModule module;
  final Color surface, border, ink;

  @override
  Widget build(BuildContext context) {
    final accent = deckInkOf(module.id);
    final built = module.built;
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: built
            ? () {
                AppState.instance.startProjectIfNone(tr('Untitled project'));
                Navigator.of(context).push(appRoute(module.entry!.builder!));
              }
            : null,
        child: Container(
          height: 92,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: accent.withValues(alpha: built ? 0.45 : 0.18),
                      ),
                    ),
                    child: _ModuleMark(
                      module: module,
                      accent: accent,
                      built: built,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    module.number,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 9,
                      letterSpacing: 0.8,
                      color: (Theme.of(context).brightness == Brightness.dark
                              ? DeckDark.faint
                              : DeckLight.faint)
                          .withValues(alpha: built ? 1 : 0.6),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                module.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.start,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: built
                      ? ink
                      : (Theme.of(context).brightness == Brightness.dark
                            ? DeckDark.faint
                            : DeckLight.faint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The mark on a module card.
///
/// The catalogue draws a mark for every module it carries. The deck's Model
/// module is not in it yet, and the catalogue's own fallback is the same
/// diagram the Plan card draws - two cards with one mark is two cards the
/// reader has to read the words to tell apart. So Model gets its own drawing
/// here: a block in the same line work and the same ink as the rest.
class _ModuleMark extends StatelessWidget {
  const _ModuleMark({
    required this.module,
    required this.accent,
    required this.built,
  });

  final DeckModule module;
  final Color accent;
  final bool built;

  @override
  Widget build(BuildContext context) {
    final ink = accent.withValues(alpha: built ? 0.95 : 0.40);
    switch (module.id) {
      case 'model':
        return CustomPaint(size: const Size.square(21), painter: _BlockMark(ink));
      case 'plan':
        return CustomPaint(size: const Size.square(21), painter: _PlanMark(ink));
      case 'building':
        return CustomPaint(
          size: const Size.square(21),
          painter: _BuildingMark(ink),
        );
    }
    return ModuleGlyph(
      glyphOf(module.id),
      dim: !built,
      size: 21,
      weight: 2,
      accent: accent,
    );
  }
}

/// A block drawn in the deck's own line: the top face, the two faces turned to
/// the reader, and the three edges that make it read as a solid rather than a
/// hexagon.
class _BlockMark extends CustomPainter {
  _BlockMark(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 21;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..color = ink;
    Offset p(double x, double y) => Offset(x * s, y * s);
    // Top face.
    final top = Path()
      ..moveTo(p(10.5, 3).dx, p(10.5, 3).dy)
      ..lineTo(p(18, 7).dx, p(18, 7).dy)
      ..lineTo(p(10.5, 11).dx, p(10.5, 11).dy)
      ..lineTo(p(3, 7).dx, p(3, 7).dy)
      ..close();
    canvas.drawPath(top, paint);
    // The two faces, and the front vertical between them.
    canvas.drawLine(p(3, 7), p(3, 15), paint);
    canvas.drawLine(p(18, 7), p(18, 15), paint);
    canvas.drawLine(p(10.5, 11), p(10.5, 19), paint);
    canvas.drawLine(p(3, 15), p(10.5, 19), paint);
    canvas.drawLine(p(18, 15), p(10.5, 19), paint);
  }

  @override
  bool shouldRepaint(_BlockMark old) => old.ink != ink;
}

/// A plan on the grid: the outline, the two grid lines through it and the
/// column where they cross. The catalogue's plan mark is the member-and-
/// diagrams drawing, which is the Inputs card's mark as well - and the deck
/// gives the drawing its own.
class _PlanMark extends CustomPainter {
  _PlanMark(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 21;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ink;
    canvas.drawRect(Rect.fromLTWH(3 * s, 4 * s, 15 * s, 13 * s), paint);
    canvas.drawLine(Offset(8.5 * s, 4 * s), Offset(8.5 * s, 17 * s), paint);
    canvas.drawLine(Offset(3 * s, 10.5 * s), Offset(18 * s, 10.5 * s), paint);
    canvas.drawRect(
      Rect.fromLTWH(7.6 * s, 9.6 * s, 1.8 * s, 1.8 * s),
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(_PlanMark old) => old.ink != ink;
}

/// A building in elevation: the ground line, the two walls and three floors
/// between them. The catalogue draws the portal frame for both the rigid frame
/// and the building, and the two cards sat beside each other with one mark.
class _BuildingMark extends CustomPainter {
  _BuildingMark(this.ink);
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 21;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ink;
    canvas.drawLine(Offset(4 * s, 4 * s), Offset(4 * s, 17 * s), paint);
    canvas.drawLine(Offset(17 * s, 4 * s), Offset(17 * s, 17 * s), paint);
    for (var i = 0; i < 4; i++) {
      final y = 4.0 + i * 4.33;
      canvas.drawLine(Offset(4 * s, y * s), Offset(17 * s, y * s), paint);
    }
  }

  @override
  bool shouldRepaint(_BuildingMark old) => old.ink != ink;
}

class _Footer extends StatelessWidget {
  const _Footer({required this.faint});
  final Color faint;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$kDeckModuleCount ${isArabic ? 'موديول' : 'MODULES'}',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 8.5,
            letterSpacing: 1.2,
            color: faint,
          ),
        ),
        const Spacer(),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              '© ${isArabic ? 'م. عبدالرحمن ممدوح' : 'M. Abdelrahman Mamdouh'}',
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 8.5,
                color: faint,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
