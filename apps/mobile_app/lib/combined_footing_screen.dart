import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'bar_schedules.dart';
import 'aggregate_screen.dart';
import 'app_route.dart';
import 'combined_footing_engine.dart';
import 'combined_footing_guide.dart';
import 'combined_footing_project.dart';
import 'design/bar_schedule_table.dart';
import 'design/sheet_scaffold.dart';
import 'design/usage_guide.dart';
import 'footing_screen.dart';
import 'slab_screen.dart';
import 'dxf/combined_footing_dxf.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'design/bar_layer.dart';
import 'design/combined_footing_drawing.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'number_input.dart';
import 'seismic_note.dart';
import 'report/combined_footing_pdf.dart';
import 'report/export_button.dart';

// ---- combined footing -----------------------------------------------------
// One footing under two columns, designed by the app's own engine from the
// engineer's numbers: geometry and centroid, the bearing pressure, the rigidity
// gate that decides whether a linear pressure may be used, the ultimate
// pressure, shear, punching, flexure and the strap beam when one is needed.
//
// The sheet this was ported from printed one number per cell and the screen
// used to be a reader of those cells. It is not any more: nothing here is read
// from a file, and every figure is the engine's.
class CombinedFootingScreen extends StatefulWidget {
  const CombinedFootingScreen({super.key});

  @override
  State<CombinedFootingScreen> createState() => _CombinedFootingScreenState();
}

class _CombinedFootingScreenState extends State<CombinedFootingScreen> {
  final CombinedFootingProject _project = CombinedFootingProject.shared;

  /// The design, and the key it was built from.
  ///
  /// A design built once and kept is a cached answer to a question whose inputs
  /// can change, and this screen showed the refusal from before the reader went
  /// to the footings screen and entered the number. So the cache is invalidated
  /// by the values that feed it - the bearing pressure, the grades, the haunch,
  /// and the screen's own footing - and rebuilt in `build` when any of them has
  /// moved. A stored value that looks computed is the defect; a cache that
  /// carries its own key is the fix.
  CombinedFootingDesign? _d;
  Object? _dKey;

  /// The design, for the sheet. Only reached when it exists: [build] returns
  /// the refusal before the numbers.
  CombinedFootingDesign get d => _d!;

  bool get _noInputs => _d == null;
  int _tab = 0;

  /// The input the design runs on.
  ///
  /// Until he edits this screen, the footing's numbers are the project's: the
  /// bearing pressure, the two grades and the haunch come from the same config
  /// every other footing screen designs from, so the refusal's «Open» routes
  /// actually clear it. They did not before: the rows pointed at the footings
  /// and concrete mix screens, those screens wrote the project, and this screen
  /// went on reading its own starter footing - a refusal that could never be
  /// cleared by following its own instructions.
  ///
  /// Once he edits a field here, his numbers win: the screen is then designing
  /// what he typed, and the project's values are what it started from.
  CombinedFootingInput get input {
    if (_project.edited) return _project.input;
    final c = footingsConfigFromAppState();
    final haunch = haunchFromAppState().combinedFootingMm;
    return _project.input.copyWith(
      qAllKnm2: c.qAllow,
      fcu: c.fcu,
      fy: c.fy,
      minThicknessMm: haunch ?? _project.input.minThicknessMm,
    );
  }

  void _set(CombinedFootingInput next) {
    _project.update(next);
    setState(_syncDesign);
  }

  /// Rebuild the design when anything it is built from has moved.
  void _syncDesign() {
    final i = input;
    final key = (
      i.qAllKnm2,
      i.fcu,
      i.fy,
      i.minThicknessMm,
      identityHashCode(_project.input),
    );
    if (_dKey == key) return;
    _dKey = key;
    _d = CombinedFootingDesign.tryFrom(i);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDesign();
  }

  bool get _fails =>
      !_noInputs &&
      (d.utilisation > 1 ||
          d.shearRatioLongitudinal > 1 ||
          d.shearRatioTransverse > 1 ||
          d.punchingRatio > 1);

