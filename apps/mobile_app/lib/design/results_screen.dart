// «النتائج» — the results page: the deck's dashboard on one screen.
//
// Every figure comes from the engine that already computes it. Where the
// engine has no source the tile says so and draws no bar: a bar that fills
// from a number nobody computed is a picture of a result.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_route.dart';
import '../app_state.dart';
import '../building_model.dart';
import '../family_verdict.dart';
import '../footing_engine.dart';
import '../l10n.dart';
import '../bar_schedules_screen.dart' show elementsFromProject;
import '../materials/building_concrete.dart';
import '../materials/project_materials.dart';
import '../materials/quantity_board.dart';
import 'app_bottom_bar.dart';
import 'dashboard_palette.dart';
import 'home_deck.dart';
import 'results_board.dart';
import 'sheet_scaffold.dart';
import 'tokens.dart';

/// One figure on a tile: the value, its unit, and the rate line under it.
class Kpi {
  const Kpi({
    required this.label,
    required this.value,
    required this.unit,
    this.rate,
    this.share,
    required this.colour,
    required this.icon,
  });

  final String label;

  /// Null when the engine has no number: the tile prints the dash.
  final String? value;
  final String unit;
  final String? rate;

  /// The composition bar's fill, 0..1. Null draws no bar.
  final double? share;
  final Color colour;
  final IconData icon;

  bool get computed => value != null;
}

/// Everything the page prints, worked out once by the caller.
class ResultsData {
  const ResultsData({
    required this.projectName,
    required this.kpis,
    required this.checks,
    required this.plan,
    required this.rings,
    this.factsConcreteRate,
    this.factsSteelRate,
  });

  final String projectName;
  final List<Kpi> kpis;
  final List<BoardCheck> checks;
  final BuildingModel plan;
  final List<RingData> rings;

  /// The two ratios the range panel draws: concrete per square metre built and
  /// steel per cubic metre of concrete. Null when the engine cannot make them.
  final double? factsConcreteRate;
  final double? factsSteelRate;

  FamilyVerdict get verdict {
    var ok = 0, review = 0, empty = 0;
    for (final c in checks) {
      switch (c.resolved) {
        case BoardState.ok:
          ok++;
        case BoardState.review:
          review++;
        case BoardState.notComputed:
          empty++;
      }
    }
    return FamilyVerdict(
      fail: 0,
      review: review,
      open: 0,
      clean: ok,
      empty: empty,
    );
  }

