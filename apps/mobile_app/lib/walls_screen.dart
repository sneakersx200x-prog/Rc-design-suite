// Walls, on screen: the sheet's own table, one row per wall, with the two routes
// his workbook keeps apart. The capacity route (Eq 6-56) and the moment route
// (6-4-2 to 6-4-6) each say their own thing, so a wall can clear one and fail
// the other, and the row shows both rather than one summary that hides which.

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'project_reads.dart';
import 'app_route.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'dxf/dxf_document.dart';
import 'dxf/dxf_export_button.dart';
import 'dxf/wall_dxf.dart';
import 'family_verdict.dart';
import 'design/element_status.dart';
import 'design/wall_drawings.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'source_ref.dart';
import 'wall_engine.dart';
import 'wall_editor.dart';
import 'walls_store.dart';
import 'wall_guide_screen.dart';
import 'walls_engine.dart' as guide;
import 'verdict_order.dart';

class WallsScreen extends StatefulWidget {
  const WallsScreen({super.key, this.walls, this.config});

  /// The walls of the open project. Empty until the project carries them, and
  /// the screen says so rather than inventing a building.
  final List<WallInput>? walls;
  final WallConfig? config;

  @override
  State<WallsScreen> createState() => _WallsScreenState();
}

/// Four walls that show the four states a row can be in: a short wall that
/// clears both routes, a slender one that still clears, one that is over its
/// capacity, and one with an input missing.
const List<WallInput> demoWalls = [
  WallInput(
    id: 'W1',
    t: 200,
    length: 3000,
    height: 3000,
    lf: 3000,
    bracing: 1,
    support: 1,
    rhoPct: 0.6,
    puKn: 800,
    m2Knm: 120,
    m1Knm: 60,
    k: 0.8,
  ),
  WallInput(
    id: 'W2',
    t: 200,
    length: 2000,
    height: 3000,
    lf: 3000,
    bracing: 2,
    support: 1,
    rhoPct: 0.6,
    puKn: 1500,
    m2Knm: 90,
    m1Knm: 30,
    k: 2.0,
  ),
  WallInput(
    id: 'W3',
    t: 150,
    length: 2500,
    height: 3100,
    lf: 3100,
    bracing: 1,
    support: 1,
    rhoPct: 0.8,
    puKn: 2600,
    m2Knm: 220,
    m1Knm: 140,
    k: 1.0,
  ),
  WallInput(
    id: 'W4',
    t: 200,
    length: 3000,
    height: 3000,
    lf: 3000,
    bracing: 1,
    support: 1,
    puKn: 900,
    m2Knm: 100,
    m1Knm: 40,
    k: 0.8,
  ),
];

class _WallsScreenState extends State<WallsScreen> {
  /// The project's grades, or none: a wall designed on the app's own 30/400 is
  /// a wall for another building, and the screen says which input it is waiting
  /// for instead of drawing one.
  ProjectRead<WallConfig?>? _configRead;
  WallConfig? get _config => (_configRead ??= ProjectRead<WallConfig?>(
    () => widget.config ?? wallConfigFromAppState(),
  ))();

  /// The walls of the open project, or the demo set when the project has none
  /// yet. The screen says which it is: four designed-looking rows that are not
  /// his building are the kind of thing a man signs by mistake.
  late List<WallInput> _walls;
  late bool _isDemo;
  late List<WallDesign> _rows;
  int _tab = 0;
  int _selected = 0;

  /// Re-reads the project's walls when its values have moved since the last
  /// read: a wall added, a grade changed or a seismic input typed elsewhere used
  /// to leave this screen on the set it opened with.
  int? _wallsRevision;

  void _readIfStale() {
    final rev = AppState.instance.valueRevision.value;
    if (_wallsRevision == rev && _rows.isNotEmpty) return;
    _wallsRevision = rev;
    final held = widget.walls ?? projectWalls();
    _walls = [...(held ?? const <WallInput>[])];
    _isDemo = held == null;
    _rows = _config == null
        ? const <WallDesign>[]
        : designWalls(_walls, _config!);
  }

