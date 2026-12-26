import 'dart:async';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'building_model.dart';
import 'app_state.dart';
import 'project_reads.dart';
import 'app_route.dart';
import 'column_biaxial_check.dart';
import 'column_convergence.dart';
import 'column_brace_checklist.dart';
import 'column_engine.dart';
import 'stiffness_note_text.dart';
import 'column_reference.dart';
import 'column_seismic_checklist.dart';
import 'column_seismic_detail.dart';
import 'family_verdict.dart';
import 'bar_schedules.dart';
import 'design/bar_schedule_table.dart';
import 'design/sheet_scaffold.dart';
import 'dxf/column_dxf.dart';
import 'dxf/dxf_action.dart';
import 'dxf/dxf_document.dart';
import 'design/slab_drawings.dart';
import 'design/element_status.dart';
import 'design/tie_detail_drawing.dart';
import 'design/tokens.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'guide_steps.dart';
import 'report/column_pdf.dart';
import 'report/report_action.dart';
import 'number_input.dart';
import 'seismic_engine.dart' show DuctilityLevel;
import 'stirrup_detail.dart';

// ---- columns --------------------------------------------------------------
// One row per active column and storey group, from the column engine, which is
// rebuilt in the app and checked against the Columns sheet's cached cells; it
// is not the evaluator. The screen opens on the governing row, the one with the
// highest utilisation of either kind, and every number says what it is.
class ColumnScreen extends StatefulWidget {
  const ColumnScreen({super.key, this.model, this.floorsPerGroup});

  /// The building to design. The app passes nothing and the screen builds its
  /// own from the project's loads; a test passes one whose loads make the loop
  /// alternate between two sizes, so the sentence that names those groups can
  /// be read.
  final BuildingModel? model;

  /// How many floors one column group covers. The app takes the project's own;
  /// a test sets it to reach a storey grouping the project's floors do not give,
  /// which is the only way left to drive the loop into an alternation.
  final int? floorsPerGroup;

  @override
  State<ColumnScreen> createState() => _ColumnScreenState();
}

class _ColumnScreenState extends State<ColumnScreen> {
  /// The app's own design, from its own model: the axial load is the two plane
  /// frames' support reactions at that column, each carrying the beam's own
  /// reaction correction factor computed from this model's loads, and the
  /// moments are the joint moments the same frames share with the column. His
  /// sheet has no frame in it, so his rows are shown beside these rather than
  /// underneath them.
  /// The design follows what he typed: the overrides live in the project, so a
  /// section or a load he sets is the one the checks use, and it survives a
  /// restart with the rest of the project.
  /// Computed once when the screen opens, and again only after edits settle.
  ///
  /// This was `late ... = _converge()`, evaluated the first time build touched
  /// it: the whole column design pass - 24 groups, about 0.6 s on a desktop and
  /// seconds on a phone - ran on the main isolate inside the first frame, and
  /// again on every keystroke in a column field. That is the freeze he reported
  /// as the app hanging. Nothing about the numbers changes: the same pass runs,
  /// once, with a short debounce after the last edit.
  ColumnConvergence? _convergence;
  ColumnConvergence get convergence => _convergence ??= _converge();
  ColumnsDesign get design => convergence.design;

  Timer? _settle;

