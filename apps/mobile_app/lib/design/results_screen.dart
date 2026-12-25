// «النتائج» — the results page: the deck's dashboard on one screen.
//
// Every figure comes from the engine that already computes it. Where the
// engine has no source the tile says so and draws no bar: a bar that fills
// from a number nobody computed is a picture of a result.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../building_model.dart';
import '../family_verdict.dart';
import '../footing_engine.dart';
import '../l10n.dart';
import '../materials/cost_card.dart';
import '../bar_schedule.dart' show ElementSchedule;
import '../materials/material_inputs.dart';
import '../materials/project_cost.dart';
import '../materials/steel_schedule.dart';
import '../report/export_button.dart';
import '../report/project_report_button.dart' show buildProjectReport;
import '../materials/quantity_board.dart';
import 'app_bottom_bar.dart';
import 'dashboard_palette.dart';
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
    this.countEn,
    this.countAr,
    this.share,
    this.strip = const [],
    required this.colour,
    required this.icon,
  });

  final String label;

  /// Null when the engine has no number: the tile prints the dash.
  final String? value;
  final String unit;
  final String? rate;

  /// What the figure was counted from, in words: the elements behind it, in
  /// the two languages the page is read in.
  final String? countEn, countAr;

  /// The composition bar's fill, 0..1. Null draws no bar.
  final double? share;

  /// What the figure is made of, as fractions of the whole: one segment per
  /// part, in the deck's own strip under the caption. Empty draws no strip.
  final List<(double, Color)> strip;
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
    this.padWidthM,
    this.padThicknessM,
    this.steelByElement = const [],
    this.elementCountEn = '',
    this.elementCountAr = '',
    this.factsConcreteRate,
    this.factsSteelRate,
  });

  final String projectName;
  final List<Kpi> kpis;
  final List<BoardCheck> checks;
  final BuildingModel plan;
  final List<RingData> rings;

  /// The pad the section stands on, from the footings design: the largest one,
  /// because the section shows one footing under one column.
  final double? padWidthM, padThicknessM;


  /// How many elements each family of the schedule stands for, so a tile can
  /// say what its figure was counted from.
  final String elementCountEn, elementCountAr;

  /// The steel per element kind, kg: the schedule's own families, so the chart
  /// and the table beside it are the same numbers read two ways.
  final List<SteelKind> steelByElement;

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
    final w = m.xSpans.fold<double>(0, (a, s) => a + s);
    final d = m.ySpans.fold<double>(0, (a, s) => a + s);
    final area = w * d;
    // One board for the whole page: the cost card's own, so the tiles and the
    // card cannot print two answers for one material. It is built by
    // projectCost(), which reads the open project, the model and the schedules
    // exactly the way the rest of the app does.
    final cost = projectCost();
    final board = cost.board;
    // The steel bill: the quantity a reader orders, not the designed fold. It
    // is the same object the report prints, built once in projectCost(), so the
    // tile and the report cannot disagree. A bill with a part missing is no
    // figure at all: both say «مش محسوب».
    final bill = cost.steelBill;
    final billKg = bill != null && bill.complete ? bill.computedKg : null;
    // The concrete under the ground, as the footings design gives it: the ring
    // splits the board's total against this.
    final concrete = design.fold<double>(0, (a, r) => a + r.concreteM3);
    // The bar schedules' own set, from the engine's walk: the steel the project
    // actually details, and the bars it details it with. The page refuses a set
    // it would not print, so a refused set counts nothing here either.
    final scheduleInputs = SteelScheduleInputs.fromAppState(model: m);
    final scheduleSet =
        scheduleInputs.materials.complete && scheduleInputs.loads != null
        ? buildScheduleSet(scheduleInputs)
        : null;
    final steelScheduleKg = scheduleSet == null || scheduleSet.refused
        ? 0.0
        : scheduleSet.totalKg;

    // Steel by bar diameter, kg: the same rows the schedule prints, summed by
    // the bar they call. This is the schedule's own split, not a new one.
    final steelByDiameter = <double, double>{};
    if (scheduleSet != null && !scheduleSet.refused) {
      for (final e in scheduleSet.building) {
        for (final r in e.rows) {
          if (!r.counted || r.diameterMm <= 0) continue;
          steelByDiameter[r.diameterMm] =
              (steelByDiameter[r.diameterMm] ?? 0) + r.weightKg;
        }
      }
    }
    // One concrete figure for the whole page: the board's own total, which is
    // what the tile shows. The ring's centre and the ratio use it too, so the
    // page never shows two different totals for the same volume.
    final concM3 = board?.concreteM3 ?? 0;

    // The deck's design-checks card, with the rows we can stand behind: a
    // value, and a limit that comes from the code or from the project's own
    // inputs. A check we cannot make is not a row - a row that only says it
    // cannot be computed is noise on a results page.
    final checks = <BoardCheck>[];
    final covers = coverInputsFromAppState();
    final slabMm = m.slabThicknessM * 1000;
    final slabLimit = covers.slabMinimumThicknessMm;
    if (slabLimit > 0) {
      checks.add(
        BoardCheck(
          label: tr('Slab thickness'),
          note: trf(
            'fire period {0} h',
            [covers.fireHours.toStringAsFixed(0)],
          ),
          value: '${slabMm.round()} mm',
          minLimit: '${slabLimit.round()} mm',
          // A minimum limit: the ratio is the limit over the value, so a
          // value above its floor reads as passing.
          utilisation: slabMm > 0 ? slabLimit / slabMm : null,
        ),
      );
    }
    final cementKgM3 = board?.mix?.cementKgM3;
    final minCement =
        MaterialInputs.of(AppState.instance.project).mix.minCementKgM3;
    if (cementKgM3 != null && minCement > 0) {
      checks.add(
        BoardCheck(
          label: tr('Cement in mix'),
          note: tr('the project\'s own minimum'),
          value: '${cementKgM3.round()} kg/m³',
          minLimit: '${minCement.round()} kg/m³',
          utilisation: cementKgM3 > 0 ? minCement / cementKgM3 : null,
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
    final countEn = _counts(scheduleSet, false);
    final countAr = _counts(scheduleSet, true);
    // What each figure is made of, from the splits this page already holds: the
    // concrete between the footings and the rest, the steel by diameter, the
    // cement and the sand by use, the brick between the two walls.
    List<(double, Color)> stripFor(String key) {
      List<(double, Color)> parts(Map<String, double> m, List<Color> tones) {
        final total =
            m.values.fold<double>(0, (a, b) => a + (b > 0 ? b : 0));
        if (total <= 0) return const [];
        final out = <(double, Color)>[];
        var i = 0;
        for (final v in m.values) {
          if (v <= 0) continue;
          out.add((v / total, tones[i % tones.length]));
          i++;
        }
        return out;
      }

      const tones = [
        DeckDark.blue,
        DeckDark.teal,
        DeckDark.violet,
        DeckDark.amber,
      ];
      switch (key) {
        case 'concrete':
          if (concM3 <= 0 || concrete <= 0) return const [];
          return [
            (concrete / concM3, DeckDark.blue),
            (math.max(0, concM3 - concrete) / concM3, DeckDark.teal),
          ];
        case 'steel':
          return parts({
            for (final e in steelByDiameter.entries)
              'Ø${e.key.toStringAsFixed(0)}': e.value,
          }, tones);
        case 'cement':
          return parts(board?.cementByUse ?? const {}, tones);
        case 'sand':
          return parts(board?.sandByUse ?? const {}, tones);
        case 'brick':
          final sh = board?.brickExternalShare;
          if (sh == null) return const [];
          return [(sh, DeckDark.rose), (1 - sh, DeckDark.amber)];
        default:
          return const [];
      }
    }

    final kpis = <Kpi>[
      for (final t in board?.tiles ?? const <QuantityTile>[])
        if (look[t.key] != null)
          Kpi(
            // The count goes on the two tiles that are the structure's own; the
            // others are the mix and the brickwork, whose count is the same set
            // of elements and would only repeat it.
            // The counts go on the concrete tile, whose figure they are made
            // of. The steel tile carries its rates instead: the figure is a
            // bill, and the two rates are what a reader checks it against.
            countEn: t.key == 'concrete' ? countEn : null,
            countAr: t.key == 'concrete' ? countAr : null,
            label: isArabic ? look[t.key]!.$4 : look[t.key]!.$3,
            value: t.key == 'steel'
                ? (billKg == null ? null : (billKg / 1000).toStringAsFixed(2))
                : (t.value == null ? null : _grouped(t.value!, t.key)),
            unit: isArabic ? _unitAr(t.unit) : _unitEn(t.unit),
            rate: t.key == 'steel'
                ? (billKg == null
                      ? null
                      : _steelRate(billKg, concM3, area * m.floors))
                : (t.key == 'concrete'
                      ? _rateAr(t.key, t.value, area * m.floors)
                      : _caption(t.key, board, isArabic)),
            share: t.value == null ? null : 0.6,
            strip: stripFor(t.key),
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
          for (final d in (steelByDiameter.keys.toList()..sort()))
            RingSlice(
              labelEn: 'Ø${d.toStringAsFixed(0)} mm',
              labelAr: 'Ø${d.toStringAsFixed(0)} مم',
              value: steelByDiameter[d]! / 1000,
              colour: _diaColour(d),
            ),
        ],
        missingEn: steelByDiameter.isEmpty
            ? 'The bar schedule has no counted bar to split by diameter.'
            : '',
        missingAr: steelByDiameter.isEmpty
            ? 'جدول التسليح مفيهوش سيخ محسوب يتقسم بالأقطار.'
            : '',
      ),
      RingData(
        titleEn: 'Cement',
        titleAr: 'أسمنت',
        centre: (board?.cementByUse ?? const {}).isEmpty
            ? '—'
            : board!.cementByUse.values
                  .fold<double>(0, (a, v) => a + v)
                  .toStringAsFixed(1),
        unit: 't',
        slices: [
          for (final e in board!.cementByUse.entries)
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
      padWidthM: design.isEmpty
          ? null
          : design.map((r) => r.sizeBM).reduce((a, b) => a > b ? a : b),
      padThicknessM: design.isEmpty
          ? null
          : design.map((r) => r.thicknessMm / 1000).reduce((a, b) => a > b ? a : b),
      elementCountEn: countEn,
      elementCountAr: countAr,
      steelByElement: [
        for (final e in <(String, String, List<ElementSchedule>)>[
          ('Slabs', 'بلاطات', scheduleSet?.slabs ?? const <ElementSchedule>[]),
          ('Beams', 'كمرات', scheduleSet?.beams ?? const <ElementSchedule>[]),
          ('Columns', 'أعمدة', scheduleSet?.columns ?? const <ElementSchedule>[]),
          ('Footings', 'قواعد', scheduleSet?.footings ?? const <ElementSchedule>[]),
        ])
          if (e.$3.any((x) => x.totalKg > 0))
            SteelKind(
              labelEn: e.$1,
              labelAr: e.$2,
              kg: e.$3.fold<double>(0, (a, x) => a + x.totalKg),
            ),
      ],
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
  bool _bars = true;

  /// The plan's layers, each on its own switch.
  bool _grid = true;
  bool _slabs = true;
  bool _beams = true;
  bool _columns = true;
  bool _dims = true;


  /// What the bell opens: the checks over their limit, or that there are none.
  void _attention(BuildContext context, int attention) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final ink = dark ? DeckDark.text : DeckLight.text;
        final muted = dark ? DeckDark.muted : DeckLight.muted;
        final card = dark ? DeckDark.surface : DeckLight.surface;
        return AlertDialog(
          backgroundColor: card,
          title: Text(
            tr('Needs attention'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
          content: Text(
            attention == 0
                ? tr('nothing on this screen needs attention')
                : trf('{0} checks over their limit', ['$attention']),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 12,
              height: 1.4,
              color: muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(tr('Close')),
            ),
          ],
        );
      },
    );
  }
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
              // The bar the deck draws on a phone: the app's mark, the screen's
              // own name, then the three controls that do something here -
              // language, theme, and what needs attention. The report sits
              // beside them. The bar the rest of the app uses carries six
              // controls, which at 360 px left the title no room at all.
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: dark ? DeckDark.blue : DeckLight.blue,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Image.asset(
                      'assets/brand/mark_small.png',
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isArabic ? 'النتائج' : 'Results',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 30,
                    height: 30,
                    child: ExportPdfButton(
                      member: 'Results',
                      project: AppState.instance.projectName,
                      build: (name, isDemo) => buildProjectReport(),
                    ),
                  ),
                  // Language.
                  GestureDetector(
                    onTap: () =>
                        AppState.instance.setLanguage(isArabic ? 'en' : 'ar'),
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: border),
                      ),
                      child: Text(
                        isArabic ? 'EN' : 'عربي',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['NotoSansArabic'],
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Theme.
                  IconButton(
                    onPressed: () => AppState.instance.setThemeMode(
                      AppState.instance.themeMode == 'dark' ? 'light' : 'dark',
                    ),
                    icon: Icon(
                      AppState.instance.themeMode == 'dark'
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 15,
                      color: ink,
                    ),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    tooltip: tr('Theme'),
                  ),
                  // What needs attention.
                  IconButton(
                    onPressed: () => _attention(context, v.fail),
                    icon: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(Icons.notifications_none_rounded,
                            size: 15, color: ink),
                        if (v.fail > 0)
                          Positioned(
                            right: -3,
                            top: -3,
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              constraints: const BoxConstraints(minWidth: 13),
                              decoration: BoxDecoration(
                                color: amber,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${v.fail}',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Manrope',
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                  color: ground,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 28, minHeight: 28),
                    tooltip: tr('Needs attention'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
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
              const SizedBox(height: 4),
              // The deck's facts line: what the building is, under its name.
              // The date is left out because the app holds no project date and
              // today's date is not the building's.
              Text(
                [
                  '${data.plan.floors} ${isArabic ? 'أدوار' : 'floors'}',
                  isArabic
                      ? '\u2066${_span(data.plan.xSpans).toStringAsFixed(0)} × '
                            '${_span(data.plan.ySpans).toStringAsFixed(0)} m\u2069'
                      : '${_span(data.plan.xSpans).toStringAsFixed(0)} × '
                            '${_span(data.plan.ySpans).toStringAsFixed(0)} m',
                ].join(' · '),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11,
                  color: muted,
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
                // The drawing across the card, in its own inset panel, and the
                // key under it: the deck drops the layer chips below the
                // drawing on a phone, and a key beside it leaves the drawing
                // too narrow to read at 360 px.
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 236,
                      decoration: BoxDecoration(
                        color: dark
                            ? DeckDark.surfaceAlt
                            : DeckLight.surfaceAlt,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: border),
                      ),
                      clipBehavior: Clip.antiAlias,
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
                            surfaceTone:
                                (dark ? DeckDark.surfaceAlt : DeckLight.surfaceAlt),
                            columnSideM: data.plan.columnSideM,
                            beamWidthM: data.plan.beamWidthM,
                            beamDepthM: data.plan.beamDepthM,
                          ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // The chips wrap under the drawing, as the deck sets them
                    // on a phone.
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                          _Layer(label: (isArabic ? 'شبكة' : 'Grid'), on: _grid, onTap: () => setState(() => _grid = !_grid), border: border, ink: ink, faint: faint),
                          _Layer(label: (isArabic ? 'بلاطات' : 'Slabs'), on: _slabs, onTap: () => setState(() => _slabs = !_slabs), border: border, ink: ink, faint: faint),
                          _Layer(
                            label: (isArabic ? 'كمرات وأعمدة' : 'Beams + Columns'),
                            on: _beams && _columns,
                            onTap: () => setState(() {
                              final on = !(_beams && _columns);
                              _beams = on;
                              _columns = on;
                            }),
                            border: border,
                            ink: ink,
                            faint: faint,
                          ),
                          _Layer(label: (isArabic ? 'أبعاد' : 'Dimensions'), on: _dims, onTap: () => setState(() => _dims = !_dims), border: border, ink: ink, faint: faint),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(height: 1, color: border),
                    const SizedBox(height: 6),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                          _FigureRow(
                            label: isArabic ? 'بحور X' : 'Bays X',
                            value: '${data.plan.xSpans.length} × '
                                '${data.plan.xSpans.isEmpty ? '—' : data.plan.xSpans.first.toStringAsFixed(2)}',
                            muted: muted,
                            ink: ink,
                          ),
                          _FigureRow(
                            label: isArabic ? 'بحور Y' : 'Bays Y',
                            value: '${data.plan.ySpans.length} × '
                                '${data.plan.ySpans.isEmpty ? '—' : data.plan.ySpans.first.toStringAsFixed(2)}',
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
                            label: isArabic ? 'الكمرة' : 'Beam',
                            value: '${(data.plan.beamWidthM * 1000).round()} × '
                                '${(data.plan.beamDepthM * 1000).round()} mm',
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
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _RingPanel(
                rings: data.rings,
                steelByElement: data.steelByElement,
                index: _ring,
                bars: _bars,
                onView: (b) => setState(() => _bars = b),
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
                slabM: data.plan.slabThicknessM,
                padWidthM: data.padWidthM,
                padThicknessM: data.padThicknessM,
                surface: surface,
                border: border,
                ink: ink,
                muted: muted,
                faint: faint,
              ),
              const SizedBox(height: 16),
              // The cost, from the card the app already has: it reads the
              // project's prices and says which lines have none.
              const MaterialCostCard(),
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
    // The concrete tile's own colour is the page's ink, which is white in one
    // theme and near-black in the other: it follows the palette rather than
    // being fixed to the dark one.
    final tint = kpi.colour == DeckDark.text ? ink : kpi.colour;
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
                  color: tint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(kpi.icon, size: 14, color: tint),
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
            (isArabic ? kpi.countAr : kpi.countEn) ?? kpi.rate ?? '',
            textDirection: (isArabic ? kpi.countAr : kpi.countEn) != null
                ? null
                : (kpi.rate == null ? null : TextDirection.ltr),
            maxLines: (isArabic ? kpi.countAr : kpi.countEn) != null ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 8.5,
              color: faint,
            ),
          ),
          const SizedBox(height: 6),
          if (kpi.strip.isNotEmpty)
            // What the figure is made of, one segment per part: the deck's own
            // strip under the caption.
            SizedBox(
              height: 3.5,
              child: Row(
                children: [
                  for (final seg in kpi.strip)
                    Expanded(
                      flex: math.max(1, (seg.$1 * 100).round()),
                      child: Container(
                        margin: const EdgeInsetsDirectional.only(end: 2),
                        decoration: BoxDecoration(
                          color: seg.$2.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            )
          else if (kpi.share != null)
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
    required this.surfaceTone,
    required this.columnSideM,
    required this.beamWidthM,
    required this.beamDepthM,
  });

  final List<double> xSpans, ySpans;
  final int floors;
  final bool grid, slabs, beams, columns, dims;
  final Color ink, muted, faint, accent;
  final Color surfaceTone;

  /// The column side, m: the square drawn on the plan is the column's own size
  /// at the drawing's scale, not a marker of a fixed size.
  final double columnSideM;

  /// The designed beam, m: the width the model takes as input and the depth the
  /// engine designed for the deepest line. The size printed on the drawing is
  /// this member's, never a literal.
  final double beamWidthM, beamDepthM;

  @override
  void paint(Canvas canvas, Size size) {
    final w = xSpans.fold<double>(0, (a, s) => a + s);
    final h = ySpans.fold<double>(0, (a, s) => a + s);
    if (w <= 0 || h <= 0) return;

    // The drawing sits inside its own margin: letters down the left, two
    // dimension lines under it and one beside it.
    final padL = dims ? 30.0 : (grid ? 22.0 : 6.0);
    final padB = dims ? 32.0 : (grid ? 14.0 : 6.0);
    final padT = grid ? 22.0 : 8.0;
    final padR = dims ? 34.0 : (grid ? 10.0 : 6.0);
    final s = math.min(
      (size.width - padL - padR) / w,
      (size.height - padT - padB) / h,
    );
    final ox = padL + ((size.width - padL - padR) - w * s) / 2;
    final oy = padT + ((size.height - padT - padB) - h * s) / 2;
    Offset p(double x, double y) => Offset(ox + x * s, oy + y * s);

    final blue = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent;
    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = faint.withValues(alpha: 0.5);

    final blueFill = Paint()..color = accent;
    void text(
      String t,
      Offset at,
      double px,
      Color c, {
      bool centre = true,
      FontWeight fw = FontWeight.w500,
    }) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: px,
            fontWeight: fw,
            color: c,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, centre ? at - Offset(tp.width / 2, tp.height / 2) : at);
    }

    // The panels, filled in the card's own tone, one per bay, each labelled in
    // the middle of itself: the deck's plan is a floor of panels, not a grid of
    // lines with a slab written beside it.
    var panel = 0;
    if (slabs) {
      var y = 0.0;
      for (final dy in ySpans) {
        var x = 0.0;
        for (final dx in xSpans) {
          panel++;
          final r = Rect.fromPoints(p(x, y), p(x + dx, y + dy)).deflate(1.5);
          canvas.drawRect(r, Paint()..color = surfaceTone);
          // The hatch: a plan hatches its slab so the panel reads as concrete
          // and not as an empty box.
          canvas.save();
          canvas.clipRect(r);
          final hatch = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6
            ..color = ink.withValues(alpha: 0.12);
          for (var hx = r.left - r.height; hx < r.right; hx += 7) {
            canvas.drawLine(
              Offset(hx, r.bottom),
              Offset(hx + r.height, r.top),
              hatch,
            );
          }
          canvas.restore();
          canvas.drawRect(r, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = ink.withValues(alpha: 0.25));
          text('S$panel', r.center, 8.5, ink.withValues(alpha: 0.75),
              fw: FontWeight.w600);
          x += dx;
        }
        y += dy;
      }
    }

    // The grid, one faint line per grid line in both directions.
    if (grid) {
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        canvas.drawLine(p(0, y), p(w, y), gridPaint);
        if (i < ySpans.length) y += ySpans[i];
      }
      var x = 0.0;
      for (var i = 0; i <= xSpans.length; i++) {
        canvas.drawLine(p(x, 0), p(x, h), gridPaint);
        if (i < xSpans.length) x += xSpans[i];
      }
    }

    // The beams: two thin blue lines either side of the grid line, at the
    // beam's own width, so a member reads as a member and not as a ruled line.
    if (beams) {
      final halfPx = math.max(1.4, 0.25 * s / 2);
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        canvas.drawLine(p(0, y) - Offset(0, halfPx), p(w, y) - Offset(0, halfPx), blue);
        canvas.drawLine(p(0, y) + Offset(0, halfPx), p(w, y) + Offset(0, halfPx), blue);
        if (i < ySpans.length) y += ySpans[i];
      }
      var x = 0.0;
      for (var i = 0; i <= xSpans.length; i++) {
        canvas.drawLine(p(x, 0) - Offset(halfPx, 0), p(x, h) - Offset(halfPx, 0), blue);
        canvas.drawLine(p(x, 0) + Offset(halfPx, 0), p(x, h) + Offset(halfPx, 0), blue);
        if (i < xSpans.length) x += xSpans[i];
      }
    }

    // The columns: a filled square at every intersection, at the column's own
    // size on this scale, with its mark so a column can be named.
    if (columns) {
      final side = math.max(4.0, columnSideM * s);
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        var x = 0.0;
        for (var j = 0; j <= xSpans.length; j++) {
          final c = p(x, y);
          canvas.drawRect(
            Rect.fromCenter(center: c, width: side, height: side),
            blueFill,
          );
          if (j < xSpans.length) x += xSpans[j];
        }
        if (i < ySpans.length) y += ySpans[i];
      }
    }

    // The member sizes on the drawing: one beam each way and one column, so a
    // reader can size a member without opening the schedule.
    // One beam, named on the member itself: the deck writes the size once, on a
    // representative beam, and leaves the drawing's other lines clean.
    if (beams) {
      // Between the first two grid bubbles, not on the axis: at 360 px the
      // figure and the bubble were drawn on top of each other.
      final beam = '${(beamWidthM * 1000).round()} × ${(beamDepthM * 1000).round()}';
      final bay = xSpans.isEmpty ? w : xSpans.first;
      text(beam, Offset(p(bay / 2, 0).dx, p(0, 0).dy - 7), 6.5, accent);
    }
    // The ground level the floor sits on: under the total dimension line, so
    // the figure and the line are not drawn through each other.
    text(
      'GL ±0.00',
      Offset(p(0, h).dx - 20, oy + h * s + (dims ? 39 : 12)),
      6.5,
      faint,
      centre: false,
    );

    // The grid letters and numbers: A, B, C along the top edge of the drawing
    // and 1, 2, 3 down its left, so a bay can be named the way a drawing names
    // one.
    if (grid) {
      // The deck's grid bubbles: a circled letter across the top and a circled
      // number down the left, so a bay is named the way a drawing names one.
      void bubble(String mark, Offset at) {
        canvas.drawCircle(at, 7, Paint()..color = surfaceTone);
        canvas.drawCircle(
          at,
          7,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = faint,
        );
        text(mark, at, 7.5, muted, fw: FontWeight.w700);
      }

      var x = 0.0;
      for (var j = 0; j <= xSpans.length; j++) {
        bubble(String.fromCharCode(65 + j), Offset(p(x, 0).dx, oy - 12));
        if (j < xSpans.length) x += xSpans[j];
      }
      var y = 0.0;
      for (var i = 0; i <= ySpans.length; i++) {
        bubble('${i + 1}', Offset(ox - 13, p(0, y).dy));
        if (i < ySpans.length) y += ySpans[i];
      }
    }

    // The dimensions, in the drawing's own blue: each bay's figure on its own
    // line with its ticks, and the total on the outer line, both axes.
    if (dims) {
      final tick = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = accent;

      final bayY = p(0, h).dy + 13;
      final totY = bayY + 14;
      canvas.drawLine(Offset(p(0, h).dx, bayY), Offset(p(w, h).dx, bayY), blue);
      var x = 0.0;
      for (final dx in xSpans) {
        final a = p(x, h).dx;
        canvas.drawLine(Offset(a, bayY - 3), Offset(a, bayY + 3), tick);
        text(dx.toStringAsFixed(2), Offset(a + dx * s / 2, bayY - 5), 7, accent);
        x += dx;
      }
      canvas.drawLine(Offset(p(w, h).dx, bayY - 3), Offset(p(w, h).dx, bayY + 3), tick);
      // The outer line: the same span, measured end to end.
      canvas.drawLine(Offset(p(0, h).dx, totY), Offset(p(w, h).dx, totY), blue);
      canvas.drawLine(Offset(p(0, h).dx, totY - 3), Offset(p(0, h).dx, totY + 3), tick);
      canvas.drawLine(Offset(p(w, h).dx, totY - 3), Offset(p(w, h).dx, totY + 3), tick);
      text(w.toStringAsFixed(2), Offset(p(w, h).dx / 2 + p(0, h).dx / 2, totY - 5), 7.5,
          accent, fw: FontWeight.w700);

      final bayX = p(w, 0).dx + 10;
      final totX = bayX + 11;
      canvas.drawLine(Offset(bayX, p(w, 0).dy), Offset(bayX, p(w, h).dy), blue);
      var y = 0.0;
      for (final dy in ySpans) {
        final b = p(w, y).dy;
        canvas.drawLine(Offset(bayX - 3, b), Offset(bayX + 3, b), tick);
        text(dy.toStringAsFixed(2), Offset(bayX + 4, b + dy * s / 2), 7, accent,
            centre: false);
        y += dy;
      }
      canvas.drawLine(Offset(bayX - 3, p(w, h).dy), Offset(bayX + 3, p(w, h).dy), tick);
      canvas.drawLine(Offset(totX, p(w, 0).dy), Offset(totX, p(w, h).dy), blue);
      canvas.drawLine(Offset(totX - 3, p(w, 0).dy), Offset(totX + 3, p(w, 0).dy), tick);
      canvas.drawLine(Offset(totX - 3, p(w, h).dy), Offset(totX + 3, p(w, h).dy), tick);
      text(h.toStringAsFixed(2), Offset(totX + 3, (p(w, 0).dy + p(w, h).dy) / 2), 6.8,
          accent, centre: false, fw: FontWeight.w700);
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
      old.ySpans != ySpans ||
      old.columnSideM != columnSideM ||
      old.beamWidthM != beamWidthM ||
      old.beamDepthM != beamDepthM ||
      old.accent != accent;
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
            label: isArabic
                ? 'خرسانة لكل متر مربع مبني'
                : 'Concrete per square metre built',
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
            label: isArabic
                ? 'حديد لكل متر مكعب خرسانة'
                : 'Steel per cubic metre of concrete',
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
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 10,
            color: muted,
          ),
        ),
        const SizedBox(height: 3),
        // The value keeps its own line: trailing the band (or the label) it lost
        // its superscripts and units at 360 px in both directions.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              v == null ? (isArabic ? 'مش محسوب' : 'not computed') : v.toStringAsFixed(2),
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: v == null ? faint : ink,
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                unit,
                maxLines: 1,
                overflow: TextOverflow.clip,
                style: TextStyle(fontFamily: 'Manrope', fontSize: 8.5, color: faint),
              ),
            ),
            if (v != null) ...[
              const SizedBox(width: 6),
              // The deck's verdict word: where the figure sits against the
              // band under it. It is our reading of the band we draw, not a
              // second rule.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: (v > hi || v < lo)
                      ? accent.withValues(alpha: 0.14)
                      : accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  v > hi
                      ? (isArabic ? 'أعلى من النطاق' : 'Above range')
                      : (v < lo
                            ? (isArabic ? 'أقل من النطاق' : 'Below range')
                            : (isArabic ? 'داخل النطاق' : 'Within range')),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                ),
              ),
            ],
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

