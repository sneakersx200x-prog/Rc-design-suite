// The set: one bar schedule for every element the app designs, on one page, in
// one table. Slabs, beams, columns, footings and the pile cap each hand their
// own engine's numbers to the same six columns, so a man reading the set does
// not have to learn five layouts.
//
// What the app cannot count is on the page too, in words: the combined footing
// has no engine of ours, the cap's top mesh is sized by area without a bar
// call, and the walls and stairs have no design yet. A missing schedule that is
// simply absent reads as an oversight; one that says why reads as the truth.
import 'package:material_ui/material_ui.dart';

import 'bar_schedule.dart';
import 'app_state.dart';
import 'bar_schedules.dart';
import 'combined_footing_cells.dart';
import 'beam_loads.dart';
import 'building_model.dart';
import 'column_convergence.dart';
import 'combined_footing_engine.dart';
import 'design/bar_schedule_table.dart';
import 'design/tokens.dart';
import 'footings_project.dart';
import 'pile_cap_project.dart';
import 'l10n.dart';
import 'loads_engine.dart';
import 'slab_engine.dart';
import 'slab_two_way.dart';
import 'wall_engine.dart';
import 'walls_screen.dart';
import 'walls_store.dart';

class BarSchedulesScreen extends StatefulWidget {
  const BarSchedulesScreen({super.key});

  @override
  State<BarSchedulesScreen> createState() => _BarSchedulesScreenState();
}

/// Everything the page shows, built once.
class _ScheduleSet {
  const _ScheduleSet({
    required this.slabs,
    required this.beams,
    required this.columns,
    required this.footings,
    required this.caps,
    required this.walls,
    required this.combined,
    required this.others,
  });

  final List<ElementSchedule> slabs;
  final List<ElementSchedule> beams;
  final List<ElementSchedule> columns;
  final List<ElementSchedule> footings;
  final List<ElementSchedule> caps;
  final List<ElementSchedule> walls;
  final List<ElementSchedule> combined;
  final List<ElementSchedule> others;

  List<ElementSchedule> get all => [
    ...slabs,
    ...beams,
    ...columns,
    ...footings,
    ...caps,
    ...walls,
    ...combined,
    ...others,
  ];

  double get totalKg => all.fold(0.0, (a, s) => a + s.totalKg);
  int get uncountedRows =>
      all.fold(0, (a, s) => a + s.rows.where((r) => !r.counted).length);
  int get countedRows => all.fold(0, (a, s) => a + s.countedRows);

  /// Elements whose own design comes from a sample or a default input.
  int elementsWithGap(GapKind g) => all.where((s) => s.gap == g).length;

  /// Rows that say, in their own kind, why they carry no number.
  int rowsWithGap(GapKind g) =>
      all.fold(0, (a, s) => a + s.rows.where((r) => r.gap == g).length);
}

class _BarSchedulesScreenState extends State<BarSchedulesScreen> {
  _ScheduleSet? _set;

  @override
  void initState() {
    super.initState();
    // The column design solves the frame until it settles, so it is not built
    // inside a build method: the page paints its heading first and the set
    // arrives when it is ready.
    Future(() => _build()).then((s) {
      if (mounted) setState(() => _set = s);
    });
  }

  /// The set, built after the one read that has to wait: the combined footing's
  /// own cells, when his file is open. No file open means no read at all and the
  /// element stays SAMPLE INPUT, so a closed file can never leave an old number
  /// standing.
  Future<_ScheduleSet> _build() async {
    CombinedFootingInput? fromFile;
    String? fromCells;
    try {
      fromFile = await combinedFootingInputFromFile();
      if (fromFile != null) {
        fromCells = combinedFootingCells.keys
            .where((c) => c != 'C32')
            .join(', ');
      }
    } catch (_) {
      fromFile = null;
      fromCells = null;
    }
    return _buildScheduleSet(fromFile, fromCells);
  }

