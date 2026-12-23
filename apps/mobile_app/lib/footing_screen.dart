import 'package:material_ui/material_ui.dart';

import 'l10n.dart';

import 'app_route.dart';
import 'guide_steps.dart';

import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'design/footing_drawings.dart';
import 'design/sheet_scaffold.dart';
import 'design/sheet_stored_values.dart';
import 'design/tokens.dart';
import 'app_state.dart';
import 'family_verdict.dart';
import 'report/export_button.dart';
import 'report/footing_pdf.dart';
import 'footing_engine.dart';
import 'footing_workbook.dart';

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
  FootingsDesign? _design;
  String? _note;
  int _selected = 0;
  int _tab = 0;

  /// The design is the file's, not a constant. Until the file is read there is
  /// no design to show, and when no file is open the screen says so rather than
  /// designing from a sample: a number nobody computed must not look computed.
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final file = await footingsFromWorkbook();
    if (!mounted) return;
    setState(() {
      if (file == null) {
        _note = 'مفيش ملف مفتوح. افتح شيت المشروع، وبعدها القواعد تتحسب منه.';
        return;
      }
      if (file.inputs.isEmpty) {
        _note = file.missing.isEmpty
            ? 'الصفحة مفيهاش صفوف قواعد فعّالة (B = ١).'
            : 'مفيش صف كامل. الخلايا الناقصة: ${file.missing.join('، ')}';
        return;
      }
      _design = FootingsDesign(const FootingsConfig(), file.inputs);
      _selected = _governing();
      _note = file.missing.isEmpty
          ? null
          : 'صفوف ناقصة ومش داخلة التصميم: ${file.missing.join('، ')}';
    });
  }

  FootingsDesign get design => _design!;

  int _governing() {
    var best = 0;
    var worst = -1.0;
    for (var i = 0; i < design.results.length; i++) {
      final u = design.results[i].utilisation;
      if (u > worst) {
        worst = u;
        best = i;
      }
    }
    return best;
  }

  FootingResult get _row => design.results[_selected];

  @override
  Widget build(BuildContext context) {
    // The word at the top is the family's, not the selected row's: a family
    // that is OPEN must not wear REVIEW over it, and one that holds a failure
    // must not wear a clean word because the row on screen passed.
    final loaded = _design;
    if (loaded == null) {
      return SheetScaffold(
        title: 'Footings',
        subtitle: 'FOOTINGS / ISOLATED',
        stateWord: 'NO FILE',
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
    final family = FamilyVerdict.of(design.results.map(_statusOf));
    return SheetScaffold(
      title: 'Footings',
      subtitle: 'FOOTINGS / ISOLATED',
      stateWord: family.word,
      stateColor: family.color,
      tabs: const ['FOOTINGS', 'DETAIL'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        IconButton(
          tooltip: tr('Design guide: every step, with its clause and page'),
          icon: const Icon(Icons.menu_book_outlined),
          onPressed: () => Navigator.of(context).push(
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
        ExportPdfButton(
          member: 'Footings',
          project: AppState.instance.projectName,
          build: (name, isDemo) => FootingPdfReport(
            projectName: name,
            revision: 'A',
            date: DateTime.now(),
            design: design,
            his: hisFootings(),
            isDemo: isDemo,
            hisSummary: const {
              'area': 79.56,
              'rc': 56.806,
              'plain': 9.228,
              'steel': 1.749,
              'exc': 180.9,
              'back': 112.873,
              'form': 87.394,
            },
          ).build(),
        ),
      ],
      children: _tab == 0 ? _list() : _detail(),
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
      FamilyVerdictStrip(
        verdict: FamilyVerdict.of(rows.map(_statusOf)),
        label: '${rows.length} footings',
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
          color: Sheet.p.muted,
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
    final tone = f.utilisation > 1.0 ? Sheet.p.fail : Sheet.p.review;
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
          color: Sheet.p.fill.withValues(alpha: selected ? 0.07 : 0.03),
          border: Border.all(
            color: selected
                ? MColors.blue500.withValues(alpha: 0.55)
                : Sheet.p.fill.withValues(alpha: 0.08),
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
                  color: Sheet.p.ink,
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
                      color: Sheet.p.inkSoft,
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
                      color: Sheet.p.mutedDeep,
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

  List<Widget> _detail() {
    final f = _row;
    return [
      SectionLabel('SECTION', trailing: f.code),
      const SizedBox(height: 10),
      Container(
        height: 190,
        decoration: sheetCard(),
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
      // This footing's own row in his sheet, found by its name, read as stored.
      SheetStoredValues(
        sheet: 'القواعد Footings',
        nameColumn: 'C',
        name: f.code,
        refs: const ['C', 'E', 'F', 'G', 'M', 'R', 'S'],
        labels: const {'C': 'Footing'},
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
      ),
      SheetValue(
        label: 'Net allowable',
        value: f.netAllowable.toStringAsFixed(1),
        unit: 'kPa',
        note: 'after soil and concrete overburden',
      ),
      SheetValue(
        label: 'Utilisation',
        value: f.utilisation.toStringAsFixed(3),
        state: f.utilisation > 1.0 ? 'OVER 1.0' : 'UNDER 1.0',
        stateColor: f.utilisation > 1.0 ? Sheet.p.fail : Sheet.p.review,
        valueColor: f.utilisation > 1.0 ? Sheet.p.fail : null,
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
