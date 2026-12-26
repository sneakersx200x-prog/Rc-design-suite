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

import 'design/sheet_body_scaffold.dart';
import 'app_state.dart';
import 'bar_schedule.dart';
import 'bar_schedules.dart';
import 'beam_loads.dart';
import 'building_model.dart';
import 'column_convergence.dart';
import 'column_engine.dart';
import 'combined_footing_engine.dart';
import 'combined_footing_project.dart';
import 'dxf/dxf_set_sources.dart';
import 'design/bar_schedule_table.dart';
import 'design/project_model.dart';
import 'design/tokens.dart';
import 'pile_cap_project.dart';
import 'footing_engine.dart';
import 'l10n.dart';
import 'slab_engine.dart';
import 'slab_panel_continuity.dart';
import 'slab_two_way.dart';
import 'wall_engine.dart';
import 'walls_store.dart';
import 'torsion_input.dart';

class BarSchedulesScreen extends StatefulWidget {
  const BarSchedulesScreen({super.key});

  @override
  State<BarSchedulesScreen> createState() => _BarSchedulesScreenState();
}

/// Everything the page shows, built once.
class _ScheduleSet {
  const _ScheduleSet({
    this.unset = const [],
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

  /// The project's inputs this page needs and does not have. A schedule is a
  /// sheet that reaches the site, so a page built on the engine's own 30/400 or
  /// on a cover nobody entered is refused outright rather than printed with a
  /// warning under it: the man reading it cannot tell which number was his.
  final List<String> unset;

  /// True when the page has nothing to print.
  bool get refused => unset.isNotEmpty;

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

  /// The elements the app designs from a sample or a default input. They are
  /// not this building's, so they are not in its list and not in its steel
  /// figure: they print under it, in their own block, with their own total and
  /// a heading that says they are not counted. A sample cap in the same list as
  /// the building's own footings is a quantity error waiting to be priced.
  List<ElementSchedule> get sample =>
      all.where((s) => s.gap == GapKind.sampleInput).toList();

  /// Everything the page counts as this building's: the element list without
  /// the sample elements.
  List<ElementSchedule> get building =>
      all.where((s) => s.gap != GapKind.sampleInput).toList();

  double get totalKg => building.fold(0.0, (a, s) => a + s.totalKg);

  /// The steel in the sample block, kg. Never added to [totalKg].
  double get sampleKg => sample.fold(0.0, (a, s) => a + s.totalKg);

  /// Elements with at least one counted row: the ones the figure is made of.
  int get countedElements =>
      building.where((e) => e.rows.any((r) => r.counted)).length;

  /// Elements the app designs but whose engine chose no bar for their steel,
  /// and elements that are an allowance rather than a member. They are the
  /// remainder of the building's list once the counted and the gapped are taken
  /// out, so the strip's figures always add up to [building]'s length.
  int get noBarCallElements => building
      .where((e) => e.gap == null && !e.rows.any((r) => r.counted))
      .length;

  /// The marks of the elements that carry no count yet, for the line under the
  /// figure that says what it is not.
  String get uncountedMarks => building
      .where((e) => !e.rows.any((r) => r.counted))
      .map((e) => e.code)
      .join(', ');

  int get uncountedRows =>
      building.fold(0, (a, s) => a + s.rows.where((r) => !r.counted).length);
  int get countedRows => building.fold(0, (a, s) => a + s.countedRows);

  /// Elements of this building whose own design carries this gap. The sample
  /// elements are counted on their own, in [sample], so the strip's figures
  /// describe the building and nothing else.
  int elementsWithGap(GapKind g) => building.where((s) => s.gap == g).length;

  /// Rows that say, in their own kind, why they carry no number.
  int rowsWithGap(GapKind g) =>
      building.fold(0, (a, s) => a + s.rows.where((r) => r.gap == g).length);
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

  /// The set. No workbook is read here: the app no longer carries a reader, so
  /// the combined footing's element stays SAMPLE INPUT and no column lap is
  /// taken from a sheet. The lap is the code's own and it moves with the bar.
  Future<_ScheduleSet> _build() async => _buildScheduleSet(null, null);

  @override
  Widget build(BuildContext context) {
    final set = _set;
    return SheetBodyScaffold(
      title: tr('Bar schedules'),
      subtitle: tr('SCHEDULES / BARS'),
      // The table counts bars; it grades nothing, and while it counts there is
      // no number to put a word on.
      body: set == null
          ? Center(
              child: Text(
                tr('Counting the bars of every element...'),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 12,
                  color: context.palette.muted,
                ),
              ),
            )
          : set.refused
          ? ListView(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 28),
              children: [
                _refusal(set),
                const SizedBox(height: 10),
                _closingNote(),
              ],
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
                _sampleBlock(set),
                const SizedBox(height: 8),
                _closingNote(),
              ],
            ),
    );
  }

  /// The page with nothing on it. A bar schedule is what the steel is cut
  /// from, so a page that would have been counted on a value the project never
  /// entered prints no table at all, and names what is missing, one per line,
  /// as the list of things to fill.
  Widget _refusal(_ScheduleSet set) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.fail.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.fail.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('This page is not printed yet. The project has not set:'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 8),
          for (final u in set.unset)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A drawn box, not the U+2610 glyph: the font on the sheet
                  // has no ballotte for it and it would print as a tofu square.
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(top: 3),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: context.palette.fail,
                        width: 1.2,
                      ),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      // The names come from the readers in English; the page is
                      // Arabic for the man who reads it on site.
                      tr(u),
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 12,
                        height: lineHeight(1.3),
                        color: context.palette.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Text(
            tr(
              'The bars are cut from this page, so nothing is printed until these are entered.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              height: lineHeight(1.45),
              color: context.palette.ink,
            ),
          ),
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
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              height: lineHeight(1.45),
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
              // A partition of the building's own list, not a mix of element
              // and row counts: counted + no bar call + not built yet + not in
              // either is exactly the number of elements, and a reader can add
              // the four up and land on it.
              _stat(tr('Elements'), '${set.building.length}'),
              _stat(tr('Counted'), '${set.countedElements}'),
              _stat(tr('No bar call'), '${set.noBarCallElements}'),
              _stat(
                tr('Not built yet'),
                '${set.elementsWithGap(GapKind.notBuiltYet)}',
              ),
              _stat(
                tr('Not in either'),
                '${set.elementsWithGap(GapKind.notInEither)}',
              ),
              // The sample elements are not in the list above and not in the
              // steel figure; the chip stays so the block below is findable.
              _stat(tr('Sample input'), '${set.sample.length}'),
              // Not a project total: the walls and the stair carry no weight
              // yet, so the figure says how many elements it is made of and the
              // page never prints the word TOTAL against it.
              // What has been counted, not what the building's steel is: the
              // stair, the walls and the rest are not in it yet, and the label
              // says so rather than letting the number pass for a total.
              _stat(
                tr('Counted so far'),
                '${set.totalKg.toStringAsFixed(1)} kg - '
                '${tr('elements counted')} ${set.countedElements} '
                '${tr('of')} ${set.building.length}',
              ),
              // The figure an engineer buys with: the same steel with his own
              // waste percentage on it. Named as the allowance, never folded into
              // the rows above, so the two numbers are told apart at a glance.
              _stat(
                tr('With his 8% waste'),
                '${(set.totalKg * 1.08).toStringAsFixed(1)} kg',
              ),
            ],
          ),
          // The figure above is what has been counted, and this says what it is
          // not: the elements with no count yet, by name, so nobody prices it as
          // the building's steel.
          if (set.uncountedMarks.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              sym(
                trf(
                  'This is the steel that has been counted, not the building\'s steel: {0} of {1} elements carry no count yet ({2})',
                  [
                    '${set.building.length - set.countedElements}',
                    '${set.building.length}',
                    set.uncountedMarks,
                  ],
                ),
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
          ],
          // The figure above is the building's, and this says so in words: the
          // sample elements' steel is not in it, and where it went instead.
          if (set.sample.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              sym(
                trf(
                  'total excludes {0} sample elements: their {1} kg is printed in the block under the list, not counted here',
                  ['${set.sample.length}', set.sampleKg.toStringAsFixed(1)],
                ),
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
          ],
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
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 10,
          color: context.palette.muted,
        ),
      ),
      // Flexible: 'Counted so far' carries a whole sentence as its value, and
      // at 1.5 text scale on a 360 dp phone a bare Row overflowed by 73 pixels
      // and cut the end of the sentence off the screen.
      Flexible(
        child: Text(
          sym(value),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: context.palette.ink,
          ),
        ),
      ),
    ],
  );

  List<Widget> _section(String title, List<ElementSchedule> schedules) {
    // A sample element is not one of this building's, so no family section can
    // carry it: it prints in the block at the end, under its own heading.
    final shown = schedules.where((s) => s.gap != GapKind.sampleInput).toList();
    if (shown.isEmpty) return const [];
    return [
      Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              letterSpacing: track(2.0),
              fontWeight: FontWeight.w700,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            sym('${shown.length}'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
      for (final s in shown) ScheduleBlock(schedule: s, dense: true),
      const SizedBox(height: 8),
    ];
  }

  /// The sample elements, under the building's list and cut off from it by a
  /// line: not this building, not counted, and their total never added to the
  /// figure above.
  Widget _sampleBlock(_ScheduleSet set) {
    final sample = set.sample;
    if (sample.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.palette.ink, width: 1.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('NOT IN THIS BUILDING - SAMPLE INPUT, NOT COUNTED'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              letterSpacing: track(1.2),
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            sym(
              trf('{0} sample elements, {1} kg - not in the figure above', [
                '${sample.length}',
                set.sampleKg.toStringAsFixed(1),
              ]),
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'These are the app\'s sample or default inputs, not elements of this building. His file carries their sheets and their screens read them; this schedule does not read those cells yet, so these bars are the engine\'s answer for the sample and are not priced against this building.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.45),
              color: context.palette.muted,
            ),
          ),
          const SizedBox(height: 8),
          for (final s in sample) ScheduleBlock(schedule: s, dense: true),
        ],
      ),
    );
  }

  /// Built from [GapKind] itself, so the legend cannot describe a label the rows
  /// have stopped printing.
  Widget _closingNote() => Text(
    '${tr('A row that prints no number says which of these it is, in the label it carries:')} '
    '${GapKind.values.map((g) => '${tr(g.label)} - ${tr(g.description)}').join('; ')}. '
    '${tr('None of these lengths carries an anchorage or a lap the app has not transcribed, and no count is typed in anywhere: each one comes from the element\'s own engine.')}',
    style: TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 10,
      height: lineHeight(1.45),
      color: context.palette.muted,
    ),
  );
}

