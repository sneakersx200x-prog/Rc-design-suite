import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

import 'app_route.dart';
import 'guide_steps.dart';

import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'design/footing_drawings.dart';
import 'design/sheet_scaffold.dart';
import 'design/element_status.dart';
import 'design/tokens.dart';
import 'app_state.dart';
import 'family_verdict.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/footing_dxf.dart';
import 'report/export_button.dart';
import 'report/footing_pdf.dart';
import 'footing_engine.dart';
import 'geotech_engine.dart';
import 'footings_project.dart';
import 'number_input.dart';

// ---- footings -------------------------------------------------------------
// One row per footing, from the footing engine, which is rebuilt in the app and
// checked against the Footings sheet's cached cells; it is not the evaluator.
// The screen opens on the governing footing: the one whose utilisation is
// highest, which is the footing an engineer reads first.
class FootingScreen extends StatefulWidget {
  const FootingScreen({super.key});

  @override
  State<FootingScreen> createState() => _FootingScreenState();
}

class _FootingScreenState extends State<FootingScreen> {
  /// The columns the app designs from. There is no file in this path: the
  /// engineer's own table is the input, the engine is the calculation, and the
  /// screen says which of the two it is showing.
  final FootingsProject _project = FootingsProject.shared;

  /// The boreholes the geotech screen wrote. The footing and the recommendation
  /// then read one pressure, not two.
  BoreholesRead get _soil =>
      readBoreholes(AppState.instance.text('geotech', 'state', ''));

  /// The pressure this footing is designed on, and where it came from: the
  /// weakest layer under the founding level, or the flat number when no layer
  /// carries one.
  BearingAtFounding get _bearing => bearingAtFounding(
    _soil.holes,
    _project.config.foundingDepth,
    flatQAllKpa: _project.config.qAllow,
  );

  /// The design, with the config's pressure replaced by the one the soil gives.
  /// Everything else in the config stays the engineer's.
  FootingsDesign _designOnSoil() => FootingsDesign(
    _project.config.copyWith(
      qAllow: _bearing.qAllKpa,
      nominalMaxAggMm: AppState.instance.number('aggregate', 'nominalMaxMm', 0),
    ),
    [for (final c in _project.columns) c.toInput()],
  );

  late FootingsDesign _design = _designOnSoil();
  int _selected = 0;
  int _tab = 0;

  void _redesign() {
    // Every edit is written to the project, not only held on the screen: the
    // footings are the project's data, and the drawing under his building reads
    // them from there.
    AppState.instance.saveFootings();
    setState(() {
      _design = _designOnSoil();
      if (_selected >= _design.results.length) _selected = 0;
    });
  }

  FootingsDesign get design => _design;

  FootingResult get _row => design.results[_selected];

