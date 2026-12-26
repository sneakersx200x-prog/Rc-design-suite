import 'package:material_ui/material_ui.dart';

import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';

import 'app_route.dart';
import 'guide_steps.dart';

import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'design/footing_drawings.dart';
import 'design/sheet_scaffold.dart';
import 'design/element_status.dart';
import 'design/tokens.dart';
import 'app_state.dart';
import 'model_footings.dart';
import 'family_verdict.dart';
import 'seismic_note.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/footing_dxf.dart';
import 'report/export_button.dart';
import 'report/footing_pdf.dart';
import 'footing_engine.dart';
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

  /// The project's haunch, applied to the config before every design. The
  /// engine's own 400 mm answers for it until the project sets one, and the
  /// strip says so: a thickness nobody entered must not read as a design.
  FootingsConfig get _configWithHaunch {
    final h = haunchFromAppState().singleFootingMm;
    return h == null ? _project.config : _project.config.withMinThickness(h);
  }

  late FootingsDesign _design = _project.design();
  int _selected = 0;
  int _tab = 0;

  void _redesign() {
    // Every edit is written to the project, not only held on the screen: the
    // footings are the project's data, and the drawing under his building reads
    // them from there.
    AppState.instance.saveFootings();
    setState(() {
      _design = FootingsDesign(_configWithHaunch, [
        for (final c in _project.columns) c.toInput(),
      ]);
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
    // The service-to-factored ratio is computed from this project's loads, not
    // carried as the constant the sheet gave on one project. Set before the
    // design is read, so every row below uses it.
    _project.setServiceRatio(serviceRatioFromAppState());
    // And the grades: the engine designs on the project's f_cu and f_y, not on
    // the 30/400 it used to carry. Missing means no design, and the strip above
    // names which one is missing.
    final materials = materialsFromAppState();
    _project.setMaterials(fcu: materials.fcu, fy: materials.fy);
    final family = FamilyVerdict.of(design.results.map(_statusOf));
    return SheetScaffold(
      // A value the project has not set is not a design: the strip names it
      // and the state chip reads INVALID INPUT.
      unsetInputs: [
        ...coverReadinessFromAppState().unset,
        // f_cu and f_y: the engine would design on its own 30/400 otherwise.
        ...materialsFromAppState().unset,
        // The haunch: the engine's 400 mm is a suggestion, not this project's.
        // Only this screen's own number: the combined footing's 300 belongs to
        // the combined screen, and naming it here would refuse this one for a
        // value it never uses.
        if (haunchFromAppState().singleFootingMm == null)
          'footing haunch thickness',
        // cl. 3-5-3-10, table (3-16), p.12 is refused by the number register:
        // there is no default allowable pressure to fall back on, so a project
        // that has not entered one gets no design.
        if (design.config.qAllow == null)
          'allowable bearing pressure (table 3-16 is refused)',
        if (design.config.foundingDepth == null) 'founding depth',
      ],
      title: 'Footings',
      subtitle: 'FOOTINGS / ISOLATED',
      stateWord: ElementStatus.fromFamily(family).label(),
      stateColor: ElementStatus.fromFamily(family).colour(context),
      tabs: const ['FOOTINGS', 'DETAIL', 'INPUTS', 'CHECKS AND TESTS'],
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
            lang: AppState.instance.documentLanguage,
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
      // A project that has not set the haunch has no footing design to show:
      // the depth, the steel and the pressure all come from a thickness nobody
      // entered. The inputs tab stays reachable, so the field that clears it is
      // one tap away and the screen is not a dead end.
      children: _tab == 3 && design.refusal == null && design.results.isNotEmpty
          ? [VerificationTab(sheet: footingVerification(_row))]
          : _tab == 2
          ? _inputs()
          : (design.refusal != null ||
                    haunchFromAppState().singleFootingMm == null
                ? [_haunchRefusal()]
                : (_tab == 0 ? _list() : _detail())),
    );
  }

  List<Widget> _list() {
    final rows = design.results;
    return [
      ..._chainDrift(),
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
      // The screen's numbers are not checked against seismic actions, and it
      // says so where the verdict is read, not in a footnote.
      // The ratio the design divides the column load by, and where it came
      // from. A ratio that hit the sheet's ceiling is a different statement from
      // one that came out of the loads, so the cap is named when it binds.
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          design.config.serviceRatioCapped
              ? trf(
                  'Factored / service ratio: {0} — this is the ceiling of '
                  'Tables!C101, not the ratio of this project\'s loads.',
                  [
                    design.config.serviceRatio?.toStringAsFixed(4) ??
                        'not entered',
                  ],
                )
              : trf(
                  'Factored / service ratio: {0} — from this project\'s own '
                  'loads (ultimate floor load / service floor load).',
                  [
                    design.config.serviceRatio?.toStringAsFixed(4) ??
                        'not entered',
                  ],
                ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 9,
            height: lineHeight(1.4),
            color: context.palette.muted,
          ),
        ),
      ),
      const SeismicNote(),
      for (var i = 0; i < rows.length; i++) _footingRow(i, rows[i]),
      const SizedBox(height: 14),
      Text(
        tr(
          'The list opens on the footing with the highest utilisation of its bearing pressure against the allowable.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  /// What the chain gives this row's column now, or null when the row has no
  /// column number.
  ///
  /// A row is designed on the load it was seeded with, and the chain moves under
  /// it. The row prints both numbers rather than the designed one alone: a
  /// utilisation for a load the same screen calls stale is two answers on one
  /// screen, and the man scans rows and reads strips.
  double? _chainPuFor(String code) {
    final n = columnNumberIn(code);
    if (n == null) return null;
    // The column's own base load on the building, the same number the seed
    // designs on: the screen and the design must read one chain.
    return AppState.instance.buildingChain.baseLoadOf('C$n');
  }

  /// The chain's load against the number this row was designed on.
  ///
  /// The footings are seeded once and then left to him, so a chain that grows -
  /// the beams' own weight, the walls - leaves every row designed on a smaller
  /// number. The screen says which rows drifted and how far, and gives him the
  /// one action that closes the gap. A row that agrees prints nothing.
  List<Widget> _chainDrift() {
    final chain = AppState.instance.buildingChain;
    final drifted = <(String, double, double)>[];
    for (final row in _project.columns) {
      final n = columnNumberIn(row.code);
      if (n == null) continue;
      final now = chain.baseLoadOf('C$n');
      if (row.puKN <= 0) continue;
      if ((now - row.puKN).abs() / row.puKN < 0.02) continue;
      drifted.add((row.code, row.puKN, now));
    }
    if (drifted.isEmpty) return const [];
    final worst = drifted.reduce(
      (a, b) => (b.$3 / b.$2) > (a.$3 / a.$2) ? b : a,
    );
    return [
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: context.palette.review.withValues(alpha: 0.10),
          border: Border.all(
            color: context.palette.review.withValues(alpha: 0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              trf(
                'The chain now gives {0} a load of {1} kN, and this footing was '
                'designed on {2} kN. {3} of {4} rows are designed on less than '
                'the chain gives them.',
                [
                  worst.$1,
                  worst.$3.toStringAsFixed(1),
                  worst.$2.toStringAsFixed(1),
                  '${drifted.length}',
                  '${_project.columns.length}',
                ],
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 10,
                height: lineHeight(1.4),
                color: context.palette.inkSoft,
              ),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                final changes = AppState.instance.reseedFootingsFromChain();
                setState(() {
                  _design = _project.design();
                  _selected = 0;
                });
                if (!mounted || changes.isEmpty) return;
                await showDialog<void>(
                  context: context,
                  builder: (c) => _Reseeded(changes: changes),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: MColors.blue500.withValues(alpha: 0.18),
                  border: Border.all(color: MColors.blue500),
                ),
                child: Text(
                  tr('Re-design every footing on the chain\'s load'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: MColors.blue500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  /// What one footing row claims. A row that passes its bearing check but
  /// whose model is not verified is OPEN, not CLEAN.
  String _statusOf(FootingResult f) => f.utilisation > 1.0
      ? 'FAIL: bearing utilisation ${f.utilisation.toStringAsFixed(3)} over 1.0'
      // cl. 3-5-3 prints settlement and bearing capacity as co-conditions, and
      // this app has no settlement engine and no settlement input. The verdict
      // says so in words rather than staying silent: a bearing PASS with
      // nothing beside it reads as the whole check, and the sheet does not
      // carry a settlement number to copy either (checked in b501m: the
      // footings sheet has none).
      // The word was PASS and the colour beside it was review, and the comment
      // above this function already said why: an element whose model is not
      // verified is OPEN, not CLEAN. Settlement is a co-condition of bearing in
      // cl. 3-5-3 and this app has no settlement engine, so the row has not
      // passed - it has passed the half of the clause it can compute.
      : 'REVIEW: bearing pressure only, and settlement is not checked: no '
            'settlement engine, and the allowable entered carries the '
            'report\'s own value';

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
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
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
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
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
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 8.5,
                      letterSpacing: track(0.5),
                      color: context.palette.mutedDeep,
                    ),
                  ),
                ],
              ),
            ),
            // The ratio at the load it was designed on, and at the chain's load
            // when the two disagree: «0.945 at 664 · 1.79 at 1186» is the whole
            // story in the row he is looking at.
            Builder(
              builder: (context) {
                final chain = _chainPuFor(f.code);
                final moved =
                    chain != null &&
                    f.puKN > 0 &&
                    (chain - f.puKN).abs() / f.puKN >= 0.02;
                if (!moved) {
                  return Text(
                    f.utilisation.toStringAsFixed(3),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tone,
                    ),
                  );
                }
                final atChain = f.utilisation * chain / f.puKN;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${f.utilisation.toStringAsFixed(3)} @ ${f.puKN.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        fontSize: 10,
                        color: context.palette.mutedDeep,
                      ),
                    ),
                    Text(
                      '${atChain.toStringAsFixed(3)} @ ${chain.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: atChain > 1.0 ? context.palette.fail : tone,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// The four classes of Table 4-11, each with the surface it describes. He
  /// picks one from the geotechnical report; the app does not guess it.
  /// The two cover rules, side by side. His workbook's rule is the default and
  /// the one the sheet's numbers are checked against; the corrected reading of
  /// the code is a choice he makes, with what it costs printed beside it.
  Widget _ruleRow() => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final (corrected, label) in const [
        (false, 'His sheet: 50 mm, 1.5 bar'),
        (true, 'Table 4-13: one bar layer'),
      ])
        GestureDetector(
          onTap: () {
            setState(() {
              _project.setCorrectedCover(corrected);
              _design = _project.design();
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: _project.config.correctedCover == corrected
                  ? MColors.blue500.withValues(alpha: 0.16)
                  : context.palette.fill.withValues(alpha: 0.05),
              border: Border.all(
                color: _project.config.correctedCover == corrected
                    ? MColors.blue500
                    : context.palette.hairline,
              ),
            ),
            child: Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: _project.config.correctedCover == corrected
                    ? MColors.blue500
                    : context.palette.inkSoft,
              ),
            ),
          ),
        ),
    ],
  );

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
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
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

  /// The inputs the design comes from: one row per column, each number the
  /// engineer's own. A field that does not parse keeps the value it had and the
  /// row says so rather than designing on a number nobody typed.
  /// One of the sheet's assumptions: a label, the number, its unit, the cell it
  /// comes from and what it drives. The cell is printed because a value that
  /// came from his workbook should be checkable against it in one look.
  Widget _assumptionRow(
    String label,
    String unit,
    double value,
    String cell,
    String drives,
    void Function(double) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 11,
                    color: context.palette.ink,
                  ),
                ),
              ),
              _numField(unit, value, onChanged),
            ],
          ),
          Text(
            '$cell · $drives',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9,
              height: lineHeight(1.35),
              color: context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _inputs() {
    final rows = _project.columns;
    return [
      // The soil report's own number. There is no default: table (3-16) is a
      // preliminary design table and the number register refuses it, so the
      // field starts empty and the design waits for it.
      SectionLabel(tr('The soil'), trailing: tr('FROM THE REPORT')),
      const SizedBox(height: 6),
      // A Row, with the label taking the room that is left and the field at its
      // own width. It was a Wrap with an Expanded inside it, and an Expanded
      // inside a Wrap is not a layout the framework accepts: it threw
      // ParentDataWidget on every frame, so the whole tab failed to draw. The
      // note that overflowed at 360 dp now sits on its own line below, which is
      // what the Wrap was there for; the label and a 92 mm field fit.
      Row(
        children: [
          Expanded(
            child: Text(
              tr('Allowable bearing kN/m2'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 11,
                color: context.palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _numField(
            tr('q all'),
            _project.config.qAllow ?? 0,
            (v) => setState(() => _project.setAllowableBearing(v)),
          ),
        ],
      ),
      if (_project.config.qAllow == null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            tr('not entered: no footing is designed'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9,
              color: context.palette.fail,
            ),
          ),
        ),
      const SizedBox(height: 8),
      // The founding depth is the same kind of number: it comes from the
      // drawings or from the engineer's decision, and 1.5 m used to stand in
      // for it. It sets the overburden and the excavation, so a default here
      // sizes a footing for another site.
      Row(
        children: [
          Expanded(
            child: Text(
              tr('Founding depth m'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 11,
                color: context.palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          _numField(
            tr('Df'),
            _project.config.foundingDepth ?? 0,
            (v) => setState(() => _project.setFoundingDepth(v)),
          ),
        ],
      ),
      if (_project.config.foundingDepth == null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            tr('not entered: no footing is designed'),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const [
                'IBMPlexSansArabic',
                'NotoSansMath',
                'NotoSansArabic',
              ],
              fontSize: 9,
              color: context.palette.fail,
            ),
          ),
        ),
      const SizedBox(height: 12),
      SectionLabel(tr('The cover rule'), trailing: tr('YOURS TO SET')),
      const SizedBox(height: 6),
      _ruleRow(),
      const SizedBox(height: 4),
      Text(
        _project.config.correctedCover
            ? trf(
                'The cover is exposure class {0}: {1} mm from Table 4-13 p '
                '4-72, the general column for beams, columns and footings, and '
                'never less than the largest bar. {2} governs.',
                [
                  '${_project.config.exposureClass}',
                  _project.config.coverFromTableMm.toStringAsFixed(0),
                  _project.config.coverGoverns,
                ],
              )
            : tr(
                'The cover is his workbook\'s 50 mm and the depth to the steel '
                'is one and a half bar diameters, so every thickness here is the '
                'thickness his own sheet prints. The corrected rule - Table 4-13 '
                'and one bar diameter - is the second chip, and it comes out '
                'thinner.',
              ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 9,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
      const SizedBox(height: 10),
      SectionLabel(tr('The haunch'), trailing: tr('YOURS TO SET')),
      const SizedBox(height: 6),
      _haunchRow(),
      const SizedBox(height: 12),
      SectionLabel(tr('Exposure class'), trailing: tr('Table 4-11, p 4-68')),
      const SizedBox(height: 6),
      _exposureRow(),
      const SizedBox(height: 12),
      SectionLabel(
        trf('{0} COLUMNS', ['${rows.length}']),
        trailing: tr('the design follows these'),
      ),
      const SizedBox(height: 12),
      // The sheet's three assumptions, as fields rather than engine constants.
      // They were defaults equal to his workbook's values, which is worse than
      // a wrong default: the numbers were right by coincidence and nothing on
      // the screen said the value had never been asked for.
      SectionLabel(
        tr('The sheet\'s assumptions'),
        trailing: tr('FROM HIS WORKBOOK'),
      ),
      const SizedBox(height: 6),
      _assumptionRow(
        tr('Working space'),
        tr('m'),
        _project.config.workingSpaceM,
        'Inputs!C96',
        tr('drives the excavation and the backfill'),
        (v) => setState(() => _project.setWorkingSpace(v)),
      ),
      _assumptionRow(
        tr('Blinding thickness'),
        tr('mm'),
        _project.config.leanThicknessMm,
        'Inputs!C95',
        tr('drives the plain concrete quantity'),
        (v) => setState(() => _project.setLeanThickness(v)),
      ),
      _assumptionRow(
        tr('Assumed thickness for soil pressure'),
        tr('m'),
        _project.config.assumedThicknessM,
        'Inputs!C93',
        tr(
          'Assumed for the weight: the net allowable pressure is computed on '
          'this, not on the designed thickness',
        ),
        (v) => setState(() => _project.setAssumedThickness(v)),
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
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 9.5,
          height: lineHeight(1.45),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  /// The page with no design on it, because an input it cannot design without
  /// is not set.
  ///
  /// The names are not repeated here: the strip above the tabs already lists
  /// every one of them, one per line. Two blocks saying the same thing read as
  /// two problems, and the reader goes looking for the second.
  /// What the design is missing, named one input at a time.
  ///
  /// A refusal that says «no design» and stops is a dead end; a refusal that
  /// names the soil report is an instruction. The list is the engine's own
  /// [FootingsDesign.missing], so the sentence on the screen cannot drift from
  /// the reason the design came back empty.
  List<String> get _missingLabels => [
    if (design.config.qAllow == null)
      tr('the bearing pressure from the soil report'),
    if (design.config.foundingDepth == null)
      tr('the founding depth from the drawings'),
    if (design.config.fcu == null) tr('the concrete grade f_cu'),
    if (design.config.fy == null) tr('the steel grade f_y'),
    if (design.config.serviceRatio == null)
      tr('the dead to live load ratio, from the loads screen'),
    // The tab's own visible label, not the key: the strip is built with tr(),
    // so in Arabic it reads «المدخلات» and a refusal that said INPUTS would
    // name something he cannot point at on the screen.
    if (haunchFromAppState().singleFootingMm == null)
      tr('the footing haunch thickness'),
  ];

  Widget _haunchRefusal() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.fail.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.fail.withValues(alpha: 0.55)),
      ),
      child: Text(
        // One sentence, written as one sentence, with two placeholders: the
        // inputs he has to enter, and the tab he enters them on. The Arabic for
        // it is in the dictionary beside this English, written whole rather
        // than assembled from fragments - the fragments are how «الحوش», a
        // courtyard, came to stand for a haunch.
        // A template that names a list must not use a pronoun whose number
        // depends on the list: «until you enter them» was written for two
        // missing grades and printed for one missing haunch. English forces
        // the choice and Arabic often does not, which is how that slips
        // through in one language and not the other.
        trf(
          'Not entered: {0}. No footing is designed while anything here is '
          'missing: the depth, the steel and the pressure all come from these '
          'values. Enter them on the {1} tab.',
          [_missingLabels.join(isArabic ? ' · ' : ', '), tr('INPUTS')],
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 11.5,
          height: lineHeight(1.45),
          color: context.palette.ink,
        ),
      ),
    );
  }

  /// The haunch thickness, the one number the footing's depth cannot be
  /// designed without and the project had no field for.
  ///
  /// Empty is not zero: the box shows nothing and the line under it says the
  /// engine's 400 mm is a suggestion, so a thickness that was never entered
  /// cannot be mistaken for one that was.
  Widget _haunchRow() {
    final h = haunchFromAppState();
    final value = h.singleFootingMm;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            _numField(tr('Haunch mm'), value ?? 0, (v) {
              AppState.instance.project?.setValue(
                'footings',
                'haunchSingle',
                v,
              );
              _redesign();
            }, blank: value == null),
            // The combined footing's haunch, beside the single one because it
            // is the same number for a different base. It had a field nowhere:
            // the combined footing screen refused on it and the reader had no
            // way to clear it, which is a wall with no door.
            _numField(
              tr('Haunch mm, combined'),
              h.combinedFootingMm ?? 0,
              (v) {
                AppState.instance.project?.setValue(
                  'footings',
                  'haunchCombined',
                  v,
                );
                _redesign();
              },
              blank: h.combinedFootingMm == null,
              // Wider than the others: its label names which haunch it is, and
              // at 92 px it was clipped to «Haunch, combi...», which is a field
              // a reader cannot identify.
              width: 160,
            ),
            if (value == null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  trf('suggested {0} mm', ['400']),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 10,
                    color: context.palette.muted,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          value == null
              ? tr(
                  'Not set. 400 mm is the engine suggestion, not this project '
                  'number: the footing depth is designed on it and the strip at '
                  'the top says so until you enter one.',
                )
              : tr(
                  'The footing depth is never less than this, and the thickness '
                  'that governs is printed with the row that won.',
                ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const [
              'IBMPlexSansArabic',
              'NotoSansMath',
              'NotoSansArabic',
            ],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.muted,
          ),
        ),
      ],
    );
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
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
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
                    fontFamilyFallback: const [
                      'IBMPlexSansArabic',
                      'NotoSansMath',
                      'NotoSansArabic',
                    ],
                    fontSize: 10,
                    color: context.palette.inkSoft,
                  ),
                ),
            ],
          ),
          // Its own line, not a chip in the header row: on a 360 dp phone the
          // header with the size on it has no room left, and the sentence that
          // says the moment is missing must not be the thing that gets cut.
          if (!c.hasMoments) ...[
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
                  fontFamilyFallback: const [
                    'IBMPlexSansArabic',
                    'NotoSansMath',
                    'NotoSansArabic',
                  ],
                  fontSize: 9.5,
                  height: lineHeight(1.35),
                  fontWeight: FontWeight.w700,
                  color: context.palette.review,
                ),
              ),
            ),
          ] else if (c.momentsFromFrame) ...[
            const SizedBox(height: 4),
            // A number that came from somewhere has to say where. These two are
            // the frame's joint moments at the column's base, taken from the
            // column design; he can overwrite either of them, and then they are
            // his.
            Text(
              tr(
                'Mx and My are the frame\'s joint moments at the column base, '
                'from the column design. Type over one and it becomes yours.',
              ),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const [
                  'IBMPlexSansArabic',
                  'NotoSansMath',
                  'NotoSansArabic',
                ],
                fontSize: 9,
                height: lineHeight(1.3),
                color: context.palette.muted,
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
              // An empty box, not a zero: a moment that was never entered must
              // not read as a moment of zero.
              _numField(tr('Mx kNm'), c.mxKNm, (v) {
                _project.update(i, mxKNm: v);
                _redesign();
              }, blank: !c.hasMoments),
              _numField(tr('My kNm'), c.myKNm, (v) {
                _project.update(i, myKNm: v);
                _redesign();
              }, blank: !c.hasMoments),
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
          // What the frame gave this column, beside the boxes he types in. He
          // can still type whatever he wants; he can no longer type without
          // seeing the analysis value and how far his number is from it.
          if (c.frameMxKNm != null || c.frameMyKNm != null) ...[
            const SizedBox(height: 6),
            Text(
              c.momentBelowFrame
                  ? trf(
                      'REVIEW · the frame gives this column Mx {0} / My {1} kNm '
                      'at the first storey. The moment in use is below it: {2} '
                      '(in use / frame).',
                      [
                        _fmtMoment(c.frameMxKNm),
                        _fmtMoment(c.frameMyKNm),
                        c.momentDifferenceText ?? '',
                      ],
                    )
                  : trf(
                      'the frame gives this column Mx {0} / My {1} kNm '
                      'at the first storey, and that is the moment in use.',
                      [_fmtMoment(c.frameMxKNm), _fmtMoment(c.frameMyKNm)],
                    ),
              style: TextStyle(
                fontSize: 9.5,
                height: lineHeight(1.35),
                fontWeight: FontWeight.w700,
                color: c.momentBelowFrame
                    ? context.palette.review
                    : context.palette.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _fmtMoment(double? v) => v == null ? '—' : v.toStringAsFixed(1);

  /// A number the engineer types. Arabic-Indic digits are the normal input on
  /// his keyboard, so every field parses through parseNumber.
  Widget _numField(
    String label,
    double value,
    ValueChanged<double> onValue, {
    bool blank = false,
    double width = 92,
  }) {
    final text = blank
        ? ''
        : value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
    // A load from the chain is 1186.33890625 and the box was cutting its tail
    // off: the screen was not printing the number it computed. The field keeps
    // its width and the type gets smaller as the number gets longer, so the
    // whole number is on the screen at every length this screen produces.
    final size = text.length <= 6
        ? 12.0
        : text.length <= 9
        ? 10.5
        : text.length <= 12
        ? 9.0
        : 8.0;
    return SizedBox(
      width: width,
      child: TextFormField(
        initialValue: text,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: size,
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
        height: 320,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: FootingDrawing(
          sizeBM: f.sizeBM,
          sizeLM: f.sizeLM,
          thicknessMm: f.thicknessMm,
          columnBMm: f.columnBMm,
          columnHMm: f.columnHMm,
          // The mesh is the design's: the bar diameter and the two spacings
          // the footing engine chose, on the cover the design was made with.
          barDiaMm: design.config.footingBarMm,
          spacingBMm: f.spacingB,
          spacingLMm: f.spacingL,
          coverMm: design.config.coverMm,
        ),
      ),
      const SizedBox(height: 18),
      const SectionLabel('BEARING', trailing: 'OWN ENGINE'),
      const SizedBox(height: 6),
      SheetValue(
        label: 'Axial  Pu',
        value: f.puKN.toStringAsFixed(1),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: 'Service load',
        // The source is printed, not just stored: a footing sized on the
        // project's global ratio is not sized on its own service load, and its
        // crack width is not checked on one either. The row says so where the
        // number is, because a number with no source beside it reads as
        // measured.
        value: f.serviceFromChain
            ? f.serviceKN.toStringAsFixed(1)
            : '${f.serviceKN.toStringAsFixed(1)} (project ratio, not the chain)',
        unit: unitOf('kN'),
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
        value: design.config.qAllow == null
            ? tr('not entered')
            : design.config.qAllow!.toStringAsFixed(1),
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
        unit: unitOf('mm²'),
      ),
      SheetValue(
        label: 'Steel  As,L',
        value: f.asL.toStringAsFixed(0),
        unit: unitOf('mm²'),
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
      SheetValue(
        label: 'Anchorage used',
        value: f.anchorageMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: 'Dowel state',
        value: f.dowelInTension ? 'tension' : 'compression',
      ),
      if (f.anchorageMm > f.dowelEmbedAvailableMm)
        SheetValue(
          label: 'Anchorage short by',
          value: (f.anchorageMm - f.dowelEmbedAvailableMm).toStringAsFixed(0),
          unit: 'mm',
        ),
      const SizedBox(height: 6),
      Text(
        f.anchorageRoute,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const [
            'IBMPlexSansArabic',
            'NotoSansMath',
            'NotoSansArabic',
          ],
          fontSize: 11,
          height: lineHeight(1.45),
          color: f.anchorageMm > f.dowelEmbedAvailableMm
              ? context.palette.review
              : context.palette.muted,
        ),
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
      ScheduleBlock(
        schedule: footingElementSchedule(
          design.config,
          f,
          nominalMaxAggMm: projectAggregateMm(),
        ),
      ),
    ];
  }
}

/// What the re-design changed, footing by footing: the size it was and the size
/// it is. A button that moves twelve numbers and shows none of them is a button
/// he has to trust; this is the list he can check.
class _Reseeded extends StatelessWidget {
  const _Reseeded({required this.changes});
  final List<
    ({
      String code,
      double oldB,
      double oldL,
      double oldT,
      double newB,
      double newL,
      double newT,
    })
  >
  changes;

  String _size(double b, double l) =>
      '${b.toStringAsFixed(2)} x ${l.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: context.palette.card,
    title: Text(
      tr('Re-designed on the chain\'s load'),
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const [
          'IBMPlexSansArabic',
          'NotoSansMath',
          'NotoSansArabic',
        ],
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: context.palette.ink,
      ),
    ),
    content: SizedBox(
      width: 340,
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final c in changes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 46,
                    child: Text(
                      c.code,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: context.palette.ink,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${_size(c.oldB, c.oldL)} m  \u2192  ${_size(c.newB, c.newL)} m',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontFamilyFallback: const [
                          'IBMPlexSansArabic',
                          'NotoSansMath',
                          'NotoSansArabic',
                        ],
                        fontSize: 11,
                        color: c.newB != c.oldB || c.newL != c.oldL
                            ? MColors.blue500
                            : context.palette.muted,
                      ),
                    ),
                  ),
                  Text(
                    't ${c.oldT.toStringAsFixed(0)} \u2192 ${c.newT.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const [
                        'IBMPlexSansArabic',
                        'NotoSansMath',
                        'NotoSansArabic',
                      ],
                      fontSize: 10,
                      color: c.newT != c.oldT
                          ? MColors.blue500
                          : context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(tr('Close')),
      ),
    ],
  );
}