/// The page's own element list, built by the same code the page uses. A test
/// walks it to prove every sentence it can print has an Arabic key.
@visibleForTesting
List<ElementSchedule> scheduleElementsForTest() =>
    _buildScheduleSet(null, null).all;

/// The set's two halves, for the test that holds them apart.
///
/// Named for what they are: a query on the project the page is showing, not a
/// fixture. A project with no cap and no combined footing set has no sample
/// half at all, so the test that reads these must give it one - the name says
/// where the emptiness would come from.
/// Every element schedule the open project carries.
///
/// The dashboard's quantities read this: one list, built by the page's own
/// code, so a quantity on the dashboard and the row on the schedule cannot
/// disagree. It is public because it is a screen's data, not a test fixture.
List<ElementSchedule> elementsFromProject() =>
    _buildScheduleSet(null, null).building;

/// The same list, kept for the tests that hold the two halves apart.
@visibleForTesting
List<ElementSchedule> buildingElementsFromProject() => elementsFromProject();

@visibleForTesting
List<ElementSchedule> sampleElementsFromProject() =>
    _buildScheduleSet(null, null).sample;

@visibleForTesting
double setTotalKgForTest() => _buildScheduleSet(null, null).totalKg;

@visibleForTesting
double setSampleKgForTest() => _buildScheduleSet(null, null).sampleKg;