  @override
  Widget build(BuildContext context) {
    // The word at the top is the family's, not the selected row's: a family
    // that is OPEN must not wear REVIEW over it, and one that holds a failure
    // must not wear a clean word because the row on screen passed.
    final family = FamilyVerdict.of(design.results.map(_statusOf));
    return SheetScaffold(
      title: 'Footings',
      subtitle: 'FOOTINGS / ISOLATED',
      stateWord: ElementStatus.fromFamily(family).label(),
      stateColor: ElementStatus.fromFamily(family).colour(context),
      tabs: const ['FOOTINGS', 'DETAIL', 'INPUTS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        ExportPdfButton(
          member: 'Footings',
          project: AppState.instance.projectName,
          build: (name, isDemo) => FootingPdfReport(
            projectName: name,
            revision: 'A',
            date: DateTime.now(),
            design: design,
            isDemo: isDemo,
          ).build(),
        ),
        // The same footings as DXF: the plan and the section, for AutoCAD.
        // The button exports the family's governing footing, because a sheet of
        // twelve plans on one drawing is a schedule, and the schedule is the
        // PDF's job.
        ExportDxfButton(
          member: 'Footings',
          project: AppState.instance.projectName,
          build: (name, isDemo) async => dxfBytes(
            FootingDxf(
              footing: design.results.first,
              config: design.config,
              projectName: name,
              revision: 'A',
              date: DateTime.now(),
              isDemo: isDemo,
            ).build(),
          ),
        ),
      ],
      stateHint:
          'PARTIAL: the footing is checked under its bearing pressure, but its '
          'code model is not verified yet, so the number is a design and not a '
          'proved result.',
      children: [
        // The guide is content, not a general action: it is a page about this
        // sheet's own steps, and a reader who does not know it is there will
        // never open a book icon. It sits at the top of the sheet, named.
        GuideRow(
          title: 'Footing guide',
          subtitle: 'ECP 203/2025 · every step, its clause and its page',
          onTap: () => Navigator.of(context).push(
            appRoute<void>(
              (_) => GuideStepsScreen(
                title: tr('Footing guide'),
                subtitle: tr(
                  'ECP 203/2025 · every step, its clause and its page',
                ),
                steps: footingGuideStepData(),
                gaps: footingGuideGapData(),
                moves: footingGuideMoveData(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        ...(_tab == 0 ? _list() : (_tab == 1 ? _detail() : _inputs())),
      ],
    );
  }

  List<Widget> _list() {
    final rows = design.results;
    return [
      SectionLabel(
        trf('{0} FOOTINGS', ['${rows.length}']),
        trailing: 'tap a row',
      ),
      const SizedBox(height: 8),
      // The family verdict, in four classes. Every footing here passes its
      // bearing check and none of them has a verified code model, so the family
      // is OPEN and not CLEAN: nothing failed, and nothing was proved either.
      // The total and the classes that carry something. FAIL 0 · REVIEW 0 ·
      // CLEAN 0 is a row of zeroes on the first line of the screen, and CLEAN
      // is not a word the sheet uses.
      FamilyVerdictStrip(
        verdict: FamilyVerdict.of(rows.map(_statusOf)),
        label: '${rows.length} footings',
        hideZeroCounts: true,
      ),
      for (var i = 0; i < rows.length; i++) _footingRow(i, rows[i]),
      const SizedBox(height: 14),
      Text(
        tr(
          'The list opens on the footing with the highest utilisation of its bearing pressure against the allowable.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          height: 1.4,
          color: context.palette.muted,
        ),
      ),
    ];
  }

  /// What one footing row claims. A row that passes its bearing check but
  /// whose model is not verified is OPEN, not CLEAN.
  String _statusOf(FootingResult f) => f.utilisation > 1.0
      ? 'FAIL: bearing utilisation ${f.utilisation.toStringAsFixed(3)} over 1.0'
      : 'PASS on bearing pressure; footing code/model not otherwise verified';

  Widget _footingRow(int i, FootingResult f) {
    final selected = i == _selected;
    final tone = f.utilisation > 1.0
        ? context.palette.fail
        : context.palette.review;
    return GestureDetector(
      onTap: () => setState(() {
        _selected = i;
        _tab = 1;
      }),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: context.palette.fill.withValues(alpha: selected ? 0.07 : 0.03),
          border: Border.all(
            color: selected
                ? MColors.blue500.withValues(alpha: 0.55)
                : context.palette.fill.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 54,
              child: Text(
                f.code,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: ['NotoSansArabic'],
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: context.palette.ink,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${sizePair(f.sizeBM.toStringAsFixed(2), f.sizeLM.toStringAsFixed(2))} m   ·   t ${f.thicknessMm.toStringAsFixed(0)} mm',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 10.5,
                      color: context.palette.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    trf('Pu {0} kN   ·   q {1} / {2} kPa', [
                      f.puKN.toStringAsFixed(0),
                      f.maxPressure.toStringAsFixed(0),
                      f.netAllowable.toStringAsFixed(0),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: ['NotoSansArabic'],
                      fontSize: 8.5,
                      letterSpacing: 0.5,
                      color: context.palette.mutedDeep,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              f.utilisation.toStringAsFixed(3),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: ['NotoSansArabic'],
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: tone,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The four classes of Table 4-11, each with the surface it describes. He
  /// picks one from the geotechnical report; the app does not guess it.
  Widget _exposureRow() => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final (n, label) in const [
        (1, '1  protected'),
        (2, '2  exposed'),
        (3, '3  harmful'),
        (4, '4  severe'),
      ])
        GestureDetector(
          onTap: () {
            setState(() {
              _project.setExposure(n);
              _design = _project.design();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: _project.config.exposureClass == n
                  ? MColors.blue500.withValues(alpha: 0.16)
                  : context.palette.fill.withValues(alpha: 0.05),
              border: Border.all(
                color: _project.config.exposureClass == n
                    ? MColors.blue500
                    : context.palette.hairline,
              ),
            ),
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _project.config.exposureClass == n
                    ? MColors.blue500
                    : context.palette.inkSoft,
              ),
            ),
          ),
        ),
    ],
  );

  /// The fire ratings of Table 2-28, which is the table the columns already
  /// read. The rating is his: it comes off the building's use, not off the app.
  Widget _fireRow() => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final h in const [0, 1, 2, 3, 4])
        GestureDetector(
          onTap: () {
            setState(() {
              _project.setFireHours(h);
              _design = _project.design();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: _project.config.fireHours == h
                  ? MColors.blue500.withValues(alpha: 0.16)
                  : context.palette.fill.withValues(alpha: 0.05),
              border: Border.all(
                color: _project.config.fireHours == h
                    ? MColors.blue500
                    : context.palette.hairline,
              ),
            ),
            child: Text(
              h == 0 ? tr('none') : '$h h',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _project.config.fireHours == h
                    ? MColors.blue500
                    : context.palette.inkSoft,
              ),
            ),
          ),
        ),
    ],
  );

  /// The inputs the design comes from: one row per column, each number the
  /// engineer's own. A field that does not parse keeps the value it had and the
  /// row says so rather than designing on a number nobody typed.
  List<Widget> _inputs() {
    final rows = _project.columns;
    return [
      SectionLabel(
        tr('Exposure class'),
        trailing: tr('Table 4-11, p 4-68'),
      ),
      const SizedBox(height: 6),
      _exposureRow(),
      const SizedBox(height: 8),
      SectionLabel(tr('Fire rating'), trailing: tr('Table 2-28, p 2-41')),
      const SizedBox(height: 6),
      _fireRow(),
      const SizedBox(height: 4),
      Text(
        trf(
          'The cover is the largest of: exposure class {0} ({1} mm, Table 4-13 '
          'p 4-72, the general column - beams, columns, footings), fire {2} h '
          '({3} mm, Table 2-28 p 2-41), and the largest bar. {4} governs.',
          [
            '${_project.config.exposureClass}',
            _project.config.coverFromTableMm.toStringAsFixed(0),
            '${_project.config.fireHours}',
            _project.config.fireCoverMm.toStringAsFixed(0),
            _project.config.coverGoverns,
          ],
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
      SectionLabel(
        trf('{0} COLUMNS', ['${rows.length}']),
        trailing: tr('the design follows these'),
      ),
      const SizedBox(height: 8),
      for (var i = 0; i < rows.length; i++) _inputRow(i, rows[i]),
      const SizedBox(height: 10),
      Text(
        tr(
          'The footing is designed here, from these numbers. No workbook is opened: '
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

  Widget _inputRow(int i, FootingColumn c) {
    final r = i < _design.results.length ? _design.results[i] : null;
    return Container(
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
          Row(
            children: [
              Text(
                c.code,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: context.palette.ink,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                tr(switch (c.type) {
                  FootingType.interior => 'interior',
                  FootingType.edge => 'edge',
                  FootingType.corner => 'corner',
                }),
                style: TextStyle(fontSize: 9.5, color: context.palette.muted),
              ),
              const Spacer(),
              if (r != null)
                Text(
                  '${r.sizeBM.toStringAsFixed(2)} \u00D7 '
                  '${r.sizeLM.toStringAsFixed(2)} m  ·  '
                  't ${r.thicknessMm.toStringAsFixed(0)} mm',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 10,
                    color: context.palette.inkSoft,
                  ),
                ),
            ],
          ),
          // Its own line, not a chip in the header row: on a 360 dp phone the
          // header with the size on it has no room left, and the sentence that
          // says the moment is missing must not be the thing that gets cut.
          if (!c.momentsEntered) ...[
            const SizedBox(height: 6),
            // A warning, not a footnote: a footing sized on the axial load
            // alone is smaller than the real one, and the reader has to be
            // told the consequence and not only the missing input.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
              decoration: BoxDecoration(
                color: context.palette.review.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: context.palette.review.withValues(alpha: 0.55),
                ),
              ),
              child: Text(
                tr(
                  'Axial load only: the frame\'s moments are not entered, so '
                  'this size is smaller than the real one.',
                ),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['NotoSansArabic'],
                  fontSize: 9.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: context.palette.review,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _numField(tr('Pu kN'), c.puKN, (v) {
                _project.update(i, puKN: v);
                _redesign();
              }),
              _LinkField(
                key: ValueKey('link-${c.code}'),
                codes: c.linkedColumnCodes,
                onChanged: (codes) {
                  _project.link(i, codes);
                  _redesign();
                },
              ),
              // Where the load came from, always: the chain, an override over
              // it, or a column the chain cannot reach. A footing designed on a
              // number nobody can trace is the defect this line prevents.
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      c.loadSource == FootingLoadSource.chain
                          ? Icons.link
                          : c.loadSource == FootingLoadSource.manualOverride
                          ? Icons.edit
                          : Icons.link_off,
                      size: 14,
                      color: c.loadSource == FootingLoadSource.chain
                          ? context.palette.pass
                          : c.loadSource == FootingLoadSource.manualOverride
                          ? context.palette.review
                          : context.palette.fail,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${c.loadLine} · المصمم عليه ${c.effectivePuKN.toStringAsFixed(0)} kN',
                        style: MTypeSheet.of(context).meta.copyWith(
                          color: context.palette.muted,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _numField(tr('Mx kNm'), c.mxKNm, (v) {
                _project.update(i, mxKNm: v);
                _redesign();
              }, blank: !c.momentsEntered),
              _numField(tr('My kNm'), c.myKNm, (v) {
                _project.update(i, myKNm: v);
                _redesign();
              }, blank: !c.momentsEntered),
              _numField(tr('column b mm'), c.columnBMm, (v) {
                _project.update(i, columnBMm: v);
                _redesign();
              }),
              _numField(tr('column h mm'), c.columnHMm, (v) {
                _project.update(i, columnHMm: v);
                _redesign();
              }),
            ],
          ),
        ],
      ),
    );
  }

  /// A number the engineer types. Arabic-Indic digits are the normal input on
  /// his keyboard, so every field parses through parseNumber.
  Widget _numField(
    String label,
    double value,
    ValueChanged<double> onValue, {
    bool blank = false,
  }) {
    final text = blank
        ? ''
        : value == value.roundToDouble()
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

  List<Widget> _detail() {
    final f = _row;
    return [
      SectionLabel('SECTION', trailing: f.code),
      const SizedBox(height: 10),
      Container(
        height: 190,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: FootingSectionDrawing(
          sizeBM: f.sizeBM,
          sizeLM: f.sizeLM,
          thicknessMm: f.thicknessMm,
          columnBMm: f.columnBMm,
          columnHMm: f.columnHMm,
        ),
      ),
      const SizedBox(height: 18),
      const SectionLabel('BEARING', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Axial  Pu',
        value: f.puKN.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: 'Service load',
        value: f.serviceKN.toStringAsFixed(1),
        unit: 'kN',
      ),
      SheetValue(
        label: 'Size  B × L',
        value: sizePair(
          f.sizeBM.toStringAsFixed(2),
          f.sizeLM.toStringAsFixed(2),
        ),
        unit: 'm',
      ),
      SheetValue(
        label: 'Max gross pressure, service',
        value: f.maxGrossPressure.toStringAsFixed(1),
        unit: 'kPa',
      ),
      SheetValue(
        label: 'Min gross pressure, service',
        value: f.minGrossPressure.toStringAsFixed(1),
        unit: 'kPa',
      ),
      SheetValue(
        label: 'Allowable gross',
        value: design.config.qAllow.toStringAsFixed(1),
        unit: 'kPa',
        note: _bearing.fromLayers
            ? 'من طبقة الجسة ${_bearing.boreholeId}: ${_bearing.layer?.labelAr ?? ''} '
                  '${_bearing.layerFromM.toStringAsFixed(1)}–${_bearing.layerToM.toStringAsFixed(1)} م '
                  '— ${_bearing.qAllSource.labelAr}'
            : _soil.failed
            // The project holds boreholes and they would not parse: the
            // data is lost, not absent, and a flat pressure computed over
            // lost data has to say so.
            ? 'جسات المشروع موجودة وقراءتها فشلت (${_soil.error}). التصميم على الرقم '
                  'المسطح — البيانات ضاعت مش إنها مش موجودة'
            : _soil.none
            ? 'مفيش جسات مُدخلة — التصميم على الرقم المسطح'
            : 'الجسات موجودة بس مفيش q_all لأي طبقة — التصميم على الرقم المسطح',
        state: _bearing.fromLayers
            ? 'FROM BOREHOLE'
            : _soil.failed
            ? 'BOREHOLES UNREADABLE'
            : 'FLAT INPUT',
        stateColor: _bearing.fromLayers
            ? context.palette.pass
            : _soil.failed
            ? context.palette.fail
            : context.palette.review,
      ),
      SheetValue(
        label: 'Net allowable',
        value: f.netAllowable.toStringAsFixed(1),
        unit: 'kPa',
        note: 'after soil and concrete overburden',
      ),
      if (f.spacingAudit != null)
        SheetValue(
          label: 'Mesh clear spacing',
          value: f.spacingAudit!.clearMm.toStringAsFixed(1),
          unit: 'mm',
          note: f.spacingWidened
              ? 'اتوسّعت من ${f.sizeBeforeSpacingM.toStringAsFixed(2)} × '
                    '${f.sizeBeforeSpacingM.toStringAsFixed(2)} لـ '
                    '${f.sizeBM.toStringAsFixed(2)} × ${f.sizeLM.toStringAsFixed(2)} '
                    'عشان المسافة الصافية (المطلوب '
                    '${f.spacingAudit!.requirement.requiredMm.toStringAsFixed(0)} مم)'
              : f.spacingAudit!.line,
          state: f.spacingAudit!.pass ? 'POURS' : 'CANNOT POUR',
          stateColor: f.spacingAudit!.pass
              ? context.palette.pass
              : context.palette.fail,
        ),
      SheetValue(
        label: 'Utilisation',
        value: f.utilisation.toStringAsFixed(3),
        state: f.utilisation > 1.0 ? 'OVER 1.0' : 'UNDER 1.0',
        stateColor: f.utilisation > 1.0
            ? context.palette.fail
            : context.palette.review,
        valueColor: f.utilisation > 1.0 ? context.palette.fail : null,
      ),
      const SizedBox(height: 16),
      const SectionLabel('THICKNESS AND STEEL', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Design pressure, factored',
        value: f.maxPressure.toStringAsFixed(1),
        unit: 'kPa',
        note: 'the pressure the thickness and steel are computed from',
      ),
      SheetValue(
        label: 'Thickness',
        value: f.thicknessMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Effective depth  d',
        value: f.dActualMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'd required',
        value: f.dRequired.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Steel  As,B',
        value: f.asB.toStringAsFixed(0),
        unit: 'mm²',
      ),
      SheetValue(
        label: 'Steel  As,L',
        value: f.asL.toStringAsFixed(0),
        unit: 'mm²',
      ),
      SheetValue(label: 'Bars  B direction', value: '${f.barsB}'),
      SheetValue(label: 'Bars  L direction', value: '${f.barsL}'),
      SheetValue(
        label: 'Spacing  B',
        value: f.spacingB.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Spacing  L',
        value: f.spacingL.toStringAsFixed(0),
        unit: 'mm',
      ),
      const SizedBox(height: 16),
      const SectionLabel('DOWELS', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(label: 'Dowel bars', value: '${f.dowelCount}'),
      SheetValue(
        label: 'Compression lap',
        value: f.dowelCompressionMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Tension lap',
        value: f.dowelTensionMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      const SizedBox(height: 16),
      const SectionLabel('QUANTITIES', trailing: 'per footing'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Mesh steel',
        value: f.kgMesh.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: 'Dowel steel',
        value: f.kgDowels.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: 'Concrete',
        value: f.concreteM3.toStringAsFixed(2),
        unit: 'm³',
      ),
      SheetValue(
        label: 'Lean concrete',
        value: f.leanM3.toStringAsFixed(2),
        unit: 'm³',
      ),
      SheetValue(
        label: 'Formwork',
        value: f.formworkM2.toStringAsFixed(2),
        unit: 'm²',
      ),
      SheetValue(
        label: 'Excavation',
        value: f.excavationM3.toStringAsFixed(2),
        unit: 'm³',
      ),
      SheetValue(
        label: 'Mesh steel',
        value: f.kgMesh.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: 'Dowel steel',
        value: f.kgDowels.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: 'Concrete',
        value: f.concreteM3.toStringAsFixed(2),
        unit: 'm³',
      ),
      SheetValue(
        label: 'Lean concrete',
        value: f.leanM3.toStringAsFixed(2),
        unit: 'm³',
      ),
      SheetValue(
        label: 'Formwork',
        value: f.formworkM2.toStringAsFixed(2),
        unit: 'm²',
      ),
      SheetValue(
        label: 'Excavation',
        value: f.excavationM3.toStringAsFixed(2),
        unit: 'm³',
      ),
      const SizedBox(height: 18),
      // The same six columns the slab, the beam, the column and the cap print.
      ScheduleBlock(schedule: footingElementSchedule(design.config, f)),
    ];
  }
}

/// The column codes a footing carries, typed by the engineer. Nothing here
/// guesses a link: an empty field means the footing is not linked, and the
/// screen says so rather than matching a name that looks close.
class _LinkField extends StatefulWidget {
  const _LinkField({super.key, required this.codes, required this.onChanged});

  final List<String> codes;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_LinkField> createState() => _LinkFieldState();
}

class _LinkFieldState extends State<_LinkField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.codes.join(', '),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Text(
            'أكواد الأعمدة',
            style: MTypeSheet.of(context).meta
                .copyWith(color: context.palette.muted),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _c,
              style: MTypeSheet.of(context).item
                  .copyWith(color: context.palette.ink),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'C1-G1, C1-G2',
                hintStyle: MTypeSheet.of(context).meta
                    .copyWith(color: context.palette.muted),
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
              ),
              onSubmitted: (v) => widget.onChanged(v.split(',')),
              onChanged: (v) => widget.onChanged(v.split(',')),
            ),
          ),
        ],
      ),
    );
  }
}
