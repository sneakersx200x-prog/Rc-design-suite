// The standalone rigid frame on screen: one bay, one storey, monolithic.
//
// The screen asks for what the frame is made of and shows what it does with it.
// Every number under the drawing comes from lib/portal_frame_engine.dart, and
// that file names the clause each one stands on; nothing here computes. The
// moving load and the load path come from lib/portal_frame_influence.dart, which
// solves the same frame with the app's own solver.
//
// Two rules the screen keeps, because the numbers are load bearing:
//
//   - A field that is not a positive number stops the calculation and says so.
//     A typed 0 quietly replaced by a default would print a design for a frame
//     nobody entered, and the reader would never know.
//   - A verdict names what is short and what would fix it, in numbers. A red
//     word on its own is not a verdict.
//
// The joint is the reason the screen exists. The drawing shades the part of the
// column that falls inside the beam's depth, which is the joint's own
// definition in 6-6 on printed 6-64, and the rows under it print the joint
// shear against what the joint carries, Eq [6-58], with k_j read from table
// (6-15) on the two answers the table actually asks for: whether the column
// runs on, and how many faces the beams surround.
//
// What the screen gained after he used it: a guide that says what to touch
// first, a slider and a typing box on every value (one value, two ways to set
// it), a drawing with the members at their real proportion, the two loads and
// the dimensions, the influence line of a unit load walking the bay, and how
// the load reaches the two columns when the live load sits on one half.

import 'package:material_ui/material_ui.dart';

import 'app_state.dart';
import 'design/bar_schedule_table.dart';
import 'design/element_status.dart';
import 'design/frame_results_card.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'design/usage_guide.dart';
import 'design/value_row.dart';
import 'family_verdict.dart';
import 'seismic_note.dart';
import 'frame_joint_checks.dart';
import 'l10n.dart';
import 'verification/element_checks.dart';
import 'verification/verification_tab.dart';
import 'portal_frame_drawing.dart';
import 'portal_frame_engine.dart';
import 'portal_frame_schedule.dart';
import 'portal_frame_guide.dart';
import 'portal_frame_influence.dart';
import 'portal_frame_steel.dart';
import 'seismic_engine.dart' show DuctilityLevel;

class PortalFrameScreen extends StatefulWidget {
  const PortalFrameScreen({super.key});

  @override
  State<PortalFrameScreen> createState() => _PortalFrameScreenState();
}

class _PortalFrameScreenState extends State<PortalFrameScreen> {
  final _span = TextEditingController(text: '6.0');
  final _height = TextEditingController(text: '4.0');
  final _beamB = TextEditingController(text: '250');
  final _beamH = TextEditingController(text: '600');
  final _columnB = TextEditingController(text: '300');
  final _columnC = TextEditingController(text: '500');
  final _dead = TextEditingController(text: '20');
  final _live = TextEditingController(text: '10');

  /// How many frames resist a horizontal action in this direction. The seismic
  /// case's storey force is the building's, and a frame that takes all of it
  /// when four frames share it is designed for four times its force - wrong in
  /// the unsafe direction as surely as taking too little.
  final _frameCount = TextEditingController(text: '1');

  /// The two grades are the project's, not the frame's. The field shows what
  /// the project holds and starts empty when it holds nothing, so the screen
  /// refuses instead of designing a frame for another building.
  late final _fcu = TextEditingController(
    text: _gradeText(materialsFromAppState().fcu),
  );
  late final _fy = TextEditingController(
    text: _gradeText(materialsFromAppState().fy),
  );

  static String _gradeText(double? v) => v == null || v <= 0 ? '' : '$v';
  final _cover = TextEditingController(text: '50');
  final _topBar = TextEditingController(text: '16');
  final _bottomBar = TextEditingController(text: '16');
  final _stirrup = TextEditingController(text: '8');
  final _columnBar = TextEditingController(text: '16');
  final _faceBars = TextEditingController(text: '2');
  final _sideBars = TextEditingController(text: '1');

  /// 6-8-2-2-3 (أ): the column's stirrup spacing, which the limited grade caps
  /// at a multiple of the bar diameter. Optional, and empty is «not entered»,
  /// never a number this screen supplies.
  final _stirrupSpacing = TextEditingController();

  /// 6-8-2-1: the ductility grade the frame claims. Null is «not stated», and a
  /// frame that states no grade is not judged on either clause.
  DuctilityLevel? _grade;

  /// Which stage of the module the sheet is showing: what the frame is made
  /// of, what it does, what the checks say, and what the drawing draws. The
  /// five-stage template the rest of the app is moving to; the schedule stage
  /// joins them when its table exists.
  int _stage = 0;

  PortalBase _base = PortalBase.fixed;
  PortalJointType _type = PortalJointType.type1;
  PortalConfinement _faces = PortalConfinement.fourFaces;
  bool _continuous = true;

  /// Which influence line is on screen, and where the unit load is read.
  int _line = 0;
  double _unitAtM = 3.0;

  List<TextEditingController> get _all => [
    _span,
    _height,
    _beamB,
    _beamH,
    _columnB,
    _columnC,
    _dead,
    _live,
    _frameCount,
    _fcu,
    _fy,
    _cover,
    _topBar,
    _bottomBar,
    _stirrup,
    _columnBar,
    _faceBars,
    _sideBars,
    _stirrupSpacing,
  ];