/// What the concrete and steel tiles were counted from: the schedule's own
/// families and how many elements each stands for.
String _counts(ScheduleSet? set, bool arabic) {
  if (set == null) return '';
  String one(String en, String ar, int n) => '$n ${arabic ? ar : en}';
  return [
    if (set.slabs.isNotEmpty) one('slabs', 'بلاطات', set.slabs.length),
    if (set.beams.isNotEmpty) one('beams', 'كمرات', set.beams.length),
    if (set.columns.isNotEmpty) one('columns', 'أعمدة', set.columns.length),
    if (set.footings.isNotEmpty) one('footings', 'قواعد', set.footings.length),
  ].join(' · ');
}

/// The steel tile's two rates, which the deck prints side by side: kg per cubic
/// metre of concrete and kg per square metre built. Both come from the same two
/// engine numbers the tiles above show, so a reader can divide them back out.
String? _steelRate(double steelKg, double concreteM3, double builtAreaM2) {
  if (steelKg <= 0) return null;
  final parts = <String>[
    if (concreteM3 > 0)
      '${(steelKg / concreteM3).toStringAsFixed(1)} ${isArabic ? 'كجم/م³' : 'kg/m3'}',
    if (builtAreaM2 > 0)
      '${(steelKg / builtAreaM2).toStringAsFixed(1)} ${isArabic ? 'كجم/م²' : 'kg/m2'}',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// A colour per bar diameter, from the deck's own palette, so the same bar
/// keeps its colour between the chart and the legend.
Color _diaColour(double mm) => switch (mm.round()) {
  <= 10 => DeckDark.teal,
  12 => DeckDark.blue,
  14 => DeckDark.violet,
  16 => DeckDark.amber,
  18 => DeckDark.rose,
  _ => DeckDark.pink,
};

/// The tile's small line under the figure, in Arabic, built from the same
/// engine numbers the English line uses.
/// What a tile's figure is made of, from the board's own split: the concrete
/// between the footings and the rest, the steel by diameter, the cement and the
/// sand by use, the brick between the two walls. A material with no split in
/// the board draws no strip.
List<(double, Color)> _strip(String key, QuantityBoard? board) {
  if (board == null) return const [];
  List<(double, Color)> share(Map<String, double> parts, List<Color> tones) {
    final total = parts.values.fold<double>(0, (a, b) => a + (b > 0 ? b : 0));
    if (total <= 0) return const [];
    final out = <(double, Color)>[];
    var i = 0;
    for (final v in parts.values) {
      if (v <= 0) continue;
      out.add((v / total, tones[i % tones.length]));
      i++;
    }
    return out;
  }

  const tones = [
    DeckDark.blue,
    DeckDark.teal,
    DeckDark.violet,
    DeckDark.amber,
  ];
  switch (key) {
    case 'concrete':
      final footing = board.tile('concrete')?.extra;
      final total = board.concreteM3;
      if (total == null || total <= 0 || footing == null) return const [];
      final f = footing.isEmpty ? 0.0 : footing.first.$2;
      if (f <= 0) return const [];
      return [(f / total, DeckDark.blue), ((total - f) / total, DeckDark.teal)];
    case 'steel':
      final byDia = board.tile('steel')?.extra ?? const <(String, double)>[];
      if (byDia.isEmpty) return const [];
      return share({for (final e in byDia) e.$1: e.$2}, tones);
    case 'cement':
      return share(board.cementByUse, tones);
    case 'sand':
      return share(board.sandByUse, tones);
    case 'brick':
      final s = board.brickExternalShare;
      if (s == null) return const [];
      return [(s, DeckDark.rose), (1 - s, DeckDark.amber)];
    default:
      return const [];
  }
}

/// The caption under a tile, from the board's own figures: the cement's
/// tonnes, the sand that goes into the concrete, the sand-to-gravel ratio and
/// the brick split between the two walls. A caption that cannot be computed is
/// absent - a tile with no caption says nothing rather than that it has no
/// source.
String? _caption(String key, QuantityBoard? board, bool ar) {
  if (board == null) return null;
  final t = board.tile(key);
  final takeoff = board;
  switch (key) {
    case 'cement':
      final bags = t?.value;
      if (bags == null || bags <= 0) return null;
      final tonnes = bags * 50 / 1000;
      final perM3 = board.mix?.cementKgM3;
      return ar
          ? '${tonnes.toStringAsFixed(1)} طن'
                '${perM3 == null ? '' : ' · ${perM3.toStringAsFixed(0)} كجم/م³'}'
          : '${tonnes.toStringAsFixed(1)} t'
                '${perM3 == null ? '' : ' · ${perM3.toStringAsFixed(0)} kg/m³'}';
    case 'sand':
      final inConcrete = takeoff.sandByUse['concrete'];
      if (inConcrete == null || inConcrete <= 0) return null;
      return ar
          ? '${inConcrete.toStringAsFixed(1)} م³ في الخرسانة'
          : '${inConcrete.toStringAsFixed(1)} m³ in concrete';
    case 'gravel':
      final sand = takeoff.sandByUse['concrete'];
      final gravel = t?.value;
      if (sand == null || sand <= 0 || gravel == null || gravel <= 0) {
        return null;
      }
      final ratio = gravel / sand;
      return ar
          ? 'رمل : زلط = 1 : ${ratio.toStringAsFixed(2)}'
          : 'Sand : gravel = 1 : ${ratio.toStringAsFixed(2)}';
    case 'brick':
      final share = takeoff.brickExternalShare;
      if (share == null) return null;
      final ext = (share * 100).round();
      final int_ = 100 - ext;
      return ar ? '$ext% خارجي · $int_% داخلي' : '$ext% ext. · $int_% int.';
    default:
      return null;
  }
}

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
        padding: const EdgeInsetsDirectional.only(start: 5, end: 6),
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
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 8.5,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                  color: on ? ink : faint,
                ),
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
    required this.steelByElement,
    required this.index,
    required this.bars,
    required this.onView,
    required this.onPick,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
  });

  final List<RingData> rings;
  final List<SteelKind> steelByElement;
  final int index;
  final bool bars;
  final ValueChanged<bool> onView;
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
      subtitle: switch (index) {
        0 => isArabic ? 'حسب العنصر الإنشائي' : 'By structural element',
        1 => isArabic
            ? 'حسب قطر السيخ · بعد الهدر'
            : 'By bar diameter · after waste',
        _ => isArabic ? 'حسب الاستخدام' : 'By use',
      },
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
                          key: ValueKey('qtab-${rings[i].titleEn}'),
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
          const SizedBox(height: 10),
          Row(
            children: [
              _ViewChip(
                label: isArabic ? 'أعمدة' : 'Bars',
                on: bars,
                onTap: () => onView(true),
                border: border,
                ink: ink,
                faint: faint,
              ),
              const SizedBox(width: 6),
              _ViewChip(
                label: isArabic ? 'حلقة' : 'Ring',
                on: !bars,
                onTap: () => onView(false),
                border: border,
                ink: ink,
                faint: faint,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (bars)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      Text(
                        ring.centre,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: ink,
                        ),
                      ),
                      Text(
                        ring.unit,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 9,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: ring.slices.length * 22.0 + 8,
                        child: CustomPaint(
                          painter: _BarsPainter(
                            ring: ring,
                            ink: ink,
                            muted: muted,
                            faint: faint,
                            arabic: isArabic,
                            emptyWord:
                                isArabic ? 'مش محسوب' : 'not computed',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 124,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final s in ring.slices.where((s) => s.value > 0))
                            _KeyRow(
                              slice: s,
                              unit: ring.unit,
                              total: ring.slices.fold<double>(
                                0,
                                (a, x) => a + x.value,
                              ),
                              ink: ink,
                              muted: muted,
                              faint: faint,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            )
          else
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
          if (ring.slices.any((s) => s.value > 0))
            _QuantitiesTable(
              slices: ring.slices.where((s) => s.value > 0).toList(),
              unit: ring.unit,
              title: switch (index) {
                0 => isArabic ? 'خرسانة حسب العنصر' : 'Concrete by element',
                1 => isArabic ? 'حديد حسب القطر' : 'Steel by diameter',
                _ => isArabic ? 'أسمنت حسب الاستخدام' : 'Cement by use',
              },
              ink: ink,
              muted: muted,
              faint: faint,
              border: border,
            ),
        ],
      ),
    );
  }
}