  Color get _tone => _noInputs
      ? context.palette.review
      : (_fails ? context.palette.fail : context.palette.review);
  String get _word => _noInputs ? 'NOT COMPUTED' : (_fails ? 'FAIL' : 'REVIEW');

  String _f(double v, [int places = 1]) => v.toStringAsFixed(places);

  @override
  Widget build(BuildContext context) {
    _syncDesign();
    return SheetScaffold(
      // A value the project has not set is not a design: the strip names it
      // and the state chip reads INVALID INPUT.
      unsetInputs: _missingSummary,
      title: 'Combined footing',
      subtitle: 'OWN DESIGN',
      stateWord: _word,
      stateColor: _tone,
      tabs: const ['DESIGN', 'INPUTS', 'CHECKS AND TESTS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        if (!_noInputs)
          ExportDxfButton(
            member: 'Combined footing',
            project: AppState.instance.projectName,
            build: (name, isDemo) async => dxfBytes(
              CombinedFootingDxf(
                design: d,
                projectName: name,
                revision: 'A',
                date: DateTime.now(),
                isDemo: isDemo,
              ).build(),
            ),
          ),
        if (!_noInputs)
          ExportPdfButton(
            member: 'Combined footing',
            project: AppState.instance.projectName,
            build: (name, isDemo) => CombinedFootingPdfReport(
              lang: AppState.instance.documentLanguage,
              projectName: name,
              revision: 'A',
              date: DateTime.now(),
              design: d,
              isDemo: isDemo,
            ).build(),
          ),
      ],
      children: [
        UsageGuideRow(guide: combinedFootingGuide),
        const SizedBox(height: 8),
        ...(_tab == 0
            ? (_noInputs ? [_refusal()] : _design())
            : (_tab == 1 || _noInputs
                  ? _inputs()
                  : [VerificationTab(sheet: combinedFootingVerification(d))])),
      ],
    );
  }

  /// What the footing is waiting for: one row per missing input, the screen
  /// that holds it, and a button that goes there.
  ///
  /// One list, two readers: the rows below draw from it, and the strip above the
  /// card takes its names from it. The strip used to join `unsetInputs` raw, so
  /// it printed key names in English inside an Arabic sentence while the rows
  /// printed the Arabic labels someone had written - two sources for one label,
  /// and whichever the reader saw was luck.
  List<({String what, String where, Widget Function() screen})>
  get _missing => [
    if (input.qAllKnm2 == null)
      (
        what: tr('Allowable bearing pressure'),
        where: tr('Footings screen'),
        screen: () => const FootingScreen(),
      ),
    if (haunchFromAppState().combinedFootingMm == null)
      (
        what: tr('Combined footing haunch thickness'),
        where: tr('Footings screen, beside the single footing haunch'),
        screen: () => const FootingScreen(),
      ),
    // One row, one key, one writer, one reader. The row that named both
    // grades pointed at the concrete mix screen, which writes f_cu and not
    // f_y - so it cleared half of what it named, and the steel grade is
    // written on the slab screen. Two rows, two doors.
    if (input.fcu == null)
      (
        what: tr('Concrete grade f_cu'),
        where: tr('Concrete mix screen'),
        screen: () => const AggregateScreen(),
      ),
    if (input.fy == null)
      (
        what: tr('Steel grade f_y'),
        where: tr('Slab screen'),
        screen: () => const SlabScreen(),
      ),
    // The cover the design will use. It was a name in the strip with no door,
    // which is the family this screen has been shedding all day: the reader
    // reads «cover» and has nowhere to go. The exposure class and the bar are
    // entered on the concrete mix screen.
    if (coverReadinessFromAppState().unset.isNotEmpty)
      (
        what: tr('Cover and bar diameter'),
        where: tr('Concrete mix screen'),
        screen: () => const AggregateScreen(),
      ),
  ];

  /// The strip's one-line summary, from the same rows: name and address, the
  /// words the reader will find on the row that clears it.
  List<String> get _missingSummary => [
    for (final r in _missing) '${r.what} — ${r.where}',
  ];

