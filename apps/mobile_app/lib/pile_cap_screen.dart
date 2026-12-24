import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

import 'app_route.dart';
import 'guide_steps.dart';

import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'design/pile_cap_drawing.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'app_state.dart';
import 'number_input.dart';
import 'seismic_note.dart';
import 'pile_cap_engine.dart';
import 'pile_cap_project.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/pile_cap_dxf.dart';
import 'report/export_button.dart';
import 'report/pile_cap_pdf.dart';

// ---- pile cap -------------------------------------------------------------
// The sheet's sample cap, every check the engine computes, and the word each
// check earns. The engine is rebuilt in the app and checked against the Pile
// Cap sheet's cached cells; it is not the evaluator.
class PileCapScreen extends StatefulWidget {
  const PileCapScreen({super.key});

  @override
  State<PileCapScreen> createState() => _PileCapScreenState();
}

class _PileCapScreenState extends State<PileCapScreen> {
  /// The cap the app designs. There is no file in this path: the engineer's own
  /// numbers are the input, the engine is the calculation, and the screen says
  /// which of the two it is showing.
  final PileCapProject _project = PileCapProject.shared;
  late PileCapResult _r = _project.design();
  int _tab = 0;

  PileCapInput get input => _project.input;
  PileCapResult get r => _r;

  void _redesign() => setState(() => _r = _project.design());

  void _set(PileCapInput next) {
    _project.update(next);
    _redesign();
  }

  Color get _tone {
    if (r.overLimit > 0) return context.palette.fail;
    if (r.notComputed > 0) return context.palette.review;
    return MColors.blue500;
  }

  String get _word {
    if (r.overLimit > 0) return 'FAIL';
    if (r.notComputed > 0) return 'REVIEW';
    return 'CHECKS PASS';
  }

  Color _verdictColor(CapVerdict v) => switch (v) {
    CapVerdict.withinLimit => MColors.blue500,
    CapVerdict.overLimit => context.palette.fail,
    CapVerdict.notComputed => context.palette.review,
    CapVerdict.notApplicable => const Color(0xFF6F8298),
  };