  void _recompute() {
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() => _convergence = _converge());
    });
  }

  Map<String, double> get _overrides {
    final out = <String, double>{};
    for (final g in _base.groups) {
      for (final k in ['b', 'h', 'pu']) {
        final v = AppState.instance.number('columns', '${g.code}:$k', 0);
        if (v > 0) out['${g.code}:$k'] = v;
      }
    }
    return out;
  }

  /// The project's model, not a default one: the column design runs on the
  /// geometry he typed. It used to open on `BuildingModel()`, so changing a span
  /// or a storey height in the project never reached the column numbers - the
  /// screen designed a building that was not his, silently.
  ProjectRead<BuildingModel>? _modelRead;
  BuildingModel get _model => (_modelRead ??= ProjectRead<BuildingModel>(
    () => widget.model ?? AppState.instance.model,
  ))();

  /// The config every design on this screen runs on, built from the project.
  ///
  /// It used to be built here by hand for the convergence and not at all for
  /// `_base`, which was `modelColumnDesign(_model)` - the default ColumnsConfig,
  /// which has no grades on purpose. So `_base` was a refused design with no
  /// groups, `_overrides` walked its empty list, and the section he typed never
  /// reached the screen that typed it.
  ColumnsConfig get _config => columnsConfigFromAppState(
    floorsPerGroup: widget.floorsPerGroup ?? 3,
    braceWallsConcrete: _braceWalls,
    braceSymmetric: _braceSymmetric,
    braceNoLargeOpenings: _braceNoLargeOpenings,
    braceNoSuddenStiffness: _braceNoSuddenStiffness,
    braceUniformLoads: _braceUniformLoads,
  );

  ProjectRead<ColumnsDesign>? _baseRead;
  ColumnsDesign get _base => (_baseRead ??= ProjectRead<ColumnsDesign>(
    () => modelColumnDesign(
      _model,
      _config,
      const {},
      null,
      null,
      const {},
      null,
      AppState.instance.lateralCasesForFrame,
    ),
  ))();

  @override
  void dispose() {
    _settle?.cancel();
    // Leaving the screen writes what was typed, not on a debounce that a kill
    // can outrun.
    AppState.instance.flush();
    super.dispose();
  }

  /// Analyse, design, re-solve on the sections the design chose, until a pass
  /// changes nothing. The screen refuses a design from a pass that did not
  /// settle: a design whose moments came from sections it no longer uses is the
  /// defect his workbook had, and printing it with a warning would be the same
  /// defect with a note on it.
  double get _groundHeight {
    final h = _model.storeyHeights;
    return h != null && h.isNotEmpty ? h.first : _model.storeyHeightM;
  }

  double get _typicalHeight {
    final h = _model.storeyHeights;
    return h != null && h.isNotEmpty ? h.last : _model.storeyHeightM;
  }

  ColumnConvergence _converge() => convergeColumns(
    _model,
    overrides: _overrides,
    // The project's concrete, steel, cover and geometry - the same config the
    // base design uses, so the two cannot disagree.
    config: _config,
  );

  void _set(String code, String key, double v) {
    AppState.instance.touch('columns', '$code:$key', v);
    setState(() {});
    _recompute();
  }

  /// cl 6-4-2: the user's own confirmations, one row at a time. The code cannot
  /// check any of these from the model, so nothing is pre-ticked - an unticked
  /// condition keeps the column on the unbraced limits.
  bool _braceWalls = false;
  bool _braceSymmetric = false;
  bool _braceNoLargeOpenings = false;
  bool _braceNoSuddenStiffness = false;
  bool _braceUniformLoads = false;

  late int _selected = _governingRow();
  int _tab = 0;

  int _governingRow() {
    var best = 0;
    var worst = -1.0;
    for (var i = 0; i < design.groups.length; i++) {
      final g = design.groups[i];
      final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
      if (u > worst) {
        worst = u;
        best = i;
      }
    }
    return best;
  }

  ColumnGroupResult get _row => design.groups[_selected];

  /// His printed row for the selected column and group.
  ///
  /// The codes do line up: his site numbering and the app's both run i-major
  /// over the same zero-based grid, so his C8 is the app's C8. What differs
  /// between the two rows is the design, not the column: his upper group at
  /// C8 is 300 x 300 where the app keeps 500 x 500, because his sheet shrinks
  /// the section down the building and the app's engine carries it down.
  ColumnReferenceRow? get _ref {
    for (final r in columnReference) {
      if (r.code == _row.code) return r;
    }
    return null;
  }

  double get _worstUtil {
    final g = _row;
    return g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
  }

  @override
  Widget build(BuildContext context) {
    return SheetScaffold(
      // A value the project has not set is not a design: the strip names it
      // and the state chip reads INVALID INPUT.
      unsetInputs: [
        ...coverReadinessFromAppState().unset,
        // f_cu and f_y: the engine would design on its own 30/400 otherwise.
        ...materialsFromAppState().unset,
      ],
      title: tr('Columns'),
      subtitle: tr('COLUMNS / STOREY GROUPS'),
      // The header word is the shared vocabulary's, from the family every group
      // produces: a failure anywhere is not hidden by the row on screen, and a
      // family that disclaims its model is PARTIAL, not a pass.
      stateWord: ElementStatus.fromFamily(
        FamilyVerdict.of(design.groups.map(_statusOf)),
      ).label(),
      stateColor: ElementStatus.fromFamily(
        FamilyVerdict.of(design.groups.map(_statusOf)),
      ).colour(context),
      tabs: [tr('GROUPS'), tr('DETAIL'), tr('CHECKS AND TESTS')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        // The guide is content about this sheet's own steps, not a general
        // action: named where a reader looks for content, not a book icon in a
        // row of four.
        GuideRow(
          title: 'Column guide',
          subtitle: 'ECP 203/2025 · every step, its clause and its page',
          onTap: () => Navigator.of(context).push(
            appRoute<void>(
              (_) => GuideStepsScreen(
                title: tr('Column guide'),
                subtitle: tr(
                  'ECP 203/2025 · every step, its clause and its page',
                ),
                steps: columnGuideStepData(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        // A column the plan placed off the grid is in the model and drawn in the
        // 3D, and it is not designed here. Saying so is the difference between a
        // column that is waiting for a frame and a column that silently is not
        // there - and the plan is where he looks to see what he has.
        if ((AppState.instance.model.drawnColumns ?? const []).isNotEmpty) ...[
          NoticeStrip(
            text: trf(
              'The plan placed {0} off the grid: {1}. They are in the model and '
              'drawn in the 3D, and they are not designed on this sheet: no '
              'frame carries them. The frames are one plane per grid line, and '
              'the beams run on the grid, so no beam reaches these.',
              [
                (AppState.instance.model.drawnColumns!.length == 1)
                    ? tr('one column')
                    : trf('{0} columns', [
                        '${AppState.instance.model.drawnColumns!.length}',
                      ]),
                [
                  for (final c in AppState.instance.model.drawnColumns!)
                    '${c.id} at ${c.xM.toStringAsFixed(2)}, '
                        '${c.yM.toStringAsFixed(2)}',
                ].join(' · '),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        ..._body(),
      ],
    );
  }

  /// The screen's content for the project that is actually loaded.
  ///
  /// A project with no storeys and no spans has no column at any grid point, so
  /// there is no group to select and nothing to design. The screen used to read
  /// the first group of an empty list and fall over: the app closed on a new
  /// project, which is the one moment a reader has done nothing wrong yet.
  List<Widget> _body() {
    if (design.groups.isEmpty) {
      // The seismic classification is an answer about the project, not about a
      // designed column: it is what the columns will be detailed against when
      // they exist. Kept inside the groups tab, it was unreachable on exactly
      // the project where a reader has a frame to classify and no design yet,
      // so it renders here too.
      return [
        NoticeStrip(
          text: tr(
            'No column is designed yet: this project has no spans or no storeys. Set the plan and the floors, and every grid point brings its column here.',
          ),
        ),
        const SizedBox(height: 10),
        const _ColumnSeismicControl(),
      ];
    }
    if (_tab == 0) return _groups();
    if (_tab == 1) return _detail();
    if (design.groups.isEmpty) return _groups();
    return [
      VerificationTab(
        sheet: columnVerification(_row, lambdaLimit: design.config.lambdaLimit),
      ),
    ];
  }

  /// This group's seismic detailing, held to the clause the frame's grade
  /// selects: cl 6-8-2-2-3, p.6-84 for limited ductility, cl 6-8-2-3-2, p.6-87
  /// for adequate. The grade comes from the seismic screen and nowhere else,
  /// and the two beam diameters are the project's own - the largest bar
  /// through the joint is what item (ب) of the adequate clause counts.
  ColumnSeismicDetail _seismicDetail(ColumnGroupResult g) =>
      columnSeismicDetail(
        seismic: AppState.instance.columnSeismic,
        grade: AppState.instance.frameDuctility,
        bMm: g.bMm,
        hMm: g.hMm,
        clearHeightMm: g.clearHeightM * 1000,
        barDiaMm: g.barDiaMm,
        stirrupDiaMm: g.stirrupDiaMm,
        fyMpa: materialsFromAppState().fy ?? 0,
        fcuMpa: materialsFromAppState().fcu ?? 0,
        puKN: g.puKN,
        barsOnFaceB: g.barsPerFaceB,
        barsOnFaceH: g.barsPerFaceH,
        tieEndMm: g.stirrupEndMm,
        tieMidMm: g.stirrupMidMm,
        confineLengthMm: g.confineLengthMm,
        beamBarDiaMm: math.max(
          beamBottomBarMmFromAppState(),
          beamTopBarMmFromAppState(),
        ),
      );

  /// One tap and this group's sheet exists as a PDF, named after his project.
  Widget _reportButton(ColumnGroupResult g) {
    final project = AppState.instance.projectName;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
        label: Text(tr('PDF report for this group')),
        onPressed: _making ? null : () => _makeReport(g, project),
      ),
    );
  }

  /// One tap and this group's shop drawing exists as a DXF: the elevation, the
  /// section, the bars, the links and the dimensions, on layers an AutoCAD user
  /// can freeze and plot one by one.
  Widget _dxfButton(ColumnGroupResult g) {
    final project = AppState.instance.projectName;
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.architecture_outlined, size: 18),
        label: Text(tr('DXF shop drawing for this group')),
        onPressed: _making ? null : () => _makeDxf(g, project),
      ),
    );
  }

  Future<void> _makeDxf(ColumnGroupResult g, String? project) async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final name = project ?? 'Default model (demo)';
      final saved = await DxfAction.save(
        fileName: DxfAction.fileName('Column ${g.code}', name),
        build: () async => dxfBytes(
          ColumnDxf.fromGroup(
            group: g,
            config: design.config,
            projectName: name,
            revision: 'A',
            date: DateTime.now(),
            isDemo: project == null,
          ).build(),
        ),
      );
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Could not make the file: {0}', ['$e']))),
      );
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  bool _making = false;

  /// Whether the sheet is explaining itself. The narration - how the analysis
  /// settled, what the frame basis is, why the strip says REVIEW - is worth
  /// keeping and is not worth putting between the engineer and his numbers: it
  /// sits behind one line, one tap away.
  bool _notesOpen = false;

  Future<void> _makeReport(ColumnGroupResult g, String? project) async {
    setState(() => _making = true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final name = project ?? 'Default model (demo)';
      final saved = await ReportAction.save(
        fileName: ReportAction.fileName('Column ${g.code}', name),
        build: () => ColumnPdfReport(
          lang: AppState.instance.documentLanguage,
          projectName: name,
          revision: 'A',
          date: DateTime.now(),
          config: design.config,
          group: g,
          isDemo: project == null,
        ).build(),
      );
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Saved: {0}', [saved.path]))),
      );
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(trf('Could not make the file: {0}', ['$e']))),
      );
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  /// The one line the narration hides behind: how the analysis settled, what the
  /// frame basis is, and why the strip says REVIEW. Closed by default, because
  /// none of it answers the question the engineer opened the screen with - is it
  /// safe, what size, what steel.
  Widget _notesRow() => GestureDetector(
    onTap: () => setState(() => _notesOpen = !_notesOpen),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.palette.fill.withValues(alpha: 0.12)),
        color: context.palette.fill.withValues(alpha: 0.03),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 15, color: context.palette.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('How this was computed'),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: context.palette.ink,
              ),
            ),
          ),
          Icon(
            _notesOpen ? Icons.expand_less : Icons.expand_more,
            size: 18,
            color: context.palette.muted,
          ),
        ],
      ),
    ),
  );

  /// The pass count, whether it settled, and whether the moments the design was
  /// built on came from the sections it adopted.
  Widget _convergenceLine(List<ColumnGroupResult> groups) {
    final c = convergence;
    final ok = c.converged;
    // A refused design says what it is missing, in the sentence the loop wrote:
    // the cover card, the material, the load. It is not a pass count with a
    // caveat on it, and there is no tally under it, because a size printed
    // beside a refusal is read as a design.
    final text =
        c.refusal ??
        (ok
            ? trf(
                'Analysis and design settled in {0} passes; the moments come from the sections the design '
                'adopted, so they are FRESH.',
                ['${c.passCount}'],
              )
            : trf(
                'NOT CONVERGED after {0} passes: the design moved {1} columns in the last pass, so its moments '
                'come from sections it no longer uses and the design is refused, not shown with a caveat.',
                [
                  '${c.passCount}',
                  '${c.passes.isEmpty ? 0 : c.passes.last.moved}',
                ],
              ));
    // The distribution is over the rows this strip sits above, not over the
    // columns behind them: a man reads the strip and then counts the list, and
    // the two must be the same population.
    final tally = groupSizeTally(groups);
    final sizes = tally.entries
        .map(
          (e) => trf('{0} at {1}', [
            isArabic ? '\u2068${e.value}\u2069' : '${e.value}',
            isArabic ? '\u2068${e.key}\u2069' : e.key,
          ]),
        )
        .join(isArabic ? '، ' : ', ');
    final stale = groups
        .where((g) => !c.isFresh(g.code.split('-').first))
        .length;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: (ok ? context.palette.pass : context.palette.review).withValues(
          alpha: 0.10,
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: (ok ? context.palette.pass : context.palette.review)
              .withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text,
            softWrap: true,
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.4),
              color: ok ? context.palette.pass : context.palette.review,
            ),
          ),
          if (c.refusal == null) ...[
            const SizedBox(height: 4),
            Text(
              trf(
                '{0} groups from {1} columns. Sizes over the {2} groups: {3}. Highest bending utilisation {4}. '
                '{5} of {6} groups STALE.',
                [
                  '${groups.length}',
                  '${c.sectionsMm.length}',
                  '${groups.length}',
                  sizes,
                  sym(c.maxBendingUtilisation.toStringAsFixed(3)),
                  '$stale',
                  '${groups.length}',
                ],
              ),
              textAlign: TextAlign.start,
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9.5,
                height: lineHeight(1.4),
                color: context.palette.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// What one column group row claims, in the four classes: a utilisation over
  /// 1.0 or a size that does not carry its own demand is a FAIL; a cover below
  /// the fire requirement is a REVIEW; a row that passes the arithmetic but has
  /// no verified code model is OPEN, never CLEAN.
  String _statusOf(ColumnGroupResult g) =>
      columnGroupStatus(g, fireCoverPass: design.fireCoverPass);

  /// Why the strip says REVIEW, in words, when every row says the same thing.
  ///
  /// Only one reason is named here, and only when it is the whole population:
  /// the cover. If a row is a REVIEW for another reason, or the rows disagree,
  /// nothing is added and the row's own sentence stands on its own.
  String? _reviewReason() {
    final statuses = design.groups.map(_statusOf).toList();
    if (statuses.isEmpty) return null;
    const cover = 'REVIEW: cover below the fire requirement';
    if (!statuses.every((s) => s == cover)) return null;
    final c = coverInputsFromAppState();
    return trf(
      'Every group is REVIEW for one reason, and it is the cover, not the section: '
      '{0} mm provided against the {1} mm \u2068جدول 2-28\u2069 asks at {2} h. The arithmetic of '
      'each section passes; the cover is short.',
      [
        sym(c.columnMm.toStringAsFixed(0)),
        sym(c.column.fireMinimumMm.toStringAsFixed(0)),
        sym(c.periodText),
      ],
    );
  }

  Widget _reasonLine(String text) => Text(
    text,
    textAlign: TextAlign.start,
    textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 9.5,
      height: lineHeight(1.4),
      color: context.palette.muted,
    ),
  );

  List<Widget> _groups() {
    final groups = design.groups;
    final c = convergence;
    return [
      // The reason a column needs review is not detail and does not live behind
      // the "how was this computed" disclosure: it is why REVIEW is on the
      // card. One line, the worst pair, and the building the design is for
      // under it. The full list stays in the column's own tab.
      if (c.cycles.isNotEmpty) ...[
        _reasonLine(
          trf(
            '{0} alternates between {1} mm and {2} mm; the design did not '
            'settle on one section.',
            [
              c.cycles.keys.first,
              '${c.cycles[c.cycles.keys.first]!.$1}',
              '${c.cycles[c.cycles.keys.first]!.$2}',
            ],
          ),
        ),
        const SizedBox(height: 4),
      ],
      // The cover on this line is the number the design used, in mm. It was
      // printed as the field object itself, so the sheet said
      // "cover Instance of 'CoverField' mm": a number a man reads as a design
      // cannot be a debug toString. A cover card with nothing entered has no
      // number to print, so the line says that instead of printing a
      // placeholder as if it were his.
      _reasonLine(
        coverReadinessFromAppState().unset.any(
              (u) => u.toLowerCase().contains('column'),
            )
            ? trf(
                'Designed for {0} storeys: {1} m at the ground floor, {2} m '
                'typical; the cover card has no column cover entered, so none '
                'is shown.',
                [
                  '${_model.floors}',
                  _groundHeight.toStringAsFixed(2),
                  _typicalHeight.toStringAsFixed(2),
                ],
              )
            : trf(
                'Designed for {0} storeys: {1} m at the ground floor, {2} m '
                'typical, cover {3} mm.',
                [
                  '${_model.floors}',
                  _groundHeight.toStringAsFixed(2),
                  _typicalHeight.toStringAsFixed(2),
                  coverInputsFromAppState().column.mm.toStringAsFixed(0),
                ],
              ),
      ),
      // The review reason is not printed here. It is printed once, under the
      // verdict strip that says REVIEW - beside the word that raises the
      // question, not above a row where the reader has not met the word yet.
      const SizedBox(height: 6),
      _notesRow(),
      if (_notesOpen) ...[
        const SizedBox(height: 6),
        _convergenceLine(groups),
        const SizedBox(height: 4),
        _basisLine(),
        // The review reason is not repeated here either. It is printed once,
        // under the verdict strip, where the word REVIEW is: that is the line
        // that raises the question. It used to be printed twice - once above
        // this row and once under the strip - and the sheet said the same
        // sentence twice, one screen apart.
      ],
      const SizedBox(height: 6),
      SectionLabel(
        trf('{0} GROUPS', ['${groups.length}']),
        trailing: tr('tap a row'),
      ),
      const SizedBox(height: 8),
      FamilyVerdictStrip(
        verdict: FamilyVerdict.of(groups.map(_statusOf)),
        label: trf('{0} groups', ['${groups.length}']),
      ),
      // What the word above is about. A reader who sees REVIEW over a card that
      // says the design settled will take it for doubt about the sections, so
      // the reason is printed: on this screen it is the cover, every group, at
      // the same 25 against 40 his own sheet prints.
      if (_reviewReason() != null) ...[
        const SizedBox(height: 4),
        Text(
          _reviewReason()!,
          textAlign: TextAlign.start,
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.muted,
          ),
        ),
      ],
      // The classification the three seismic rules wait on, and the rule the
      // engine does not implement, both said on the surface and not only in the
      // register.
      const _ColumnSeismicControl(),
      for (var i = 0; i < groups.length; i++) _groupRow(i, groups[i]),
      const SizedBox(height: 14),
      Text(
        tr(
          'The list opens on the governing row: the group with the higher of its two utilisations.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
    ];
  }

  /// FRESH or STALE on the row's own moment: whether the frame that produced it
  /// was solved on the section this row ends up with.
  Widget _freshChip(String code) {
    final fresh = convergence.isFresh(code);
    final tone = fresh ? context.palette.pass : context.palette.review;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: tone.withValues(alpha: 0.45)),
      ),
      child: Text(
        fresh ? tr('FRESH') : tr('STALE'),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 8,
          letterSpacing: track(0.6),
          fontWeight: FontWeight.w700,
          color: tone,
        ),
      ),
    );
  }

  /// Rule: the frame's limits travel with its numbers. Wherever a frame moment is
  /// read, the basis is beside it.
  Widget _basisLine() => Text(
    tr(
      'Frame basis: a 2-D frame in the plane of each grid line, gross EI, fixed base, envelope over '
      'pattern loading. Interior supports are the soft end of what a 3-D frame would give.',
    ),
    textAlign: TextAlign.start,
    textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
    style: TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 9,
      height: lineHeight(1.4),
      color: context.palette.mutedDeep,
    ),
  );

  Widget _groupRow(int i, ColumnGroupResult g) {
    final selected = i == _selected;
    final u = g.axialUtil > g.bendingUtil ? g.axialUtil : g.bendingUtil;
    final tone = u > 1.0 ? context.palette.fail : context.palette.review;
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
                g.code,
                maxLines: 1,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trf('{0} × {1}   ·   {2}   ·   {3}', [
                      _n(g.bMm),
                      _n(g.hMm),
                      trf('{0} bars', ['${g.barCount}']),
                      sym('${g.steelPct.toStringAsFixed(2)} %'),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10.5,
                      color: context.palette.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    trf('group {0}   ·   {1} m', [
                      '${g.group}',
                      g.groupHeightM.toStringAsFixed(2),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 8.5,
                      letterSpacing: track(0.8),
                      color: context.palette.mutedDeep,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // The tie on the row itself: what a man buying steel needs
                  // from the list without opening the detail - the bar, the two
                  // spacings, how many, and how long each one is cut.
                  Text(
                    trf('tie {0} @ {1}/{2}   ·   {3} no.   ·   {4} m', [
                      sym('Ø${mm(g.tie.diaMm)}'),
                      sym(mm(g.tie.spacingMidMm)),
                      sym(mm(g.tie.spacingEndMm)),
                      sym('${g.tie.count}'),
                      sym(g.tie.cutLengthM.toStringAsFixed(2)),
                    ]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 8.5,
                      color: context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
            _freshChip(g.code),
            const SizedBox(width: 8),
            Text(
              u.toStringAsFixed(3),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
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

  /// Two methods, two numbers, neither presented as the answer.
  ///
  /// Ours is the joint moment out of a 2-D frame solve: the column takes what
  /// the joint cannot pass to the beams and to the columns above and below. His
  /// is the beam's own end moment at that support, from a continuous-beam
  /// three-moment solution enveloped over four pattern cases, handed to the
  /// column whole. The two differ by an order of magnitude at an interior
  /// support and that is a property of the methods, not an error in either.
  Widget _twoMethods(ColumnGroupResult g) {
    final his = hisBeamEndMoments[g.code];
    if (his == null) {
      // The block stays and says which number it is waiting for: a block that
      // vanishes reads as "nothing to report" instead of "one of the two
      // methods has no moment to show".
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          tr(
            'Two methods: the beam\'s end moment at this support is not '
            'computed, so only the frame solve is shown',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.45),
            color: context.palette.muted,
          ),
        ),
      );
    }
    final line = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 9.5,
      height: lineHeight(1.45),
      color: context.palette.muted,
    );
    final strong = line.copyWith(color: context.palette.inkSoft);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.palette.fill.withValues(alpha: 0.10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('Two methods, two numbers. Neither is the answer to the other.'),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: strong,
          ),
          const SizedBox(height: 4),
          Text(
            trf('This app, frame joint moment: Mx {0}, My {1} kN·m.', [
              sym(g.mxKNm.toStringAsFixed(1)),
              sym(g.myKNm.toStringAsFixed(1)),
            ]),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: line,
          ),
          Text(
            trf('His sheet, beam-end moment: Mx {0}, My {1} kN·m.', [
              sym(his.mx.toStringAsFixed(1)),
              sym(his.my.toStringAsFixed(1)),
            ]),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: line,
          ),
          Text(
            trf(
              'Difference: Mx {0}, My {1} kN·m. Frame equilibrium designs this app; the beam-end '
              'moment is shown as the other method.',
              [
                sym((his.mx - g.mxKNm).abs().toStringAsFixed(1)),
                sym((his.my - g.myKNm).abs().toStringAsFixed(1)),
              ],
            ),
            textAlign: TextAlign.start,
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            style: line,
          ),
        ],
      ),
    );
  }

  List<Widget> _detail() {
    final g = _row;
    // The four-part shape: what this is and what it resolved to, then what drove
    // it, then what it decided, then the detail. A designer reads the top two
    // blocks for the decision and only comes down here for the rest.
    return [
      _Hero(g: g, util: _worstUtil),
      const SizedBox(height: 10),
      ColumnBraceChecklist(
        config: ColumnsConfig(
          braceWallsConcrete: _braceWalls,
          braceSymmetric: _braceSymmetric,
          braceNoLargeOpenings: _braceNoLargeOpenings,
          braceNoSuddenStiffness: _braceNoSuddenStiffness,
          braceUniformLoads: _braceUniformLoads,
        ),
        onChanged: (code, v) {
          setState(() {
            switch (code) {
              case '6-4-2 · و':
                _braceWalls = v;
              case '6-4-2 · ١':
                _braceSymmetric = v;
              case '6-4-2 · ٢':
                _braceNoLargeOpenings = v;
              case '6-4-2 · ٣':
                _braceNoSuddenStiffness = v;
              case '6-4-2 · ٤':
                _braceUniformLoads = v;
            }
          });
          _recompute();
        },
      ),
      const SizedBox(height: 10),
      // One row per requirement of the clause the grade selects, each with its
      // page. This is the block the todo was about: the detailing was in the
      // engine as a spacing and on the screen as a sentence.
      ColumnSeismicChecklist(detail: _seismicDetail(g)),
      const SizedBox(height: 10),
      _reportButton(g),
      const SizedBox(height: 8),
      _dxfButton(g),
      const SizedBox(height: 14),
      _twoMethods(g),
      const SizedBox(height: 24),
      const SizedBox(height: 24),
      if (_ref != null) ...[
        SectionLabel(
          tr('HIS SHEET, BUILD374, FROZEN'),
          trailing: tr('not current'),
        ),
        const SizedBox(height: 4),
        SheetValue(
          label: tr('Section'),
          value: sizePair(_n(_ref!.b), _n(_ref!.h)),
        ),
        if (hisBuild399Sections[_ref!.code] case final now?)
          SheetValue(
            label: tr('His current file, build399'),
            value: sizePair(_n(now.b), _n(now.h)),
          ),
        SheetValue(
          label: tr('Axial utilisation  Pd / P cap'),
          value: _ref!.axialUtil.toStringAsFixed(3),
        ),
        SheetValue(
          label: tr('Bending utilisation  max of the two axes'),
          value: _ref!.bendingUtil.toStringAsFixed(3),
        ),
        SheetValue(
          label: tr('Governing (derived)'),
          value: _ref!.governing.toStringAsFixed(3),
        ),
        SheetValue(label: tr('Rebar'), value: _ref!.rebar),
        SheetValue(
          label: tr('As provided'),
          value: _ref!.asProvided.toStringAsFixed(0),
          unit: unitOf('mm²'),
        ),
        const SizedBox(height: 6),
        Text(
          design.config.fireCoverRequired <= 0
              // No period in the project, or a period whose row is not
              // transcribed: no requirement, so no verdict either. "Against
              // 0 mm" would read as a check that passed on nothing.
              ? tr(
                  'No fire period is set, so the fire cover is not checked '
                  'against جدول 2-28',
                )
              : trf(
                  'Cover, our own check: {0} mm against {1} mm required for {2} h ({4}). {3}',
                  [
                    design.config.coverMm.toStringAsFixed(0),
                    design.config.fireCoverRequired.toStringAsFixed(0),
                    design.config.fireHours?.toString() ?? tr('not set'),
                    design.fireCoverPass ? tr('Passes.') : tr('Fails.'),
                    arName('جدول\u00A02-28'),
                  ],
                ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: design.fireCoverPass
                ? context.palette.pass
                : context.palette.review,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'His row for the same column and group, as his file prints it. The codes line up because both '
            'number the grid the same way, so this is the same column and the difference is the method. '
            'His sheet has no frame in it: on the solid-slab system it takes the edge column moment as the '
            'beam\'s simple-span wL squared over 8 straight through, and gives an interior column none at '
            'all, so this interior column\'s design moment is its minimum-eccentricity floor. This card '
            'takes the joint moment the plane frame shares with the column. Two methods, not two frames '
            'disagreeing.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.mutedDeep,
          ),
        ),
        const SizedBox(height: 24),
      ],
      SectionLabel(tr('WHAT IT DECIDED'), trailing: 'OWN ENGINE'),
      const SizedBox(height: 4),
      // The check the size carries: the size, the demand at that size and the
      // capacity at that size, so the division is on the page and the row can
      // be caught out if it is wrong.
      SheetValue(
        label: tr('Published size  b × h'),
        value: '${g.bMm.round()} × ${g.hMm.round()}',
        unit: 'mm',
        state: tr(
          g.publishedCarriesDemand ? 'CARRIES ITS DEMAND' : 'DOES NOT CARRY',
        ),
        stateColor: g.publishedCarriesDemand
            ? context.palette.pass
            : context.palette.fail,
        valueColor: g.publishedCarriesDemand ? null : context.palette.fail,
      ),
      SheetValue(
        label: tr('Demand at that size  Pd'),
        value: g.pdKN.toStringAsFixed(1),
        unit: unitOf('kN'),
      ),
      SheetValue(
        label: tr('Capacity at that size  P cap'),
        value: g.pCapKN.toStringAsFixed(1),
        unit: unitOf('kN'),
      ),
      if (!g.publishedCarriesDemand)
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            trf(
              'The published size does not carry its own demand: at {0} × {1} mm the demand asks for '
              '{2} × {3} mm, and the capacity at the published size is {4} kN against a demand of {5} kN '
              'at that same size. The row below is a decision, not a result.',
              [
                g.bMm.round().toString(),
                g.hMm.round().toString(),
                g.requiredBAtSizeMm.round().toString(),
                g.requiredHAtSizeMm.round().toString(),
                g.pCapKN.toStringAsFixed(1),
                g.pdKN.toStringAsFixed(1),
              ],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.4),
              color: context.palette.fail,
            ),
          ),
        ),
      SheetValue(
        label: tr('Axial utilisation  Pd / P cap'),
        value: g.axialUtil.toStringAsFixed(3),
        state: tr(g.axialUtil > 1.0 ? 'OVER 1.0' : 'UNDER 1.0'),
        stateColor: g.axialUtil > 1.0
            ? context.palette.fail
            : context.palette.review,
        valueColor: g.axialUtil > 1.0 ? context.palette.fail : null,
      ),
      SheetValue(
        label: tr('Bending utilisation  max of the two axes'),
        value: g.bendingUtil.toStringAsFixed(3),
        state: tr(g.bendingUtil > 1.0 ? 'OVER 1.0' : 'UNDER 1.0'),
        stateColor: g.bendingUtil > 1.0
            ? context.palette.fail
            : context.palette.review,
        valueColor: g.bendingUtil > 1.0 ? context.palette.fail : null,
      ),
      SheetValue(
        label: tr('Steel provided  As'),
        value: g.asProvidedMm2.toStringAsFixed(0),
        unit: unitOf('mm²'),
      ),
      SheetValue(
        label: tr('Steel minimum  As,min'),
        value: g.asMinMm2.toStringAsFixed(0),
        unit: unitOf('mm²'),
      ),
      SheetValue(
        label: tr('Steel ratio'),
        value: g.steelPct.toStringAsFixed(2),
        unit: '%',
      ),
      const SizedBox(height: 10),
      _fireBlock(g),
      if (g.sizeCarriedByStep)
        Padding(
          padding: EdgeInsets.only(top: 2, bottom: 2),
          child: Text(
            tr(
              'The size settled one grid step up: the damped step came to rest on a size whose own demand '
              'asked for the next step, and the loop took that step rather than publishing the size it '
              'rested on. What is printed is the size its demand asks for at that size.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.4),
              color: context.palette.muted,
            ),
          ),
        ),
      if (g.sizeFromRowAbove)
        Padding(
          padding: EdgeInsets.only(top: 2, bottom: 2),
          child: Text(
            tr(
              'Section raised to the group above: this group sized smaller on its own load and was lifted '
              'to the size of the group above it, because a column is not detailed smaller than the one '
              'over it.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10,
              height: lineHeight(1.4),
              color: context.palette.muted,
            ),
          ),
        ),
      Text(
        tr(
          'Axial is the magnified load Pd over the axial capacity, which is the ratio his sheet prints; '
          'Pd carries the slenderness amplification, so Pu over the capacity would read lower and wrong. '
          'Bending is the larger of Mx over Mcap x and My over Mcap y, not a biaxial interaction surface, '
          'and it is not presented as one.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.mutedDeep,
        ),
      ),
      const SizedBox(height: 10),
      SheetValue(
        label: tr('Stirrup spacing, middle'),
        value: g.stirrupMidMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: tr('Stirrup spacing, ends'),
        value: g.stirrupEndMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(
        label: tr('Confinement length'),
        value: g.confineLengthMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      SheetValue(label: tr('Stirrup count'), value: '${g.stirrupCount}'),
      SheetValue(
        label: tr('Tie cut length, one'),
        value: g.tie.cutLengthMm.toStringAsFixed(0),
        unit: 'mm',
      ),
      const SizedBox(height: 24),
      _editBlock(g),
      SectionLabel(
        tr('THE DETAIL'),
        trailing: trf('{0} · group {1}', [g.code, g.group.toString()]),
      ),
      const SizedBox(height: 10),
      Container(
        height: 200,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: ColumnSectionDrawing(
          bMm: g.bMm,
          hMm: g.hMm,
          bars: g.barCount,
          // Where the bars go is the design's own distribution, not a count the
          // painter spreads: a 6-bar column is 3 on each long face, not 4.
          barsPerFaceB: g.barsPerFaceB,
          barsPerFaceH: g.barsPerFaceH,
          barDiaMm: g.barDiaMm,
          stirrupDiaMm: g.stirrupDiaMm,
          linkSpacingMm: g.stirrupEndMm,
          linkSpacingMidMm: g.stirrupMidMm,
          // The cover is the design's, not this drawing's default: the tie has
          // to sit where the engine put it or the picture is of another column.
          coverMm: design.config.coverMm,
        ),
      ),
      const SizedBox(height: 18),
      _tieBlock(g),
      const SizedBox(height: 16),
      SheetValue(
        label: tr('Axial  Pu'),
        value: g.puKN.toStringAsFixed(1),
        unit: unitOf('kN'),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 4),
        child: Text(
          tr(
            'Pu is the beam line\'s own support reaction at this column, the largest any load pattern '
            'puts there, times the beam\'s reaction correction factor. The joint moments below are the '
            '3D frame\'s - one space frame for the whole building - and it is what says how each joint '
            'shares.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.mutedDeep,
          ),
        ),
      ),
      // The moment the frame gives each storey, so the group cannot read as one
      // number repeated down the building.
      if (g.mxByStoreyKNm.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            trf('Mx by storey, bottom first: {0} kN·m', [
              g.mxByStoreyKNm.map((m) => m.toStringAsFixed(1)).join('  /  '),
            ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              height: lineHeight(1.35),
              color: context.palette.ink,
            ),
          ),
        ),
      if (g.myByStoreyKNm.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            trf('My by storey, bottom first: {0} kN·m', [
              g.myByStoreyKNm.map((m) => m.toStringAsFixed(1)).join('  /  '),
            ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              height: lineHeight(1.35),
              color: context.palette.ink,
            ),
          ),
        ),
      // What the moments above were solved on. Under the rows, because it
      // describes the numbers and not the card: a moment from a frame of one
      // stiffness is not a moment from a frame of another, and the reader is
      // owed the difference rather than a tooltip.
      if (g.mxByStoreyKNm.isNotEmpty || g.myByStoreyKNm.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            pickText(
              stiffnessCardLine(
                design.config.columnStiffnessFactor,
                design.config.beamStiffnessFactor,
                arabic: true,
              ),
              stiffnessCardLine(
                design.config.columnStiffnessFactor,
                design.config.beamStiffnessFactor,
              ),
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.35),
              color: context.palette.muted,
            ),
          ),
        ),
      SheetValue(
        label: tr('Joint moment  Mx'),
        value: g.mxKNm.toStringAsFixed(2),
        unit: unitOf('kN·m'),
      ),
      SheetValue(
        label: tr('Joint moment  My'),
        value: g.myKNm.toStringAsFixed(2),
        unit: unitOf('kN·m'),
      ),
      SheetValue(
        label: tr('Design moment  Md x'),
        value: g.mdXKNm.toStringAsFixed(2),
        unit: unitOf('kN·m'),
      ),
      SheetValue(
        label: tr('Design moment  Md y'),
        value: g.mdYKNm.toStringAsFixed(2),
        unit: unitOf('kN·m'),
      ),
      // Where the design moment comes from, said where it is read. It is the
      // app's own frame analysis, and his sheet has no such cell: his rule takes
      // the edge column as wL squared over 8 and gives an interior column none.
      // His number is beside it for comparison and decides nothing.
      Padding(
        padding: const EdgeInsets.only(top: 2, bottom: 6),
        child: Text(
          tr(
            'The design moment comes from the app\'s frame analysis: the joint moment the plane frame '
            'shares with the column, then the second-order term. His sheet has no such cell, so there '
            'is no clause to cite. It takes the edge column as wL squared over 8 and gives an interior '
            'column none.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.mutedDeep,
          ),
        ),
      ),
      if (_ref != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            trf('His sheet, comparison only: Mx {0}, My {1} kN·m', [
              _ref!.mx.toStringAsFixed(1),
              _ref!.my.toStringAsFixed(1),
            ]),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.4),
              color: context.palette.muted,
            ),
          ),
        ),
      _biaxialCrossCheck(g),
      SheetValue(
        label: tr('Slenderness  lambda'),
        value: g.lambda.toStringAsFixed(2),
      ),
      const SizedBox(height: 10),
      SheetValue(
        label: tr('Main steel'),
        value: g.mainSteelKg.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: tr('Stirrup steel'),
        value: g.stirrupSteelKg.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: tr('Concrete'),
        value: g.concreteM3.toStringAsFixed(3),
        unit: 'm³',
      ),
      SheetValue(
        label: tr('Main steel'),
        value: g.mainSteelKg.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: tr('Stirrup steel'),
        value: g.stirrupSteelKg.toStringAsFixed(1),
        unit: 'kg',
      ),
      SheetValue(
        label: tr('Concrete'),
        value: g.concreteM3.toStringAsFixed(3),
        unit: 'm³',
      ),
      const SizedBox(height: 18),
      // The same six columns every other element prints. The counts here are the
      // group's own: the bars per column, and the links over its height.
      ScheduleBlock(
        schedule: columnElementSchedule(
          g,
          fcu: materialsFromAppState().fcu,
          fy: materialsFromAppState().fy,
          coverMm: coverInputsFromAppState().columnMm,
          nominalMaxAggMm: projectAggregateMm(),
        ),
      ),
    ];
  }

  /// The tie as a detail: its shape, its hook, its dimensions, and the schedule
  /// row that carries its length, its count and its weight.
  ///
  /// Every number here is read from [ColumnGroupResult.tie], the same object the
  /// engine quantified this group with, so the drawing, the table and the
  /// "Stirrup steel" line above cannot print three different answers.
  Widget _tieBlock(ColumnGroupResult g) {
    final t = g.tie;
    final note = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 9,
      height: lineHeight(1.5),
      color: context.palette.mutedDeep,
    );
    return Column(
      key: const ValueKey('tie-block'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(tr('THE TIE'), trailing: 'OWN ENGINE'),
        const SizedBox(height: 8),
        Container(
          height: 230,
          decoration: sheetCard(context.palette),
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
          child: TieDetailDrawing(tie: t, barCount: g.barCount),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 150, height: 190, child: TieSpacingDrawing(tie: t)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trf(
                      '{0} closed tie, {1} x {2} mm outside, {3} mm cover, hooked on the corner bar.',
                      [
                        tr(t.shape.label),
                        sym(mm(t.widthNetMm)),
                        sym(mm(t.depthNetMm)),
                        sym(mm(t.coverMm)),
                      ],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10.5,
                      height: lineHeight(1.35),
                      color: context.palette.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trf(
                      '{0} at {1} centres in the middle of the storey and {2} over the confinement length at '
                      'each end, {3} ties in all, which is the lap zone at the bottom of every storey. The '
                      'hooks change corner from one tie to the next, so the column is not tied on one face '
                      'all the way up (أصل تفصيل).',
                      [
                        sym('Ø${mm(t.diaMm)}'),
                        sym(mm(t.spacingMidMm)),
                        sym(mm(t.spacingEndMm)),
                        sym('${t.count}'),
                      ],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10,
                      height: lineHeight(1.4),
                      color: context.palette.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    trf(
                      'The first tie sits half an end spacing off the face - {0} mm here - so it is not on '
                      'the beam soffit where the beam\'s own bars run. The 2025 print we hold gives no '
                      'explicit dimension for this, so it is a detailing principle (أصل تفصيل), not a cited '
                      'clause; it changes no quantity, because the zone takes the same number of ties.',
                      [sym(mm(t.spacingEndMm / 2))],
                    ),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10,
                      height: lineHeight(1.4),
                      color: context.palette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _tieSchedule(g),
        if (t.hasZones) ...[
          const SizedBox(height: 6),
          Text(
            trf(
              'Per storey: {0} ties in each end zone at {1} mm, {2} in the middle at {3} mm, so {4} ties a '
              'storey; {5} storeys plus the closing tie is {6}, the count above.',
              [
                sym('${t.endZoneTies}'),
                sym(mm(t.spacingEndMm)),
                sym('${t.midZoneTies}'),
                sym(mm(t.spacingMidMm)),
                sym('${t.tiesPerStorey}'),
                sym('${t.storeys}'),
                sym('${t.count}'),
              ],
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.45),
              color: context.palette.muted,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Text(
          tr(
            'The hook: a closed tie with a 135° bend and a 10Ø straight return, ECP 203-2025 '
            'fig. 4-24, page 4-54. His workbook keeps a 75 mm floor on the return as well; it does not '
            'bind at the Ø8 tie these columns use, and it is carried so the cut length is his cell\'s '
            'number.',
          ),
          style: note,
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'The net width and depth are the section less two covers, measured on the outside face of '
            'the tie. That is a detailing convention (أصل تفصيل), not a code clause: measured on the '
            'bar centreline the cut would be 4Ø shorter. Measured outside, a cut length comes out long '
            'rather than short, which is the safe direction for a tie that has to close.',
          ),
          style: note,
        ),
      ],
    );
  }

  /// The schedule: one row per mark, then the total. The total is the sum of the
  /// rows above it, which is the only reason a total is worth printing.
  Widget _tieSchedule(ColumnGroupResult g) {
    final t = g.tie;
    final cell = TextStyle(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontSize: 9.5,
      color: context.palette.ink,
    );

    Widget line(List<String> v, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              v[0],
              style: cell.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              v[1],
              style: cell.copyWith(color: context.palette.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              v[2],
              style: cell.copyWith(color: context.palette.muted, fontSize: 9),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              v[3],
              style: cell.copyWith(
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          SizedBox(
            width: 26,
            child: Text(v[4], style: cell, textAlign: TextAlign.right),
          ),
          SizedBox(
            width: 56,
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(v[5], style: cell, textAlign: TextAlign.right),
            ),
          ),
        ],
      ),
    );

    final rows = <Widget>[
      line([
        'S1',
        trf('closed tie, {0}, hook {1}°', [
          tr(t.shape.label),
          sym(mm(t.hook.angleDeg)),
        ]),
        sym('Ø${mm(t.diaMm)}'),
        sym('${t.cutLengthM.toStringAsFixed(2)} m'),
        sym('${t.count}'),
        sym('${t.outerKg.toStringAsFixed(1)} kg'),
      ]),
      if (t.innerTieCount > 0)
        line([
          'S2',
          trf('inner ties, {0} per set at 0.6 of the outer', [
            sym('${t.innerTieCount}'),
          ]),
          sym('Ø${mm(t.diaMm)}'),
          '\u2014',
          sym('${t.innerTieCount * t.count}'),
          sym('${t.innerKg.toStringAsFixed(1)} kg'),
        ]),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        line([
          tr('Mark'),
          tr('Shape'),
          tr('Bar'),
          tr('Cut'),
          tr('No.'),
          tr('Weight'),
        ]),
        Divider(height: 8, thickness: 0.5, color: context.palette.hairline),
        ...rows,
        Divider(height: 8, thickness: 0.5, color: context.palette.hairline),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('Total'),
                  style: cell.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                sym('${t.totalKg.toStringAsFixed(1)} kg'),
                style: cell.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// His numbers for this row: the section and the load. They are the design's
  /// own when he leaves them blank, and his when he sets them, and either way
  /// they are written to the project.
  Widget _editBlock(ColumnGroupResult g) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SectionLabel(
          tr('YOUR SECTION AND LOAD'),
          trailing: 'written to the project',
        ),
        const SizedBox(height: 6),
        _EditRow(
          label: tr('Width  b'),
          value: AppState.instance.number('columns', '${g.code}:b', g.bMm),
          suffix: 'mm',
          onChanged: (v) => _set(g.code, 'b', v),
        ),
        _EditRow(
          label: tr('Depth  h'),
          value: AppState.instance.number('columns', '${g.code}:h', g.hMm),
          suffix: 'mm',
          onChanged: (v) => _set(g.code, 'h', v),
        ),
        _EditRow(
          label: tr('Axial  Pu'),
          value: AppState.instance.number('columns', '${g.code}:pu', g.puKN),
          suffix: unitOf('kN'),
          onChanged: (v) => _set(g.code, 'pu', v),
        ),
        Padding(
          padding: EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            tr(
              'Leave a field as it is and the engine\'s own value stands. Type one and it replaces the engine\'s for this row: the capacities, the steel and the utilisation are recomputed on yours.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.4),
              color: context.palette.mutedDeep,
            ),
          ),
        ),
      ],
    );
  }

  /// His strain-compatibility cross-check, reproduced and labelled the way his
  /// sheet labels it. It is a second opinion on the section, not the verdict:
  /// the governing check above is the one the design path decides on, and this
  /// block says so in its own heading.
  Widget _biaxialCrossCheck(ColumnGroupResult g) {
    final c = design.config;
    final r = strainCompatCheck(
      bMm: g.bMm,
      hMm: g.hMm,
      dPrimeMm: c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2,
      barsFaceB: g.barsPerFaceB,
      barsFaceH: g.barsPerFaceH,
      barDiaMm: g.barDiaMm,
      fcu: c.fcu!,
      fy: c.fy!,
      puKN: g.puKN,
      mEqXKNm: g.mEqXKNm,
      mEqYKNm: g.mEqYKNm,
    );
    final utilSc = math.max(
      r.mCapXKNm > 0 ? g.mEqXKNm / r.mCapXKNm : 0.0,
      r.mCapYKNm > 0 ? g.mEqYKNm / r.mCapYKNm : 0.0,
    );
    final dx = g.mCapXKNm > 0 ? 100 * (r.mCapXKNm / g.mCapXKNm - 1) : 0.0;
    final dy = g.mCapYKNm > 0 ? 100 * (r.mCapYKNm / g.mCapYKNm - 1) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          tr('STRAIN-COMPATIBILITY CROSS-CHECK  NOT VERIFIED'),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9,
            letterSpacing: track(1.1),
            fontWeight: FontWeight.w700,
            color: context.palette.muted,
          ),
        ),
        const SizedBox(height: 2),
        // What is computed and what is transcribed, said on the card: the check
        // above is the live one for this row, and the sheet's own numbers exist
        // for a handful of rows. A count is how a gap stops being invisible.
        Text(
          trf(
            'computed for this row · the sheet\'s own numbers cover {0} of {1} rows',
            ['${design.sheetStrainSites}', '${design.groups.length}'],
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 8.5,
            height: lineHeight(1.35),
            color: context.palette.muted,
          ),
        ),
        SheetValue(
          label: 'M cap sc x',
          value: r.mCapXKNm.toStringAsFixed(1),
          unit: unitOf('kN·m'),
          state: r.valid
              ? '${dx >= 0 ? '+' : ''}${dx.toStringAsFixed(1)}% vs the design path'
              : 'OUT OF RANGE',
          stateColor: context.palette.review,
        ),
        SheetValue(
          label: 'M cap sc y',
          value: r.mCapYKNm.toStringAsFixed(1),
          unit: unitOf('kN·m'),
          state: r.valid
              ? '${dy >= 0 ? '+' : ''}${dy.toStringAsFixed(1)}% vs the design path'
              : 'OUT OF RANGE',
          stateColor: context.palette.review,
        ),
        SheetValue(
          label: 'Utilisation sc',
          value: utilSc.toStringAsFixed(3),
          state: 'CROSS-CHECK ONLY',
          stateColor: context.palette.review,
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            '${r.note}. The governing check above does not move on this number: his sheet labels '
            'the cross-check NOT VERIFIED, and so does this card.',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.4),
              color: context.palette.mutedDeep,
            ),
          ),
        ),
      ],
    );
  }

  /// The fire check, from the same cover model the inputs screen edits: his
  /// column cover, the two-hour requirement, and the least dimension the
  /// aggregate asks for.
  Widget _fireBlock(ColumnGroupResult g) {
    // The covers he edits on the inputs screen, not a fresh default: the sheet
    // has to check the number the card shows, or the two drift apart.
    final covers = coverInputsFromAppState().withGeometry(
      columnLeastDimensionMm: g.minDimMm,
    );
    final f = covers.column;
    final dimOk = covers.columnDimensionOk;
    final short = f.belowFireMinimum || !dimOk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fire, ${covers.periodText} h',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10,
            letterSpacing: track(1.4),
            fontWeight: FontWeight.w700,
            color: short ? context.palette.review : context.palette.muted,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          covers.verdictLine(f),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10.5,
            height: lineHeight(1.4),
            color: short ? context.palette.review : context.palette.inkSoft,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          dimOk
              ? 'Least dimension ${g.minDimMm.toStringAsFixed(0)} mm meets the '
                    '${covers.columnMinimumLeastDimensionMm.toStringAsFixed(0)} mm the table asks for with '
                    '${covers.aggregate.label} aggregate'
              : 'Least dimension ${g.minDimMm.toStringAsFixed(0)} mm is below the '
                    '${covers.columnMinimumLeastDimensionMm.toStringAsFixed(0)} mm the table asks for with '
                    '${covers.aggregate.label} aggregate',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10.5,
            height: lineHeight(1.4),
            color: dimOk ? context.palette.inkSoft : context.palette.fail,
          ),
        ),
        const SizedBox(height: 2),
        // Durability is a second requirement, not a second opinion: the cover has
        // to meet the greater of the fire value and the durability value.
        Text(
          covers.durabilityLine(f),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10.5,
            height: lineHeight(1.4),
            color: f.durabilitySet && !f.durabilityGoverns
                ? context.palette.inkSoft
                : context.palette.review,
          ),
        ),
        if (covers.meshRuleLine(f) != null) ...[
          const SizedBox(height: 2),
          Text(
            covers.meshRuleLine(f)!,
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 10.5,
              height: lineHeight(1.4),
              color: context.palette.review,
            ),
          ),
        ],
        const SizedBox(height: 2),
        Text(
          covers.coverMeasurementPoint,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 9.5,
            height: lineHeight(1.4),
            color: context.palette.mutedDeep,
          ),
        ),
      ],
    );
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(0);
}