/// The concrete and steel grades the project holds, and nothing else.
///
/// This page cuts steel. A grade typed in the schedule's own code is a grade for
/// another building, so an element whose materials the project does not carry is
/// not printed at all: the row says which input is missing instead of a number
/// built on a default.
class ScheduleMaterials {
  const ScheduleMaterials({this.fcu, this.fy});

  final double? fcu, fy;

  bool get complete => fcu != null && fy != null;

  /// What is missing, in words, for the page that has to say why it is blank.
  String get missing => [
    if (fcu == null) tr('the concrete grade (fcu)'),
    if (fy == null) 'the steel grade (fy)',
  ].join(' and ');
}

ScheduleMaterials projectMaterialsForSchedule() {
  final project = AppState.instance.project;
  double? v(String module, String key) {
    final m = project?.modules[module]?[key];
    return m is num ? m.toDouble() : null;
  }

  // One key for one grade. The 'model' fallback used to sit first, which meant
  // a grade the aggregate screen had written there was what this page cut steel
  // on while every other screen read 'slab' and reported the grade as not
  // entered. Module 'slab' is the project's grade; nothing writes 'model' now.
  return ScheduleMaterials(fcu: v('slab', 'fcu'), fy: v('slab', 'fy'));
}

/// One element per family, none of them counted: the project has no materials,
/// so there is no steel to print. The page still names every family, so a reader
/// sees what is missing rather than a blank screen.
/// The schedule when the project has no design load: every element uncounted,
/// and the row names the load that is missing.
_ScheduleSet _noLoadsSet(List<String> missing) {
  ElementSchedule none(String code, String kind) => ElementSchedule(
    code: code,
    kind: kind,
    gap: GapKind.noLoads,
    basis: tr('per element'),
    rows: [
      BarScheduleRow.uncounted(
        mark: '$code-1',
        role: 'all bars',
        gap: GapKind.noLoads,
        cannotCount: trf(
          'this project has no design load: {0} is not entered. The loads screen takes it, and this row fills itself from the load that results',
          [missing.isEmpty ? tr('a load') : missing.join(', ')],
        ),
      ),
    ],
  );
  return _ScheduleSet(
    slabs: [none('S', 'Slab')],
    beams: [none('B', 'Beam')],
    columns: [none('C', 'Column')],
    footings: [none('F', 'Footing')],
    caps: [none('PC', 'Pile cap')],
    walls: [none('W', 'Wall')],
    combined: [none('CF', 'Combined footing')],
    others: const [],
  );
}