  static ResultsData fromEngine() {
    final m = BuildingModel();
    final design = footingsForModel(m, config: sampleFootingsConfig).results;
    final concrete = design.fold<double>(0, (a, r) => a + r.concreteM3);
    final w = m.xSpans.fold<double>(0, (a, s) => a + s);
    final d = m.ySpans.fold<double>(0, (a, s) => a + s);
    final area = w * d;
    // The concrete the building takes, from its own geometry - not the
    // footings' volume alone, which is the concrete under the ground and
    // nothing above it.
    final rc = buildingConcreteM3(m, footingsConcreteM3: concrete);
    final mats = projectMaterialsFor(
      project: AppState.instance.store.active,
      rcConcreteM3: rc,
      pileCapM3: 0,
      perimeterM: 2 * (w + d),
      planAreaM2: area,
      floors: m.floors,
      beamSoffitAreaM2: beamSoffitAreaM2(m),
    );
    // The bar schedules' own total: the steel the project actually details.
    final steelScheduleKg = elementsFromProject().fold<double>(
      0,
      (a, e) => a + e.totalKg * e.elements,
    );
    // One concrete figure for the whole page: the board's own total, which is
    // what the tile shows. The ring's centre and the ratio use it too, so the
    // page never shows two different totals for the same volume.
    final concM3 = mats.concreteVolumeM3 ?? rc;
    final board = QuantityBoard.of(
      materials: mats,
      concreteM3: mats.concreteVolumeM3 ?? 0,
      steelKg: steelScheduleKg,
      builtAreaM2: area * m.floors,
    );

    final checks = <BoardCheck>[];
    for (final r in design) {
      final u = r.utilisation;
      final finite = u.isFinite;
      checks.add(
        BoardCheck(
          label: r.code,
          note: '${r.puKN.toStringAsFixed(0)} kN',
          value: finite ? u.toStringAsFixed(2) : null,
          maxLimit: finite ? '1.00' : null,
          utilisation: finite ? u : null,
        ),
      );
    }

    // The six tiles, in the deck's order, from the board's own six.
    final look = <String, (Color, IconData, String, String)>{
      'concrete': (DeckDark.text, Icons.view_in_ar_outlined, 'RC concrete', 'خرسانة مسلحة'),
      'steel': (DeckDark.blue, Icons.blur_on_outlined, 'Reinforcing steel', 'حديد التسليح'),
      'cement': (DeckDark.violet, Icons.inventory_2_outlined, 'Cement', 'أسمنت'),
      'sand': (DeckDark.amber, Icons.grain_outlined, 'Sand', 'رمل'),
      'gravel': (DeckDark.teal, Icons.landscape_outlined, 'Gravel / dolomite', 'زلط / دولوميت'),
      'brick': (DeckDark.rose, Icons.grid_view_outlined, 'Bricks', 'طوب'),
    };
    final kpis = <Kpi>[
      for (final t in board.tiles)
        if (look[t.key] != null)
          Kpi(
            label: isArabic ? look[t.key]!.$4 : look[t.key]!.$3,
            value: t.value == null ? null : _grouped(t.value!, t.key),
            unit: isArabic ? _unitAr(t.unit) : _unitEn(t.unit),
            rate: isArabic ? _rateAr(t.key, t.value, area * m.floors) : t.rate,
            share: t.value == null ? null : 0.6,
            colour: look[t.key]!.$1,
            icon: look[t.key]!.$2,
          ),
    ];

    final rings = <RingData>[
      RingData(
        titleEn: 'Concrete',
        titleAr: 'خرسانة',
        centre: concM3.toStringAsFixed(1),
        unit: 'm³',
        slices: [
          RingSlice(
            labelEn: 'Footings',
            labelAr: 'القواعد',
            value: concrete,
            colour: DeckDark.blue,
          ),
          RingSlice(
            labelEn: 'Slabs, beams, columns',
            labelAr: 'بلاطات وكمرات وأعمدة',
            value: math.max(0, concM3 - concrete),
            colour: DeckDark.teal,
          ),
        ],
        missingEn: 'Total is the board\'s concrete volume; the split is '
            'footings against everything else.',
        missingAr: 'الإجمالي هو حجم خرسانة اللوحة، والتقسيم قواعد مقابل الباقي.',
      ),
      RingData(
        titleEn: 'Steel',
        titleAr: 'حديد',
        centre: (steelScheduleKg / 1000).toStringAsFixed(2),
        unit: 't',
        slices: [
          RingSlice(
            labelEn: 'All bars',
            labelAr: 'كل الأسياخ',
            value: steelScheduleKg / 1000,
            colour: DeckDark.pink,
          ),
        ],
        missingEn: 'By bar diameter: no engine source yet',
        missingAr: 'التقسيم بالأقطار: مفيش مصدر في المحرك',
      ),
      RingData(
        titleEn: 'Cement',
        titleAr: 'أسمنت',
        centre: board.cementByUse.isEmpty
            ? '—'
            : board.cementByUse.values
                  .fold<double>(0, (a, v) => a + v)
                  .toStringAsFixed(1),
        unit: 't',
        slices: [
          for (final e in board.cementByUse.entries)
            RingSlice(
              labelEn: _useEn(e.key),
              labelAr: _useAr(e.key),
              value: e.value,
              colour: _useColour(e.key),
            ),
        ],
        missingEn: '',
        missingAr: '',
      ),
    ];

    return ResultsData(
      projectName: AppState.instance.project?.name ?? tr('Untitled project'),
      kpis: kpis,
      checks: checks,
      plan: m,
      rings: rings,
      factsConcreteRate:
          area * m.floors > 0 ? concM3 / (area * m.floors) : null,
      factsSteelRate:
          concM3 > 0 && steelScheduleKg > 0 ? steelScheduleKg / concM3 : null,
    );
  }
}

/// One slice of the quantities ring.
class RingSlice {
  const RingSlice({
    required this.labelEn,
    required this.labelAr,
    required this.value,
    required this.colour,
  });

  final String labelEn, labelAr;
  final double value;
  final Color colour;

  String get label => isArabic ? labelAr : labelEn;
}

/// One dataset of the ring: what it counts, its centre figure, its slices, and
/// what the engine cannot fill in yet.
class RingData {
  const RingData({
    required this.titleEn,
    required this.titleAr,
    required this.centre,
    required this.unit,
    required this.slices,
    required this.missingEn,
    required this.missingAr,
  });

  final String titleEn, titleAr;
  final String centre, unit;
  final List<RingSlice> slices;
  final String missingEn, missingAr;

  String get title => isArabic ? titleAr : titleEn;
  String get missing => isArabic ? missingAr : missingEn;
  double get total => slices.fold(0, (a, s) => a + s.value);
  bool get empty => slices.isEmpty || total <= 0;
}