/// The number that decides this column, at the size it deserves. A designer
/// reads a screen for one decision; on a column it is how much of the section
/// the load uses up, and it should not have to be found in a list.
class _Hero extends StatelessWidget {
  const _Hero({required this.g, required this.util});
  final ColumnGroupResult g;
  final double util;

  @override
  Widget build(BuildContext context) {
    final over = util > 1.0;
    final tone = over ? context.palette.fail : context.palette.review;
    final governing = g.bendingUtil >= g.axialUtil ? 'bending' : 'axial';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone.withValues(alpha: 0.16), tone.withValues(alpha: 0.04)],
        ),
        border: Border.all(color: tone.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                tr('GOVERNING CHECK'),
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  letterSpacing: track(1.6),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${g.code}  ·  group ${g.group}',
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  letterSpacing: track(1.0),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                util.toStringAsFixed(3),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 40,
                  height: lineHeight(1.0),
                  fontWeight: FontWeight.w800,
                  letterSpacing: track(-1.2),
                  color: tone,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  over ? 'over 1.0' : 'under 1.0',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tone,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'governed by $governing  ·  axial ${g.axialUtil.toStringAsFixed(3)}  ·  bending ${g.bendingUtil.toStringAsFixed(3)}',
            style: MTypeSheet.of(context).item.copyWith(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 11,
              color: context.palette.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// One editable number on a card: the value, its unit, and a field that writes
/// through to the project as it is typed.
class _EditRow extends StatefulWidget {
  const _EditRow({
    required this.label,
    required this.value,
    required this.suffix,
    required this.onChanged,
  });

  final String label;
  final double value;
  final String suffix;
  final ValueChanged<double> onChanged;

  @override
  State<_EditRow> createState() => _EditRowState();
}

class _EditRowState extends State<_EditRow> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value.toStringAsFixed(
      widget.value == widget.value.roundToDouble() ? 0 : 1,
    ),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.label,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 11,
                color: context.palette.inkSoft,
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: Focus(
              // Leaving the field is a commit: a number he can see on the screen
              // has to be the number that counts, whether or not he pressed done.
              onFocusChange: (has) {
                if (!has) _commit();
              },
              child: TextField(
                controller: _c,
                textAlign: TextAlign.right,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                  fontSize: 13,
                  color: context.palette.ink,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  suffixText: widget.suffix,
                  suffixStyle: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 9.5,
                    color: context.palette.muted,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(7),
                    borderSide: BorderSide(
                      color: context.palette.fill.withValues(alpha: 0.18),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(7),
                    borderSide: const BorderSide(color: MColors.blue500),
                  ),
                ),
                onSubmitted: (t) {
                  _commit();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A value that parses and is positive is a value. Anything else leaves the
  /// number as it was and puts the old one back in the field, so a half-typed
  /// entry is not read as zero.
  void _commit() {
    final v = parseNumber(_c.text);
    if (v == null || v <= 0) {
      _c.text = widget.value.toStringAsFixed(
        widget.value == widget.value.roundToDouble() ? 0 : 1,
      );
      return;
    }
    widget.onChanged(v);
  }
}

/// cl 6-8-2-2-3 needs to know whether the columns are in a seismic frame, and
/// the app had no way to say. Three answers, and the third is the default: not
/// stated is not "not seismic" - one is nobody having answered, the other is an
/// answer - and the note under it prints which one it got.
class _ColumnSeismicControl extends StatefulWidget {
  const _ColumnSeismicControl();

  @override
  State<_ColumnSeismicControl> createState() => _ColumnSeismicControlState();
}

class _ColumnSeismicControlState extends State<_ColumnSeismicControl> {
  @override
  Widget build(BuildContext context) {
    final state = AppState.instance.columnSeismicState;
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Seismic frame? cl 6-8-2-2-3'),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          SegmentedButton<String>(
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(value: 'seismic', label: Text(tr('seismic'))),
              ButtonSegment(value: 'gravity', label: Text(tr('not seismic'))),
              ButtonSegment(value: 'not stated', label: Text(tr('not stated'))),
            ],
            selected: {state},
            showSelectedIcon: false,
            onSelectionChanged: (v) {
              AppState.instance.setColumnSeismic(v.first);
              setState(() {});
            },
          ),
          // The note lives inside this widget on purpose: it is built from the
          // state above, so the control's own setState rebuilds it. As a
          // sibling it kept the state it was built with, and a reader could
          // choose 'seismic' and still be told 'nobody has said'.
          _ColumnConfinementNote(
            state: state,
            grade: AppState.instance.frameDuctility,
          ),
        ],
      ),
    );
  }
}