  @override
  void initState() {
    super.initState();
    final held = widget.walls ?? projectWalls();
    // No walls in the project means no walls on the screen. The demo set used
    // to stand here and was designed and printed as if it were his building;
    // four walls with one deliberate missing input is not an empty project.
    _walls = [...(held ?? const <WallInput>[])];
    _isDemo = held == null;
    _rows = _config == null
        ? const <WallDesign>[]
        : designWalls(_walls, _config);
    // Open on the wall that needs attention first: a failure, then a review,
    // then the rest. A list that always opens on row one hides the one that
    // matters.
    final worst = _rows.indexWhere((r) => _statusOf(r).startsWith('FAIL'));
    final review = _rows.indexWhere((r) => _statusOf(r).startsWith('REVIEW'));
    _selected = worst >= 0 ? worst : (review >= 0 ? review : 0);
  }

  /// What one wall claims, in the sheet's own two routes.
  ///
  /// This is the copy the engineer actually reads, and it was the same three
  /// checks out of the wall's eight with a pass for everything else: a wall
  /// whose steel was over the maximum, or whose bar spacing was wrong, read as
  /// 'PASS on both routes' because that check was never looked at. It now goes
  /// through the same reducer the report uses, over every check the wall
  /// carries.
  String _statusOf(WallDesign w) => statusText(
    worstVerdict(
      <String>[
        w.capacityCheck,
        w.momentCheck,
        w.seismicVerticalCheck,
        w.steelMaxCheck,
        w.steelSpacingCheck,
        w.seismicVerticalBarCheck,
        w.seismicHorizontalCheck,
        w.slendernessCheck,
      ],
      passLine: 'PASS on both routes; wall code/model not otherwise verified',
      emptyLine:
          'REVIEW: a check on this wall has no verdict at all, so '
          'the wall is not closed',
    ),
  );

  /// The guide's engine takes its own input type. This maps the project's wall
  /// onto it: the repo's wall engine knows a laterally braced flag (1 braced,
  /// 2 not) and the clear distance between horizontal supports, and the guide's
  /// engine asks for the same two facts as a bool and a support count. A wall
  /// that is missing one of the numbers the guide needs returns null, and the
  /// row says so instead of opening a guide on invented values.
  guide.WallInput? _guideInput(WallDesign row) {
    final config = _config;
    if (config == null) return null;
    final w = row.input;
    final t = w.t, lw = w.length, hw = w.height, lf = w.lf;
    final n = w.puKn, m = w.m2Knm, rho = w.rhoPct;
    if (t == null ||
        lw == null ||
        hw == null ||
        lf == null ||
        n == null ||
        m == null ||
        rho == null ||
        w.support == null) {
      return null;
    }
    return guide.WallInput(
      t: t,
      hw: hw,
      lw: lw,
      lf: lf,
      braced: w.bracing == 1,
      // The case is the wall's own property, chosen on the input screen. The
      // code splits eq 6-54 (more than one horizontal support, H/Lf2) from
      // eq 6-55 (a single support wall, H/Lf1) on the arrangement, and the two
      // Lf's mean different things, so nothing here is derived from a number.
      support: w.support == 1 ? guide.Support.multiple : guide.Support.single,
      n: n,
      m: m,
      rho: rho,
      fcu: config.fcu,
      fy: config.fy,
      qU: w.qU,
      exposureClass: w.exposureClass,
      fireMin: w.fireMin,
      // cl 6-8-3-1(ب): what the editor says, or null when it says nothing.
      seismicWall: w.seismicWall,
      // The clear storey height, which the seismic thickness floor is taken
      // on. Null until the editor holds it, and then the floor says it needs it.
      huMm: w.huMm,
      // The four numbers 6-8-3-3 needs and a steel percentage does not give.
      verticalBarMm: w.barDiaMm,
      verticalSpacingMm: w.barSpacingMm,
      horizontalBarMm: w.hBarDiaMm,
      horizontalSpacingMm: w.hBarSpacingMm,
    );
  }