  @override
  Widget build(BuildContext context) {
    final set = _set;
    return Scaffold(
      backgroundColor: context.palette.ground,
      appBar: AppBar(
        backgroundColor: context.palette.ground,
        elevation: 0,
        toolbarHeight: 60,
        foregroundColor: context.palette.ink,
        title: Text(
          tr('Bar schedules'),
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: ['NotoSansArabic'],
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: set == null
          ? Center(
              child: Text(
                tr('Counting the bars of every element...'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 12,
                  color: context.palette.muted,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 28),
              children: [
                _intro(set),
                const SizedBox(height: 14),
                ..._section(tr('Slabs'), set.slabs),
                ..._section(tr('Beams'), set.beams),
                ..._section(tr('Columns'), set.columns),
                ..._section(tr('Footings'), set.footings),
                ..._section(tr('Pile cap'), set.caps),
                ..._section(tr('Walls'), set.walls),
                ..._section(tr('Combined footings'), set.combined),
                ..._section(tr('Not counted'), set.others),
                const SizedBox(height: 8),
                _closingNote(),
              ],
            ),
    );
  }

  Widget _intro(_ScheduleSet set) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Every element the app designs has its own schedule here, in the same six columns: '
              'mark, bar, shape, cut length, number, weight. Every count comes from that element\'s '
              'own engine, and every length from the rule printed under its table.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              height: 1.45,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            // The chips are RTL inside; the strip itself has to start on the
            // right for an Arabic reader, or the headline number arrives last.
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            spacing: 18,
            runSpacing: 6,
            children: [
              _stat(tr('Elements'), '${set.all.length}'),
              _stat(tr('Bars counted'), '${set.countedRows}'),
              _stat(tr('Not counted'), '${set.uncountedRows}'),
              _stat(
                tr('Not built yet'),
                '${set.elementsWithGap(GapKind.notBuiltYet)}',
              ),
              _stat(
                tr('Not in either'),
                '${set.elementsWithGap(GapKind.notInEither)}',
              ),
              _stat(tr('No bar call'), '${set.rowsWithGap(GapKind.noBarCall)}'),
              _stat(
                tr('Sample input'),
                '${set.elementsWithGap(GapKind.sampleInput)}',
              ),
              _stat(
                tr('Steel in these rows'),
                '${set.totalKg.toStringAsFixed(1)} kg',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        '$label ',
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 10,
          color: context.palette.muted,
        ),
      ),
      Text(
        sym(value),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: context.palette.ink,
        ),
      ),
    ],
  );

  List<Widget> _section(String title, List<ElementSchedule> schedules) {
    if (schedules.isEmpty) return const [];
    return [
      Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              letterSpacing: 2.0,
              fontWeight: FontWeight.w700,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            sym('${schedules.length}'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(height: 0.5, color: context.palette.hairline),
          ),
        ],
      ),
      const SizedBox(height: 8),
      for (final s in schedules) ScheduleBlock(schedule: s, dense: true),
      const SizedBox(height: 8),
    ];
  }

  /// Built from [GapKind] itself, so the legend cannot describe a label the rows
  /// have stopped printing.
  Widget _closingNote() => Text(
    '${tr('A row that prints no number says which of these it is, in the label it carries:')} '
    '${GapKind.values.map((g) => '${tr(g.label)} - ${tr(g.description)}').join('; ')}. '
    '${tr('None of these lengths carries an anchorage or a lap the app has not transcribed, and no count is typed in anywhere: each one comes from the element\'s own engine.')}',
    style: TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['NotoSansArabic'],
      fontSize: 10,
      height: 1.45,
      color: context.palette.muted,
    ),
  );
}

/// The page's own element list, built by the same code the page uses. A test
/// walks it to prove every sentence it can print has an Arabic key.
@visibleForTesting
List<ElementSchedule> scheduleElementsForTest() =>
    _buildScheduleSet(null, null).all;