  Widget _refusal() {
    final rows = _missing;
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
            tr('No combined footing is designed: {0} missing.')
                .replaceFirst('{0}', '${rows.length}'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 6),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${r.what} — ${r.where}',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                        fontSize: 11,
                        height: lineHeight(1.4),
                        color: context.palette.ink,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context)
                            .push(appRoute<void>((_) => r.screen())),
                    child: Text(tr('Open')),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Text(
            tr(
              'A footing sized on an assumed pressure is an assumption a man '
              'builds from, so nothing is drawn until these are entered.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              height: lineHeight(1.4),
              color: context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _design() {
    final d = _d!;
    return [
      // The third of the three footing screens, and the one that was silent:
      // same engine type, same absence of a seismic action.
      const SeismicNote(),
      const SizedBox(height: 8),
      // The answer tab opens on the three numbers. The sheet already opened on
      // its results - five sections of them - but the governing ratio was one
      // row of twelve inside the first section, and a reader had to compare
      // four ratios across four sections to know which one governs.
      _designStrip(context),
      const SizedBox(height: 16),
      // The picture before the numbers: the two columns, the base, and the
      // resultant marked where it falls, with the middle third shaded. He reads
      // whether the pressure is the linear one the engine used without doing
      // the arithmetic the screen would otherwise ask of him.
      SectionLabel(
        'THE FOOTING',
        trailing:
            (d.a1Mm + d.resultantFromC1Mm) >= d.lengthMm / 3 &&
                (d.a1Mm + d.resultantFromC1Mm) <= 2 * d.lengthMm / 3
            ? tr('resultant inside the middle third')
            : tr('resultant outside the middle third'),
      ),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.palette.ink.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: context.palette.muted.withValues(alpha: 0.28),
          ),
        ),
        child: SizedBox(
          height: 300,
          child: CombinedFootingDrawing(
            lengthMm: d.lengthMm,
            widthMm: d.i.widthMm,
            thicknessMm: d.i.thicknessMm,
            c1xMm: d.i.c1xMm,
            c1yMm: d.i.c1yMm,
            c2xMm: d.i.c2xMm,
            c2yMm: d.i.c2yMm,
            a1Mm: d.a1Mm,
            a2Mm: d.a2Mm,
            spacingMm: d.i.spacingMm,
            resultantFromC1Mm: d.resultantFromC1Mm,
            qMaxKnm2: d.qMaxKnm2,
            qMinKnm2: d.qMinKnm2,
            // The engine's own steel: the longitudinal layer top and bottom,
            // and the transverse direction, which it designs as an area per
            // metre and not as a bar.
            coverMm: d.i.coverMm,
            bottomBar: BarLayer(
              count: d.barsLongitudinal,
              diaMm: d.i.bottomBarMm,
            ),
            bottomSpacingMm: d.barSpacingMm,
            topBar: BarLayer(count: d.barsTop, diaMm: d.i.topBarMm),
            topSpacingMm: d.barSpacingTopMm,
            transverseAsPerM2: d.asTransverseAdoptedPerM,
          ),
        ),
      ),
      const SizedBox(height: 18),
      const SectionLabel('BEARING', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Sum of service loads',
        value: _f(d.sumServiceKn, 0),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: 'Resultant from column 1',
        value: _f(d.resultantFromC1Mm, 0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Required area',
        value: _f(d.requiredAreaM2, 2),
        unit: 'm²',
      ),
      SheetValue(
        label: 'Required length',
        value: _f(d.requiredLengthMm, 0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Adopted length',
        value: _f(d.lengthMm, 0),
        unit: 'mm',
        note: 'rounded up to 50 mm, width ${_f(d.i.widthMm, 0)} mm',
      ),
      SheetValue(
        label: 'Footing self weight',
        value: _f(d.selfWeightKn, 0),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: 'Total service load',
        value: _f(d.totalServiceKn, 0),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: 'Overhang a1 / a2',
        value: '${_f(d.a1Mm, 0)} / ${_f(d.a2Mm, 0)}',
        unit: 'mm',
      ),
      SheetValue(
        label: 'Eccentricity',
        value: _f(d.eccentricityMm, 0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Pressure average',
        value: _f(d.qAvgKnm2, 1),
        unit: unitOf('kN/m²'),
      ),
      SheetValue(
        label: 'Pressure max / min',
        value: '${_f(d.qMaxKnm2, 1)} / ${_f(d.qMinKnm2, 1)}',
        unit: unitOf('kN/m²'),
      ),
      SheetValue(
        label: 'q max / q allowable',
        value: _f(d.utilisation, 3),
        unit: '',
        note: 'allowable ${_f(d.i.qAllKnm2!, 0)} kN/m²',
      ),
      const SizedBox(height: 16),
      const SectionLabel('RIGIDITY', trailing: 'cl 6-7-2-3'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Inertia per metre',
        value: _f(d.inertiaPerM, 4),
        unit: 'm⁴/m',
        note: 't³ over 12 on a metre strip',
      ),
      SheetValue(
        label: 'Relative stiffness K_r',
        value: _f(d.relativeStiffnessKr, 3),
        unit: '',
        note: 'rigid needs K_r of at least 0.050 and the adjacent spacing under the span limit',
      ),
      SheetValue(label: 'β', value: _f(d.betaPerM, 4), unit: '1/mm'),
      SheetValue(
        label: 'Span limit 1.75 / β',
        value: _f(d.spanLimitMm, 0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Adjacent spacing',
        value: _f(d.adjacentSpacingMm, 0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Linear pressure allowed',
        value: d.rigid ? 'yes' : 'no',
        unit: '',
        note: d.rigid
            ? 'the footing is stiff enough for a linear distribution'
            : 'the footing is too flexible for a linear distribution',
      ),
      const SizedBox(height: 16),
      const SectionLabel('ULTIMATE PRESSURE', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Total ultimate load',
        value: _f(d.totalUltimateKn, 0),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: 'q ultimate max / min',
        value: '${_f(d.quMaxKnm2, 1)} / ${_f(d.quMinKnm2, 1)}',
        unit: unitOf('kN/m²'),
      ),
      SheetValue(
        label: 'Strip load w',
        value: _f(d.stripLoadKnm, 1),
        unit: unitOf('kN/m'),
        note: 'the factored columns only, spread over the strip',
      ),
      const SizedBox(height: 16),
      const SectionLabel('SHEAR AND PUNCHING', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Governing shear V',
        value: _f(d.vGovernKn, 1),
        unit: unitOf('kN'),
        note: 'the largest of the four sections at d from the faces',
      ),
      SheetValue(
        label: 'q_u / q_cu, length',
        value: _f(d.shearRatioLongitudinal, 3),
        unit: '',
        note:
            '${_f(d.quLongitudinalNmm2, 3)} against ${_f(d.qcuNmm2, 3)} N/mm²',
      ),
      SheetValue(
        label: 'q_u / q_cu, transverse',
        value: _f(d.shearRatioTransverse, 3),
        unit: '',
        note: '${_f(d.quTransverseNmm2, 3)} N/mm² at the transverse section',
      ),
      SheetValue(
        label: 'Punching perimeter b_o',
        value: _f(d.punchingPerimeterMm, 0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Punching load',
        value: _f(d.punchingLoadKn, 1),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: 'q_up / q_cup',
        value: _f(d.punchingRatio, 3),
        unit: '',
        note:
            '${_f(d.qupNmm2, 3)} against ${_f(d.qcupUsedNmm2, 3)} N/mm², the lesser of the three 4-46 expressions',
      ),
      const SizedBox(height: 16),
      const SectionLabel('FLEXURE', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Largest sagging M',
        value: _f(d.maxSaggingKnm, 1),
        unit: unitOf('kN·m'),
      ),
      SheetValue(
        label: 'Largest hogging M',
        value: _f(d.maxHoggingKnm, 1),
        unit: unitOf('kN·m'),
      ),
      SheetValue(
        label: 'Bottom steel required',
        value: _f(d.asBottomRequiredMm2, 0),
        unit: unitOf('mm²'),
        note:
            'minimum ${_f(d.asMinMm2, 0)} mm², strip minimum ${_f(d.stripMinMm2, 0)} mm²',
      ),
      SheetValue(
        label: 'Bottom steel adopted',
        value: '${d.barsLongitudinal} φ${_f(d.i.bottomBarMm, 0)}',
        unit: '',
        note:
            '${_f(d.barSpacingMm, 1)} mm centres, ${_f(d.asAdoptedMm2, 0)} mm² provided',
      ),
      SheetValue(
        label: 'Top steel required',
        value: _f(d.asTopRequiredMm2, 0),
        unit: unitOf('mm²'),
        note:
            'from the hogging moment, d ${_f(d.topDepthMm, 0)} mm from the top face',
      ),
      SheetValue(
        label: 'Top steel adopted',
        value: '${d.barsTop} φ${_f(d.i.topBarMm, 0)}',
        unit: '',
        note: '${_f(d.barSpacingTopMm, 1)} mm centres',
      ),
      SheetValue(
        label: 'Transverse steel',
        value: _f(d.asTransverseAdoptedPerM, 0),
        unit: 'mm²/m',
        note:
            'required ${_f(d.asTransversePerM, 0)}, minimum ${_f(d.asTransverseMinPerM, 0)}; the arm is the cantilever from the column face',
      ),
      SheetValue(
        label: 'Strap beam',
        value: d.strapRequired ? 'required' : 'not required',
        unit: '',
        note: d.strapRequired
            ? 'M ${_f(d.strapMomentKnm, 1)} kN·m, V ${_f(d.strapShearKn, 1)} kN, span ${_f(d.strapClearSpanMm, 0)} mm, As ${_f(d.asStrapMm2, 0)} mm²'
            : 'the resultant sits at the centre, so there is no eccentricity for the beam to carry',
      ),
      const SizedBox(height: 18),
      ScheduleBlock(schedule: combinedFootingElementSchedule(d)),
    ];
  }

  List<Widget> _inputs() {
    final i = input;
    return [
      SectionLabel(tr('THE FOOTING'), trailing: tr('the design follows these')),
      const SizedBox(height: 8),
      _inputCard(tr('COLUMNS AND LOAD'), [
        _numField(tr('P1 kN'), i.p1Kn, (v) => _set(i.copyWith(p1Kn: v))),
        _numField(tr('P2 kN'), i.p2Kn, (v) => _set(i.copyWith(p2Kn: v))),
        _numField(
          tr('spacing mm'),
          i.spacingMm,
          (v) => _set(i.copyWith(spacingMm: v)),
        ),
        _numField(tr('c1 b mm'), i.c1xMm, (v) => _set(i.copyWith(c1xMm: v))),
        _numField(tr('c1 h mm'), i.c1yMm, (v) => _set(i.copyWith(c1yMm: v))),
        _numField(tr('c2 b mm'), i.c2xMm, (v) => _set(i.copyWith(c2xMm: v))),
        _numField(tr('c2 h mm'), i.c2yMm, (v) => _set(i.copyWith(c2yMm: v))),
      ]),
      _inputCard(tr('SOIL AND MATERIALS'), [
        _numField(
          tr('q allowable kN/m²'),
          i.qAllKnm2 ?? 0,
          (v) => _set(i.copyWith(qAllKnm2: v)),
        ),
        // The haunch: the engine's own 300 mm answered for it and no field
        // existed, so the depth was designed on a number the project never set.
        _numField(tr('Haunch mm'), i.minThicknessMm, (v) {
          AppState.instance.touch('footings', 'haunchCombined', v);
          _set(i.copyWith(minThicknessMm: v));
        }),
        _numField(tr('fcu N/mm²'), i.fcu ?? 0, (v) => _set(i.copyWith(fcu: v))),
        _numField(tr('fy N/mm²'), i.fy ?? 0, (v) => _set(i.copyWith(fy: v))),
        const SizedBox(height: 8),
        // Which of these numbers are his and which are the code's. He has asked
        // for that line about results since the first day («قولي إيه متحقق من
        // الكود وإيه محسوب حسابي»); on inputs it matters more, because a code
        // value he can edit is a code value he can get wrong.
        //
        // The bearing pressure says «entered by you», not «from the soil
        // report», because that is what the code does: the pad, the cap and
        // this footing all size on FootingsProject.config.qAllow, and the
        // geotech module's per-layer pressure reaches no design yet. A label
        // may only claim a source the code actually reads; one that claims
        // more is worse than no label, because a reader stops checking it.
        Text(
          tr(
            'q allowable: entered by you — the soil report\'s value belongs '
            'here. f_cu, f_y: the project\'s. gamma_f 1.4, gamma_c 1.5: the '
            'code\'s, not yours to set.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.muted,
          ),
        ),
      ]),
      _inputCard(tr('FOOTING'), [
        _numField(
          tr('width mm'),
          i.widthMm,
          (v) => _set(i.copyWith(widthMm: v)),
        ),
        _numField(
          tr('thickness mm'),
          i.thicknessMm,
          (v) => _set(i.copyWith(thicknessMm: v)),
        ),
        _numField(
          tr('cover mm'),
          i.coverMm,
          (v) => _set(i.copyWith(coverMm: v)),
        ),
        _numField(
          tr('bottom bar mm'),
          i.bottomBarMm,
          (v) => _set(i.copyWith(bottomBarMm: v)),
        ),
        _numField(
          tr('top bar mm'),
          i.topBarMm,
          (v) => _set(i.copyWith(topBarMm: v)),
        ),
      ]),
      _inputCard(tr('STRAP BEAM'), [
        _numField(
          tr('width mm'),
          i.strapWidthMm,
          (v) => _set(i.copyWith(strapWidthMm: v)),
        ),
        _numField(
          tr('depth mm'),
          i.strapDepthMm,
          (v) => _set(i.copyWith(strapDepthMm: v)),
        ),
      ]),
      const SizedBox(height: 10),
      Text(
        tr(
          'The footing is designed here, from these numbers. No workbook is opened: '
          'the engine is the calculation and this table is the input.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.45),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  /// The four ratios that decide the footing, and the size they decided.
  ///
  /// The governing one is the largest of the four, named - not the first one in
  /// the first section, which is how a reader who stops at BEARING believes the
  /// bearing ratio is the answer.
  Widget _designStrip(BuildContext context) {
    final d = _d!;
    final p = context.palette;
    final ratios = <String, double>{
      'bearing': d.utilisation,
      'shear, length': d.shearRatioLongitudinal,
      'shear, transverse': d.shearRatioTransverse,
      'punching': d.punchingRatio,
    };
    var worstName = ratios.keys.first;
    var worst = ratios.values.first;
    for (final e in ratios.entries) {
      if (e.value > worst) {
        worst = e.value;
        worstName = e.key;
      }
    }
    final over = ratios.values.where((v) => v > 1.0).length;
    final tone = over > 0 ? p.fail : p.pass;
    final type = MTypeSheet.of(context);
    Widget tile(
      String label,
      String value,
      String unit,
      String source,
      Color c,
    ) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(label),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: type.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              letterSpacing: track(1.1),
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
                    value,
                    maxLines: 1,
                    style: type.item.copyWith(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: c,
                    ),
                  ),
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 3),
                Text(
                  unit,
                  style: type.meta.copyWith(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10,
                    color: p.mutedDeep,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            source,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: type.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: 1.25,
              color: p.mutedDeep,
            ),
          ),
        ],
      ),
    );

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
              tile('Governing', worst.toStringAsFixed(3), '', worstName, tone),
              const SizedBox(width: 10),
              tile(
                'Bearing',
                d.utilisation.toStringAsFixed(3),
                '',
                'q max / q allowable',
                d.utilisation > 1.0 ? p.fail : p.ink,
              ),
              const SizedBox(width: 10),
              tile(
                'Size',
                '${_f(d.lengthMm, 0)} \u00d7 ${_f(d.i.widthMm, 0)}',
                'mm',
                'length \u00d7 width, ${_f(d.i.thicknessMm, 0)} mm thick',
                p.ink,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            over > 0
                ? trf(
                    '{0} of the four ratios are over 1.00; each is named in the sections below.',
                    ['$over'],
                  )
                : tr(
                    'All four ratios are within 1.00, and each is named in the sections below.',
                  ),
            style: type.meta.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              color: p.mutedDeep,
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
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            letterSpacing: track(0.8),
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
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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
}