  @override
  Widget build(BuildContext context) {
    _readIfStale();
    final config = _config;
    // No grades, no design - and still his walls. This used to replace the whole
    // screen with one sentence, so a project holding the walls he drew on the
    // plan showed an empty walls screen: the walls looked gone from the project.
    // They are listed, the sentence names the input the design waits for, and
    // the editor that wrote them is one tap away.
    if (config == null) return _undesignedScaffold();
    final family = FamilyVerdict.of(_rows.map(_statusOf));
    return SheetScaffold(
      title: tr('Walls'),
      // A project with no wall drawn has no wall to design.
      nothingOfThisKind: _walls.isEmpty,
      subtitle: 'WALLS / ECP 203-2025',
      stateWord: ElementStatus.fromFamily(family).label(),
      stateColor: ElementStatus.fromFamily(family).colour(context),
      tabs: const ['WALLS', 'DETAIL', 'CHECKS AND TESTS'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      actions: [
        // The wall the screen is on, not the whole row of them: a sheet per
        // wall, from the design this screen already has.
        if (_rows.isNotEmpty)
          ExportDxfButton(
            member: 'Wall ${_rows[_selected].input.id}',
            project: AppState.instance.projectName,
            build: (name, isDemo) async => dxfBytes(
              WallDxf(
                wall: _rows[_selected],
                projectName: name,
                revision: 'A',
                date: DateTime.now(),
                isDemo: isDemo,
              ).build(),
            ),
          ),
      ],
      children: _tab == 0
          ? _list()
          : (_tab == 1 || _rows.isEmpty
                ? _detail()
                : [VerificationTab(sheet: wallVerification(_rows[_selected]))]),
    );
  }

  List<Widget> _list() {
    final guideInput = _rows.isEmpty ? null : _guideInput(_rows[_selected]);
    return [
      SectionLabel(
        trf('{0} WALLS', ['${_undesignable ? _walls.length : _rows.length}']),
        trailing: tr('tap a row'),
      ),
      const SizedBox(height: 8),
      // The strip's Row lays out LTR in this screen, which put the family word
      // after the counts and against the FAIL chip: it read as «فاشل: 2 فاشل».
      // Read it RTL so the word comes first and each count keeps its label.
      Directionality(
        textDirection: TextDirection.rtl,
        child: _rows.isEmpty
            // A strip of zeros on a project that has no walls reads as a
            // failure report. With nothing to count there is nothing to say,
            // and the sentence below says the only true thing: the project
            // holds no walls yet. A project that holds walls it cannot design
            // is a third state, and it says that instead of counting zeros.
            ? (_undesignable
                  ? _noGradesBanner()
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        tr('No walls yet'),
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.palette.muted,
                        ),
                      ),
                    ))
            : FamilyVerdictStrip(
                verdict: FamilyVerdict.of(_rows.map(_statusOf)),
                label: trf('{0} walls', ['${_rows.length}']),
              ),
      ),
      if (_undesignable)
        for (var i = 0; i < _walls.length; i++) _bareRow(i, _walls[i])
      else
        for (var i = 0; i < _rows.length; i++) _wallRow(i, _rows[i]),
      const SizedBox(height: 10),
      if (_isDemo)
        Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: context.palette.review.withValues(alpha: 0.10),
            border: Border.all(
              color: context.palette.review.withValues(alpha: 0.35),
            ),
          ),
          child: Text(
            tr(
              'No walls in this project yet: these four are the demo set, and they are not his building.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.4),
              color: context.palette.review,
            ),
          ),
        ),
      if (_walls.isEmpty) ...[
        const SizedBox(height: 8),
        Text(
          tr(
            'This project holds no walls. Add one, and it is designed by the same engine the demo rows used.',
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
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: () => _edit(null),
              child: Text(
                _rows.isEmpty || _isDemo
                    ? tr('Add your first wall')
                    : tr('Add a wall'),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      InkWell(
        onTap: guideInput == null
            ? null
            : () => Navigator.of(context)
                  .push(appRoute((_) => WallGuideScreen(input: guideInput))),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.palette.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr(
                    guideInput == null
                        ? 'Design guide: this wall is missing a number the guide needs, so the guide would open on invented values'
                        : 'Design guide: the fifteen wall steps, each with its clause and its page',
                  ),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 10,
                    color: context.palette.ink,
                  ),
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left
                    : Icons.chevron_right,
                size: 16,
                color: context.palette.muted,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      Text(
        tr(
          'The list opens on the wall that needs attention first. A wall can clear its capacity by Eq 6-56 and still fail the moment route, and the row shows both rather than one summary.',
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 9.5,
          height: lineHeight(1.4),
          color: context.palette.muted,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        tr(
          'In-plane shear is not computed. Section 6-5 has one shear clause, 6-5-3-6 (p 6-64), and it is for walls treated as plain concrete, waived when the horizontal shear is under 0.25 of the axial or the working shear stress is under 0.40 N/mm2. Nothing on this screen is a shear pass for a reinforced wall.',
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

  /// A project that has not entered its concrete and steel grades designs no
  /// wall at all, but it still holds the walls he drew on the plan. This screen
  /// used to replace itself with one sentence in that case, so a project with
  /// walls in it showed an empty walls screen and the walls looked gone from
  /// the project. They are listed, and the sentence names the input.
  bool get _undesignable => _config == null && _walls.isNotEmpty;

  /// The screen with no design to show and walls to show. Two tabs, the same
  /// two as the designed screen, so a wall he taps opens the same editor.
  Widget _undesignedScaffold() {
    return SheetScaffold(
      title: tr('Walls'),
      subtitle: 'WALLS / ECP 203-2025',
      // The word is the app's own vocabulary, not one typed here: a required
      // input is missing, so nothing under it was designed.
      stateWord: ElementStatus.invalid.label(),
      stateColor: ElementStatus.invalid.colour(context),
      tabs: const ['WALLS', 'DETAIL'],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: _tab == 0 ? _list() : _bareDetail(),
    );
  }

  String get _missingGrades =>
      materialsFromAppState().unset.map(tr).join(' and ');

  /// One drawn wall with no design: the name, the three sizes, and the place.
  /// It taps into the same detail and the same editor as a designed row.
  Widget _bareRow(int i, WallInput w) {
    final selected = i == _selected;
    final tone = context.palette.review;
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    w.id,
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
                    't ${_mm(w.t)}  L ${_mm(w.length)}  H ${_mm(w.height)}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10.5,
                      color: context.palette.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: tone.withValues(alpha: 0.14),
                  ),
                  child: Text(
                    trf('not designed: {0}', [_missingGrades]),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: tone,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              w.placed
                  ? '${w.x0!.toStringAsFixed(2)}, ${w.y0!.toStringAsFixed(2)} → '
                        '${w.x1!.toStringAsFixed(2)}, ${w.y1!.toStringAsFixed(2)}'
                  : '—',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9,
                height: lineHeight(1.35),
                color: context.palette.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noGradesBanner() => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      color: context.palette.review.withValues(alpha: 0.10),
      border: Border.all(color: context.palette.review.withValues(alpha: 0.35)),
    ),
    child: Text(
      trf(
        'No wall is designed: the project has not entered {0}. A wall sized on a grade nobody entered is a wall for another building.',
        [_missingGrades],
      ),
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontSize: 9.5,
        height: lineHeight(1.4),
        color: context.palette.review,
      ),
    ),
  );

  /// The detail of a drawn wall that has no design yet: its name, the input the
  /// design waits for, its sizes and its place, and the two buttons that edit
  /// or add a row. Everything below them needs a design, so nothing else is
  /// printed rather than printed empty.
  List<Widget> _bareDetail() {
    final i = _selected.clamp(0, _walls.length - 1);
    final w = _walls[i];
    return [
      SectionLabel(trf('WALL {0}', [w.id])),
      const SizedBox(height: 8),
      _noGradesBanner(),
      Row(
        children: [
          OutlinedButton(
            onPressed: _isDemo ? null : () => _edit(i),
            child: Text(tr('Edit')),
          ),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => _edit(null), child: Text(tr('Add'))),
        ],
      ),
      const SizedBox(height: 8),
      _kv('t', _mm(w.t), 'mm', 'C'),
      _kv('L', _mm(w.length), 'mm', 'D'),
      _kv('H', _mm(w.height), 'mm', 'E'),
      _kv(
        tr('place'),
        w.placed
            ? '${w.x0!.toStringAsFixed(2)}, ${w.y0!.toStringAsFixed(2)} → '
                  '${w.x1!.toStringAsFixed(2)}, ${w.y1!.toStringAsFixed(2)}'
            : '—',
        'm',
        '—',
      ),
    ];
  }

  Widget _wallRow(int i, WallDesign w) {
    final selected = i == _selected;
    final status = _statusOf(w);
    final tone = status.startsWith('FAIL')
        ? context.palette.fail
        : (status.startsWith('REVIEW')
              ? context.palette.review
              : context.palette.pass);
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 44,
                  child: Text(
                    w.input.id,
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
                    't ${_mm(w.input.t)}  L ${_mm(w.input.length)}  H ${_mm(w.input.height)}',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 10.5,
                      color: context.palette.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: tone.withValues(alpha: 0.14),
                  ),
                  child: Text(
                    w.kind ?? tr('no state'),
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: tone,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                _cell(
                  'λ',
                  w.lambda == null ? '—' : w.lambda!.toStringAsFixed(2),
                ),
                _cell('Pu', _kn(w.input.puKn)),
                _cell('Md', _knm(w.md)),
                _cell('Mcap', _knm(w.mCap)),
                _cell(
                  'Eq 6-56',
                  w.utilisation == null
                      ? '—'
                      : w.utilisation!.toStringAsFixed(2),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              status,
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                fontSize: 9,
                height: lineHeight(1.35),
                color: tone,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cell(String label, String value) => Expanded(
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
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: context.palette.ink,
          ),
        ),
      ],
    ),
  );

  /// Add a wall, edit the selected one, or delete it. What is saved is the
  /// project's own list, and the demo rows stop being the demo the moment one
  /// is saved: they were only ever placeholders for a project with no walls.
  Future<void> _edit(int? index) async {
    final result = await showModalBottomSheet<WallEditResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WallEditorSheet(
        wall: index == null ? null : _walls[index],
        defaultId: _nextId(),
      ),
    );
    if (result == null) return;
    // One row in, one row out. The screen used to hold the whole list and write
    // it back, which erased any wall the plan editor added while this screen was
    // open - and the plan editor is the other writer of this key.
    if (result.deleted) {
      // A wall that carries a design is not deleted: its steel is in the
      // schedule, and a delete here would take a designed wall out of the
      // building with nothing on the screen to say so. The refusal says why.
      final refusal = deleteWallRow(
        _walls[index!].id,
        // The design is on the screen this tap is made on: the man is deleting
        // the wall he is looking at, not a row a drawing wrote over.
        fromDesignScreen: true,
      );
      if (refusal != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr(refusal))));
        return;
      }
    } else {
      saveWallRow(result.wall!);
    }
    setState(() {
      // The demo rows are placeholders, not his building: the first wall he
      // saves starts the project's own list, and the placeholders were never
      // written, so they simply stop being shown.
      _isDemo = false;
      // What the project holds now, not what this screen remembered: a row
      // another writer added is on the screen the moment it exists.
      _walls = [...(projectWalls() ?? const <WallInput>[])];
      _rows = _config == null
          ? const <WallDesign>[]
          : designWalls(_walls, _config);
      if (_rows.isEmpty) {
        _tab = 0;
        _selected = 0;
      } else {
        _selected = _selected.clamp(0, _rows.length - 1);
      }
    });
  }

  String _nextId() {
    var n = _walls.length + 1;
    final used = {for (final w in _walls) w.id};
    while (used.contains('W$n')) {
      n++;
    }
    return 'W$n';
  }

  List<Widget> _detail() {
    if (_rows.isEmpty) {
      // A wall that is drawn and not designed is still his wall: the detail
      // says where it stands and which input the design is waiting for,
      // instead of telling him the project holds no walls.
      if (_undesignable) return _bareDetail();
      return [
        SectionLabel(tr('NO WALLS')),
        const SizedBox(height: 8),
        Text(
          tr(
            'This project holds no walls. Add one, and it is designed by the same engine the demo rows used.',
          ),
          style: TextStyle(
            fontFamily: 'Manrope',
            fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
            fontSize: 10,
            height: lineHeight(1.4),
            color: context.palette.muted,
          ),
        ),
      ];
    }
    final w = _rows[_selected];
    final i = w.input;
    // The cover comes from the project, and a project that has not entered it
    // designs no wall at all - so there are no rows to reach this line with.
    final config = _config;
    if (config == null) return const <Widget>[];
    return [
      SectionLabel(trf('WALL {0}', [i.id])),
      const SizedBox(height: 8),
      // The wall drawn: its elevation and the cut through it, from this wall's
      // own thickness, length and height and the project's cover. A wall screen
      // that printed rows of numbers and no drawing asked the reader to build
      // the picture himself.
      Container(
        height: 190,
        decoration: sheetCard(context.palette),
        padding: const EdgeInsets.all(6),
        child: WallDrawing(
          thicknessMm: i.t,
          lengthMm: i.length,
          heightMm: i.height,
          coverMm: config.cover,
          asPerFaceMm2: w.asPerFace,
          barDiaMm: w.barDiaMm,
          barSpacingMm: w.barSpacingMm,
          slendernessCheck: w.slendernessCheck,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          OutlinedButton(
            onPressed: _isDemo ? null : () => _edit(_selected),
            child: Text(tr('Edit')),
          ),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: () => _edit(null), child: Text(tr('Add'))),
        ],
      ),
      const SizedBox(height: 8),
      _kv('t', _mm(i.t), 'mm', 'C'),
      _kv('L', _mm(i.length), 'mm', 'D'),
      _kv('H', _mm(i.height), 'mm', 'E'),
      _kv(
        tr('place'),
        i.placed
            ? '${i.x0!.toStringAsFixed(2)}, ${i.y0!.toStringAsFixed(2)} → '
                  '${i.x1!.toStringAsFixed(2)}, ${i.y1!.toStringAsFixed(2)}'
            : '—',
        'm',
        '—',
      ),
      if (!i.placed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            tr(
              'Not drawn in the 3D: this wall has no place in the plan yet. Give it where it stands, and the model draws it there.',
            ),
            style: TextStyle(
              fontFamily: 'Manrope',
              fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
              fontSize: 9.5,
              height: lineHeight(1.35),
              color: context.palette.review,
            ),
          ),
        ),
      _kv('Lf', _mm(i.lf), 'mm', 'F'),
      _kv('bracing', i.bracing == null ? '—' : '${i.bracing}', '1 / 2', 'G'),
      _kv('ρ', i.rhoPct == null ? '—' : i.rhoPct!.toStringAsFixed(2), '%', 'H'),
      _kv(
        'k (6-56)',
        i.k == null ? '—' : i.k!.toStringAsFixed(2),
        '0.8 / 1 / 2',
        'L',
      ),
      const SizedBox(height: 10),
      SectionLabel(tr('CAPACITY, EQ 6-56')),
      _kv('r = H / Lf', _f(w.r, 3), '', 'M'),
      _kv('k (6-54/55)', _f(w.k2, 3), '', 'N'),
      _kv('He', _f(w.he, 1), 'mm', 'O'),
      _kv('λ', _f(w.lambda, 2), '', 'P'),
      _kv('λ limit', _f(w.lambdaLimit, 0), '', 'S'),
      _kv('slenderness', w.slendernessCheck, '', 'T'),
      _kv('Areq', _f(w.areq, 1), unitOf('mm²'), 'AA'),
      _kv('As,min', _f(w.asMinTotalMm2, 1), unitOf('mm²'), 'AB'),
      _kv('As,max', _f(w.asMax, 1), unitOf('mm²'), 'AC'),
      _kv('As,max check', w.steelMaxCheck, '', 'AC/AJ'),
      // The bar the engine chose for the wall's vertical steel, and the area it
      // actually provides. The area beside it is the arrangement's own: a wall
      // detailed with more steel than the design asked for is right, and the row
      // says so instead of hiding the difference.
      _kv(
        'bar / face',
        w.barDiaMm == null
            ? '—'
            : 'T${_f(w.barDiaMm, 0)}@${_f(w.barSpacingMm, 0)}',
        'mm',
        // The arrangement the engine chose is held to cl 6-8-3-3-1 (ب) on the
        // bar and the spacing, so that is the row's source - not a blank cell.
        'S2',
      ),
      _kv('As provided / face', _f(w.asProvidedPerFaceMm2, 0), unitOf('mm²'), 'S1'),
      _kv('spacing check', w.steelSpacingCheck, '', 'S2'),
      _kv('capacity', _f(w.capacityKn, 1), unitOf('kN'), 'AD'),
      _kv('utilisation', _f(w.utilisation, 3), '', 'AE'),
      _kv('check', w.capacityCheck, '', 'AF'),
      const SizedBox(height: 10),
      SectionLabel(tr('MOMENT ROUTE, 6-4-2 TO 6-4-6')),
      _kv('δ', _f(w.delta, 1), 'mm', 'U'),
      _kv('Madd', _f(w.madd, 1), unitOf('kN·m'), 'V'),
      _kv('Mi', _f(w.mi, 1), unitOf('kN·m'), 'W'),
      _kv('emin', _f(w.emin, 1), 'mm', 'X'),
      _kv('Md', _f(w.md, 1), unitOf('kN·m'), 'Y'),
      _kv("d'", _f(w.dPrime, 1), 'mm', 'AH'),
      _kv('z', _f(w.z, 1), 'mm', 'AI'),
      _kv('As,prov', _f(w.asProvided, 0), unitOf('mm²'), 'AJ'),
      _kv('Pb', _f(w.pb, 1), unitOf('kN'), 'AL'),
      _kv('Mcb', _f(w.mcb, 1), unitOf('kN·m'), 'AM'),
      _kv('P0', _f(w.p0, 1), unitOf('kN'), 'AN'),
      _kv('Mcap', _f(w.mCap, 1), unitOf('kN·m'), 'AO'),
      _kv(
        'check',
        w.momentCheck.isEmpty ? tr('clears, nothing to print') : w.momentCheck,
        '',
        'AQ',
      ),
      const SizedBox(height: 10),
      // cl 6-8-3-3, printed p.6-91: the seismic minimum reinforcement, one row
      // per requirement. They sit after the two routes because they are a floor
      // beside them, not a third route: 6-8-3-1 (ب) on printed 6-90 keeps 6-5
      // inside 6-8, and the larger of the two governs.
      SectionLabel(tr('SEISMIC MINIMUM, 6-8-3-3')),
      _kv('As,vert (6-8-3-3-1)', w.seismicVerticalCheck, '', 'S1'),
      _kv('vert bar / spacing', w.seismicVerticalBarCheck, '', 'S2'),
      _kv('As,h (6-8-3-3-2)', w.seismicHorizontalCheck, '', 'S3'),
      _kv('horiz bar / spacing', w.seismicHorizontalBarCheck, '', 'S4'),
      _kv('ties', w.seismicTieCheck, '', 'S5'),
      _kv('vert total >= 0.40 %', w.seismicTotalVerticalCheck, '', 'S7'),
      _kv('concentrated', w.seismicConcentratedCheck, '', 'S6'),
    ];
  }

  /// Where every number on this screen comes from, keyed by the cell letter the
  /// row already prints.
  ///
  /// Three states, and they are not the same thing:
  ///   [SourceRef.code] on the rows whose clause was read on a page of the 2025
  ///   print; [SourceRef.codeUnverified] on the rows whose clause number came
  ///   from his workbook and nobody has opened the page for; and
  ///   [SourceRef.workbook] on his own entries and on the sheet's own
  ///   arithmetic, which is not a citation at all. A test fails when a row is
  ///   added without an entry here, so the screen cannot print a number that
  ///   does not say which of the three it is.
  static const Map<String, SourceRef> _sources = {
    // his entries
    'C': SourceRef.workbook('C'),
    'D': SourceRef.workbook('D'),
    'E': SourceRef.workbook('E'),
    'F': SourceRef.workbook('F'),
    'G': SourceRef.workbook('G'),
    'H': SourceRef.workbook('H'),
    'AJ': SourceRef.workbook('AJ'),
    // the sheet's own arithmetic and its own limits
    'M': SourceRef.workbook('M'),
    'S': SourceRef.workbook('S'),
    'T': SourceRef.workbook('T'),
    'AQ': SourceRef.workbook('AQ'),
    // read on printed p.6-61 and p.6-46
    'AB': SourceRef.code('6-5-2-2-1', page: '6-61'),
    'AC': SourceRef.code('6-5-2-2-1', page: '6-61'),
    'AC/AJ': SourceRef.code('6-5-2-2-1', page: '6-61'),
    'U': SourceRef.code('6-37a', page: '6-46'),
    'V': SourceRef.code('6-37a', page: '6-46'),
    // from the workbook, not read against the print
    'L': SourceRef.code('6-56', page: '6-61'),
    'N': SourceRef.codeUnverified('6-54 / 6-55'),
    'O': SourceRef.code('6-56', page: '6-61'),
    'P': SourceRef.code('6-56', page: '6-61'),
    'AA': SourceRef.code('6-56', page: '6-61'),
    'AD': SourceRef.code('6-56', page: '6-61'),
    'AE': SourceRef.code('6-56', page: '6-61'),
    'AF': SourceRef.code('6-56', page: '6-61'),
    // Eqs 6-38 and 6-39 read on printed p.6-46: the design moment as the
    // largest of M2, M1 + Madd, M1 + Madd/2 and P e_min, and Mi = 0.4 M1 +
    // 0.6 M2 >= 0.4 M2.
    'W': SourceRef.code('6-38 / 6-39', page: '6-46'),
    'X': SourceRef.codeUnverified('6-4-3'),
    'Y': SourceRef.code('6-38 / 6-39', page: '6-46'),
    'AH': SourceRef.codeUnverified('6-4-4'),
    'AI': SourceRef.codeUnverified('6-4-4'),
    'AL': SourceRef.codeUnverified('6-4-4'),
    'AM': SourceRef.codeUnverified('6-4-4'),
    'AN': SourceRef.codeUnverified('6-4-6'),
    'AO': SourceRef.codeUnverified(
      '6-4-4',
      note:
          '6-4-6 is the biaxial column clause, printed p.6-50, and this wall '
          'bends on one axis',
    ),
    // cl 6-8-3-3, read on printed p.6-91 (PDF 284). One entry per row above.
    'S1': SourceRef.code('6-8-3-3-1', page: '6-91'),
    'S2': SourceRef.code('6-8-3-3-1', page: '6-91'),
    'S3': SourceRef.code('6-8-3-3-2', page: '6-91'),
    'S4': SourceRef.code('6-8-3-3-2', page: '6-91'),
    'S5': SourceRef.code('6-8-3-3-2', page: '6-91'),
    'S6': SourceRef.code('6-8-3-3-3', page: '6-91'),
    'S7': SourceRef.code('6-5-2-2-1', page: '6-61'),
  };

  Widget _kv(String label, String value, String unit, String cell) {
    final source = _sources[cell];
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 9.5,
                    color: context.palette.muted,
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: context.palette.ink,
                  ),
                ),
              ),
              SizedBox(
                width: 44,
                child: Text(
                  unit,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 8.5,
                    color: context.palette.muted,
                  ),
                ),
              ),
              SizedBox(
                width: 30,
                child: Text(
                  cell,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
                    fontSize: 8,
                    color: context.palette.muted.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ],
          ),
          if (source != null)
            Padding(
              padding: const EdgeInsets.only(top: 1, bottom: 1),
              child: SourceLine(source, dense: true),
            ),
        ],
      ),
    );
  }

  static String _f(double? v, int digits) =>
      v == null ? '—' : v.toStringAsFixed(digits);
  static String _mm(double? v) => v == null ? '—' : v.toStringAsFixed(0);
  static String _kn(double? v) => v == null ? '—' : v.toStringAsFixed(0);
  static String _knm(double? v) => v == null ? '—' : v.toStringAsFixed(1);
}