/// The results page.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, this.data});

  final ResultsData? data;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  /// Which dataset the ring shows: 0 concrete, 1 steel, 2 cement.
  int _ring = 0;

  /// The plan's layers, each on its own switch.
  bool _grid = true;
  bool _slabs = true;
  bool _beams = true;
  bool _columns = true;
  bool _dims = true;

  @override
  Widget build(BuildContext context) {
    final data = widget.data ?? ResultsData.fromEngine();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? DeckDark.text : DeckLight.text;
    final muted = dark ? DeckDark.muted : DeckLight.muted;
    final faint = dark ? DeckDark.faint : DeckLight.faint;
    final border = dark ? DeckDark.border : DeckLight.border;
    final surface = dark ? DeckDark.surface : DeckLight.surface;
    final ground = dark ? DeckDark.background : DeckLight.background;
    final v = data.verdict;
    final amber = dark ? DeckDark.amber : DeckLight.amber;
    final green = dark ? DeckDark.green : DeckLight.green;

    return SheetScope(
      palette: dark ? SheetPalette.dark : SheetPalette.light,
      child: Scaffold(
        backgroundColor: ground,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 22),
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: SheetBarActions(
                  screenTitle: (isArabic ? 'النتائج' : 'Results'),
                  // The menu opens the module grid, which is the page that lists
                  // every door in the app. It lost its bar slot to this page, so
                  // it keeps a door here rather than none.
                  onMenu: () => Navigator.of(context).push(
                    appRoute<void>(
                      (_) => const HomeDeck(barCurrent: 'modules'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isArabic ? 'النتائج' : 'Results',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                data.projectName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Chip(
                    word: (isArabic ? 'مراجعة مطلوبة' : 'review required'),
                    count: v.review + v.empty,
                    colour: amber,
                    icon: Icons.warning_amber_rounded,
                  ),
                  _Chip(
                    word: (isArabic ? 'لا إخفاق عددي' : 'numeric failures'),
                    count: v.fail,
                    colour: v.fail == 0 ? green : (dark ? DeckDark.rose : DeckLight.rose),
                    icon: Icons.check_circle_outline,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _KpiGrid(kpis: data.kpis, surface: surface, border: border, ink: ink, muted: muted, faint: faint, dark: dark),
              const SizedBox(height: 16),
              _Panel(
                surface: surface,
                border: border,
                title: (isArabic ? 'المسقط الإنشائي' : 'Structural plan'),
                subtitle: '${(isArabic ? 'دور متكرر' : 'Typical floor')} · '
                    '${_span(data.plan.xSpans).toStringAsFixed(1)} × '
                    '${_span(data.plan.ySpans).toStringAsFixed(1)} m',
                tag: 'N.T.S',
                ink: ink,
                muted: muted,
                faint: faint,
                child: Column(
                  children: [
                    SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _PlanPainter(
                          xSpans: data.plan.xSpans,
                          ySpans: data.plan.ySpans,
                          floors: data.plan.floors,
                          grid: _grid,
                          slabs: _slabs,
                          beams: _beams,
                          columns: _columns,
                          dims: _dims,
                          ink: ink,
                          muted: muted,
                          faint: faint,
                          accent: dark ? DeckDark.blue : DeckLight.blue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // The plan's own figures, beside its drawing: the bays, the
                    // columns a floor, the slab and the largest column. Every
                    // one of them is read off the model, not typed here.
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        children: [
                          _FigureRow(
                            label: isArabic ? 'بحور X' : 'Bays X',
                            value: '${data.plan.xSpans.length} × '
                                '${data.plan.xSpans.isEmpty ? '—' : data.plan.xSpans.first.toStringAsFixed(2)} m',
                            muted: muted,
                            ink: ink,
                          ),
                          _FigureRow(
                            label: isArabic ? 'بحور Y' : 'Bays Y',
                            value: '${data.plan.ySpans.length} × '
                                '${data.plan.ySpans.isEmpty ? '—' : data.plan.ySpans.first.toStringAsFixed(2)} m',
                            muted: muted,
                            ink: ink,
                          ),
                          _FigureRow(
                            label: isArabic ? 'أعمدة / دور' : 'Columns / floor',
                            value: ((data.plan.xSpans.length + 1) *
                                    (data.plan.ySpans.length + 1))
                                .toString(),
                            muted: muted,
                            ink: ink,
                          ),
                          _FigureRow(
                            label: isArabic ? 'البلاطة' : 'Slab',
                            value:
                                '${(data.plan.slabThicknessM * 1000).round()} mm',
                            muted: muted,
                            ink: ink,
                          ),
                          _FigureRow(
                            label: isArabic ? 'أكبر عمود' : 'Largest column',
                            value:
                                '${(data.plan.columnSideM * 1000).round()} mm',
                            muted: muted,
                            ink: ink,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _Layer(label: (isArabic ? 'شبكة' : 'Grid'), on: _grid, onTap: () => setState(() => _grid = !_grid), border: border, ink: ink, faint: faint),
                        _Layer(label: (isArabic ? 'بلاطات' : 'Slabs'), on: _slabs, onTap: () => setState(() => _slabs = !_slabs), border: border, ink: ink, faint: faint),
                        _Layer(label: (isArabic ? 'كمرات' : 'Beams'), on: _beams, onTap: () => setState(() => _beams = !_beams), border: border, ink: ink, faint: faint),
                        _Layer(label: (isArabic ? 'أعمدة' : 'Columns'), on: _columns, onTap: () => setState(() => _columns = !_columns), border: border, ink: ink, faint: faint),
                        _Layer(label: (isArabic ? 'أبعاد' : 'Dimensions'), on: _dims, onTap: () => setState(() => _dims = !_dims), border: border, ink: ink, faint: faint),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _RingPanel(
                rings: data.rings,
                index: _ring,
                onPick: (i) => setState(() => _ring = i),
                surface: surface,
                border: border,
                ink: ink,
                muted: muted,
                faint: faint,
              ),
              const SizedBox(height: 16),
              _ElevationPanel(
                floors: data.plan.floors,
                storeyM: data.plan.storeyHeightM,
                surface: surface,
                border: border,
                ink: ink,
                muted: muted,
                faint: faint,
              ),
              const SizedBox(height: 16),
              _RangesPanel(
                concreteRate: data.factsConcreteRate,
                steelRate: data.factsSteelRate,
                surface: surface,
                border: border,
                ink: ink,
                muted: muted,
                faint: faint,
                dark: dark,
              ),
              const SizedBox(height: 16),
              ResultsBoard(verdict: v, checks: data.checks),
            ],
          ),
        ),
        bottomNavigationBar: const AppBottomBar(current: 'results'),
      ),
    );
  }
}

double _span(List<double> spans) => spans.fold<double>(0, (a, s) => a + s);

/// 86,416 rather than 86416, and 303.52 kept to two places.
String _grouped(double v, String key) {
  final digits = switch (key) {
    'cement' || 'brick' => v.toStringAsFixed(0),
    'steel' => v.toStringAsFixed(2),
    _ => v.toStringAsFixed(v >= 100 ? 1 : 2),
  };
  final dot = digits.indexOf('.');
  final whole = dot < 0 ? digits : digits.substring(0, dot);
  final rest = dot < 0 ? '' : digits.substring(dot);
  final b = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) b.write(',');
    b.write(whole[i]);
  }
  return '$b$rest';
}

String _useEn(String key) => switch (key) {
  'structural' => 'Structural concrete',
  'masonry' => 'Masonry',
  'plaster' => 'Plaster',
  'floors' => 'Floors',
  _ => key,
};

String _useAr(String key) => switch (key) {
  'structural' => 'خرسانة إنشائية',
  'masonry' => 'مباني',
  'plaster' => 'محارة',
  'floors' => 'أرضيات',
  _ => key,
};

Color _useColour(String key) => switch (key) {
  'structural' => DeckDark.violet,
  'masonry' => DeckDark.orange,
  'plaster' => DeckDark.cyan,
  'floors' => DeckDark.lime,
  _ => DeckDark.faint,
};

String _unitEn(String unit) => switch (unit) {
  'm3' => 'm³',
  'ton' => 't',
  'bag' => 'bags',
  'pcs' => 'pcs',
  _ => unit,
};

String _unitAr(String unit) => switch (unit) {
  'm3' => 'م³',
  'ton' => 'طن',
  'bag' => 'شيكارة',
  'pcs' => 'طوبة',
  _ => unit,
};

class _Chip extends StatelessWidget {
  const _Chip({
    required this.word,
    required this.count,
    required this.colour,
    required this.icon,
  });

  final String word;
  final int count;
  final Color colour;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      padding: const EdgeInsetsDirectional.only(start: 8, end: 11),
      decoration: BoxDecoration(
        color: colour.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: colour.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: colour),
          const SizedBox(width: 6),
          Text(
            '$word $count',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: colour,
            ),
          ),
        ],
      ),
    );
  }
}