_ScheduleSet _buildScheduleSet(
  CombinedFootingInput? fromFile,
  String? fromCells, {
  BuildingModel? modelOverride,
  LoadsResult? loadsOverride,
}) {
  // The project's own building and the project's own loads. This page used to
  // design a default 15 x 12, five-storey, 3.1 m building with the workbook's
  // reference loads, so the bill it printed was for a building nobody in the
  // room had entered.
  final loads =
      loadsOverride ??
      computeLoads(
        AppState.instance.project == null
            ? referenceLoadsInputs()
            : AppState.instance.loadsInputs,
      );
  final model =
      modelOverride ??
      (AppState.instance.project == null
          ? BuildingModel(designLoadKnm2: loads.ultimate)
          : AppState.instance.model);
  final thicknessMm = model.slabThicknessM * 1000;

  final slabs = <ElementSchedule>[];
  for (final p in model.panels) {
    final lx = p.x1 - p.x0;
    final ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    if (short <= 0) {
      slabs.add(
        notDesignedElementSchedule(
          'slab panel',
          p.id,
          note: trf(
            'the app has no slab panel design yet for this panel, so there is nothing to '
            'count; his workbook designs slab systems on {0}, so this is a gap in the app',
            ['البلاطات Slabs'],
          ),
        ),
      );
      continue;
    }
    if (long / short >= 2) {
      // A one-way panel: the one-way engine designs it, and its steel per metre
      // becomes a bar call through the app's own slab chooser.
      final oneWay = designOneWayPanel(
        spanM: short,
        otherSpanM: long,
        wu: loads.ultimate,
        fcu: 30,
        fy: 400,
        thickness: thicknessMm,
        cover: 20,
        barDiameter: 10,
        continuity: 1,
      );
      slabs.add(
        oneWayPanelSchedule(
          oneWay,
          shortSpan: short,
          longSpan: long,
          code: p.id,
        ),
      );
      continue;
    }
    final design = designTwoWaySolid(
      shortSpan: short,
      longSpan: long,
      wuKnm2: loads.ultimate,
      wDeadKnm2: loads.deadFloor,
      wLiveKnm2: loads.liveFloor,
      fcu: 30,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: thicknessMm,
    );
    slabs.add(slabElementSchedule(design, code: p.id));
  }

  final beams = <ElementSchedule>[];
  for (final line in model.beamLines) {
    beams.addAll(
      beamElementSchedules(model, line, designBeamLineWithLoads(model, line)),
    );
  }

  final columns = <ElementSchedule>[];
  for (final g in convergeColumns(
    model,
    overrides: AppState.instance.columnOverrides,
  ).design.groups) {
    columns.add(columnElementSchedule(g));
  }

  // The footings are the list the footings screen edits - one source, so the
  // page and the screen cannot disagree. The model seeding that list is later
  // work; until it lands the engineer's own columns are the input.
  final footings = <ElementSchedule>[];
  final footingDesign = FootingsProject.shared.design();
  for (final f in footingDesign.results) {
    footings.add(footingElementSchedule(footingDesign.config, f));
  }
  if (footingDesign.results.isEmpty) {
    footings.add(noFootingsInModelSchedule());
  }

  // The cap is the app's own too, from the same numbers the cap screen edits.
  final capProject = PileCapProject.shared;
  final caps = <ElementSchedule>[
    pileCapElementSchedule(capProject.input, capProject.design()),
  ];

  // The project's walls, and nothing when it has none: the demo rows are what
  // the walls screen opens on, and printing them here was a page of a building
  // that does not exist.
  final wallRows = projectWalls();
  final walls = <ElementSchedule>[
    if (wallRows == null)
      noWallsInProjectSchedule()
    else
      for (final w in designWalls(wallRows, demoWallConfig))
        wallElementSchedule(w),
  ];

  final combined = <ElementSchedule>[
    combinedFootingElementSchedule(
      CombinedFootingDesign(fromFile ?? const CombinedFootingInput()),
      fromCells: fromCells,
    ),
  ];

  final others = <ElementSchedule>[
    notDesignedElementSchedule(
      'hollow-block slab',
      'HB1',
      note:
          'the app has no hollow-block slab design yet, so there is nothing to count; his '
          'workbook designs it on tab 6 «البلاطات Slabs», one of the four slab systems it '
          'branches on, so this is a gap in the app, not a feature the product never had',
    ),
    notDesignedElementSchedule(
      'waffle slab',
      'WF1',
      note:
          'the app has no waffle slab design yet, so there is nothing to count; his workbook '
          'designs it on tab 6 «البلاطات Slabs», one of the four slab systems it branches '
          'on, so this is a gap in the app, not a feature the product never had',
    ),
    stairGapSchedule(),
    notDesignedElementSchedule(
      'tank',
      'TK1',
      gap: GapKind.notInEither,
      note:
          'neither product designs a tank: his workbook has no tank design sheet at all, '
          'only an isolated calculator inside tab 23 «Engineering Formula Library» whose '
          'own header says it reads from and feeds nothing (tab 26 «Chart» displays it and '
          'tab 16 «القطاعات Sections» draws it). There is nothing to schedule in either '
          'product, and no number is invented for it',
    ),
  ];

  return _ScheduleSet(
    slabs: slabs,
    beams: beams,
    columns: columns,
    footings: footings,
    caps: caps,
    walls: walls,
    combined: combined,
    others: others,
  );
}
