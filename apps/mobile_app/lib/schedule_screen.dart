// The bar schedule, on screen: what a fixer needs, from the designs the app has
// already made. The totals are the sum of the rows above them and nothing else,
// and the note says what the lengths and the total leave out, because a schedule
// that quietly omits a lap is a schedule somebody builds wrong.

import 'package:material_ui/material_ui.dart';

import 'building_model.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'beam_loads.dart';
import 'design/element_status.dart';
import 'schedule_engine.dart';
import 'app_state.dart';
import 'project_reads.dart';

/// Where the schedule stands, from its own rows: no row at all is a page that
/// could not start, one row short of its anchorage is a failing sheet, and the
/// rest is open - the note lists what the rows leave out.
ElementStatus scheduleStatus(List<ScheduleRow> rows) {
  if (rows.isEmpty) return ElementStatus.invalid;
  if (rows.any((r) => r.ldLeftMm < r.ldRequiredMm)) return ElementStatus.fail;
  return ElementStatus.review;
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, this.model});
  final BuildingModel? model;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  // The project's building, not the app's default one: a schedule page that
  // opened on `BuildingModel()` printed bars for five 5 m bays whatever the
  // project held.
  ProjectRead<BuildingModel>? _modelRead;
  BuildingModel get _model => (_modelRead ??= ProjectRead<BuildingModel>(
    () => widget.model ?? AppState.instance.model,
  ))();

  ProjectRead<BarSchedule>? _scheduleRead;
  BarSchedule get _schedule => (_scheduleRead ??= ProjectRead<BarSchedule>(
    () => scheduleForModel(_model),
  ))();

  /// Why there are no rows, when there are none: the grades, or the loads. A
  /// page that says "0 LINES" and stops reads as a page with nothing to count,
  /// when in fact it could not start.
  String? get _emptyWhy {
    final lines = _model.beamLines;
    if (lines.isEmpty) return null;
    return beamLineRefusal(_model, lines.first);
  }

  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      title: tr('Schedules'),
      subtitle: 'SCHEDULES / BARS',
      // The word is read off the rows, not written by the page: a row whose
      // available anchorage is under what the clause needs is a failing row,
      // and a sheet carrying one cannot say OPEN.
      // No row at all is the project holding no line yet, not a broken input.
      nothingOfThisKind: _schedule.rows.isEmpty,
      stateWord: scheduleStatus(_schedule.rows).label(),
      stateColor: scheduleStatus(_schedule.rows).colour(context),
      tabs: const ['SCHEDULE', 'TOTALS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0 ? _rows() : _totals(),
    );
  }

  List<Widget> _rows() => [
    SectionLabel(
      trf('{0} LINES', ['${_schedule.rows.length}']),
      trailing: tr('one row per member'),
    ),
    const SizedBox(height: 8),
    if (_schedule.rows.isEmpty && _emptyWhy != null)
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ElementStatus.invalid.colour(context)),
          color: context.palette.fill.withValues(alpha: 0.05),
        ),
        child: Text(
          trf('nothing is scheduled: {0}.', [_emptyWhy!]),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 11,
            height: lineHeight(1.45),
            color: context.palette.ink,
          ),
        ),
      ),
    for (final r in _schedule.rows) _row(r),
    const SizedBox(height: 12),
    _note(),
  ];

  Widget _row(ScheduleRow r) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: context.palette.fill.withValues(alpha: 0.03),
      border: Border.all(color: context.palette.fill.withValues(alpha: 0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 40,
              child: Text(
                r.mark,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.palette.ink,
                ),
              ),
            ),
            Expanded(
              child: Text(
                r.member,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 10.5,
                  color: context.palette.ink,
                ),
              ),
            ),
            Text(
              r.section,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: context.palette.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            _cell(tr('bottom'), r.bottomBars),
            _cell(tr('top'), r.topBars),
            _cell(tr('stirrups end / max'), r.stirrups, flex: 4),
            _cell(tr('steel kg'), r.steelKg.toStringAsFixed(0)),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            // His ladder's Ld, which is a different rule from the clause's and
            // is not the number the check below compares against: named so a
            // reader cannot take it for the requirement.
            _cell(
              tr('Ld, his ladder: bottom / top'),
              '${r.ldBottomMm.toStringAsFixed(0)} / ${r.ldTopMm.toStringAsFixed(0)}',
              flex: 5,
            ),
            _cell(
              tr('ld, cl 4-2-5-3-1'),
              r.ldCodeMm.toStringAsFixed(0),
              flex: 3,
            ),
            _cell(
              tr('needs ld + 0.30d'),
              r.ldRequiredMm.toStringAsFixed(0),
              flex: 4,
            ),
            _cell(
              tr('has alpha(Mu/Qu)+la'),
              r.ldLeftMm.toStringAsFixed(0),
              flex: 4,
            ),
          ],
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            _cell(
              tr('cl 4-2-5-3-1'),
              r.anchorage,
              flex: 10,
              tone: context.palette.muted,
            ),
          ],
        ),
      ],
    ),
  );

  Widget _cell(String label, String value, {int flex = 3, Color? tone}) =>
      Expanded(
        flex: flex,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 8,
                color: context.palette.muted,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: tone ?? context.palette.ink,
              ),
            ),
          ],
        ),
      );

  List<Widget> _totals() => [
    SectionLabel(tr('TOTALS')),
    const SizedBox(height: 8),
    _total(
      tr('Main bars'),
      '${_schedule.steelKg.toStringAsFixed(0)} kg',
      '${_schedule.steelTonnes.toStringAsFixed(3)} t',
    ),
    _total(
      tr('Stirrups'),
      tr('not in the total'),
      tr('printed with their spacing on each row'),
    ),
    if (_schedule.slabMarks.isNotEmpty)
      _total(
        tr('Slab marks'),
        '${_schedule.slabSteelKg.toStringAsFixed(0)} kg',
        trf('{0} marks on the schedule page, one line each', [
          '${_schedule.slabMarks.length}',
        ]),
      ),
    const SizedBox(height: 12),
    _note(),
  ];

  Widget _total(String label, String value, String sub) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: context.palette.fill.withValues(alpha: 0.04),
      border: Border.all(color: context.palette.fill.withValues(alpha: 0.10)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              color: context.palette.muted,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
            Text(
              sub,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 8.5,
                color: context.palette.muted,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _note() => Container(
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      color: context.palette.review.withValues(alpha: 0.10),
      border: Border.all(color: context.palette.review.withValues(alpha: 0.35)),
    ),
    child: Text(
      tr(_schedule.note),
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 9.5,
        height: lineHeight(1.4),
        color: context.palette.review,
      ),
    ),
  );
}