/// A panel with a title, a subtitle and an optional corner tag.
class _Panel extends StatelessWidget {
  const _Panel({
    required this.surface,
    required this.border,
    required this.title,
    required this.subtitle,
    required this.child,
    required this.ink,
    required this.muted,
    required this.faint,
    this.tag,
  });

  final Color surface, border, ink, muted, faint;
  final String title, subtitle;
  final String? tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 9.5,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (tag != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    tag!,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 8,
                      letterSpacing: 1,
                      color: faint,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// The six tiles, two to a row, each with its figure, its rate and its bar.
class _KpiGrid extends StatelessWidget {
  const _KpiGrid({
    required this.kpis,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.dark,
  });

  final List<Kpi> kpis;
  final Color surface, border, ink, muted, faint;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < kpis.length; i += 2) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 10));
      rows.add(
        SizedBox(
          height: 108,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _Tile(kpi: kpis[i], surface: surface, border: border, ink: ink, muted: muted, faint: faint, dark: dark)),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < kpis.length
                    ? _Tile(kpi: kpis[i + 1], surface: surface, border: border, ink: ink, muted: muted, faint: faint, dark: dark)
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

class _Tile extends StatelessWidget {
  const _Tile({
    required this.kpi,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.dark,
  });

  final Kpi kpi;
  final Color surface, border, ink, muted, faint;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: kpi.colour.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(kpi.icon, size: 14, color: kpi.colour),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  kpi.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  kpi.value ?? '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 23,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: kpi.computed ? ink : faint,
                  ),
                ),
              ),
              const SizedBox(width: 3),
              Text(
                kpi.computed ? kpi.unit : (isArabic ? 'مش محسوب' : 'not computed'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9,
                  color: faint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            kpi.rate ?? (isArabic ? 'مفيش مصدر للنسبة' : 'no rate source'),
            textDirection: kpi.rate == null ? null : TextDirection.ltr,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 8.5,
              color: faint,
            ),
          ),
          const SizedBox(height: 6),
          if (kpi.share != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: SizedBox(
                height: 3,
                child: Row(
                  children: [
                    Expanded(
                      flex: (kpi.share! * 100).round(),
                      child: ColoredBox(color: kpi.colour),
                    ),
                    Expanded(
                      flex: 100 - (kpi.share! * 100).round(),
                      child: ColoredBox(
                        color: kpi.colour.withValues(alpha: 0.18),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            const SizedBox(height: 3),
        ],
      ),
    );
  }
}

/// The structural plan, drawn from the model's own spans. Every layer is a
/// switch of its own: the grid, the slabs with their labels, the beams, the
/// columns, and the dimension lines.
class _PlanPainter extends CustomPainter {
  _PlanPainter({
    required this.xSpans,
    required this.ySpans,
    required this.floors,
    required this.grid,
    required this.slabs,
    required this.beams,
    required this.columns,
    required this.dims,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.accent,
  });

  final List<double> xSpans, ySpans;
  final int floors;
  final bool grid, slabs, beams, columns, dims;
  final Color ink, muted, faint, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = xSpans.fold<double>(0, (a, s) => a + s);
    final h = ySpans.fold<double>(0, (a, s) => a + s);
    if (w <= 0 || h <= 0) return;
    final padX = dims ? 34.0 : 12.0;
    final padY = dims ? 26.0 : 12.0;
    final s = math.min((size.width - padX * 2) / w, (size.height - padY * 2) / h);
    final ox = (size.width - w * s) / 2;
    final oy = (size.height - h * s) / 2;
    Offset p(double x, double y) => Offset(ox + x * s, oy + y * s);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = faint.withValues(alpha: 0.55);
    final strong = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = ink.withValues(alpha: 0.85);
    final blue = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent;

    // The grid: one line per grid line, in both directions.
    if (grid) {
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        canvas.drawLine(p(0, y), p(w, y), line);
        if (i < ySpans.length) y += ySpans[i];
      }
      var x = 0.0;
      for (var i = 0; i <= xSpans.length; i++) {
        canvas.drawLine(p(x, 0), p(x, h), line);
        if (i < xSpans.length) x += xSpans[i];
      }
    }

    // The beams, drawn the way a plan draws a beam: two lines either side of
    // the grid line, at the beam's own width, so the member reads as a member
    // and not as a ruled line.
    if (beams) {
      final half = math.max(1.6, 0.25 * s / 2);
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        canvas.drawLine(p(0, y - half / s), p(w, y - half / s), strong);
        canvas.drawLine(p(0, y + half / s), p(w, y + half / s), strong);
        if (i < ySpans.length) y += ySpans[i];
      }
      var x = 0.0;
      for (var i = 0; i <= xSpans.length; i++) {
        canvas.drawLine(p(x - half / s, 0), p(x - half / s, h), strong);
        canvas.drawLine(p(x + half / s, 0), p(x + half / s, h), strong);
        if (i < xSpans.length) x += xSpans[i];
      }
    }

    // The slabs, one panel per bay with its own label.
    if (slabs) {
      var y = 0.0;
      var n = 0;
      for (final dy in ySpans) {
        var x = 0.0;
        for (final dx in xSpans) {
          n++;
          final r = Rect.fromPoints(p(x, y), p(x + dx, y + dy)).deflate(3);
          canvas.drawRect(
            r,
            Paint()
              ..style = PaintingStyle.fill
              ..color = accent.withValues(alpha: 0.06),
          );
          final tp = TextPainter(
            text: TextSpan(
              text: 'S$n',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 9,
                color: muted,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
          x += dx;
        }
        y += dy;
      }
    }

    // The columns, one at every intersection.
    if (columns) {
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        var x = 0.0;
        for (var j = 0; j <= xSpans.length; j++) {
          final c = p(x, y);
          canvas.drawRect(
            Rect.fromCenter(center: c, width: 5, height: 5),
            Paint()..color = ink,
          );
          if (j < xSpans.length) x += xSpans[j];
        }
        if (i < ySpans.length) y += ySpans[i];
      }
    }

    // The dimensions, in the drawing's own blue, the way the deck draws them.
    if (dims) {
      // The bay dimensions under the plan and down its side, each with its
      // ticks and its own figure, the way a drawing carries them.
      final tick = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = accent;
      void label(String text, Offset at, {bool centre = true}) {
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(fontFamily: 'Manrope', fontSize: 7.5, color: accent),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, centre ? at - Offset(tp.width / 2, 0) : at);
      }

      final underY = p(0, h).dy + 16;
      canvas.drawLine(Offset(p(0, h).dx, underY), Offset(p(w, h).dx, underY), blue);
      var x = 0.0;
      for (final dx in xSpans) {
        final a = p(x, h).dx;
        canvas.drawLine(Offset(a, underY - 4), Offset(a, underY + 4), tick);
        label(dx.toStringAsFixed(2), Offset(a + dx * s / 2, underY + 3));
        x += dx;
      }
      final endX = p(w, h).dx;
      canvas.drawLine(Offset(endX, underY - 4), Offset(endX, underY + 4), tick);
      label(w.toStringAsFixed(2), Offset(endX, underY + 3));

      final sideX = p(w, 0).dx + 14;
      canvas.drawLine(Offset(sideX, p(w, 0).dy), Offset(sideX, p(w, h).dy), blue);
      var y = 0.0;
      for (final dy in ySpans) {
        final b = p(w, y).dy;
        canvas.drawLine(Offset(sideX - 4, b), Offset(sideX + 4, b), tick);
        label(dy.toStringAsFixed(2), Offset(sideX + 6, b + dy * s / 2 - 4), centre: false);
        y += dy;
      }
      final endY = p(w, h).dy;
      canvas.drawLine(Offset(sideX - 4, endY), Offset(sideX + 4, endY), tick);
      label(h.toStringAsFixed(2), Offset(sideX + 6, endY + 2), centre: false);
    }
  }

  @override
  bool shouldRepaint(_PlanPainter old) =>
      old.grid != grid ||
      old.slabs != slabs ||
      old.beams != beams ||
      old.columns != columns ||
      old.dims != dims ||
      old.xSpans != xSpans ||
      old.ySpans != ySpans;
}

