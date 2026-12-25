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
import 'materials/steel_schedule.dart';
import 'bar_schedule.dart';
import 'combined_footing_engine.dart';
import 'design/bar_schedule_table.dart';
import 'design/tokens.dart';
import 'l10n.dart';

class BarSchedulesScreen extends StatefulWidget {
  const BarSchedulesScreen({super.key});

  @override
  State<BarSchedulesScreen> createState() => _BarSchedulesScreenState();
}

/// Everything the page shows, built once.

class _BarSchedulesScreenState extends State<BarSchedulesScreen> {
  ScheduleSet? _set;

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
  Future<ScheduleSet> _build() async => _buildScheduleSet(null, null);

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
                  fontFamilyFallback: const ['NotoSansArabic'],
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
  Widget _refusal(ScheduleSet set) {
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
              fontFamilyFallback: const ['NotoSansArabic'],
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
                        fontFamilyFallback: const ['NotoSansArabic'],
                        fontSize: 12,
                        height: 1.3,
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11.5,
              height: 1.45,
              color: context.palette.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _intro(ScheduleSet set) {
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
                fontFamilyFallback: const ['NotoSansArabic'],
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
                fontFamilyFallback: const ['NotoSansArabic'],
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
          fontFamilyFallback: const ['NotoSansArabic'],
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
            fontFamilyFallback: const ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              letterSpacing: 2.0,
              fontWeight: FontWeight.w700,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            sym('${shown.length}'),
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
      for (final s in shown) ScheduleBlock(schedule: s, dense: true),
      const SizedBox(height: 8),
    ];
  }

  /// The sample elements, under the building's list and cut off from it by a
  /// line: not this building, not counted, and their total never added to the
  /// figure above.
  Widget _sampleBlock(ScheduleSet set) {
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 11,
              letterSpacing: 1.2,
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
              fontFamilyFallback: const ['NotoSansArabic'],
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
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 10,
              height: 1.45,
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

/// The page's own element list, from the engine's walk with the open project's
/// inputs. The walk itself lives in materials/steel_schedule.dart, so a screen,
/// a dashboard or a test asks the same code the same question.
ScheduleSet _buildScheduleSet(
  CombinedFootingInput? fromFile,
  String? fromCells,
) => buildScheduleSet(
  SteelScheduleInputs.fromAppState(),
  fromFile: fromFile,
  fromCells: fromCells,
);
