import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

import 'app_route.dart';
import 'guide_steps.dart';

import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'design/pile_cap_drawing.dart';
import 'design/sheet_scaffold.dart';
import 'design/sheet_stored_values.dart';
import 'design/tokens.dart';
import 'app_state.dart';
import 'pile_cap_engine.dart';
import 'pile_cap_workbook.dart';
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
  PileCapInput? _input;
  PileCapResult? _r;
  String? _note;
  int _tab = 0;

  /// The cap is the open workbook's, not a sample. Until the file is read there
  /// is nothing to design, and when there is no file the screen says so rather
  /// than printing a sample cap's numbers with his tab open.
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fromFile = await pileCapFromWorkbook();
    if (!mounted) return;
    setState(() {
      if (fromFile == null) {
        _note = 'مفيش ملف مفتوح. افتح شيت المشروع، وبعدها الهامة تتحسب منه.';
        return;
      }
      final i = fromFile.input;
      if (i == null) {
        _note = 'خلايا ناقصة في صفحة الهامة: ${fromFile.missing.join('، ')}';
        return;
      }
      _input = i;
      _r = designPileCap(i);
    });
  }

  PileCapInput get input => _input!;
  PileCapResult get r => _r!;

  Color get _tone {
    if (r.overLimit > 0) return Sheet.p.fail;
    if (r.notComputed > 0) return Sheet.p.review;
    return MColors.blue500;
  }

  String get _word {
    if (r.overLimit > 0) return 'FAIL';
    if (r.notComputed > 0) return 'REVIEW';
    return 'CHECKS PASS';
  }

  Color _verdictColor(CapVerdict v) => switch (v) {
    CapVerdict.withinLimit => MColors.blue500,
    CapVerdict.overLimit => Sheet.p.fail,
    CapVerdict.notComputed => Sheet.p.review,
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
    if (_input == null) {
      return SheetScaffold(
        title: 'Pile cap',
        subtitle: 'PILE CAP / FROM HIS FILE',
        stateWord: 'NO CAP',
        stateColor: Sheet.p.muted,
        tabs: const [],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          const SizedBox(height: 24),
          Text(
            _note ?? 'جاري قراءة الملف',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              fontSize: 13,
              height: 1.6,
              color: Sheet.p.ink,
            ),
          ),
        ],
      );
    }
    return SheetScaffold(
      title: 'Pile cap',
      subtitle: 'PILE CAP / FROM HIS FILE',
      stateWord: _word,
      stateColor: _tone,
      actions: [
        IconButton(
          tooltip: tr('Design guide: every step, with its clause and page'),
          icon: const Icon(Icons.menu_book_outlined),
          onPressed: () => Navigator.of(context).push(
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
      ],
      tabs: const ['CHECKS', 'CAP', 'REINFORCEMENT'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: switch (_tab) {
        0 => _checks(),
        1 => _cap(),
        _ => _steel(),
      },
    );
  }

  List<Widget> _checks() {
    final checks = r.checks;
    return [
      // His cap's own cells, read as stored, above anything the app worked out.
      const SheetStoredValues(
        sheet: 'كاب خوازيق Pile Cap',
        cells: ['C4', 'C7', 'C8', 'C9', 'C24'],
        labels: {
          'C4': 'Status',
          'C7': 'Cap length',
          'C8': 'Cap width',
          'C9': 'Cap depth',
          'C24': 'Pile count',
        },
      ),
      const SizedBox(height: 18),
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
          color: Sheet.p.muted,
        ),
      ),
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
        color: Sheet.p.fill.withValues(alpha: 0.03),
        border: Border.all(color: Sheet.p.fill.withValues(alpha: 0.08)),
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
                    color: Sheet.p.ink,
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
                  ? Sheet.p.fail
                  : Sheet.p.ink,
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
                color: Sheet.p.mutedDeep,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _cap() {
    return [
      const SectionLabel('PLAN', trailing: "the sheet's sample cap"),
      const SizedBox(height: 10),
      Container(
        height: 250,
        decoration: sheetCard(),
        padding: const EdgeInsets.all(6),
        child: PileCapPlanDrawing(input: input),
      ),
      const SizedBox(height: 16),
      const SectionLabel('PILE LOADS', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Maximum pile load  Qmax',
        value: r.qMax.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: 'Minimum pile load  Qmin',
        value: r.qMin.toStringAsFixed(1),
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
      const SectionLabel('SIZE', trailing: "the sheet's sample cap"),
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

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
}