/// What the confinement on these rows is, by the state the project is in.
///
/// cl 6-8-2-2-3 (printed p.6-84) asks for s0 in the critical region: the least
/// of 8 d_b at fy 420 and 6 d_b at fy 500, 24 d_s, half the least section
/// dimension, and 150 mm. The engine computes none of it. So the sentence has
/// to say which case the rows are in AND what the number on them actually is,
/// or an engineer reads the ordinary spacing as the seismic one.
/// What the tie spacing on these rows is, by the state the project is in and
/// the grade the seismic screen holds.
///
/// cl 6-8-2-2-3, printed p.6-84, is the limited grade's column clause and it is
/// the one the engine applies; cl 6-8-2-3-2, p.6-87, is the adequate one. The
/// DETAIL tab carries one row per requirement of whichever clause the grade
/// selects, so this line says only which of the two the rows are on. The
/// sentence it used to print - that the confinement was not implemented - was
/// true of the screen and false of the engine from the day the engine got s0,
/// and it sent a reader to the ordinary spacing on a row that no longer carried
/// it.
class _ColumnConfinementNote extends StatelessWidget {
  const _ColumnConfinementNote({required this.state, required this.grade});

  final String state;
  final DuctilityLevel? grade;

  @override
  Widget build(BuildContext context) {
    final text = switch (state) {
      'seismic' =>
        grade == null
            ? tr(
                'Stated as seismic: the rows carry s0 of cl 6-8-2-2-3, p.6-84, '
                'and the frame ductility grade is not stated, so which clause '
                'they are held to is not decided. The seismic screen is where '
                'the grade is set.',
              )
            : grade == DuctilityLevel.limited
            ? tr(
                'Stated as seismic, grade limited: the rows carry s0 of '
                'cl 6-8-2-2-3, p.6-84, and the DETAIL tab carries one row per '
                'requirement of that clause.',
              )
            : grade == DuctilityLevel.adequate
            ? tr(
                'Stated as seismic, grade adequate: the rows carry s0 of '
                'cl 6-8-2-2-3 as the tighter of the two, and the DETAIL tab '
                'holds the column to cl 6-8-2-3-2, p.6-87 - the clause the '
                'frame R = 7.0 is for.',
              )
            : tr(
                'Stated as seismic, grade below limited: neither column clause '
                "applies, and cl 6-8-2-1, p.6-81 takes 85 per cent of the "
                'limited grade R. The DETAIL tab says so row by row.',
              ),
      'gravity' => tr(
        'Stated as not seismic: cl 6-8-2-2-3 does not apply, and the ordinary '
        'stirrup spacing on these rows is the rule.',
      ),
      _ => tr(
        'Nobody has said whether these columns are in a seismic frame: the '
        'ordinary stirrup spacing is the rule on these rows, and neither '
        'column clause is claimed.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Text(
        text,
        textAlign: TextAlign.start,
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: state == 'seismic' && grade != null
              ? context.palette.pass
              : context.palette.review,
        ),
      ),
    );
  }
}