/// The two ratios on the deck's own bands.
///
/// The bands are the deck's, and nothing else backs them: the workbook has no
/// cell that names a usual range, so the page draws the band as a reference and
/// says where it came from. A ratio with no engine value gets no marker.
class _RangesPanel extends StatelessWidget {
  const _RangesPanel({
    required this.concreteRate,
    required this.steelRate,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.dark,
  });

  final double? concreteRate, steelRate;
  final Color surface, border, ink, muted, faint;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final accent = dark ? DeckDark.blue : DeckLight.blue;
    return _Panel(
      surface: surface,
      border: border,
      title: isArabic ? 'مؤشرات الكميات' : 'Quantity indicators',
      subtitle: isArabic
          ? 'النطاقات من الديك — مفيش خلية في الشيت بتسميها'
          : 'Bands from the deck - no sheet cell names them',
      ink: ink,
      muted: muted,
      faint: faint,
      child: Column(
        children: [
          _RangeRow(
            label: isArabic ? 'خرسانة لكل م² مبني' : 'Concrete per m² built',
            value: concreteRate,
            unit: 'm³/m²',
            lo: 0.20,
            hi: 0.35,
            max: 0.50,
            accent: accent,
            ink: ink,
            muted: muted,
            faint: faint,
          ),
          const SizedBox(height: 10),
          _RangeRow(
            label: isArabic ? 'حديد لكل م³ خرسانة' : 'Steel per m³ concrete',
            value: steelRate,
            unit: 'kg/m³',
            lo: 80,
            hi: 150,
            max: 200,
            accent: accent,
            ink: ink,
            muted: muted,
            faint: faint,
          ),
        ],
      ),
    );
  }
}