  @override
  void dispose() {
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  /// A number the frame can be built from: present, and greater than zero.
  /// True when the steel grade the project holds is not one the code prints.
  static const _steelGrades = <double>[240, 360, 400, 420, 500];

  static bool _offGrade(String raw) {
    final v = parseNumber(raw);
    return v != null && v > 0 && !_steelGrades.contains(v);
  }

  static bool _ok(String raw) {
    final v = parseNumber(raw);
    return v != null && v > 0;
  }

  static double _n(String raw, double fallback) {
    final v = parseNumber(raw);
    return v == null || v <= 0 ? fallback : v;
  }

  /// The fields that cannot be used, named as the screen labels them.
  List<String> _problems() {
    final out = <String>[];
    void check(String label, TextEditingController c) {
      if (!_ok(c.text)) out.add(label);
    }

    check(tr('Bay L'), _span);
    check(tr('Height h'), _height);
    check(tr('Beam b'), _beamB);
    check(tr('Beam h'), _beamH);
    check(tr('Column b'), _columnB);
    check(tr('Column c2'), _columnC);
    check(tr('Dead'), _dead);
    check(tr('Live'), _live);
    // Named with where it comes from: a missing grade is entered in the
    // project's materials, not here.
    if (!_ok(_fcu.text)) {
      out.add('${tr('fcu')} (${tr('from project materials')})');
    }
    if (!_ok(_fy.text)) {
      out.add('${tr('fy')} (${tr('from project materials')})');
    }
    check(tr('Cover'), _cover);
    check(tr('Beam top bar'), _topBar);
    check(tr('Beam bottom bar'), _bottomBar);
    check(tr('Stirrup'), _stirrup);
    check(tr('Column bar'), _columnBar);
    check(tr('Bars per face'), _faceBars);
    check(tr('Bars per side'), _sideBars);
    return out;
  }

  /// The horizontal force this frame takes from the project's seismic case.
  ///
  /// The case is the building's, and the storey force it carries is the whole
  /// storey's; a one-bay frame in a building of several takes its share, which
  /// this screen does not know. So the force is applied whole and the screen
  /// says so in words: a frame designed on a share nobody computed is a frame
  /// whose seismic column was never checked.
  int get _frames => _n(_frameCount.text, 1).round().clamp(1, 20);

  double get _seismicTotalKN {
    final cases = AppState.instance.lateralCasesForFrame;
    if (cases.isEmpty) return 0;
    final forces = cases.first.storeyForcesKN;
    return forces.isEmpty ? 0 : forces.first;
  }

  /// This frame's share: the building's storey force over the frames that
  /// resist it. Equal frames, so an equal share; frames of different stiffness
  /// would take it in proportion to their stiffness, and that is not computed.
  double get _seismicKN => _seismicTotalKN / _frames;

  bool get _seismicApplied => _seismicKN != 0;

  PortalFrameInput get _input => PortalFrameInput(
    spanM: _n(_span.text, 6.0),
    heightM: _n(_height.text, 4.0),
    beamWidthMm: _n(_beamB.text, 250),
    beamDepthMm: _n(_beamH.text, 600),
    columnWidthMm: _n(_columnB.text, 300),
    columnDepthMm: _n(_columnC.text, 500),
    deadKNm: _n(_dead.text, 20),
    liveKNm: _n(_live.text, 10),
    lateralKN: _seismicKN,
    fcu: _n(_fcu.text, 0),
    fy: _n(_fy.text, 0),
    coverMm: _n(_cover.text, 50),
    topBarMm: _n(_topBar.text, 16),
    bottomBarMm: _n(_bottomBar.text, 16),
    stirrupMm: _n(_stirrup.text, 8),
    columnBarMm: _n(_columnBar.text, 16),
    columnFaceBars: _n(_faceBars.text, 2).round(),
    columnSideBars: _n(_sideBars.text, 1).round(),
    base: _base,
    jointType: _type,
    confinement: _faces,
    columnContinuous: _continuous,
    ductility: _grade,
    columnStirrupSpacingMm: parseNumber(_stirrupSpacing.text.trim()),
  );

  /// A number and its unit as one LTR run.
  ///
  /// In an Arabic sentence the unit was printing before the figure - «مم 828»
  /// for 828 mm - because the number and the unit were two runs and the
  /// paragraph is right to left. One isolate keeps them together and in order.
  static String _mm(double v, {int digits = 0}) =>
      '\u2066${v.toStringAsFixed(digits)} مم\u2069';

  /// The colours the elevation is drawn in. One place, so the frame on an
  /// incomplete project and the frame on a designed one are the same picture.
  PortalDrawColors _drawColours(SheetPalette p) => PortalDrawColors(
    ink: p.ink,
    faint: p.muted,
    accent: p.brand,
    dead: p.mutedDeep,
    live: p.brand,
    background: p.card,
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inputs = <Widget>[
      SectionLabel('THE FRAME', trailing: 'OWN ENGINE'),
      // 6-8-2-1 first, above the geometry: the grade the frame claims decides
      // which joint clause it is judged on, and without it the whole checks
      // card has nothing to say. An input that disables every check does not
      // live below the fold.
      // 6-8-2-1: the grade the frame claims decides which joint clause it is
      // judged on, and «not stated» is a state the page says out loud.
      _choice<DuctilityLevel?>(
        tr('Ductility, 6-8-2-1'),
        _grade,
        // «Not stated» is the state the screen opens in, not a button a man
        // can press to turn every joint check off again.
        _grade == null
            ? const [null, DuctilityLevel.limited, DuctilityLevel.adequate]
            : const [DuctilityLevel.limited, DuctilityLevel.adequate],
        (v) => switch (v) {
          DuctilityLevel.adequate => tr('Adequate'),
          DuctilityLevel.limited => tr('Limited'),
          _ => tr('Not stated'),
        },
        (v) => setState(() => _grade = v),
      ),
      ValueRow.field(
        label: tr('Bay L'),
        controller: _span,
        min: 2,
        max: 15,
        step: 0.1,
        unit: 'm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Height h'),
        controller: _height,
        min: 2,
        max: 10,
        step: 0.1,
        unit: 'm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Beam b'),
        controller: _beamB,
        min: 200,
        max: 600,
        step: 10,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Beam h'),
        controller: _beamH,
        min: 300,
        max: 1200,
        step: 10,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Column b'),
        controller: _columnB,
        min: 200,
        max: 800,
        step: 10,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Column c2'),
        controller: _columnC,
        min: 200,
        max: 1000,
        step: 10,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Dead'),
        controller: _dead,
        min: 0,
        max: 80,
        step: 1,
        unit: unitOf('kN/m'),
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Live'),
        controller: _live,
        min: 0,
        max: 60,
        step: 1,
        unit: unitOf('kN/m'),
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Frames resisting sideways'),
        controller: _frameCount,
        min: 1,
        max: 20,
        step: 1,
        onChanged: (_) => setState(() {}),
      ),
      SectionLabel('MATERIALS', trailing: 'OWN ENGINE'),
      // Read-only: the grades belong to the project and are changed in its
      // materials, not here. The frame shows what it designs on.
      ValueRow.field(
        label: tr('fcu'),
        controller: _fcu,
        min: 20,
        max: 60,
        step: 5,
        unit: 'N/mm²',
        enabled: false,
        onChanged: (_) {},
      ),
      ValueRow.field(
        label: tr('fy'),
        controller: _fy,
        min: 240,
        max: 500,
        step: 10,
        unit: 'N/mm²',
        enabled: false,
        onChanged: (_) {},
      ),
      if (_offGrade(_fy.text))
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _note(
            trf(
              '{0} N/mm² is not a grade the code prints: its steel rows are '
              '240, 360, 400, 420 and 500, and the joint hoop row is printed '
              'at 420 and at 500 and nowhere between. Change the grade in the '
              "project's materials.",
              [_n(_fy.text, 0).toStringAsFixed(0)],
            ),
            context.palette.review,
          ),
        ),
      ValueRow.field(
        label: tr('Cover'),
        controller: _cover,
        min: 20,
        max: 75,
        step: 5,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      SectionLabel('THE JOINT, 6-6', trailing: 'OWN ENGINE'),
      _choice<PortalBase>(
        tr('Base'),
        _base,
        const [PortalBase.fixed, PortalBase.pinned],
        (v) => switch (v) {
          PortalBase.fixed => tr('Fixed'),
          PortalBase.pinned => tr('Pinned'),
        },
        (v) => setState(() => _base = v),
      ),
      _choice<PortalJointType>(
        tr('Type'),
        _type,
        const [PortalJointType.type1, PortalJointType.type2],
        (v) => '${tr('Type')} ${v.number}',
        (v) => setState(() => _type = v),
      ),
      _choice<PortalConfinement>(
        tr('Confined faces'),
        _faces,
        const [
          PortalConfinement.fourFaces,
          PortalConfinement.threeFaces,
          PortalConfinement.other,
        ],
        (v) => switch (v) {
          PortalConfinement.fourFaces => tr('Four'),
          PortalConfinement.threeFaces => tr('Three'),
          PortalConfinement.other => tr('Other'),
        },
        (v) => setState(() => _faces = v),
      ),
      _choice<bool>(
        tr('Column runs on'),
        _continuous,
        const [true, false],
        (v) => v ? tr('Continuous') : tr('Top storey'),
        (v) => setState(() => _continuous = v),
      ),
      ValueRow.field(
        label: tr('Beam top bar'),
        controller: _topBar,
        min: 10,
        max: 25,
        step: 2,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Beam bottom bar'),
        controller: _bottomBar,
        min: 10,
        max: 25,
        step: 2,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Stirrup'),
        controller: _stirrup,
        min: 6,
        max: 12,
        step: 2,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Column bar'),
        controller: _columnBar,
        min: 12,
        max: 25,
        step: 2,
        unit: 'mm',
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Bars per face'),
        controller: _faceBars,
        min: 2,
        max: 6,
        divisions: 4,
        onChanged: (_) => setState(() {}),
      ),
      ValueRow.field(
        label: tr('Bars per side'),
        controller: _sideBars,
        min: 0,
        max: 4,
        divisions: 4,
        onChanged: (_) => setState(() {}),
      ),
      // 6-8-2-2-3 (أ): the limited grade caps the column's stirrup spacing at a
      // multiple of the bar diameter, and an empty field is «not entered», not
      // a number this screen supplies.
      ValueRow.field(
        label: tr('Column stirrup spacing'),
        controller: _stirrupSpacing,
        min: 0,
        max: 300,
        step: 10,
        unit: 'mm',
        // An empty box on a design screen reads as a zero. This one is «not
        // entered», which is a different thing and says so.
        hint: tr('not entered'),
        onChanged: (_) => setState(() {}),
      ),
      // The two things this one number decides, said where it is entered: the
      // clause that compares it, and the row in the schedule that counts what
      // it gives. The row there names this field; the field says what it feeds.
      _note(
        // The clause number is a slot: an Arabic letter inside an English key
        // makes the key half-translated, and the dictionary guard cannot see it.
        trf(
          'This number is what {0} compares, and what the schedule '
          'counts the column stirrups from: leave it empty and that row has no '
          'number.',
          ['6-8-2-2-3 (أ)'],
        ),
        context.palette.muted,
      ),
    ];