  String _verdictWord(CapVerdict v) => switch (v) {
    CapVerdict.withinLimit => 'WITHIN LIMIT',
    CapVerdict.overLimit => 'OVER LIMIT',
    CapVerdict.notComputed => 'NOT COMPUTED',
    CapVerdict.notApplicable => 'NOT APPLICABLE',
  };

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      // A value the project has not set is not a design: the strip names it
      // and the state chip reads INVALID INPUT.
      unsetInputs: coverReadinessFromAppState().unset,
      title: 'Pile cap',
      subtitle: 'OWN DESIGN',
      stateWord: _word,
      stateColor: _tone,
      actions: [
        ExportPdfButton(
          member: 'Pile cap',
          project: AppState.instance.projectName,
          build: (name, isDemo) => PileCapPdfReport(
            projectName: name,
            revision: 'A',
            date: DateTime.now(),
            design: PileCapDesign(input),
            isDemo: isDemo,
          ).build(),
        ),
        // The same cap as a DXF: plan with the piles and both mats, section
        // with the thickness and the piles under it.
        ExportDxfButton(
          member: 'Pile cap',
          project: AppState.instance.projectName,
          build: (name, isDemo) async => dxfBytes(
            PileCapDxf(
              design: PileCapDesign(input),
              name: 'PC1',
              projectName: name,
              revision: 'A',
              date: DateTime.now(),
              isDemo: isDemo,
            ).build(),
          ),
        ),
      ],
      tabs: const ['CHECKS', 'CAP', 'BARS', 'INPUTS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        // The guide is content about this sheet's own steps, not a general
        // action: named where a reader looks for content.
        GuideRow(
          title: 'Pile cap guide',
          subtitle: 'ECP 203/2025 · every step, its clause and its page',
          onTap: () => Navigator.of(context).push(
            appRoute<void>(
              (_) => GuideStepsScreen(
                title: tr('Pile cap guide'),
                subtitle: tr(
                  'ECP 203/2025 · every step, its clause and its page',
                ),
                steps: capGuideStepData(),
                gaps: footingGuideGapData(),
                moves: footingGuideMoveData(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ...switch (_tab) {
          0 => _checks(),
          1 => _cap(),
          2 => _steel(),
          _ => _inputs(),
        },
      ],
    );
  }

  List<Widget> _checks() {
    final checks = r.checks;
    return [
      SectionLabel(
        trf('{0} CHECKS', ['${checks.length}']),
        trailing: tr('demand against capacity'),
      ),
      const SizedBox(height: 8),
      for (final c in checks) _checkRow(c),
      const SizedBox(height: 12),
      Text(
        '${r.overLimit} over limit, ${r.notComputed} not computed.',
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          color: context.palette.muted,
        ),
      ),
      const SeismicNote(),
    ];
  }

  Widget _checkRow(CapCheck c) {
    final tone = _verdictColor(c.verdict);
    final demand = c.demand == null ? 'not computed' : _fmt(c.demand!);
    final capacity = c.capacity == null ? 'not computed' : _fmt(c.capacity!);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
              Expanded(
                child: Text(
                  englishOnly(c.name),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.palette.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: tone.withValues(alpha: 0.5)),
                ),
                child: Text(
                  tr(_verdictWord(c.verdict)),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: ['NotoSansArabic'],
                    fontSize: 7.5,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w700,
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            '$demand  /  $capacity  ${c.unit == '-' ? '' : c.unit}',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: ['NotoSansArabic'],
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c.verdict == CapVerdict.overLimit
                  ? context.palette.fail
                  : context.palette.ink,
            ),
          ),
          if (c.note != null && c.note!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              englishOnly(c.note!),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 8.5,
                height: 1.35,
                color: context.palette.mutedDeep,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _cap() {
    return [
      const SectionLabel('PLAN', trailing: 'the cap the engineer entered'),
      const SizedBox(height: 10),
      Container(
        height: 250,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: PileCapPlanDrawing(input: input),
      ),
      const SizedBox(height: 16),
      const SectionLabel('PILE LOADS', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Maximum pile load  Qmax',
        value: r.pileLoadMaxKn.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: 'Minimum pile load  Qmin',
        value: r.pileLoadMinKn.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: 'Sum of pile loads',
        value: r.sumQ.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: 'Allowable per pile',
        value: input.qAll.toStringAsFixed(1),
        unit: 'kN',
      ),
      const SizedBox(height: 16),
      const SectionLabel('SIZE', trailing: 'OWN INPUTS'),
      const SizedBox(height: 6),
      SheetFixed(
        label: 'Plan',
        value: '${sizePair(_fmt(input.b), _fmt(input.l))} mm',
      ),
      SheetFixed(label: 'Thickness', value: '${_fmt(input.t)} mm'),
      SheetFixed(
        label: 'Piles',
        value: '${input.pileCount} × phi ${_fmt(input.pileDia)}',
      ),
      SheetFixed(
        label: 'Column',
        value: '${sizePair(_fmt(input.colB), _fmt(input.colH))} mm',
      ),
    ];
  }

  List<Widget> _steel() {
    return [
      const SectionLabel('PUNCHING AND SHEAR', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Punching depth required  d',
        value: r.dPunch.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Punching perimeter  bo, column',
        value: r.boColumn.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Punching stress, column',
        value: r.qUpColumn.toStringAsFixed(2),
        unit: 'N/mm²',
      ),
      SheetValue(
        label: 'Punching capacity, column',
        value: r.qCupColumn.toStringAsFixed(2),
        unit: 'N/mm²',
      ),
      SheetValue(
        label: 'Punching stress, pile',
        value: r.qUpPile.toStringAsFixed(2),
        unit: 'N/mm²',
      ),
      SheetValue(
        label: 'Punching capacity, pile',
        value: r.qCupPile.toStringAsFixed(2),
        unit: 'N/mm²',
      ),
      const SizedBox(height: 16),
      const SectionLabel('FLEXURAL STEEL', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Moment  Mx',
        value: r.mX.toStringAsFixed(0),
        unit: 'kN·m',
      ),
      SheetValue(
        label: 'Moment  My',
        value: r.mY.toStringAsFixed(0),
        unit: 'kN·m',
      ),
      // The engine sizes the steel for the whole cap, then checks the minimum
      // and the provided steel per metre. Both are shown with their own unit and
      // the total is also given per metre, so the comparison is like for like.
      SheetValue(
        label: 'Steel required, flexure',
        value: r.asFlexure.toStringAsFixed(0),
        unit: 'mm² total',
        note:
            '${(r.asFlexure / (input.l / 1000)).toStringAsFixed(0)} mm²/m over the ${_fmt(input.l)} mm width',
      ),
      SheetValue(
        label: 'Steel required, crack control',
        value: r.asCrack.toStringAsFixed(0),
        unit: 'mm² total',
        note:
            '${(r.asCrack / (input.l / 1000)).toStringAsFixed(0)} mm²/m over the ${_fmt(input.l)} mm width',
      ),
      SheetValue(
        label: 'Steel minimum',
        value: r.asMin.toStringAsFixed(0),
        unit: 'mm²/m',
      ),
      SheetValue(
        label: 'Steel provided',
        value: r.asProvidedPerM.toStringAsFixed(0),
        unit: 'mm²/m',
      ),
      SheetValue(
        label: 'Bars',
        value: '${r.barCount} phi ${_fmt(input.barDia)}',
      ),
      SheetValue(
        label: 'Spacing',
        value: r.barSpacing.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Clear spacing',
        value: r.clearSpacing.toStringAsFixed(0),
        unit: 'mm',
      ),
      const SizedBox(height: 16),
      const SectionLabel('CRACK WIDTH', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Crack width  wk',
        value: r.wk.toStringAsFixed(3),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Limit  wmax',
        value: r.wMax.toStringAsFixed(3),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Steel stress  fs',
        value: r.fs.toStringAsFixed(1),
        unit: 'N/mm²',
      ),
      SheetValue(
        label: 'Crack width  wk',
        value: r.wk.toStringAsFixed(3),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Limit  wmax',
        value: r.wMax.toStringAsFixed(3),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Steel stress  fs',
        value: r.fs.toStringAsFixed(1),
        unit: 'N/mm²',
      ),
      const SizedBox(height: 18),
      // The same six columns the slab, the beam, the column and the footing
      // print; the top mesh has no count and says so.
      ScheduleBlock(schedule: pileCapElementSchedule(input, r)),
    ];
  }

  /// The cap's numbers, grouped the way the sheet groups them: the plan, the
  /// column, the load, the piles, the steel. Every field is the engineer's and
  /// every edit redesigns on the spot.
  List<Widget> _inputs() {
    final i = input;
    return [
      SectionLabel(tr('THE FOUNDATION'), trailing: tr('YOURS TO SET')),
      const SizedBox(height: 6),
      GestureDetector(
        onTap: () => setState(() {
          AppState.instance.setFoundationOnPiles(
            !AppState.instance.foundationOnPiles,
          );
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: AppState.instance.foundationOnPiles
                ? MColors.blue500.withValues(alpha: 0.16)
                : context.palette.fill.withValues(alpha: 0.05),
            border: Border.all(
              color: AppState.instance.foundationOnPiles
                  ? MColors.blue500
                  : context.palette.hairline,
            ),
          ),
          child: Row(
            children: [
              Icon(
                AppState.instance.foundationOnPiles
                    ? Icons.check_box_outlined
                    : Icons.check_box_outline_blank,
                size: 16,
                color: AppState.instance.foundationOnPiles
                    ? MColors.blue500
                    : context.palette.muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('The footings in this project stand on these piles'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['NotoSansArabic'],
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: AppState.instance.foundationOnPiles
                        ? MColors.blue500
                        : context.palette.inkSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 4),
      Text(
        tr(
          'On, the load chain carries every footing through this many piles at '
          'this capacity and shows each pile\'s share. Off, the footings bear on '
          'the soil directly.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 9,
          height: 1.4,
          color: context.palette.muted,
        ),
      ),
      const SizedBox(height: 12),
      SectionLabel(tr('THE CAP'), trailing: tr('the design follows these')),
      const SizedBox(height: 8),
      _inputCard(tr('PLAN'), [
        _numField(
          tr('length B mm'),
          i.lengthMm,
          (v) => _set(i.copyWith(lengthMm: v)),
        ),
        _numField(
          tr('width L mm'),
          i.widthMm,
          (v) => _set(i.copyWith(widthMm: v)),
        ),
        _numField(
          tr('thickness t mm'),
          i.thicknessMm,
          (v) => _set(i.copyWith(thicknessMm: v)),
        ),
        _numField(
          tr('cover mm'),
          i.coverMm,
          (v) => _set(i.copyWith(coverMm: v)),
        ),
      ]),
      _inputCard(tr('CONCRETE AND STEEL'), [
        _numField(tr('fcu N/mm²'), i.fcu, (v) => _set(i.copyWith(fcu: v))),
        _numField(tr('fy N/mm²'), i.fy, (v) => _set(i.copyWith(fy: v))),
        _numField(
          tr('bottom bar mm'),
          i.bottomBarMm,
          (v) => _set(i.copyWith(bottomBarMm: v)),
        ),
        // Empty until the engineer names a bar: the engine chooses one from
        // the area 6-7-2-2-6 requires, and the field shows what it chose.
        _numField(
          tr('top bar mm'),
          i.topBarMm ?? PileCapDesign(i).topBarMmChosen,
          (v) => _set(i.copyWith(topBarMm: v)),
        ),
      ]),
      _inputCard(tr('COLUMN'), [
        _numField(
          tr('column b mm'),
          i.columnXMm,
          (v) => _set(i.copyWith(columnXMm: v)),
        ),
        _numField(
          tr('column h mm'),
          i.columnYMm,
          (v) => _set(i.copyWith(columnYMm: v)),
        ),
        _numField(
          tr('centre x mm'),
          i.columnCentreXMm,
          (v) => _set(i.copyWith(columnCentreXMm: v)),
        ),
        _numField(
          tr('centre y mm'),
          i.columnCentreYMm,
          (v) => _set(i.copyWith(columnCentreYMm: v)),
        ),
      ]),
      _positionRow(i.columnType),
      _inputCard(tr('LOAD'), [
        _numField(tr('Pu kN'), i.puKn, (v) => _set(i.copyWith(puKn: v))),
        _numField(tr('Mx kNm'), i.mxKnm, (v) => _set(i.copyWith(mxKnm: v))),
        _numField(tr('My kNm'), i.myKnm, (v) => _set(i.copyWith(myKnm: v))),
        // The service load, beside the ultimate one. The allowable pile
        // capacity is a service value: without these the cap cannot compare
        // against it, and it says so instead of converting P_u.
        _numField(tr('Ps kN'), i.psKn ?? 0, (v) => _set(i.copyWith(psKn: v))),
        _numField(
          tr('Msx kNm'),
          i.msXKnm ?? 0,
          (v) => _set(i.copyWith(msXKnm: v)),
        ),
        _numField(
          tr('Msy kNm'),
          i.msYKnm ?? 0,
          (v) => _set(i.copyWith(msYKnm: v)),
        ),
      ]),
      _inputCard(tr('PILES'), [
        _numField(
          tr('pile φ mm'),
          i.pileDiameterMm,
          (v) => _set(i.copyWith(pileDiameterMm: v)),
        ),
        _numField(
          tr('capacity kN'),
          i.pileCapacityKn,
          (v) => _set(i.copyWith(pileCapacityKn: v)),
        ),
        _numField(
          tr('count'),
          i.pileCount.toDouble(),
          (v) => _set(i.copyWith(pileCount: v.round())),
        ),
      ]),
      const SizedBox(height: 10),
      Text(
        tr(
          'The cap is designed here, from these numbers. No workbook is opened: '
          'the engine is the calculation and this table is the input.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.45,
          color: context.palette.muted,
        ),
      ),
    ];
  }

  /// The column's position, which sets alpha in 4-46-a. It is three choices,
  /// not a number, so it gets its own row rather than a field.
  Widget _positionRow(int current) {
    const options = [(1, 'interior'), (2, 'edge'), (3, 'corner')];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.fill.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Text(
            tr('COLUMN POSITION'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 9.5,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(width: 12),
          for (final (value, word) in options)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: GestureDetector(
                onTap: () => _set(input.copyWith(columnType: value)),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: value == current
                        ? MColors.blue500.withValues(alpha: 0.16)
                        : Colors.transparent,
                    border: Border.all(
                      color: value == current
                          ? MColors.blue500
                          : context.palette.fill.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(
                    tr(word),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['NotoSansArabic'],
                      fontSize: 10,
                      color: value == current
                          ? MColors.blue500
                          : context.palette.inkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _inputCard(String title, List<Widget> fields) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: context.palette.fill.withValues(alpha: 0.03),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: context.palette.fill.withValues(alpha: 0.08)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 9.5,
            letterSpacing: 0.8,
            fontWeight: FontWeight.w700,
            color: context.palette.muted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 10, runSpacing: 8, children: fields),
      ],
    ),
  );

  /// A number the engineer types. Arabic-Indic digits are the normal input on
  /// his keyboard, so every field parses through parseNumber.
  Widget _numField(String label, double value, ValueChanged<double> onValue) {
    final text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
    return SizedBox(
      width: 92,
      child: TextFormField(
        initialValue: text,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 12,
          color: context.palette.ink,
        ),
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          labelStyle: TextStyle(fontSize: 9, color: context.palette.muted),
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
        ),
        onFieldSubmitted: (raw) {
          final v = parseNumber(raw);
          if (v != null) onValue(v);
        },
      ),
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}