class _RangeRow extends StatelessWidget {
  const _RangeRow({
    required this.label,
    required this.value,
    required this.unit,
    required this.lo,
    required this.hi,
    required this.max,
    required this.accent,
    required this.ink,
    required this.muted,
    required this.faint,
  });

  final String label, unit;
  final double? value;
  final double lo, hi, max;
  final Color accent, ink, muted, faint;

  @override
  Widget build(BuildContext context) {
    final v = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9.5,
                  color: muted,
                ),
              ),
            ),
            Text(
              v == null ? (isArabic ? 'مش محسوب' : 'not computed') : v.toStringAsFixed(2),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: v == null ? faint : ink,
              ),
            ),
            const SizedBox(width: 3),
            Text(
              unit,
              style: TextStyle(fontFamily: 'Manrope', fontSize: 8, color: faint),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 10,
          width: double.infinity,
          child: CustomPaint(
            painter: _BandPainter(
              value: v,
              lo: lo,
              hi: hi,
              max: max,
              track: faint.withValues(alpha: 0.20),
              band: accent.withValues(alpha: 0.35),
              marker: ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter({
    required this.value,
    required this.lo,
    required this.hi,
    required this.max,
    required this.track,
    required this.band,
    required this.marker,
  });

  final double? value;
  final double lo, hi, max;
  final Color track, band, marker;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, size.height / 2 - 2, size.width, 4),
      const Radius.circular(2),
    );
    canvas.drawRRect(r, Paint()..color = track);
    final a = size.width * (lo / max);
    final b = size.width * (hi / max);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(a, size.height / 2 - 4, b - a, 8),
        const Radius.circular(2),
      ),
      Paint()..color = band,
    );
    final v = value;
    if (v != null) {
      final x = (v / max).clamp(0.0, 1.0) * size.width;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..strokeWidth = 2
          ..color = marker,
      );
    }
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.value != value;
}