    final problems = _problems();
    if (problems.isNotEmpty) {
      return SheetScaffold(
        title: tr('Standalone rigid frame'),
        subtitle: tr('ONE BAY / ONE STOREY / MONOLITHIC JOINT'),
        stateWord: ElementStatus.invalid.label(),
        stateColor: ElementStatus.invalid.colour(context),
        // The sheet is five stages everywhere else; with an input missing there
        // is one stage to show, and it is the one the reader has to fix. It
        // carried the label «الإطار», which is not a stage this sheet has and
        // not a place a reader could come back to.
        tabs: [tr('INPUTS')],
        tabIndex: 0,
        onTab: (_) {},
        children: [
          UsageGuideRow(guide: portalFrameGuide),
          const SizedBox(height: 8),
          ...inputs,
          const SizedBox(height: 12),
          _note(
            '${tr('Inputs missing')}: ${problems.join('، ')}. '
            '${tr('Nothing below is computed until they are numbers above zero.')}',
            ElementStatus.invalid.colour(context),
          ),
          // The frame is drawn whatever the inputs are. He asked for this screen
          // because it had no drawing, and a drawing that appears only after
          // every number is entered is the same screen he complained about: the
          // bay and the two member sizes are geometry, not a calculation. The
          // two numbers the elevation carries print an em dash until they exist.
          const SizedBox(height: 12),
          SectionLabel('THE FRAME IT SOLVES', trailing: 'GEOMETRY ONLY'),
          SizedBox(
            height: 236,
            child: CustomPaint(
              painter: PortalFramePainter(
                geometry: PortalFrameGeometry(_input),
                colors: _drawColours(p),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 10),
          _note(
            tr(
              'The frame is drawn from the bay, the height and the two sections. '
              'The moment and the axial on it are em dashes until the grades and '
              'the loads above are numbers.',
            ),
            p.muted,
          ),
          const SizedBox(height: 12),
          // The line is the frame's stiffness walked by a unit load: it needs
          // the concrete grade and the geometry, and nothing else on this sheet.
          // Waiting for the loads and the bars as well is how this panel came to
          // print axes on a screen that could already draw the line.
          _influencePanel(
            p: p,
            colours: _drawColours(p),
            influence: _ok(_fcu.text) ? portalInfluenceLines(_input) : null,
            spanM: _n(_span.text, 6.0),
            loadPositionM: 0,
            trailing: _ok(_fcu.text) ? 'OWN ENGINE' : 'AXES ONLY',
            note: _ok(_fcu.text)
                ? 'The line is the frame solved at every position of a unit '
                      'load, on the grade and the sections entered so far. The '
                      'loads do not enter it: that is what an influence line is '
                      'for.'
                : 'The line is the frame solved at every position of a unit '
                      'load, so the axes are drawn and the ordinates are em '
                      'dashes until the concrete grade fcu is entered - the '
                      'grade is what gives the frame its stiffness. The loads do '
                      'not enter it.',
          ),
          const SizedBox(height: 10),
          SectionLabel('LOAD DISTRIBUTION', trailing: 'AXES ONLY'),
          _note(
            tr(
              'The three load cases are three frame solutions, so the cases are '
              'named and their columns print em dashes until the grades and the '
              'loads are entered.',
            ),
            p.muted,
          ),
          const SizedBox(height: 6),
          for (final name in const [
            'Dead + live over the whole bay',
            'Dead everywhere, live on the left half',
            'Dead everywhere, live on the right half',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                children: [
                  Expanded(child: Text(tr(name), style: _style(10, p.inkSoft))),
                  Text('— / — kN', style: _style(10.5, p.muted)),
                ],
              ),
            ),
        ],
      );
    }

    final d = designPortalFrame(_input);
    final steel = PortalJointSteel.of(d);
    final influence = portalInfluenceLines(_input);
    final lines = influence.all;
    final picked = lines[_line.clamp(0, lines.length - 1)];
    final distribution = portalLoadDistribution(_input);
    final stateColour = switch (d.verdict) {
      'FAIL' => p.fail,
      'REVIEW' => p.review,
      _ => p.pass,
    };
    final colours = PortalDrawColors(
      ink: p.ink,
      faint: p.muted,
      accent: p.brand,
      dead: p.mutedDeep,
      live: p.brand,
      background: p.card,
    );
    final spanM = d.input.spanM;
    final unitAt = _unitAtM.clamp(0.0, spanM).toDouble();
    final inputsStage = <Widget>[
      UsageGuideRow(guide: portalFrameGuide),
      const SizedBox(height: 8),
      ...inputs,
      const SizedBox(height: 12),
    ];
    final drawingStage = <Widget>[
      SectionLabel('THE FRAME IT SOLVES', trailing: 'OWN ENGINE'),
      SizedBox(
        height: 236,
        child: CustomPaint(
          painter: PortalFramePainter(
            geometry: PortalFrameGeometry.of(d),
            design: d,
            colors: colours,
          ),
          child: const SizedBox.expand(),
        ),
      ),
      const SizedBox(height: 12),
      // The elevation above says what the frame is made of. This says what
      // holds it together: a vertical section through the joint with the
      // column's bars running on into the beam, the beam's top bars crossing
      // it, the hoops inside it, and the cover every one of them is held at.
      // Both drawings are on the same card because the question - does the
      // anchorage fit inside the joint - is a question about the two of them
      // at once.
      SectionLabel('THE JOINT AND ITS STEEL', trailing: 'OWN ENGINE'),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          tr(
            'A section through the joint at one scale: the column\'s bars '
            'running on into the beam, the beam\'s top bars crossing it, the '
            'hoops the clause puts inside it, and the cover every one of them '
            'is held at. The lengths on it are the engine\'s.',
          ),
          style: _style(10, p.muted),
        ),
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 380,
        child: CustomPaint(
          painter: PortalJointSteelPainter(
            steel: steel,
            colors: PortalSteelColors(
              // The palette's own rule: a bar is the rebar colour, a link and
              // a dimension line are grey, so a reader counts bars by colour.
              bars: p.rebar,
              ties: p.mutedDeep,
              concrete: p.ink,
              line: p.mutedDeep,
              text: p.muted,
              accent: p.brand,
              background: p.card,
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
      const SizedBox(height: 4),
      _steelLegend(p, steel),
      const SizedBox(height: 8),
      // The number on the drawing is the anchorage the joint offers, and a
      // length on a drawing is read as a result unless the screen says what
      // it is measured against. This line is that: the bar's L_d, the offer,
      // and - when the offer is short - the three things that would make it
      // long enough, each one the engine's own number.
      _note(
        d.continuity.columnBarAnchored
            ? trf(
                'The column bar is anchored straight through the joint: L_d {0} mm against {1} mm offered.',
                [
                  _mm(d.continuity.columnBarLdMm),
                  _mm(d.continuity.columnBarAvailableMm),
                ],
              )
            : trf(
                'The column bar is not anchored straight: L_d {0} mm against {1} mm offered, so it is short by {2} mm. What would work: a column {3} mm deep, or a bar no larger than {4} mm, or a hook.',
                [
                  _mm(d.continuity.columnBarLdMm),
                  _mm(d.continuity.columnBarAvailableMm),
                  _mm(
                    d.continuity.columnBarLdMm -
                        d.continuity.columnBarAvailableMm,
                  ),
                  _mm(d.continuity.columnDepthNeededMm),
                  _mm(d.continuity.barNeededMm, digits: 1),
                ],
              ),
        d.continuity.columnBarAnchored ? p.pass : p.review,
      ),
    ];
    final designStage = <Widget>[
      _influencePanel(
        p: p,
        colours: colours,
        influence: influence,
        spanM: spanM,
        loadPositionM: unitAt,
        trailing: 'OWN ENGINE',
        note:
            'A unit load walks the bay and the frame is solved at every '
            'position. The line is the answer per kN of live load at that '
            'place: its peak says where to put the live load, and its sign '
            'says whether that place helps or hurts.',
      ),
      const SizedBox(height: 4),
      ValueRow(
        label: tr('Unit load at'),
        value: unitAt,
        min: 0,
        max: spanM,
        step: 0.05,
        unit: 'm',
        onChanged: (v) => setState(() => _unitAtM = v),
      ),
      _row(tr('The line there'), picked.at(unitAt), picked.unit),
      _row(tr('Peak'), picked.peakValue, picked.unit),
      _row(tr('Peak at'), picked.xAtPeak, 'm'),
      _row(tr('Lowest'), picked.minValue, picked.unit),
      const SizedBox(height: 2),
      _note(
        trf(
          'The ordinate is per kN of unit load, not scaled to 1.00: at '
          'midspan this line reads {0} kN·m/kN, against 0.75 for a beam '
          'fixed at both ends and 1.50 for a simple beam. The frame sits '
          'between the two because its joints rotate.',
          [
            lines
                .firstWhere(
                  (l) => l.label.toLowerCase().contains('midspan'),
                  orElse: () => picked,
                )
                .at(spanM / 2)
                .toStringAsFixed(2),
          ],
        ),
        p.muted,
      ),
      SectionLabel('LOAD DISTRIBUTION', trailing: 'OWN ENGINE'),
      Text(
        tr(
          'The same frame with the dead load on the whole bay and the live '
          'load on the whole bay, on the left half, and on the right half. '
          'The full-span case splits the load in half and hides the case '
          'that does not.',
        ),
        style: _style(10, p.muted),
      ),
      const SizedBox(height: 6),
      _distributionTable(distribution),
      const SizedBox(height: 6),
      _note(
        '${tr('Governing column axial')}: '
        '${distribution.governingLeftKN.toStringAsFixed(1)} / '
        '${distribution.governingRightKN.toStringAsFixed(1)} kN '
        '${tr('(left / right)')}. '
        '${trf('Live on one half puts {0} of the load on the loaded column, against {1} on the full span.', ['${(distribution.liveLeft.leftShare * 100).toStringAsFixed(1)}%', '${(distribution.symmetric.leftShare * 100).toStringAsFixed(1)}%'])}',
        p.muted,
      ),
      const SizedBox(height: 10),
      SectionLabel('THE FRAME, SOLVED', trailing: 'OWN ENGINE'),
      _row(
        tr('Beam hogging, at the face'),
        d.analysis.beamEndMomentAtFaceKNm,
        unitOf('kN.m'),
      ),
      _row(
        tr('Beam sagging, midspan'),
        d.analysis.beamMidspanMomentKNm,
        unitOf('kN.m'),
      ),
      _row(tr('Column moment, top'), d.analysis.columnTopMomentKNm, unitOf('kN.m')),
      _row(tr('Column moment, base'), d.analysis.columnBaseMomentKNm, unitOf('kN.m')),
      _row(tr('Column shear, Q_uCol'), d.analysis.columnShearKN, unitOf('kN')),
      _row(tr('Column axial'), d.analysis.columnAxialKN, unitOf('kN')),
      _row(tr('Sway'), d.analysis.swayMm, 'mm'),
      _row(tr('Bay widening under the thrust'), d.analysis.spreadMm, 'mm'),
      SectionLabel('THE COLUMN', trailing: 'OWN ENGINE'),
      _row(tr('Demand over capacity'), d.columnDemand.utilisation * 100, '%'),
      _row(
        tr('Moment it carries at this axial'),
        d.columnFix.momentCapacityKNm,
        unitOf('kN.m'),
      ),
      _row(
        tr('Axial it carries at this moment'),
        d.columnFix.axialCapacityAtDemandMomentKN,
        unitOf('kN'),
      ),
      _row(
        tr('One more bar a face gives'),
        d.columnFix.trialUtilisation * 100,
        '%',
      ),
      SectionLabel('THE JOINT, EQ [6-58]', trailing: 'CODE, p.6-66'),
      _row(tr('Q_ujh'), d.joint.qUjhKN, unitOf('kN')),
      _row(tr('b_j'), d.joint.bjMm, 'mm'),
      _row(tr('A_j = b_j c2'), d.joint.ajMm2, unitOf('mm²')),
      _row(tr('k_j, table 6-15'), d.joint.kj, ''),
      _row(tr('Q_ujmax'), d.joint.qUjmaxKN, unitOf('kN')),
      _row(tr('Demand over capacity'), d.joint.utilisation * 100, '%'),
      SectionLabel('THE HOOPS IN THE JOINT', trailing: 'OWN ENGINE'),
      _row(tr('Hoop diameter'), d.hoops.diaMm, 'mm'),
      _row(tr('Hoop spacing'), d.hoops.spacingMm, 'mm'),
      _text(tr('Legs per hoop'), '${d.hoops.legs}'),
      _text(tr('Hoops across the joint'), '${d.hoops.count}'),
      _row(tr('Joint depth tied'), d.hoops.depthMm, 'mm'),
      _word(
        tr('Confinement, 0.75 of the joint face'),
        d.joint.confined
            ? tr('Met')
            : '${(d.joint.confinementRatio * 100).toStringAsFixed(0)}%',
        d.joint.confined,
      ),
      if (!d.joint.passes) ...[
        const SizedBox(height: 6),
        _note(
          '${tr('Eq [6-58] fails: the clause\'s answer is to enlarge the joint, not to add steel.')} '
          '${trf('It needs A_j = {0} mm2, so b_j = {1} mm, which at this column depth is a beam {2} mm wide or a column {3} mm deep.', [d.hoops.ajNeededMm2.toStringAsFixed(0), d.hoops.bjNeededMm.toStringAsFixed(0), d.hoops.beamWidthNeededMm.toStringAsFixed(0), (d.hoops.bjNeededMm - d.input.beamWidthMm).toStringAsFixed(0)])}',
          p.fail,
        ),
      ],
      SectionLabel('THE CAGE, CONTINUOUS', trailing: 'OWN ENGINE'),
      _row(tr('Beam bar L_d, eta 1.30'), d.continuity.beamTopLdMm, 'mm'),
      _row(
        tr('After A_s req / A_s prov'),
        d.continuity.beamTopLdReducedMm,
        'mm',
      ),
      _row(
        tr('Offered through the joint'),
        d.continuity.beamTopAvailableMm,
        'mm',
      ),
      _row(tr('Column bar L_d'), d.continuity.columnBarLdMm, 'mm'),
      _row(
        tr('Offered into the beam'),
        d.continuity.columnBarAvailableMm,
        'mm',
      ),
      _row(
        tr('Column depth that would work'),
        d.continuity.columnDepthNeededMm,
        'mm',
      ),
      _row(tr('Largest bar that works'), d.continuity.barNeededMm, 'mm'),
      _row(tr('With a 90 degree hook'), d.continuity.beamTopLdHookedMm, 'mm'),
      _row(tr('Bend diameter, table 4-7'), d.continuity.bendDiameterMm, 'mm'),
      _word(
        tr('Bar end, 150 mm from the axis'),
        '${d.continuity.supportEndMm.toStringAsFixed(0)} mm',
        d.continuity.supportEndOk,
      ),
      _word(
        tr('Cover, 2 phi minimum'),
        d.continuity.coverOk ? tr('Met') : tr('Short'),
        d.continuity.coverOk,
      ),
    ];
    final checksStage = <Widget>[
      SectionLabel(
        _grade == DuctilityLevel.limited
            ? '6-8-2-2-3 · THE COLUMN AT THE JOINT'
            : '6-8-2-3-2 · THE COLUMN AT THE JOINT',
        trailing: _grade == DuctilityLevel.limited
            ? 'CODE, p.6-84'
            : 'CODE, p.6-87',
      ),
      FrameResultsCard(
        // One reason for four rows is one sentence, printed once above
        // them: the frame has not declared its ductility grade, so the
        // adequate grade's four questions are not asked of it.
        caption: _sharedCheckNote(d.jointChecks),
        verdict: FamilyVerdict(
          fail: d.jointChecks
              .where((c) => c.state == FrameJointCheckState.failed)
              .length,
          // A clause that does not ask this of this member, and a check
          // whose input is missing, are both a question the engineer still
          // owes an answer - not a clean row. They are counted with the
          // advisory ones so the badge can never read 0 and 0 over a card
          // full of unanswered rows.
          review: d.jointChecks
              .where((c) => c.state != FrameJointCheckState.passed)
              .length,
          open: 0,
          clean: d.jointChecks
              .where((c) => c.state == FrameJointCheckState.passed)
              .length,
          empty: 0,
        ),
        // The rows are the engine's own check list - the same list the
        // element's verification tab reads - so the card and the tab can
        // never say two different things about one column.
        checks: [
          for (final c in d.jointChecks)
            BoardCheck(
              // The row's name is short because the board's label column
              // is short; the clause's own sentence, which is long, goes in
              // the note under it where it can wrap and still be read.
              label: _checkName(c.key),
              note: [
                c.textIn(arabic: isArabic),
                if (_sharedCheckNote(d.jointChecks) == null &&
                    c.noteIn(arabic: isArabic).isNotEmpty)
                  c.noteIn(arabic: isArabic),
              ].join(' — '),
              value: switch (c.state) {
                FrameJointCheckState.passed ||
                FrameJointCheckState.failed ||
                FrameJointCheckState.advisory =>
                  '${c.value!.toStringAsFixed(c.decimals)} ${c.unit}'.trim(),
                _ => null,
              },
              maxLimit: (c.value != null && c.limit != null && c.atMost)
                  ? '${c.limit!.toStringAsFixed(c.decimals)} ${c.unit}'.trim()
                  : null,
              minLimit: (c.value != null && c.limit != null && !c.atMost)
                  ? '${c.limit!.toStringAsFixed(c.decimals)} ${c.unit}'.trim()
                  : null,
              utilisation:
                  (c.value != null &&
                      c.limit != null &&
                      c.limit! > 0 &&
                      c.value! > 0)
                  ? (c.atMost ? c.value! / c.limit! : c.limit! / c.value!)
                  : null,
              state: switch (c.state) {
                FrameJointCheckState.passed => BoardState.ok,
                FrameJointCheckState.failed => BoardState.review,
                FrameJointCheckState.advisory => BoardState.review,
                FrameJointCheckState.notAsked ||
                FrameJointCheckState.notComputed => BoardState.notComputed,
              },
            ),
        ],
      ),
      const SizedBox(height: 8),
      // The same sentence, from the same constant, that the footing and pile
      // cap screens carry - and only while it is true. Once the seismic force
      // is in the solve, a line saying the seismic case is not checked is a lie
      // of the kind this file spent the night correcting.
      if (!_seismicApplied) const SeismicNote(),
      if (_seismicApplied)
        _note(
          trf(
            _frames == 1
                ? 'Seismic case: {0} kN horizontal at the beam, base shear {1} '
                      'kN, column utilisation {2}. The whole storey force is on '
                      'this frame - change the frame count if more than one '
                      'frame resists this direction.'
                : 'Seismic case: {3} kN on the building, of which {0} kN on '
                      'this frame (frames resisting sideways: {4}); base shear '
                      '{1} kN, column utilisation {2}.',
            [
              _seismicKN.toStringAsFixed(1),
              d.analysis.baseShearKN.toStringAsFixed(2),
              d.columnUtilisation.toStringAsFixed(3),
              _seismicTotalKN.toStringAsFixed(1),
              '$_frames',
            ],
          ),
          p.muted,
        ),
      _note(_verdictAr(d), stateColour),
      _note(
        tr(
          'The joint is the part of the column inside the beam\'s depth, '
          '6-6 on printed 6-64.',
        ),
        p.muted,
      ),
      const SizedBox(height: 14),
      // The element's own test sheet, which the five stages replaced when this
      // screen was rebuilt: the board above is the joint's code clauses, and
      // this is the element's verification, the same requirement read at the
      // level of the member. It sits under the board rather than in a sixth
      // tab, because five tabs already fill a 360 dp strip and a hidden tab is
      // how this content disappeared once.
      VerificationTab(sheet: frameVerification(d)),
    ];

    final scheduleStage = <Widget>[
      const SizedBox(height: 10),
      SectionLabel('THE BARS, CUT AND COUNTED', trailing: 'OWN ENGINE'),
      Text(
        tr(
          'One row per call the engine made. The cut lengths are written out '
          'term by term under the table: a length a man cannot check is a '
          'length he cuts wrong forty times.',
        ),
        style: _style(10, p.muted),
      ),
      const SizedBox(height: 6),
      ScheduleBlock(schedule: portalFrameSchedule(d)),
    ];

    return SheetScaffold(
      title: tr('Standalone rigid frame'),
      subtitle: tr('ONE BAY / ONE STOREY / MONOLITHIC JOINT'),
      // Nothing under the joint clause was computed while the frame has not
      // declared its grade, and «مراجعة» would say the checks ran and some
      // want a look. They did not run.
      stateWord: _grade == null ? ElementStatus.invalid.label() : tr(d.verdict),
      stateColor: _grade == null
          ? ElementStatus.invalid.colour(context)
          : stateColour,
      tabs: [
        tr('INPUTS'),
        tr('DESIGN'),
        tr('CHECKS'),
        tr('SCHEDULE'),
        tr('DRAWING'),
      ],
      tabIndex: _stage,
      onTab: (i) => setState(() => _stage = i),
      children: switch (_stage) {
        0 => inputsStage,
        1 => designStage,
        2 => checksStage,
        3 => scheduleStage,
        _ => drawingStage,
      },
    );
  }

  /// The three load cases, as a table: what each column takes and its share.
  Widget _distributionTable(PortalLoadDistribution d) {
    final p = context.palette;
    Widget cell(String text, {bool bold = false, Color? colour}) => Text(
      text,
      style: _style(
        bold ? 10.5 : 10,
        colour ?? p.inkSoft,
      ).copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w400),
    );
    Widget row(PortalLoadCase c, String name) {
      final left = c.leftKN;
      final right = c.rightKN;
      final total = left + right;
      return Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: cell(name)),
                // The two numbers are named, not left to be worked out: the
                // bar under them splits the same pair, and a reader who has to
                // guess which is which reads the wrong column.
                cell(
                  '\u2066${left.toStringAsFixed(1)} / '
                  '${right.toStringAsFixed(1)}\u2069 kN '
                  '${tr('(left / right)')}',
                  bold: true,
                ),
              ],
            ),
            const SizedBox(height: 3),
            // The share of each column, drawn: the loaded column is the wide
            // part of the bar, and the split is read without a percentage.
            SizedBox(
              height: 7,
              child: Row(
                children: [
                  Expanded(
                    flex: total <= 0
                        ? 1
                        : (left / total * 1000).round().clamp(1, 999),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.brand.withValues(alpha: 0.55),
                        borderRadius: const BorderRadius.horizontal(
                          left: Radius.circular(3),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: total <= 0
                        ? 1
                        : (right / total * 1000).round().clamp(1, 999),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.mutedDeep.withValues(alpha: 0.45),
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
            cell(
              '${tr('left')} ${(c.leftShare * 100).toStringAsFixed(1)}% · '
              '${tr('right')} ${(c.rightShare * 100).toStringAsFixed(1)}%',
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row(d.symmetric, tr('Dead + live over the whole bay')),
        row(d.liveLeft, tr('Dead everywhere, live on the left half')),
        row(d.liveRight, tr('Dead everywhere, live on the right half')),
      ],
    );
  }

  /// The influence panel: the label, the line's own note, the picks and the
  /// chart. One builder, so the panel on a half-entered sheet and the panel on
  /// a designed one are the same picture and the same picks.
  Widget _influencePanel({
    required SheetPalette p,
    required PortalDrawColors colours,
    required PortalInfluenceSet? influence,
    required double spanM,
    required double loadPositionM,
    required String trailing,
    required String note,
  }) {
    final lines = influence?.all ?? const <PortalInfluenceLine>[];
    final picked = lines.isEmpty
        ? null
        : lines[_line.clamp(0, lines.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel('INFLUENCE LINES', trailing: trailing),
        _note(tr(note), p.muted),
        if (lines.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < lines.length; i++)
                _pill(
                  '${tr(lines[i].label)} · ${lines[i].unit}',
                  i == _line,
                  () => setState(() => _line = i),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Container(
          height: 168,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.fill.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.fill.withValues(alpha: 0.12)),
          ),
          child: CustomPaint(
            painter: PortalInfluencePainter(
              line: picked,
              spanM: spanM,
              colors: colours,
              loadPositionM: loadPositionM,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }

  /// What each colour on the steel section means.
  ///
  /// A legend under the drawing, never on it: a label written across a line is
  /// a number the reader has to reconstruct, and the last one that was written
  /// on a line had the line through it.
  Widget _steelLegend(SheetPalette p, PortalJointSteel steel) {
    Widget item(Color colour, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 11, height: 3, color: colour),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: _style(10.5, p.muted))),
      ],
    );
    // Every bar callout is one LTR run: a count, a Ø and a diameter inside an
    // Arabic sentence were being reordered, and "2Ø16" came out as "2016" - a
    // bar callout that reads as a year. The isolate marks are invisible and
    // cost nothing; the callout then keeps its own order in any sentence.
    String bar(int count, double dia) => '\u2066$countØ${dia.round()}\u2069';
    final bars =
        '${tr('Longitudinal bars')}: '
        '${tr('beam')} ${bar(steel.beamTopBars, steel.topBarMm)} '
        '${tr('top')} · ${bar(steel.beamBottomBars, steel.bottomBarMm)} '
        '${tr('bottom')} · ${tr('column')} '
        '${bar(steel.columnFaceBars, steel.columnBarMm)} ${tr('a face')}';
    final ties =
        '${tr('Hoops and stirrups')}: '
        '\u2066Ø${steel.hoopDiaMm.round()}@${steel.hoopSpacingMm.round()}\u2069 '
        '${tr('in the joint')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        item(p.rebar, bars),
        const SizedBox(height: 3),
        item(p.mutedDeep, ties),
        const SizedBox(height: 3),
        // The dimension lines on the drawing are `p.mutedDeep`, so the chip
        // that stands for them is that grey and not the lighter one: a legend
        // whose swatch is a shade off the line it names is a legend the reader
        // stops trusting.
        item(
          p.mutedDeep,
          '${tr('Dimensions and cover')}: c = ${steel.coverMm.round()} mm',
        ),
        const SizedBox(height: 3),
        // The accent dimension is the one number on the drawing that carries a
        // verdict, and a bare 550 beside a 600 and a 500 reads as another
        // dimension of the concrete. It says what it is and where it comes from.
        item(
          p.brand,
          '${tr('Anchorage the joint offers')}: '
          '\u2066${steel.columnBarAvailableMm.round()} mm\u2069 = '
          '${tr('Beam depth')} ${steel.beamDepthMm.round()} − '
          '${tr('cover')} ${steel.coverMm.round()}',
        ),
      ],
    );
  }

  Widget _pill(String label, bool on, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: on
            ? context.palette.brand.withValues(alpha: 0.16)
            : Colors.transparent,
        border: Border.all(
          color: on ? context.palette.brand : context.palette.hairline,
        ),
      ),
      child: Text(
        label,
        style: _style(9.5, on ? context.palette.brand : context.palette.ink),
      ),
    ),
  );

  /// The verdict in Arabic, composed here from the numbers the engine
  /// computed, so the sentence the engineer reads is the sentence the rows
  /// above it add up to - and so it names the next move, not only the failure.
  String _verdictAr(PortalFrameDesign d) {
    if (!d.joint.passes) {
      return 'قص الوصلة ${d.joint.qUjhKN.toStringAsFixed(1)} كN أكبر من '
          '${d.joint.qUjmaxKN.toStringAsFixed(1)} كN اللي الوصلة بتشيلها، '
          'معادلة [6-58]. الحديد مش بيحل ده؛ اللي بيحله: توسيع الوصلة '
          '(عرض الكمرة أو عمق العمود)، أو تحسين الإحاطة، أو تقليل λ بنوع (١) '
          'لو الإطار مش مصمم للزلازل.';
    }
    if (!d.columnDemand.inside) {
      final fix = d.columnFix;
      final parts = <String>[
        'العمود بره منحنى التفاعل: '
            '${(d.columnDemand.utilisation * 100).toStringAsFixed(0)}٪ من المقطع. '
            'المقطع بيشيل ${fix.momentCapacityKNm.toStringAsFixed(1)} كN.م عند '
            'الحمل المحوري ده',
      ];
      if (fix.axialCapacityAtDemandMomentKN > 0) {
        parts.add(
          'أو ${fix.axialCapacityAtDemandMomentKN.toStringAsFixed(0)} كN عند '
          'العزم ده',
        );
      }
      final trial = fix.trialWorks
          ? 'ينفع: ${fix.trialFaceBars} سيخ في الوش و${fix.trialSideBars} في '
                'الجنب ← ${(fix.trialUtilisation * 100).toStringAsFixed(0)}٪'
          : 'ومش كفاية: ${fix.trialFaceBars} سيخ في الوش و${fix.trialSideBars} '
                'في الجنب ← ${(fix.trialUtilisation * 100).toStringAsFixed(0)}٪، '
                'فالمقطع نفسه محتاج يكبر';
      return '${parts.join('، ')}. والحل: قلّل العزم أو الحمل لحد الأرقام دي، '
          'أو زوّد المقطع، أو زوّد الحديد — $trial.';
    }
    if (!d.joint.confined) {
      return 'الوصلة مش محصورة بشرط الـ0.75 (بند 6-6-2 فقرة 7): مساحة الكمرة '
          '${d.joint.beamAreaMm2.toStringAsFixed(0)} مم² مقابل '
          '${(0.75 * d.joint.confinedFaceAreaMm2).toStringAsFixed(0)} مم² مطلوبة. '
          'وk_j هنا مقروء لوصلة محصورة، فالناتج مراجعة مش تمرير.';
    }
    if (!d.continuity.coverOk) {
      return 'الغطاء ${d.input.coverMm.toStringAsFixed(0)} مم أصغر من 2φ = '
          '${(2 * d.input.topBarMm).toStringAsFixed(0)} مم (بند 4-2-5-4-1). '
          'زوّد الغطاء أو قلّل قطر السيخ.';
    }
    if (!d.continuity.supportEndOk) {
      return 'نهاية سيخ الكمرة على ${d.continuity.supportEndMm.toStringAsFixed(0)} مم '
          'من محور الركيزة، والحد الأدنى ١٥٠ مم (بند ٤-٢-٥-٤-٧-أ).';
    }
    if (!d.continuity.anchored) {
      final hook = d.continuity.beamTopAnchoredWithHook
          ? 'الركنة ٩٠° بتنزّله لـ'
                '${d.continuity.beamTopLdHookedMm.toStringAsFixed(0)} مم '
                'وقطر الانحناء الداخلي ${d.continuity.bendDiameterMm.toStringAsFixed(0)} مم '
                '— فالركنة هي اللي متمّكّنه.'
          : 'والركنة ٩٠° بتنزّله لـ'
                '${d.continuity.beamTopLdHookedMm.toStringAsFixed(0)} مم ولسه '
                'مش كفاية.';
      return 'الحديد المستمر مش متمكّن مستقيم: سيخ الكمرة العلوي عايز '
          '${d.continuity.beamTopLdReducedMm.toStringAsFixed(0)} مم '
          '(η = ١٫٣٠ لأنه أفقي وتحت منه أكتر من ٣٠٠ مم خرسانة)، والوصلة بتدي '
          '${d.continuity.beamTopAvailableMm.toStringAsFixed(0)} مم. $hook '
          'والحلول: عمود بعمق ${d.continuity.columnDepthNeededMm.toStringAsFixed(0)} مم، '
          'أو سيخ مش أكبر من ${d.continuity.barNeededMm.toStringAsFixed(1)} مم، '
          'أو تقليل بنسبة الحديد المطلوب/الموجود — وده مطبَّق فوق أصلاً.';
    }
    return 'كل الفحوصات عدّت: القص، والعمود، والوصلة، والتمكين.';
  }

  Widget _choice<T>(
    String label,
    T value,
    List<T> options,
    String Function(T) word,
    void Function(T) onPick,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        SizedBox(
          width: 104,
          child: Text(label, style: _style(10.5, context.palette.muted)),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final o in options)
                GestureDetector(
                  onTap: () => onPick(o),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: o == value
                          ? context.palette.brand.withValues(alpha: 0.18)
                          : context.palette.fill.withValues(alpha: 0.05),
                      border: Border.all(
                        color: o == value
                            ? context.palette.brand
                            : context.palette.fill.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Text(
                      word(o),
                      style: _style(
                        9.5,
                        o == value
                            ? context.palette.brand
                            : context.palette.inkSoft,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row(String label, double value, String unit) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        // 11 pt, not 10: at 10 pt an underscore before a j reads as an Arabic
        // ز on a phone, and «b_j» came back from a reader as «b_ز». The symbol
        // was right and the size was the defect.
        Expanded(child: Text(label, style: _style(11, context.palette.muted))),
        Text(
          '${value.toStringAsFixed(value.abs() >= 1000 ? 0 : 2)} $unit',
          style: _style(11, context.palette.ink),
        ),
      ],
    ),
  );

  /// A row whose number is a count, not a measurement: two legs, seven hoops,
  /// not 2.00 and 7.00.
  Widget _text(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: _style(10, context.palette.muted))),
        Text(value, style: _style(10.5, context.palette.ink)),
      ],
    ),
  );

  Widget _word(String label, String word, bool ok) => Padding(
    padding: const EdgeInsets.only(bottom: 3),
    child: Row(
      children: [
        Expanded(child: Text(label, style: _style(10, context.palette.muted))),
        Text(
          word,
          style: _style(10.5, ok ? context.palette.pass : context.palette.fail),
        ),
      ],
    ),
  );

  Widget _note(String text, Color colour) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colour.withValues(alpha: 0.45)),
        color: colour.withValues(alpha: 0.06),
      ),
      child: Text(text, style: _style(10, context.palette.inkSoft)),
    ),
  );

  /// One row of 6-8-2-3-2 or 6-8-2-2-3: the letter and what it asks, the number
  /// against the number, and the line that says why. A row with no verdict wears
  /// its own word, never a tick.
  /// The reason every check row is giving, when they all give the same one.
  ///
  /// A frame that has not declared its ductility grade is not asked the
  /// adequate grade's four questions, and each of the four says so in the same
  /// words. Four copies of one sentence is not four findings.
  String? _sharedCheckNote(List<FrameJointCheck> checks) {
    if (checks.length < 2) return null;
    final notes = checks
        .map((c) => c.noteIn(arabic: isArabic))
        .where((n) => n.isNotEmpty)
        .toSet();
    if (notes.length != 1) return null;
    // The cause is named, and so is the one place that fixes it: a sentence
    // that says what is missing without saying where to set it leaves the
    // reader to hunt the screen for it.
    return '${notes.first} '
        '${tr('Set it above, 6-8-2-1: Ductility.')}';
  }

  /// The short name a board row can hold, for a check whose own sentence runs
  /// to two lines. The sentence itself is not lost: it is the row's note.
  String _checkName(String key) => switch (key) {
    'a1' => pickText('أصغر بعد في القطاع', 'least dimension'),
    'a2' => pickText('نسبة الأسفل للأكبر', 'bottom ratio'),
    'b' => pickText('بعد العمود مع الكمرة', 'column depth'),
    'c' => pickText('ΣM_c مقابل 1.2 ΣM_g', 'ΣM_c vs 1.2 ΣM_g'),
    'so' => pickText('تباعد كانات الوصلة', 'joint stirrup spacing'),
    'soRest' => pickText('تباعد باقي الكانات', 'stirrup spacing'),
    'faces' => pickText('الأوجه المحيطة', 'confined faces'),
    _ => key,
  };

  static TextStyle _style(double size, Color colour) => TextStyle(
    fontFamily: 'Manrope',
    fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
    fontSize: size,
    color: colour,
  );
}