_ScheduleSet _noMaterialsSet(ScheduleMaterials m) {
  ElementSchedule none(String code, String kind) => ElementSchedule(
    code: code,
    kind: kind,
    gap: GapKind.noMaterials,
    basis: tr('per element'),
    rows: [
      BarScheduleRow.uncounted(
        mark: '$code-1',
        role: 'all bars',
        gap: GapKind.noMaterials,
        cannotCount: trf(
          'the project is missing {0}, so no bar of this element can be designed from it and none is printed. Set the grade in the project, and this schedule fills itself from that one value',
          [sym(m.missing)],
        ),
      ),
    ],
  );

  return _ScheduleSet(
    slabs: [none('S', 'Slab')],
    beams: [none('X', 'Beam')],
    columns: [none('C', 'Column')],
    footings: [none('F', 'Footing')],
    caps: [none('PC', 'Pile cap')],
    walls: [none('W', 'Wall')],
    combined: [none('CF', 'Combined footing')],
    others: const [],
  );
}

_ScheduleSet _buildScheduleSet(
  CombinedFootingInput? fromFile,
  String? fromCells,
) {
  // The project's own materials, before anything is designed: with no grade
  // there is no design, and this page does not print a number it cannot stand
  // behind.
  final materials = projectMaterialsForSchedule();
  if (!materials.complete) return _noMaterialsSet(materials);
  final fcu = materials.fcu!;
  final fy = materials.fy!;

  // The project's loads, not his workbook's constants: a schedule designed on
  // the reference values is a schedule for the sheet's building, not this one.
  final loads = AppState.instance.loadsResult;
  if (loads == null) {
    return _noLoadsSet(AppState.instance.loadsInputs.missing);
  }
  // The project's building, not the default one: every other screen designs the
  // model the project holds, and a schedule that counted the default three-bay
  // building for a two-panel project was counting someone else's steel.
  final model = projectModelForScreen();
  final thicknessMm = model.slabThicknessM * 1000;
  // What the project has set, and what it has not. The slabs below were
  // designed on a literal 30/400 and a 20 mm cover whatever the project held.
  final covers = coverReadinessFromAppState();
  // The grades are checked above and the page is blank without them, so what is
  // left to report is the cover, which the slabs read too.
  final unset = <String>[...covers.unset];

  final slabs = <ElementSchedule>[];
  for (final p in model.panels) {
    final lx = p.x1 - p.x0;
    final ly = p.y1 - p.y0;
    final long = lx > ly ? lx : ly;
    final short = lx > ly ? ly : lx;
    // The continuity the panels beside this one give it, from the same function
    // the slab screen designs on: the literals 1 and 1 counted a panel on the
    // edge of the building as a panel in the middle of the floor.
    final c = panelContinuity(p, model.panels);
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
        fcu: fcu,
        fy: fy,
        thickness: thicknessMm,
        cover: covers.covers.slabMm,
        barDiameter: 10,
        continuity: c.shortSide,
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
      fcu: fcu,
      fy: fy,
      coverMm: covers.covers.slabMm,
      barMm: 10,
      shortContinuity: c.shortSide,
      longContinuity: c.longSide,
      thicknessOverrideMm: thicknessMm,
    );
    // A panel the engine will not design has no schedule row: a row of numbers
    // for a panel with no thickness or no effective depth is worse than no row.
    if (design == null) continue;
    slabs.add(
      slabElementSchedule(
        design,
        code: p.id,
        coverMm: covers.covers.slabMm,
        nominalMaxAggMm: projectAggregateMm(),
      ),
    );
  }

  final beams = <ElementSchedule>[];
  for (final line in model.beamLines) {
    // The torque the line carries, from the project: without it the schedule
    // prints a beam with no torsion steel and looks complete.
    final tIn = readBeamTorsion(AppState.instance.project, line.name);
    final lineDesign = designBeamLineWithLoads(
      model,
      line,
      fcu: fcu,
      fy: fy,
      torsionKnm: tIn?.tKNm ?? 0,
      torsionType: tIn?.type,
    );
    // No design load: the line is left out, and the page's own guard has
    // already printed the reason in place of a schedule.
    if (lineDesign == null) continue;
    beams.addAll(
      beamElementSchedules(
        model,
        line,
        lineDesign,
        torsion: torsionForLine(lineDesign: lineDesign, line: line, input: tIn),
        nominalMaxAggMm: projectAggregateMm(),
      ),
    );
  }

  final columns = <ElementSchedule>[];
  for (final g in convergeColumns(
    model,
    // The schedule prints the project's cover on each column; the design behind
    // it has to be the one designed at that cover, or the page certifies a
    // column that was sized on the engine's 25 mm.
    config: ColumnsConfig(
      fcu: fcu,
      fy: fy,
      coverMm: covers.covers.columnMm,
      fireHours: AppState.instance.projectFireHours,
    ),
  ).design.groups) {
    columns.add(
      columnElementSchedule(
        g,
        fcu: materialsFromAppState().fcu,
        fy: materialsFromAppState().fy,
        coverMm: covers.covers.columnMm,
        nominalMaxAggMm: projectAggregateMm(),
      ),
    );
  }

  // The footings are the model's own: one per active column location, from
  // that column's ground group. No file, no sample set.
  final footings = <ElementSchedule>[];
  // The project's own soil, not a literal. This line carried `qAllow: 250` and
  // built a config around it, which is how the schedule got past the engine's
  // own refusal: the engine has no default bearing pressure, but a caller that
  // constructs one hands it 250 kPa, and base area is service load / q, so on a
  // 150 kPa soil report this schedule's pads came out 40 % small in area, with
  // the depth and the steel of the smaller pad. The value is the one entered on
  // the footings screen from the soil report, or there is no pad at all.
  final footingDesign = footingsForModel(
    covers: coverInputsFromAppState(),
    model,
    config: footingsConfigFromAppState(),
    lateralCases: AppState.instance.lateralCasesForFrame,
  );
  if (footingDesign.refusal != null) {
    footings.add(
      footingsRefusedSchedule(
        footingDesign.config,
        reason: footingDesign.refusal,
      ),
    );
  } else if (footingDesign.results.isEmpty) {
    footings.add(noFootingsInModelSchedule());
  } else {
    for (final f in footingDesign.results) {
      footings.add(
        footingElementSchedule(
          footingDesign.config,
          f,
          nominalMaxAggMm: projectAggregateMm(),
        ),
      );
    }
  }

  // The cap only when the engineer has set one: the starter numbers are a
  // starting point, not a project's cap, and printing them beside his real
  // columns is a plausible number that belongs to nothing. The set asks the
  // same question (dxf_set_sources.dart).
  // A cap the project has set but not given the grades for is refused, not
  // counted: its bars come from a capacity that does not exist yet.
  final capDesign = PileCapProject.shared.design();
  final caps = <ElementSchedule>[
    if (pileCapIsSet() && capDesign != null)
      pileCapElementSchedule(PileCapProject.shared.input, capDesign)
    else if (pileCapIsSet())
      noPileCapGradesSchedule(PileCapProject.shared.input)
    else
      noPileCapInProjectSchedule(),
  ];

  // His walls, or a row that says he has none: the four demo walls are what the
  // walls screen opens on, and printing them as this project's walls is the
  // defect the page was fixed for.
  final wallInputs = projectWalls();
  final walls = <ElementSchedule>[
    if (wallInputs == null)
      noWallsInProjectSchedule()
    else
      for (final w in designWalls(wallInputs, wallConfigFromAppState()))
        wallElementSchedule(w),
  ];

  // A combined footing the project has set but given no soil report or grades
  // for is refused, not counted: it is a drawn element, and its size comes from
  // a pressure nobody entered.
  final combinedDesign = CombinedFootingProject.shared.design();
  final combined = <ElementSchedule>[
    if (combinedFootingIsSet() && combinedDesign != null)
      combinedFootingElementSchedule(combinedDesign)
    else if (combinedFootingIsSet())
      noCombinedFootingValuesSchedule(CombinedFootingProject.shared.input)
    else
      noCombinedFootingInProjectSchedule(),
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
    // The same two grades the beams and columns above were designed on: one
    // set, one concrete. It used to take the engine's 30/400 defaults here
    // while the beams took the project's, and its note said so.
    stairScheduleForBuilding(
      floorHeightMm: model.storeyHeightM * 1000,
      fcu: fcu,
      fy: fy,
    ),
    notDesignedElementSchedule(
      'bar cut-off check',
      'CUT1',
      note:
          'nothing in the app or in his sheet checks the section where a bar stops: clause '
          '4-2-5-3 item ب, Eq[4-68], printed 4-54, requires q_u <= (2/3)(q_cu cracked + q_su) at '
          'that section, stirrups there of at least A_st = 0.40 b s / f_y, and extra '
          'stirrups at d/(8 beta) over three-quarters of the depth beyond the stop. None of '
          'it is computed, so no cut-off in this set is verified against it',
    ),
    notDesignedElementSchedule(
      'lap in axial tension',
      'AXT1',
      note:
          '4-2-5-4-1, item ه, printed 4-58, forbids lap splices entirely in a member under axial '
          'tension: those bars must be welded or mechanically coupled, staggered at least '
          '750 mm apart. It is a prohibition, not a length, so no lap in this set can '
          'satisfy it by being longer',
    ),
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

  // Elements that are the same element repeated get one schedule, not one each.
  List<ElementSchedule> mergeRepeats(List<ElementSchedule> list) {
    final out = <ElementSchedule>[];
    final used = <int>{};
    for (var i = 0; i < list.length; i++) {
      if (used.contains(i)) continue;
      final group = <ElementSchedule>[list[i]];
      for (var j = i + 1; j < list.length; j++) {
        if (used.contains(j)) continue;
        if (sameSchedule(list[i], list[j])) {
          group.add(list[j]);
          used.add(j);
        }
      }
      out.add(mergeIdentical(group));
    }
    return out;
  }

  // Every family, not just the slabs: the same rule, applied where it holds.
  final mergedSlabs = mergeRepeats(slabs);
  final mergedBeams = mergeRepeats(beams);
  final mergedColumns = mergeRepeats(columns);
  final mergedFootings = mergeRepeats(footings);
  final mergedWalls = mergeRepeats(walls);
  final mergedCaps = mergeRepeats(caps);
  final mergedCombined = mergeRepeats(combined);

  // His waste allowance, as its own element, from the steel these rows carry.
  final steelKg = [
    ...mergedSlabs,
    ...mergedBeams,
    ...mergedColumns,
    ...mergedFootings,
    ...mergedCaps,
    ...mergedWalls,
    ...mergedCombined,
  ].fold<double>(0, (a, e) => a + e.totalKg);
  final waste = <ElementSchedule>[wasteAllowanceSchedule(steelKg)];

  return _ScheduleSet(
    unset: unset,
    slabs: mergedSlabs,
    beams: mergedBeams,
    columns: mergedColumns,
    footings: mergedFootings,
    caps: mergedCaps,
    walls: mergedWalls,
    combined: mergedCombined,
    others: [...others, ...waste],
  );
}