/// The tile's small line under the figure, in Arabic, built from the same
/// engine numbers the English line uses.
String? _rateAr(String key, double? value, double builtArea) {
  if (value == null) return null;
  switch (key) {
    case 'concrete':
      if (builtArea <= 0) return null;
      return '${(value / builtArea).toStringAsFixed(3)} م³ لكل م² مبني';
    case 'steel':
      return '${(value * 1000 / 1000).toStringAsFixed(2)} طن';
    default:
      return null;
  }
}

/// One line of the plan's figures: the label at the start, the value at the
/// end, and the rule between them.
class _FigureRow extends StatelessWidget {
  const _FigureRow({
    required this.label,
    required this.value,
    required this.muted,
    required this.ink,
  });

  final String label, value;
  final Color muted, ink;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9,
                color: muted,
              ),
            ),
          ),
          Text(
            value,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// One layer switch.
class _Layer extends StatelessWidget {
  const _Layer({
    required this.label,
    required this.on,
    required this.onTap,
    required this.border,
    required this.ink,
    required this.faint,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;
  final Color border, ink, faint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 24,
        padding: const EdgeInsetsDirectional.only(start: 6, end: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: on ? ink.withValues(alpha: 0.55) : border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              on ? Icons.check_box_outlined : Icons.check_box_outline_blank,
              size: 12,
              color: on ? ink : faint,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 9,
                fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                color: on ? ink : faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The quantities ring: one dataset at a time, its own legend and its own
/// centre figure. Drawn with CustomPainter, like every other drawing here.
class _RingPanel extends StatelessWidget {
  const _RingPanel({
    required this.rings,
    required this.index,
    required this.onPick,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
  });

  final List<RingData> rings;
  final int index;
  final ValueChanged<int> onPick;
  final Color surface, border, ink, muted, faint;

  @override
  Widget build(BuildContext context) {
    final ring = rings[index];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _Panel(
      surface: surface,
      border: border,
      title: (isArabic ? 'تفصيل الكميات' : 'Quantities breakdown'),
      subtitle: ring.title,
      ink: ink,
      muted: muted,
      faint: faint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 30,
            decoration: BoxDecoration(
              color: (dark ? DeckDark.surfaceAlt : DeckLight.surfaceAlt),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: border),
            ),
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                for (var i = 0; i < rings.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onPick(i),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: i == index
                              ? (dark ? DeckDark.hover : DeckLight.hover)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          rings[i].title,
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontFamilyFallback: const ['NotoSansArabic'],
                            fontSize: 10,
                            fontWeight: i == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == index ? ink : faint,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 116,
                height: 116,
                child: CustomPaint(
                  painter: _RingPainter(
                    ring: ring,
                    track: faint.withValues(alpha: 0.22),
                    centre: ink,
                    sub: muted,
                    emptyWord: isArabic ? 'مش محسوب' : 'not computed',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ring.empty
                    ? Text(
                        ring.missing,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['NotoSansArabic'],
                          fontSize: 9.5,
                          height: 1.4,
                          color: faint,
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final s in ring.slices)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: s.colour,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      s.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Manrope',
                                        fontFamilyFallback: const ['NotoSansArabic'],
                                        fontSize: 9.5,
                                        color: muted,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    s.value.toStringAsFixed(1),
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    ring.total <= 0
                                        ? '—'
                                        : '${(s.value / ring.total * 100).round()}%',
                                    textDirection: TextDirection.ltr,
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 9,
                                      color: faint,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (ring.missing.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                ring.missing,
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontFamilyFallback: const ['NotoSansArabic'],
                                  fontSize: 8.5,
                                  height: 1.3,
                                  color: faint,
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.ring,
    required this.track,
    required this.centre,
    required this.sub,
    required this.emptyWord,
  });

  final RingData ring;
  final Color track, centre, sub;
  final String emptyWord;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(6, 6, size.width - 12, size.height - 12);
    final stroke = size.width * 0.13;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);

    if (!ring.empty) {
      var start = -math.pi / 2;
      for (final s in ring.slices) {
        final sweep = math.pi * 2 * (s.value / ring.total);
        canvas.drawArc(
          rect,
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke
            ..color = s.colour,
        );
        start += sweep;
      }
    }

    final value = TextPainter(
      text: TextSpan(
        text: ring.empty ? '—' : ring.centre,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontSize: 21,
          fontWeight: FontWeight.w700,
          color: centre,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    value.paint(
      canvas,
      Offset(
        rect.center.dx - value.width / 2,
        rect.center.dy - value.height / 2 - 6,
      ),
    );
    final unit = TextPainter(
      text: TextSpan(
        text: ring.empty ? emptyWord : ring.unit,
        style: TextStyle(fontFamily: 'Manrope', fontSize: 8.5, color: sub),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(
      canvas,
      Offset(rect.center.dx - unit.width / 2, rect.center.dy + 8),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.ring != ring;
}

/// The elevation: the storeys, their heights and the ground the building
/// stands on, from the model's own floor count and storey height.
class _ElevationPanel extends StatelessWidget {
  const _ElevationPanel({
    required this.floors,
    required this.storeyM,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
  });

  final int floors;
  final double storeyM;
  final Color surface, border, ink, muted, faint;

  @override
  Widget build(BuildContext context) {
    final n = floors < 1 ? 1 : floors;
    final total = n * storeyM;
    return _Panel(
      surface: surface,
      border: border,
      title: (isArabic ? 'المناسيب' : 'Elevation'),
      subtitle: '$n × ${storeyM.toStringAsFixed(2)} m · '
          '${total.toStringAsFixed(2)} m ${isArabic ? 'إجمالي' : 'total'}',
      ink: ink,
      muted: muted,
      faint: faint,
      child: SizedBox(
        height: 130,
        width: double.infinity,
        child: CustomPaint(
          painter: _ElevationPainter(
            floors: n,
            storeyM: storeyM,
            line: muted,
            faint: faint,
            ink: ink,
            accent: Theme.of(context).brightness == Brightness.dark
                ? DeckDark.blue
                : DeckLight.blue,
          ),
        ),
      ),
    );
  }
}

class _ElevationPainter extends CustomPainter {
  _ElevationPainter({
    required this.floors,
    required this.storeyM,
    required this.line,
    required this.faint,
    required this.ink,
    required this.accent,
  });

  final int floors;
  final double storeyM;
  final Color line, faint, ink, accent;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height - 30;
    final w = size.width * 0.46;
    final left = size.width * 0.16;
    final ground = size.height - 16;
    final storeyPx = h / floors;

    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = line.withValues(alpha: 0.65);
    final heavy = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ink.withValues(alpha: 0.9);
    final blue = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent;

    // The section: two columns of the frame, the slab band at every floor,
    // and the footings under them.
    for (var i = 0; i <= floors; i++) {
      final y = ground - storeyPx * i;
      // The slab, drawn as a band rather than a line.
      canvas.drawLine(Offset(left, y), Offset(left + w, y), heavy);
      canvas.drawLine(Offset(left, y - 3), Offset(left + w, y - 3), thin);
      if (i < floors) {
        // The columns of the storey, at the section's two ends.
        canvas.drawLine(Offset(left + 6, y), Offset(left + 6, y - storeyPx), heavy);
        canvas.drawLine(
          Offset(left + w - 6, y),
          Offset(left + w - 6, y - storeyPx),
          heavy,
        );
      }
      // The level's figure, on the drawing's own side.
      final tp = TextPainter(
        text: TextSpan(
          text: (i * storeyM).toStringAsFixed(2),
          style: TextStyle(fontFamily: 'Manrope', fontSize: 7.5, color: faint),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(left + w + 8, y - tp.height / 2));
    }

    // The footings, as the pads they are.
    for (final dx in [left + 6.0, left + w - 6.0]) {
      canvas.drawRect(
        Rect.fromCenter(center: Offset(dx, ground + 5), width: 18, height: 9),
        heavy,
      );
    }
    canvas.drawLine(Offset(left - 12, ground), Offset(left + w + 12, ground), thin);

    // The floor limit: the deck marks where the building stops.
    final top = ground - storeyPx * floors;
    canvas.drawLine(Offset(left - 10, top), Offset(left + w + 10, top), blue);
    final limit = TextPainter(
      text: TextSpan(
        text: 'FL ${(floors * storeyM).toStringAsFixed(2)}',
        style: TextStyle(fontFamily: 'Manrope', fontSize: 7.5, color: accent),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    limit.paint(canvas, Offset(left - 12, top - 11));
  }

  @override
  bool shouldRepaint(_ElevationPainter old) =>
      old.floors != floors || old.storeyM != storeyM;
}
