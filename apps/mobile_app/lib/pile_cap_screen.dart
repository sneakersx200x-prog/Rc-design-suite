import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

import 'app_route.dart';
import 'guide_steps.dart';

import 'bar_schedules.dart';
import 'design/bar_layer.dart';
import 'design/bar_schedule_table.dart';
import 'design/pile_cap_drawing.dart';
import 'design/pile_cap_section_drawing.dart';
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

  /// The design, or null when the project has not given the cap its grades.
  late PileCapResult? _r = _project.design();
  int _tab = 0;

  PileCapInput get input => _project.input;

  /// The design, for the tabs. Only reached when it exists: [build] returns the
  /// refusal panel before any tab reads it.
  PileCapResult get r => _r!;

  /// True when the grades the cap is computed in are not the project's.
  bool get _noGrades => _r == null;

  void _redesign() => setState(() => _r = _project.design());

  void _set(PileCapInput next) {
    _project.update(next);
    _redesign();
  }

  Color get _tone {
    if (_noGrades) return context.palette.review;
    if (r.overLimit > 0) return context.palette.fail;
    if (r.notComputed > 0) return context.palette.review;
    return MColors.blue500;
  }

  String get _word {
    if (_noGrades) return 'NOT COMPUTED';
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
    // One design, built once: the exports and the schedule read the same
    // object, and the null the builder returns is handled here rather than
    // unwrapped at the point of use.
    final capDesign = PileCapDesign.tryFrom(PileCapProject.shared.designInput);
    return SheetScaffold(
      // A value the project has not set is not a design: the strip names it
      // and the state chip reads INVALID INPUT.
      unsetInputs: [
        ...coverReadinessFromAppState().unset,
        // The grades the cap is computed in: f_cu enters the capacity through
        // sqrt(fcu / gamma_c) and f_y the steel through 1/fy.
        if (input.fcu == null) 'f_cu',
        if (input.fy == null) 'f_y',
      ],
      title: 'Pile cap',
      subtitle: 'OWN DESIGN',
      stateWord: _word,
      stateColor: _tone,
      actions: [
        if (capDesign != null)
          ExportPdfButton(
            member: 'Pile cap',
            project: AppState.instance.projectName,
            build: (name, isDemo) => PileCapPdfReport(
              lang: AppState.instance.documentLanguage,
              projectName: name,
              revision: 'A',
              date: DateTime.now(),
              design: capDesign,
              isDemo: isDemo,
            ).build(),
          ),
        // The same cap as a DXF: plan with the piles and both mats, section
        // with the thickness and the piles under it.
        if (capDesign != null)
          ExportDxfButton(
            member: 'Pile cap',
            project: AppState.instance.projectName,
            build: (name, isDemo) async => dxfBytes(
              PileCapDxf(
                design: capDesign,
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
        if (_noGrades && _tab == 3) ...[
          _noGradesPanel(),
          const SizedBox(height: 10),
        ],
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
        // The tabs read the design, and there is none without the grades: the
        // refusal above is the whole sheet until they are entered, except the
        // INPUTS tab, which is where they are entered.
        if (_noGrades && _tab != 3)
          _noGradesPanel()
        else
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
      // The answer tab opens on the three numbers, not on the first of nine
      // check cards. The other tabs are the working parts of the sheet - the
      // cap, the bars, the inputs - and a result strip on top of them would be
      // the same defect this fixes, one tab over.
      _capStrip(context),
      const SizedBox(height: 14),
      SectionLabel(
        trf('{0} CHECKS', ['${checks.length}']),
        trailing: tr('demand against capacity'),
      ),
      const SizedBox(height: 8),
      for (final c in checks) _checkRow(c),
      const SizedBox(height: 12),
      const SeismicNote(),
    ];
  }

  /// The three numbers the cap is judged by, at the top of the sheet.
  ///
  /// The checks are the answer and they were already the first tab, but the
  /// sheet opened on a list of them and the only summary - how many are over
  /// limit - was a 9.5 px grey line at the bottom, under every card. A reader
  /// who scrolls to the end of nine checks to learn the verdict has read nine
  /// checks to learn what one line could have told him.
  Widget _capStrip(BuildContext context) {
    final p = context.palette;
    // The worst computed check by its own ratio, not by its verdict: two checks
    // can both be within limit and one of them be at 0.98.
    CapCheck? worst;
    var worstRatio = -1.0;
    for (final c in r.checks) {
      final d = c.demand, k = c.capacity;
      if (d == null || k == null || k == 0) continue;
      final ratio = d / k;
      if (ratio > worstRatio) {
        worstRatio = ratio;
        worst = c;
      }
    }
    final over = r.overLimit;
    final tone = over > 0
        ? p.fail
        : r.notComputed > 0
        ? p.review
        : p.pass;
    return _CapTiles(
      tiles: [
        (
          'Pile load, max',
          r.pileLoadMaxKn.toStringAsFixed(0),
          'kN',
          'the heaviest pile in the group',
          p.ink,
        ),
        (
          'Governing',
          worst == null ? '\u2014' : worstRatio.toStringAsFixed(2),
          '',
          worst == null ? 'no check computed' : englishOnly(worst.name),
          p.ink,
        ),
        (
          'Over limit',
          '$over',
          'of ${r.checks.length}',
          r.notComputed > 0 ? '${r.notComputed} not computed' : 'all computed',
          tone,
        ),
      ],
      footer: over > 0
          ? trf(
              '{0} checks are over their limit; every one of them is named below.',
              ['$over'],
            )
          : r.notComputed > 0
          ? trf(
              'Nothing is over its limit; {0} could not be computed and are named below.',
              ['${r.notComputed}'],
            )
          : tr(
              'Every check is within its limit, and every one is named below.',
            ),
    );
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
    // The plan draws the steel the design computed, so it asks the design for
    // it here rather than reading a number off the result card.
    final capDesign = PileCapDesign.tryFrom(input);
    return [
      const SectionLabel('PLAN', trailing: 'the cap the engineer entered'),
      const SizedBox(height: 10),
      Container(
        height: 250,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: PileCapPlanDrawing(
          input: input,
          bottomX: BarLayer(
            count: capDesign?.barsPerLayerX,
            diaMm: capDesign == null ? null : input.bottomBarMm,
          ),
          bottomY: BarLayer(
            count: capDesign?.barsPerLayerY,
            diaMm: capDesign == null ? null : input.bottomBarMm,
          ),
          // The layer's spacing and the layer's count: the plan draws one row
          // of bars, and with two layers it says so rather than drawing twice
          // the bars at half the spacing.
          spacingXMm: capDesign?.layerSpacingX,
          spacingYMm: capDesign?.layerSpacingY,
          layers: capDesign?.bottomLayers ?? 1,
        ),
      ),
      const SizedBox(height: 10),
      // The other half of the drawing: a plan says where the piles are and how
      // the steel runs, and says nothing about the depth the block is poured to,
      // where the bottom bars sit in it, or how far the piles enter it.
      Container(
        height: 210,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: PileCapSectionDrawing(
          input: input,
          // The cut runs along the length, so the steel it passes through is the
          // Y-direction layer: the X-direction bars run across the width and
          // would read as dots in a cut the other way.
          bottomBar: BarLayer(
            count: capDesign?.barsY,
            diaMm: capDesign == null ? null : input.bottomBarMm,
          ),
          spacingMm: capDesign?.spacingY,
        ),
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
        _numField(tr('fcu N/mm²'), i.fcu ?? 0, (v) => _set(i.copyWith(fcu: v))),
        _numField(tr('fy N/mm²'), i.fy ?? 0, (v) => _set(i.copyWith(fy: v))),
        _numField(
          tr('bottom bar mm'),
          i.bottomBarMm,
          (v) => _set(i.copyWith(bottomBarMm: v)),
        ),
        // Empty until the engineer names a bar: the engine chooses one from
        // the area 6-7-2-2-6 requires, and the field shows what it chose.
        _numField(
          tr('top bar mm'),
          i.topBarMm ?? PileCapDesign.tryFrom(i)?.topBarMmChosen ?? 0,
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
  /// What the cap is waiting for, in the words the screen uses.
  ///
  /// The cap used to be computed on the engine's own 30/400 with nothing on the
  /// screen saying so. Every number below - the punching capacity, the one-way
  /// shear, the flexural steel - is a function of the two grades, so a cap
  /// without them is not a cap with missing values; it is not a cap.
  Widget _noGradesPanel() {
    final missing = [
      if (input.fcu == null) 'رتبة الخرسانة f_cu',
      if (input.fy == null) 'رتبة الحديد f_y',
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.fail.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.fail.withValues(alpha: 0.55)),
      ),
      child: Text(
        trf(
          'Not entered: {0}.\n'
          'No pile cap is designed: the capacity is q_cup ~ sqrt(fcu / gamma_c) '
          'and the steel is As ~ 1/fy, so both grades are part of the design. '
          'Enter them on the slab screen with f_y, and the checks fill in.',
          [missing.join(' · ')],
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: 11.5,
          height: 1.45,
          color: context.palette.ink,
        ),
      ),
    );
  }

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

/// Three numbers on a card at the top of the sheet: what it is, what it is
/// worth, and where it came from.
class _CapTiles extends StatelessWidget {
  const _CapTiles({required this.tiles, required this.footer});

  final List<(String, String, String, String, Color)> tiles;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final type = MTypeSheet.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(tiles[i].$1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type.meta.copyWith(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['NotoSansArabic'],
                          fontSize: 9.5,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700,
                          color: p.mutedDeep,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                tiles[i].$2,
                                maxLines: 1,
                                style: type.item.copyWith(
                                  fontFamily: 'Manrope',
                                  fontFamilyFallback: const ['NotoSansArabic'],
                                  fontSize: 21,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: tiles[i].$5,
                                ),
                              ),
                            ),
                          ),
                          if (tiles[i].$3.isNotEmpty) ...[
                            const SizedBox(width: 3),
                            Text(
                              tiles[i].$3,
                              style: type.meta.copyWith(
                                fontFamily: 'Manrope',
                                fontFamilyFallback: const ['NotoSansArabic'],
                                fontSize: 10,
                                color: p.mutedDeep,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tiles[i].$4,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: type.meta.copyWith(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['NotoSansArabic'],
                          fontSize: 9.5,
                          height: 1.25,
                          color: p.mutedDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            footer,
            style: type.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['NotoSansArabic'],
              color: p.mutedDeep,
            ),
          ),
        ],
      ),
    );
  }
}