/// One of the two views of the same figures: the bars, or the ring.
class _ViewChip extends StatelessWidget {
  const _ViewChip({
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
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: on ? ink.withValues(alpha: 0.55) : border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 9.5,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            color: on ? ink : faint,
          ),
        ),
      ),
    );
  }
}

/// The steel per element kind, as a readout beside the chart: the element, how
/// much of the steel it takes and its share of the building.
class _QuantitiesTable extends StatelessWidget {
  const _QuantitiesTable({
    required this.slices,
    required this.unit,
    required this.title,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.border,
  });

  final List<RingSlice> slices;
  final String unit, title;
  final Color ink, muted, faint, border;

  double get share => slices.fold<double>(0, (a, r) => a + r.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Container(height: 1, color: border),
        const SizedBox(height: 6),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: 8,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w700,
            color: faint,
          ),
        ),
        const SizedBox(height: 4),
        for (final r in slices)
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.label,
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
                  _grouped(r.value, 'x'),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 9,
                    color: ink,
                  ),
                ),
                const SizedBox(width: 3),
                SizedBox(
                  width: 26,
                  child: Text(
                    unit,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 8,
                      color: faint,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 34,
                  child: Text(
                    share > 0 ? '${(r.value / share * 100).round()}%' : '—',
                    textAlign: TextAlign.end,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One element kind's steel, kg.
class SteelKind {
  const SteelKind({
    required this.labelEn,
    required this.labelAr,
    required this.kg,
  });

  final String labelEn, labelAr;
  final double kg;
}

/// One row of the key: the colour a bar carries, what it is, its figure and
/// its share of the whole, on one line.
class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.slice,
    required this.unit,
    required this.total,
    required this.ink,
    required this.muted,
    required this.faint,
  });

  final RingSlice slice;
  final String unit;
  final double total;
  final Color ink, muted, faint;

  @override
  Widget build(BuildContext context) {
    final share = total > 0 ? (slice.value / total * 100).round() : 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: slice.colour,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              slice.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 8.5,
                color: muted,
              ),
            ),
          ),
          Text(
            '${_grouped(slice.value, 'x')} · $share%',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// The quantities as a two-dimensional chart: one bar per element, on a shared
/// axis, each with its own figure and its share of the whole.
///
/// Drawn rather than laid out, so the bars share one scale: a column of
/// containers is a list of widths, not a chart, and two elements that differ by
/// a factor of ten look alike in it.
class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.ring,
    required this.ink,
    required this.muted,
    required this.faint,
    required this.arabic,
    required this.emptyWord,
  });

  final RingData ring;
  final Color ink, muted, faint;
  final bool arabic;
  final String emptyWord;

  TextPainter _text(String t, Color c, double size, {FontWeight w = FontWeight.w500}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: size,
          fontWeight: w,
          color: c,
        ),
      ),
      textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
    )..layout();
    return tp;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final slices = ring.slices.where((s) => s.value > 0).toList();
    if (slices.isEmpty) {
      final t = _text(emptyWord, faint, 10);
      t.paint(canvas, Offset(arabic ? size.width - t.width : 0, 4));
      return;
    }
    final maxV = slices.map((s) => s.value).reduce((a, b) => a > b ? a : b);
    const rowH = 22.0;
    const barH = 12.0;
    final track = Paint()..color = faint.withValues(alpha: 0.16);

    for (var i = 0; i < slices.length; i++) {
      final s = slices[i];
      final y = i * rowH;
      final barTop = y + 4;
      final w = size.width;
      // The quarter marks, so a bar's length can be read against the axis.
      for (final q in [0.25, 0.5, 0.75]) {
        canvas.drawLine(
          Offset(w * q, barTop - 2),
          Offset(w * q, barTop + barH + 2),
          Paint()
            ..strokeWidth = 0.6
            ..color = faint.withValues(alpha: 0.20),
        );
      }
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, barTop, w, barH),
        const Radius.circular(2),
      );
      canvas.drawRRect(r, track);
      final fillW = maxV > 0 ? w * (s.value / maxV) : 0.0;
      final fill = RRect.fromRectAndRadius(
        Rect.fromLTWH(arabic ? w - fillW : 0, barTop, fillW, barH),
        const Radius.circular(2),
      );
      canvas.drawRRect(fill, Paint()..color = s.colour);
      // The axis the bars sit on.
      canvas.drawLine(
        Offset(0, barTop + barH + 6),
        Offset(w, barTop + barH + 6),
        Paint()
          ..strokeWidth = 0.8
          ..color = faint.withValues(alpha: 0.5),
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.ring != ring || old.arabic != arabic;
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
    required this.slabM,
    required this.padWidthM,
    required this.padThicknessM,
    required this.surface,
    required this.border,
    required this.ink,
    required this.muted,
    required this.faint,
  });

  final int floors;
  final double storeyM, slabM;
  final double? padWidthM, padThicknessM;
  final Color surface, border, ink, muted, faint;

  @override
  Widget build(BuildContext context) {
    final n = floors < 1 ? 1 : floors;
    final total = n * storeyM;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _Panel(
      surface: surface,
      border: border,
      title: (isArabic ? 'المناسيب' : 'Elevation'),
      subtitle: '$n ${isArabic ? 'أدوار' : 'storeys'} × '
          '${storeyM.toStringAsFixed(2)} m · '
          '${total.toStringAsFixed(2)} m ${isArabic ? 'إجمالي' : 'total'}',
      ink: ink,
      muted: muted,
      faint: faint,
      child: SizedBox(
        height: 196,
        width: double.infinity,
        child: CustomPaint(
          painter: _ElevationPainter(
            floors: n,
            storeyM: storeyM,
            slabM: slabM,
            padWidthM: padWidthM,
            padThicknessM: padThicknessM,
            line: muted,
            faint: faint,
            ink: ink,
            accent: dark ? DeckDark.blue : DeckLight.blue,
            surfaceTone: dark ? DeckDark.surfaceAlt : DeckLight.surfaceAlt,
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
    required this.slabM,
    required this.padWidthM,
    required this.padThicknessM,
    required this.line,
    required this.faint,
    required this.ink,
    required this.accent,
    required this.surfaceTone,
  });

  final int floors;
  final double storeyM, slabM;
  final double? padWidthM, padThicknessM;
  final Color line, faint, ink, accent, surfaceTone;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = size.height - 26;
    final top = 18.0;
    final bodyH = ground - top;
    final storeyPx = bodyH / floors;
    // The section's scale: the frame is 12 m wide on the model, and the drawing
    // takes what the card gives it.
    final frameW = size.width * 0.40;
    final left = size.width * 0.24;
    final right = left + frameW;

    final blue = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = accent;
    final inkFill = Paint()..color = ink.withValues(alpha: 0.82);
    final groundPaint = Paint()
      ..strokeWidth = 0.9
      ..color = faint.withValues(alpha: 0.75);

    void text(
      String t,
      Offset at,
      double px,
      Color c, {
      bool centre = false,
      FontWeight fw = FontWeight.w500,
    }) {
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['NotoSansArabic'],
            fontSize: px,
            fontWeight: fw,
            color: c,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, centre ? at - Offset(tp.width / 2, tp.height / 2) : at);
    }

    // The storeys: a slab band at every floor and two columns of the frame
    // between them, each storey's height written beside it on its own line.
    final slabPx = math.max(3.0, slabM / storeyM * storeyPx);
    for (var i = 0; i < floors; i++) {
      final yBottom = ground - storeyPx * i;
      final yTop = yBottom - storeyPx;
      // The columns of the storey.
      canvas.drawLine(Offset(left + 4, yBottom), Offset(left + 4, yTop), blue);
      canvas.drawLine(Offset(right - 4, yBottom), Offset(right - 4, yTop), blue);
      // The slab at the top of the storey, drawn as the band its thickness is.
      canvas.drawRect(
        Rect.fromLTWH(left, yTop, frameW, slabPx),
        Paint()..color = accent.withValues(alpha: 0.30),
      );
      canvas.drawRect(
        Rect.fromLTWH(left, yTop, frameW, slabPx),
        blue,
      );
      // The slab's thickness, written on the band itself.
      if (slabPx >= 6) {
        text(
          '${(slabM * 1000).round()}',
          Offset(left + frameW / 2, yTop + slabPx / 2),
          5.5,
          ink.withValues(alpha: 0.85),
          centre: true,
        );
      }
      // The storey's height, written inside the storey beside the section.
      text(
        'h ${storeyM.toStringAsFixed(2)}',
        Offset(left + frameW / 2, (yTop + yBottom) / 2),
        6.5,
        accent,
        centre: true,
      );
      // The storey's own height, on a dimension line at the section's left.
      final dimX = left - 16;
      canvas.drawLine(Offset(dimX, yTop), Offset(dimX, yBottom), blue);
      canvas.drawLine(Offset(dimX - 3, yTop), Offset(dimX + 3, yTop), blue);
      canvas.drawLine(Offset(dimX - 3, yBottom), Offset(dimX + 3, yBottom), blue);
      text(
        storeyM.toStringAsFixed(2),
        Offset(dimX - 19, (yTop + yBottom) / 2 - 3),
        6.5,
        accent,
      );
    }

    // The ground the section stands on.
    canvas.drawLine(
      Offset(left - 22, ground),
      Offset(right + 30, ground),
      groundPaint,
    );

    // The footing: a filled pad under each column, at its own size, with the
    // size written under it. The model's pad, not a symbol for one.
    final padW = padWidthM == null
        ? frameW * 0.26
        : (padWidthM! / 12.0 * frameW).clamp(frameW * 0.18, frameW * 0.55);
    final padH = padThicknessM == null
        ? 9.0
        : (padThicknessM! / storeyM * storeyPx).clamp(7.0, storeyPx * 0.5);
    var sized = false;
    for (final cx in [left + 4.0, right - 4.0]) {
      final r = Rect.fromCenter(
        center: Offset(cx, ground + padH / 2),
        width: padW,
        height: padH,
      );
      canvas.drawRect(r, inkFill);
      canvas.drawRect(r, blue);
      // The pad size is written once, under the first pad: repeated under every
      // pad the figures collided at 360 px.
      if (padWidthM != null && !sized) {
        sized = true;
        text(
          '${padWidthM!.toStringAsFixed(2)} × ${padThicknessM!.toStringAsFixed(2)}',
          Offset(cx, ground + padH + 3),
          6,
          faint,
          centre: true,
        );
      }
    }

    // The level of every floor, on the drawing's right, and the floor limit at
    // the top of the building.
    for (var i = 0; i <= floors; i++) {
      final y = ground - storeyPx * i;
      text('${(i * storeyM).toStringAsFixed(2)}', Offset(right + 10, y + 1), 7, faint);
    }
    canvas.drawLine(Offset(left - 22, top), Offset(right + 30, top), blue);
    text(
      'FL ${(floors * storeyM).toStringAsFixed(2)}',
      Offset(left - 22, top - 10),
      7.5,
      accent,
      fw: FontWeight.w700,
    );
  }

  @override
  bool shouldRepaint(_ElevationPainter old) =>
      old.floors != floors ||
      old.storeyM != storeyM ||
      old.slabM != slabM ||
      old.padWidthM != padWidthM ||
      old.padThicknessM != padThicknessM;
}
