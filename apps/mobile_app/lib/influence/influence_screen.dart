/// شاشة أفعال القوى الداخلية (N, Q, M) وخطوط التأثير للكمرات والجمالونات.
///
/// الشاشة بتحسب من جديد مع كل حركة: مفيش زر «احسب». كل رقم على الرسمة هو
/// نتيجة نفس المحرك اللي بيختبره tool/influence_check.dart مقابل الحلول
/// المغلقة.
library;

import 'dart:math' as math;

import '../l10n.dart';

import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';

import '../design/sheet_scaffold.dart';
import '../design/system/tokens.dart';
import '../design/usage_guide.dart';
import '../design/value_row.dart';
import 'beam_model.dart';
import 'equation.dart';
import 'load_path.dart';
import 'beam_solver.dart';
import 'section_forces.dart';
import 'influence_line.dart';
import 'load_train.dart';
import 'load_cases.dart';
import 'influence_painters.dart';
import 'building_frame_view.dart';
import 'hall_frame_view.dart';
import 'frame_view.dart';
import 'influence_guide.dart';
import 'truss_custom.dart';
import 'truss_model.dart';
import 'truss_solver.dart';

class InfluenceScreen extends StatefulWidget {
  const InfluenceScreen({
    super.key,
    this.initialPosition,
    this.initialSpan,
    this.initialTab = 0,
    this.initialPattern = 0,
    this.initialSupport,
    this.initialFrameMember,
  });

  /// What the screen opens with. Used by the dev route and the screenshot
  /// test; the user changes all of it on screen.
  final double? initialPosition;
  final double? initialSpan;

  /// The tab the screen opens on: 0 beams, 1 trusses, 2 frame, 3 building
  /// frame, 4 hall frame. The Tools section has a door straight to the frame,
  /// because a reader who wants a frame should not have to guess that it is a
  /// tab inside the influence lines.
  final int initialTab;
  final int initialPattern;

  /// Opens with this support picked, so its type buttons are on screen.
  final int? initialSupport;

  /// Opens the frame tab with this member selected.
  final int? initialFrameMember;

  @override
  State<InfluenceScreen> createState() => _InfluenceScreenState();
}

class _InfluenceScreenState extends State<InfluenceScreen> {
  late int _tab = widget.initialTab; // 0 beam, 1 truss, 2 frame
  int _pattern = 0; // 0 simple, 1 cantilever, 2..4 continuous, 5 fixed-fixed
  LoadKind _kind = LoadKind.point;
  double _span = 6.0;
  double _pos = 2.5;
  double _patch = 2.0;

  /// The shape of the distributed load: 0 uniform, 1 triangular, 2 trapezoid.
  /// A triangle and a trapezoid are the same object as a uniform load with
  /// w2 = 0 or two different intensities, so nothing downstream needs a new
  /// type.
  int _distShape = 0;
  double _w2 = 3.0;
  double _p = 10.0;
  double _w = 5.0;
  double _couple = 9.0;
  double _section = 3.0;

  /// Dead and live intensity per span, so one span can carry more live load
  /// than the next; the pattern cases then load one span at a time.
  final List<double> _deadPer = [4, 4, 4, 4];
  final List<double> _livePer = [6, 6, 6, 6];
  int? _shownCase;
  bool _dragging = false;
  int? _selectedSupport;

  /// One kind per span end. The pattern buttons are only a quick setup; after
  /// that every support is set on its own by tapping it on the drawing.
  late List<SupportKind?> _kinds;

  // truss
  int _panels = 2;
  double _panelLen = 4.0;
  double _trussHeight = 2.0;
  int _trussLoad = 1; // bottom joint carrying the load
  TrussStyle _style = TrussStyle.warren;

  // ---- جمالون حر: العقد والأعضاء بيد المستخدم ----
  bool _freeTruss = false;
  static const String _jointsText = '0,0\n4,0\n8,0\n0,3\n4,3\n8,3';
  static const String _membersText =
      '0,1\n1,2\n3,4\n4,5\n0,3\n1,4\n2,5\n0,4\n4,2';
  int _pinJoint = 0;
  int _rollerJoint = 2;
  bool _freeEdited = false;
  int? _pathFrom;
  int? _pathTo; // أول ما المستخدم يعدّل، اللافتة EXAMPLE تتشال

  // ---- الحمل المحدد على الكمرة ----
  //
  // A load that has been added had no handle: the sliders went on making a new
  // one and nothing on the drawing said which load they would move. These are
  // the fix - the load the sliders edit, the drag in progress, and the note that
  // says a load landed and is now selected.
  int? _selectedLoad;
  String? _addNotice;
  int? _dragLoad;

  /// Where the finger went down on the beam, so a fast drag still picks the
  /// load it started on: the pan's own start position is already past the
  /// touch slop by the time it is reported.
  Offset? _panDownAt;

  // ---- الجمالون الحر: عقد وأعضاء بصفوف ----
  //
  // The nodes and members were two text areas that took "x,y" and "i,j", and a
  // wrong line was rejected with a message about the syntax. They are rows now:
  // a node has an x box and a y box, a member has two pickers, and nothing has
  // to be remembered.
  late List<TrussJoint> _joints;
  late List<(int, int)> _pairs;
  int? _selectedJoint;
  bool _placingNode = false;
  int? _dragNode;

  // ---- عربة أحمال متحركة ----
  int _axles = 2;
  double _axleSpacing = 2.0;
  double _axleKN = 50;

  /// Where the trolley's first axle stands, in metres from the left end. It is
  /// moved by the slider, by the number box beside it and by a finger on the
  /// chart, and all three write this one value.
  double _trainAt = 0;
  double _trussP = 10.0;
  final List<BeamLoad> _addedLoads = [];
  String _member = 'D1';

  int get _spanCount => switch (_pattern) {
    2 => 2,
    3 => 3,
    4 => 4,
    _ => 1,
  };

  double get _length => _spanCount * _span;

  List<double> get _spans => List<double>.filled(_spanCount, _span);

  List<SupportKind?> get _supports => _kinds;

  /// The quick setups the buttons apply.
  List<SupportKind?> _kindsFor(int pattern) => switch (pattern) {
    0 => const [SupportKind.pin, SupportKind.roller],
    1 => const [SupportKind.fixed, null],
    5 => const [SupportKind.fixed, SupportKind.fixed],
    _ => [
      SupportKind.pin,
      for (var i = 0; i < _spanCount - 1; i++) SupportKind.roller,
      SupportKind.roller,
    ],
  };

  BeamModel get _model {
    final loads = <BeamLoad>[];
    // لو فيه أحمال مضافة، هي اللي بتحكم — الحمل اللي على السلايدرز بيبقى للمعاينة بس
    if (_addedLoads.isNotEmpty) {
      loads.addAll(_addedLoads);
      return BeamModel(spans: _spans, supports: _supports, loads: loads);
    }
    // The drawing and the analysis read the same load: the draft is built once,
    // in _currentLoad, and the picture is of what was solved.
    loads.add(_currentLoad());
    return BeamModel(spans: _spans, supports: _supports, loads: loads);
  }

  /// الحمل اللي السلايدرز واقفة عليه دلوقتي — بيتحوّل لحمل مرسوم.
  BeamLoad _currentLoad() {
    final length = _length;
    final pos = _pos.clamp(0.0, length);
    switch (_kind) {
      case LoadKind.point:
        return BeamLoad.point(pos, _p);
      case LoadKind.distributed:
        final len = math.min(_patch, length);
        final a = (pos - len / 2).clamp(0.0, length - len);
        final w2 = switch (_distShape) {
          0 => _w,
          1 => 0.0,
          _ => _w2,
        };
        return BeamLoad.distributed(a, a + len, _w, w2);
      case LoadKind.moment:
        return BeamLoad.couple(pos, _couple);
    }
  }

  String _loadLabel(BeamLoad l) {
    switch (l.kind) {
      case LoadKind.point:
        return trf('P = {0} kN at {1} m', [fmt(l.p), fmt(l.x1)]);
      case LoadKind.distributed:
        return trf('w = {0} kN/m from {1} to {2} m', [
          fmt(l.w1),
          fmt(l.x1),
          fmt(l.x2),
        ]);
      case LoadKind.moment:
        return trf('M = {0} kNm at {1} m', [fmt(l.m), fmt(l.x1)]);
    }
  }

  /// الجمالون الحر: العقد والأعضاء اللي في المحرر، أو سبب الرفض.
  ({TrussModel? model, String? error}) get _freeResult {
    if (_joints.length < 3) {
      return (
        model: null,
        error: trf('The truss needs at least three joints - you have {0}.', [
          '${_joints.length}',
        ]),
      );
    }
    if (_pairs.isEmpty) {
      return (model: null, error: tr('No members: add at least one member.'));
    }
    final members = <TrussMember>[];
    for (final (i, j) in _pairs) {
      if (i == j ||
          i < 0 ||
          j < 0 ||
          i >= _joints.length ||
          j >= _joints.length) {
        continue;
      }
      final a = _joints[i], b = _joints[j];
      if ((a.x - b.x).abs() < 1e-9 && (a.y - b.y).abs() < 1e-9) continue;
      members.add(TrussMember(i, j, label: 'M${members.length + 1}'));
    }
    if (members.isEmpty) {
      return (
        model: null,
        error: tr(
          'No valid members: every member has to join two different joints.',
        ),
      );
    }
    return buildFreeTruss(
      joints: _joints,
      members: members,
      pinJoint: _pinJoint,
      rollerJoint: _rollerJoint,
      loadJoint: _trussLoad,
      loadKN: _trussP,
    );
  }

  TrussModel get _trussBase {
    if (_freeTruss) {
      final r = _freeResult;
      // لو الإدخال مرفوض، بنرسم قالب مؤقت للعرض بس — والأرقام مش بتطلع
      return r.model ??
          warrenTruss(panels: 2, panel: _panelLen, height: _trussHeight);
    }
    return _style == TrussStyle.warren
        ? warrenTruss(panels: _panels, panel: _panelLen, height: _trussHeight)
        : panelTruss(
            panels: _panels,
            panel: _panelLen,
            height: _trussHeight,
            style: _style,
          );
  }

  TrussModel get _truss {
    if (_freeTruss) return _trussBase;
    final base = _trussBase;
    final joint = _trussLoad.clamp(0, _panels);
    return TrussModel(
      joints: base.joints,
      members: base.members,
      supports: base.supports,
      loads: {joint: (0.0, -_trussP)},
    );
  }

  String get _patternName => switch (_pattern) {
    0 => tr('simple beam'),
    1 => tr('cantilever'),
    2 => tr('two spans, one internal support'),
    3 => tr('three spans'),
    4 => tr('four spans'),
    _ => tr('fixed at both ends'),
  };

  void _setPattern(int p) {
    setState(() {
      _pattern = p;
      _kinds = _kindsFor(p);
      _selectedSupport = null;
      _pos = math.min(_pos, _spanCount * _span);
      _section = math.min(_section, _length);
    });
  }

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
    _pattern = widget.initialPattern;
    _span = widget.initialSpan ?? _span;
    _pos = widget.initialPosition ?? _pos;
    _kinds = _kindsFor(_pattern);
    _selectedSupport = widget.initialSupport;
    _section = math.min(_section, _length);
    // The free truss opens on the example it always opened on, read once
    // through the parser that used to read the text areas, so the default shape
    // is the same one.
    final parsed = parseTrussInput(
      jointsText: _jointsText,
      membersText: _membersText,
    );
    _joints = parsed.error == null
        ? List<TrussJoint>.of(parsed.joints)
        : [
            const TrussJoint(0, 0),
            const TrussJoint(4, 0),
            const TrussJoint(8, 0),
          ];
    _pairs = parsed.error == null
        ? [for (final m in parsed.members) (m.i, m.j)]
        : [(0, 1), (1, 2)];
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final colors = InfluenceColors(
      p.textPrimary,
      p.textSecondary,
      p.accent,
      p.warning,
      palette: p,
    );

    return SheetScaffold(
      // Arabic screen: the bar keeps its words, and tr() leaves an Arabic key
      // alone.
      title: tr('Internal force actions and influence lines'),
      // The eyebrow names the sheet and what it draws, not the title again:
      // a bar that repeats its own name spends the one line it has.
      subtitle: tr('Influence lines / beams · trusses · frames'),
      // This page draws what the solver produced; it grades nothing.
      //
      // The frame tab carries its own line and its own ARITHMETIC ONLY label
      // on every row, so the sheet-wide barrier is not repeated there: a
      // warning that appears twice is read once. Every other tab keeps it.
      notice: _tab != 2,
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        _tabs(p),
        UsageGuideRow(guide: influenceGuideForTab(_tab)),
        const SizedBox(height: 10),
        if (_tab == 0)
          ..._beamBody(p, colors)
        else if (_tab == 1)
          ..._trussBody(p, colors)
        else if (_tab == 2)
          FrameView(initialMember: widget.initialFrameMember)
        else if (_tab == 3)
          const BuildingFrameView()
        else
          const HallFrameView(),
      ],
    );
  }

  // ---------------------------------------------------------------- beam ---

  List<Widget> _beamBody(Palette p, InfluenceColors colors) {
    final model = _model;
    final solution = solveBeam(model);
    final diagram = solution.ok ? solution.diagram(perSpan: 80) : null;
    final section = _section.clamp(0.0, model.length);
    final il = solution.ok
        ? influenceLines(model, sections: [section], steps: 90)
        : null;

    return [
      _chips(
        p,
        tr('Support type'),
        [
          tr('simply supported'),
          tr('cantilever'),
          tr('two spans'),
          tr('three spans'),
          tr('four spans'),
          tr('fixed both ends'),
        ],
        _pattern,
        _setPattern,
      ),
      _chips(
        p,
        tr('Load type'),
        [tr('point'), tr('distributed'), tr('moment')],
        _kind.index,
        (i) => setState(() {
          _kind = LoadKind.values[i];
          // The chips describe the load the sliders are about to make, so
          // picking one lets go of the load that was selected.
          _selectedLoad = null;
        }),
      ),
      if (_kind == LoadKind.distributed)
        _chips(
          p,
          tr('Distributed shape'),
          [tr('uniform'), tr('triangular'), tr('trapezoidal')],
          _distShape,
          (i) => setState(() {
            _distShape = i;
            _selectedLoad = null;
          }),
        ),
      _card(p, [
        Row(
          children: [
            _small(p, _patternName),
            const Spacer(),
            if (solution.ok)
              _small(
                p,
                trf('L = {0} m · {1} supports', [
                  fmt(model.length),
                  '${model.supports.whereType<SupportKind>().length}',
                ]),
              ),
          ],
        ),
        if (solution.ok)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              _beamKindLine(model),
              textAlign: TextAlign.start,
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10.5,
                height: lineHeight(1.4),
              ),
            ),
          ),
        Row(children: [const SizedBox.shrink()]),
        const SizedBox(height: 6),
        _beamPanel(p, colors, model, section),
        _supportStrip(p),
        if (_selectedSupport != null && _selectedSupport! < _kinds.length)
          _supportChooser(p, _selectedSupport!)
        else
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Text(
              tr('Tap a support to change its type, and a load to select it.'),
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10.5,
                height: lineHeight(1.4),
              ),
            ),
          ),
        const SizedBox(height: 4),
        ..._loadEditor(p, model),
      ]),
      if (!solution.ok)
        _card(p, [
          Text(
            solution.error ?? tr('The beam is not stable.'),
            style: TextStyle(
              color: p.error,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ])
      else ...[
        if (solution.upliftSupports.isNotEmpty) _upliftCard(p, solution),
        if (_hoggingAt(model, solution).isNotEmpty)
          _hoggingCard(p, model, _hoggingAt(model, solution)),
        // The row runs right to left: the first entry in this list is drawn at
        // the right, which is where the reading starts. So the list is written
        // in reading order: Qmax, Mmax, then the reactions A and B.
        _summary(p, [
          ('Qmax', '${fmt(diagram!.maxAbsQ)} kN'),
          if (diagram.maxM.abs() > 0.005)
            ('Mmax', '${fmt(diagram.maxM)} kNm @ ${fmt(diagram.xAtMaxM)} m'),
          if (diagram.minM.abs() > 0.005)
            ('Mmin', '${fmt(diagram.minM)} kNm @ ${fmt(diagram.xAtMinM)} m'),
          for (var i = 0; i < solution.reactions.length; i++)
            (
              'R${String.fromCharCode(65 + i)}',
              '${fmt(solution.reactions[i])} kN',
            ),
        ]),
        _card(p, [
          _title(p, tr('M - bending moment (kNm)')),
          const SizedBox(height: 4),
          SizedBox(
            height: 132,
            child: CustomPaint(
              painter: DiagramPainter(
                stations: diagram.stations,
                kind: 'M',
                colors: colors,
                spanEnds: model.spanEnds,
                maxValue: diagram.maxM,
                minValue: diagram.minM,
                xAtMax: diagram.xAtMaxM,
                xAtMin: diagram.xAtMinM,
              ),
            ),
          ),
          _title(p, tr('Q - shear force (kN)')),
          const SizedBox(height: 4),
          SizedBox(
            height: 132,
            child: CustomPaint(
              painter: DiagramPainter(
                stations: diagram.stations,
                kind: 'Q',
                colors: colors,
                spanEnds: model.spanEnds,
                maxValue: diagram.maxQ,
                minValue: diagram.minQ,
                xAtMax: diagram.stations.reduce((a, b) => a.q >= b.q ? a : b).x,
                xAtMin: diagram.stations.reduce((a, b) => a.q <= b.q ? a : b).x,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            tr(
              'N = 0 at every section: the beam carries vertical load only, so '
              'there is no axial force.',
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
        ]),
        _card(p, [
          _title(p, tr('Influence lines - a unit load travelling the span')),
          const SizedBox(height: 2),
          _slider(
            p,
            tr('Reading section'),
            section,
            0,
            model.length,
            (v) => setState(() => _section = v),
            unit: 'm',
          ),
        ]),
        _ilChart(p, colors, tr('Reactions (R)'), il!.reactions, model.length),
        _ilChart(
          p,
          colors,
          trf('Shear Q at the section {0} m', [fmt(section)]),
          il.shears,
          model.length,
        ),
        _ilChart(
          p,
          colors,
          trf('Moment M at the section {0} m', [fmt(section)]),
          il.moments,
          model.length,
        ),
        _simpleBeamCheck(p, model, il, section, _pos),
        _sectionForcesCard(p, model, solution, section),
        _trainCard(p, colors, model, il.moments.first),
        ..._envelope(p, colors, model),
      ],
      _footnote(p),
    ];
  }

  /// القص والعزم عند أي نقطة، بأحمال مركّزة وموزّعة مع بعض.
  Widget _sectionForcesCard(
    Palette p,
    BeamModel model,
    BeamSolution solution,
    double section,
  ) {
    if (!solution.ok) return const SizedBox.shrink();
    final cf = sectionForcesAt(model, section);
    if (cf == null) return const SizedBox.shrink();
    final vEngine = solution.shearAt(cf.x);
    final mEngine = solution.momentAt(cf.x);

    return _card(p, [
      _title(p, trf('Shear and moment at {0} m', [fmt(cf.x)])),
      const SizedBox(height: 4),
      EqText(
        Eq(
          symbol: 'V',
          formula: 'R_A − ΣP − Σw·L',
          subst:
              '${fmt(cf.reaction)}${cf.shearParts.isEmpty ? '' : ' ${cf.shearParts.join(' ')}'}',
          result: fmt(cf.v),
          unit: unitOf('kN'),
          source: tr(
            'Equilibrium of the left part - the engine gives the same number',
          ),
        ),
        textColor: p.textPrimary,
        subtleColor: p.textSecondary,
      ),
      const SizedBox(height: 4),
      EqText(
        Eq(
          symbol: 'M',
          formula: 'R_A·s − ΣP·(s − x) − ΣW·(s − mid)',
          subst:
              '${fmt(cf.reaction)}×${fmt(cf.x)}${cf.momentParts.isEmpty ? '' : ' ${cf.momentParts.join(' ')}'}',
          result: fmt(cf.m),
          unit: unitOf('kNm'),
          source: tr(
            'Equilibrium of the left part - the engine gives the same number',
          ),
        ),
        textColor: p.textPrimary,
        subtleColor: p.textSecondary,
      ),
      Text(
        'engine: V = ${fmt(vEngine)} · M = ${fmt(mEngine)}',
        textDirection: TextDirection.ltr,
        style: TextStyle(color: p.textSecondary, fontSize: 9.5, height: 1.4),
      ),
      Text(
        tr(
          'Method: equilibrium of the part left of the section - the reaction '
          'less every load to its left.',
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
      ),
    ]);
  }

  /// الكمرة البسيطة بحمل مركّز متحرك: خط التأثير بالمعادلة المكتوبة جنب رقم
  /// المحرك عند نفس موضع الحمل — الرقم المتحقق، مش المرسوم.
  Widget _simpleBeamCheck(
    Palette p,
    BeamModel model,
    InfluenceSet il,
    double section,
    double pos,
  ) {
    if (!il.stable || model.supportCount != 2) return const SizedBox.shrink();
    final sp = model.supportPositions;
    final L = model.length;
    if (sp.first.abs() > 1e-9 || (sp.last - L).abs() > 1e-9)
      return const SizedBox.shrink();
    if (il.reactions.length < 2 || il.moments.isEmpty)
      return const SizedBox.shrink();

    final x = pos.clamp(0.0, L);
    final s = section.clamp(0.0, L);
    final vaClosed = (L - x) / L;
    final vbClosed = x / L;
    final mClosed = x <= s ? x * (L - s) / L : s * (L - x) / L;
    final mFormula = x <= s ? 'x*·(L − s)/L' : 's·(L − x*)/L';
    final mSubst = x <= s
        ? '${fmt(x)}×(${fmt(L)} − ${fmt(s)})/${fmt(L)}'
        : '${fmt(s)}×(${fmt(L)} − ${fmt(x)})/${fmt(L)}';

    final vaEngine = il.reactions[0].at(x);
    final vbEngine = il.reactions[1].at(x);
    final mEngine = il.moments.first.at(x);

    Widget row(
      String symbol,
      String formula,
      String subst,
      double closed,
      double engine,
      String unit,
      String source,
    ) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: EqText(
          Eq(
            symbol: symbol,
            formula: formula,
            subst: subst,
            result: fmt(closed),
            unit: unit,
            source: source,
          ),
          textColor: p.textPrimary,
          subtleColor: p.textSecondary,
          fontSize: 10,
        ),
      );
    }

    return _card(p, [
      _title(
        p,
        trf('Simple beam - the influence line by equation at x* = {0} m', [
          fmt(x),
        ]),
      ),
      const SizedBox(height: 4),
      row(
        'V_A',
        '(L − x*)/L',
        '(${fmt(L)} − ${fmt(x)})/${fmt(L)}',
        vaClosed,
        vaEngine,
        '',
        tr('Shear at support A - the engine at the same position'),
      ),
      row(
        'V_B',
        'x*/L',
        '${fmt(x)}/${fmt(L)}',
        vbClosed,
        vbEngine,
        '',
        tr('Shear at support B - the engine at the same position'),
      ),
      row(
        'M',
        mFormula,
        mSubst,
        mClosed,
        mEngine,
        unitOf('kNm'),
        trf('Moment at the section {0} m', [fmt(s)]),
      ),
      Text(
        'engine: V_A = ${fmt(vaEngine)} · V_B = ${fmt(vbEngine)} · M = ${fmt(mEngine)}',
        textDirection: TextDirection.ltr,
        style: TextStyle(color: p.textSecondary, fontSize: 9.5, height: 1.4),
      ),
    ]);
  }

  // --------------------------------------------------------------- truss ---

  List<Widget> _trussBody(Palette p, InfluenceColors colors) {
    final base = _trussBase;
    final solution = solveTruss(_truss);
    final forces = solution.memberForces;
    final selected = base.members.any((m) => m.label == _member)
        ? _member
        : base.members.first.label;
    final path = (_pathFrom != null && _pathTo != null)
        ? LoadPath.between(base, _pathFrom!, _pathTo!)
        : LoadPath.bottomChord(base);
    final il = memberInfluenceLine(base, selected, path: path);

    var maxT = 0.0, maxC = 0.0;
    for (final f in forces) {
      if (f > maxT) maxT = f;
      if (f < maxC) maxC = f;
    }

    final free = _freeTruss ? _freeResult : null;
    // المفصل بيدي ردّين والرولر ردّ واحد — العدد من نوع الإسناد مش من عدده
    final reactionCount = base.supports.values.fold<int>(
      0,
      (sum, kind) => sum + (kind == TrussSupport.pin ? 2 : 1),
    );
    final stability = trussStability(
      jointCount: base.joints.length,
      memberCount: base.members.length,
      reactionCount: reactionCount,
    );
    final blocked =
        free != null &&
        (free.error != null || stability.state != 'determinate');

    final header = <Widget>[
      _chips(
        p,
        tr('Shape'),
        ['Warren', 'Pratt', 'Howe', tr('free')],
        _freeTruss ? 3 : _style.index,
        (i) => setState(() {
          if (i == 3) {
            _freeTruss = true;
          } else {
            _freeTruss = false;
            _style = TrussStyle.values[i];
          }
        }),
      ),
      if (!_freeTruss)
        _chips(
          p,
          tr('Number of panels'),
          const ['2', '3', '4'],
          _panels - 2,
          (i) => setState(() => _panels = i + 2),
        )
      else
        _card(p, [
          Row(
            children: [
              _title(p, tr('Free truss - joints and members')),
              const Spacer(),
              if (!_freeEdited)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.warning.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(color: p.warning),
                  ),
                  child: Text(
                    tr('EXAMPLE - a ready example, not your data'),
                    style: TextStyle(
                      color: p.warning,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          ..._trussEditor(p),
          const SizedBox(height: 6),
          Text(
            trf(
              'Supports: pin at joint {0} and roller at joint {1} - change them '
              'with the two sliders below.',
              ['$_pinJoint', '$_rollerJoint'],
            ),
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: lineHeight(1.45),
            ),
          ),
          _slider(
            p,
            tr('pin joint'),
            _pinJoint.toDouble(),
            0,
            (base.joints.length - 1).toDouble().clamp(0, 99),
            (v) => setState(() {
              _pinJoint = v.round();
              _freeEdited = true;
            }),
            unit: '',
          ),
          _slider(
            p,
            tr('roller joint'),
            _rollerJoint.toDouble(),
            0,
            (base.joints.length - 1).toDouble().clamp(0, 99),
            (v) => setState(() {
              _rollerJoint = v.round();
              _freeEdited = true;
            }),
            unit: '',
          ),
          const SizedBox(height: 6),
          _title(p, tr('Unit load path (the influence line)')),
          Text(
            path.describe(base),
            textDirection: TextDirection.ltr,
            style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
          ),
          Row(
            children: [
              Expanded(
                child: _slider(
                  p,
                  tr('from joint'),
                  (_pathFrom ?? path.joints.first).toDouble(),
                  0,
                  (base.joints.length - 1).toDouble().clamp(0, 99),
                  (v) => setState(() => _pathFrom = v.round()),
                  unit: '',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _slider(
                  p,
                  tr('to joint'),
                  (_pathTo ?? path.joints.last).toDouble(),
                  0,
                  (base.joints.length - 1).toDouble().clamp(0, 99),
                  (v) => setState(() => _pathTo = v.round()),
                  unit: '',
                ),
              ),
            ],
          ),
          TextButton(
            onPressed: () => setState(() {
              _pathFrom = null;
              _pathTo = null;
            }),
            child: Text(tr('Return the path to the bottom chord')),
          ),
          const SizedBox(height: 4),
          Text(
            free?.error ?? stability.message,
            style: TextStyle(
              color: (free?.error != null || stability.state != 'determinate')
                  ? p.error
                  : p.textSecondary,
              fontSize: 10.5,
              height: lineHeight(1.45),
            ),
          ),
          if (free?.error == null) ...[
            const SizedBox(height: 5),
            EqText(
              Eq(
                symbol: 'stability',
                formula: 'm + r − 2j',
                subst: '${stability.m} + ${stability.r} − ${stability.dof}',
                result: '${stability.m + stability.r - stability.dof}',
                source: tr('degree of indeterminacy'),
              ),
              textColor: p.textPrimary,
              subtleColor: p.textSecondary,
            ),
          ],
        ]),
    ];

    if (blocked) {
      return [
        ...header,
        _card(p, [
          Text(
            tr('No numbers'),
            style: TextStyle(
              color: p.error,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            free.error ??
                trf(
                  '{0} The shape has to be statically determinate '
                  '(m + r = 2j) before forces or influence lines come out. '
                  'Change the members or the supports.',
                  [stability.message],
                ),
            style: TextStyle(color: p.textPrimary, fontSize: 11, height: 1.5),
          ),
        ]),
        _footnote(p),
      ];
    }

    return [
      ...header,
      _card(p, [
        Row(
          children: [
            _small(
              p,
              _freeTruss
                  ? trf('free truss · {0} joints · {1} members', [
                      '${base.joints.length}',
                      '${base.members.length}',
                    ])
                  : trf('{0} truss · {1} members', [
                      _style.name,
                      '${base.members.length}',
                    ]),
            ),
            const Spacer(),
            _small(
              p,
              trf('length {0} m', [
                fmt(
                  _freeTruss
                      ? (base.joints.map((j) => j.x).reduce(math.max) -
                            base.joints.map((j) => j.x).reduce(math.min))
                      : _panels * _panelLen,
                ),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _trussPanel(p, colors, base, forces, selected, path),
        const SizedBox(height: 4),
        if (!_freeTruss) ...[
          _slider(
            p,
            tr('Slab length'),
            _panelLen,
            2,
            6,
            (v) => setState(() => _panelLen = v),
            unit: 'm',
          ),
          _slider(
            p,
            tr('Truss height'),
            _trussHeight,
            1.0,
            4.0,
            (v) => setState(() => _trussHeight = v),
            unit: 'm',
          ),
        ],
        _slider(
          p,
          tr('Load value P'),
          _trussP,
          1,
          40,
          (v) => setState(() => _trussP = v),
          unit: unitOf('kN'),
        ),
        if (!_freeTruss)
          _small(
            p,
            tr('Drag the load along the bottom chord; it snaps to the joints.'),
          ),
        const SizedBox(height: 4),
        Text(
          trf(
            'Joint coordinates: {0} · diagonal length {1} m and its angle '
            '{2}°',
            [
              base.joints
                  .map((j) => '(${fmt(j.x, digits: 1)},${fmt(j.y, digits: 1)})')
                  .join(' '),
              fmt(
                math.sqrt(
                  _panelLen * _panelLen / 4 + _trussHeight * _trussHeight,
                ),
              ),
              fmt(
                math.atan2(_trussHeight, _panelLen / 2) * 180 / math.pi,
                digits: 1,
              ),
            ],
          ),
          textDirection: TextDirection.ltr,
          style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
        ),
      ]),
      if (!solution.ok)
        _card(p, [
          Text(
            solution.error ?? tr('The truss is not stable.'),
            style: TextStyle(
              color: p.error,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ])
      else ...[
        if (_trussUplift(solution).isNotEmpty) _trussUpliftCard(p, solution),
        _summary(p, [
          for (final entry in solution.reactions.entries)
            (
              'R${String.fromCharCode(65 + entry.key)}',
              '${fmt(entry.value.$2)} kN',
            ),
          (tr('Largest tension'), '${_minus(fmt(maxT))} kN'),
          (tr('Largest compression'), '${_minus(fmt(maxC))} kN'),
        ]),
        _reactionEqCard(p, base, solution),
        _memberTableCard(p, colors, base, path),
        _card(p, [
          _title(p, tr('Pick a member - its influence line')),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < base.members.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _member = base.members[i].label),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: base.members[i].label == selected
                          ? p.brand
                          : p.surfaceAlt,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(
                        color: base.members[i].label == selected
                            ? p.brand
                            : p.border,
                      ),
                    ),
                    child: Text(
                      '${base.members[i].label} ${fmt(forces[i])}',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        color: base.members[i].label == selected
                            ? p.onBrand
                            : p.textPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFeatures: Type.tabular,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 150,
            child: CustomPaint(
              painter: InfluencePainter(
                lines: [InfluenceLine(il.label, il.positions, il.values)],
                span: _panels * _panelLen,
                colors: colors,
                background: p.surface,
              ),
            ),
          ),
          Text(
            trf(
              'A unit load travels the joints of the bottom chord, and the '
              'value is the member force. Positive = tension, negative = '
              'compression. Equilibrium at every joint: {0} kN.',
              [solution.worstJointResidual.toStringAsExponential(1)],
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 4),
          Text(
            _freeTruss
                ? trf(
                    'Free shape: checked by equilibrium at every joint (residual '
                    '{0} kN) and by the degree of indeterminacy - not by a '
                    'written closed solution. The shape is statically '
                    'determinate, and the numbers are as right as the engine.',
                    [solution.worstJointResidual.toStringAsExponential(1)],
                  )
                : _style == TrussStyle.warren
                ? tr(
                    'Warren is checked by a written closed solution (P/sinθ and '
                    'P) and by equilibrium.',
                  )
                : trf(
                    'The {0} template is checked by equilibrium (every joint) '
                    'and by the degree of indeterminacy - not by a written '
                    'closed solution. The numbers are as right as the engine, '
                    'and equilibrium alone is not proof.',
                    [_style.name],
                  ),
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: lineHeight(1.4),
            ),
          ),
        ]),
      ],
      _footnote(p),
    ];
  }

  // ------------------------------------------------------------- widgets ---

  Widget _tabs(Palette p) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        for (var i = 0; i < 5; i++) ...[
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _tab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _tab == i ? p.brand : p.surface,
                  borderRadius: BorderRadius.circular(Radii.control),
                  border: Border.all(color: _tab == i ? p.brand : p.border),
                ),
                child: Text(
                  [
                    tr('beams'),
                    tr('trusses'),
                    tr('frame'),
                    tr('building frame'),
                    tr('hall frame'),
                  ][i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _tab == i ? p.onBrand : p.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
          if (i < 4) const SizedBox(width: 4),
        ],
      ],
    ),
  );

  Widget _footnote(Palette p) => _card(p, [
    Text(
      tr(
        'From the app engine, compared with the closed solutions in the '
        'automated test.',
      ),
      style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.6),
    ),
  ]);

  /// The load editor: one span, one load, one list.
  ///
  /// The sliders move the load that is selected, or the new load that has not
  /// been added yet - never a third thing. The list is the same set of loads the
  /// drawing shows, and a row and a load are the same object: pick one on the
  /// drawing and its row lights up, pick the row and the ring moves.
  List<Widget> _loadEditor(Palette p, BeamModel model) {
    final sel = _sel;
    final selected = sel == null ? null : _addedLoads[sel];
    final kind = selected?.kind ?? _kind;
    final position = selected?.x1 ?? _pos.clamp(0.0, model.length);
    final value = selected == null
        ? switch (_kind) {
            LoadKind.point => _p,
            LoadKind.distributed => _w,
            LoadKind.moment => _couple,
          }
        : switch (selected.kind) {
            LoadKind.point => selected.p,
            LoadKind.distributed => selected.w1,
            LoadKind.moment => selected.m,
          };
    final unit = switch (kind) {
      LoadKind.point => unitOf('kN'),
      LoadKind.distributed => unitOf('kN/m'),
      LoadKind.moment => unitOf('kNm'),
    };
    final valueLabel = switch (kind) {
      LoadKind.point => tr('Load value P'),
      LoadKind.distributed => tr('Load intensity w'),
      LoadKind.moment => tr('Moment value M'),
    };
    final valueMax = switch (kind) {
      LoadKind.point => 50.0,
      LoadKind.distributed => 30.0,
      LoadKind.moment => 40.0,
    };

    return [
      _slider(p, tr('Span length'), _span, 2, 12, (v) {
        setState(() {
          _span = v;
          _pos = _pos.clamp(0.0, _spanCount * v);
          _section = _section.clamp(0.0, _spanCount * v);
          // A load added on a longer beam keeps its place; one that would fall
          // outside the shorter beam is pulled to its end rather than left off
          // the drawing with no explanation.
          for (var i = 0; i < _addedLoads.length; i++) {
            _addedLoads[i] = _clamped(_addedLoads[i], _spanCount * v);
          }
        });
      }, unit: 'm'),
      // What the two sliders below will move, said before they are moved.
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Icon(
              sel == null ? Icons.add_circle_outline : Icons.touch_app_outlined,
              size: 13,
              color: sel == null ? p.textSecondary : p.brand,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                sel == null
                    ? tr('The sliders move: a new load not added yet.')
                    : trf('The sliders move: load number {0}, selected.', [
                        '${sel + 1}',
                      ]),
                style: TextStyle(
                  color: sel == null ? p.textSecondary : p.brand,
                  fontSize: 10.5,
                  fontWeight: sel == null ? FontWeight.w400 : FontWeight.w700,
                ),
              ),
            ),
            if (sel != null)
              InkWell(
                onTap: () => setState(() => _selectedLoad = null),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    tr('Clear the selection'),
                    style: TextStyle(color: p.textSecondary, fontSize: 10),
                  ),
                ),
              ),
          ],
        ),
      ),
      _slider(
        p,
        sel == null ? tr('Load position') : tr('Position of the selected load'),
        position,
        0,
        model.length,
        (v) {
          setState(() {
            if (sel != null) {
              _addedLoads[sel] = _moved(_addedLoads[sel], v);
            } else {
              _pos = v;
            }
          });
        },
        unit: 'm',
      ),
      if (kind == LoadKind.distributed)
        _slider(
          p,
          tr('Load length'),
          selected == null ? _patch : (selected.x2 - selected.x1),
          0.5,
          model.length,
          (v) {
            setState(() {
              if (sel != null) {
                _addedLoads[sel] = _resized(_addedLoads[sel], v);
              } else {
                _patch = v;
              }
            });
          },
          unit: 'm',
        ),
      _slider(p, valueLabel, value, 0, valueMax, (v) {
        setState(() {
          if (sel != null) {
            _addedLoads[sel] = _revalued(_addedLoads[sel], v);
          } else {
            switch (_kind) {
              case LoadKind.point:
                _p = v;
              case LoadKind.distributed:
                _w = v;
              case LoadKind.moment:
                _couple = v;
            }
          }
        });
      }, unit: unit),
      // A distributed load that is not uniform has two intensities, and both
      // are his numbers: the second one is drawn and solved, so it is a slider
      // of its own and not a shape inferred from the first.
      if (kind == LoadKind.distributed &&
          (selected == null
              ? _distShape == 2
              : (selected.w1 - selected.w2).abs() > 1e-9))
        _slider(
          p,
          tr('Intensity at the other end'),
          selected == null ? _w2 : selected.w2,
          0,
          valueMax,
          (v) {
            setState(() {
              if (sel != null) {
                _addedLoads[sel] = BeamLoad.distributed(
                  _addedLoads[sel].x1,
                  _addedLoads[sel].x2,
                  _addedLoads[sel].w1,
                  v,
                );
              } else {
                _w2 = v;
              }
            });
          },
          unit: unit,
        ),
      const SizedBox(height: 4),
      Row(
        children: [
          OutlinedButton(
            onPressed: () => setState(() {
              _addedLoads.add(_currentLoad());
              _selectedLoad = _addedLoads.length - 1;
              _addNotice = trf(
                'Load number {0} was added and selected - move it with the '
                'slider, or drag it on the drawing.',
                ['${_addedLoads.length}'],
              );
            }),
            child: Text(
              sel == null
                  ? tr('Add this load to the beam')
                  : tr('Add a new load'),
            ),
          ),
          const SizedBox(width: 8),
          if (_addedLoads.isNotEmpty)
            TextButton(
              onPressed: () => setState(() {
                _addedLoads.clear();
                _selectedLoad = null;
                _addNotice = null;
              }),
              child: Text(tr('Clear the added loads')),
            ),
        ],
      ),
      if (_addNotice != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            _addNotice!,
            style: TextStyle(color: p.brand, fontSize: 10.5, height: 1.4),
          ),
        ),
      for (var i = 0; i < _addedLoads.length; i++)
        InkWell(
          onTap: () => setState(() {
            _selectedLoad = i;
            _addNotice = null;
          }),
          child: Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: _selectedLoad == i
                  ? p.brand.withValues(alpha: 0.12)
                  : p.surfaceAlt,
              borderRadius: BorderRadius.circular(Radii.control),
              border: Border.all(
                color: _selectedLoad == i ? p.brand : p.border,
              ),
            ),
            child: Row(
              children: [
                Text(
                  '${i + 1}. ${_loadLabel(_addedLoads[i])}',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 10.5,
                    height: lineHeight(1.4),
                    fontWeight: _selectedLoad == i
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                const Spacer(),
                if (_selectedLoad == i)
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Text(
                      tr('selected'),
                      style: TextStyle(color: p.brand, fontSize: 9.5),
                    ),
                  ),
                InkWell(
                  onTap: () => setState(() {
                    _addedLoads.removeAt(i);
                    if (_selectedLoad == i) {
                      _selectedLoad = null;
                    } else if (_selectedLoad != null && _selectedLoad! > i) {
                      _selectedLoad = _selectedLoad! - 1;
                    }
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      tr('Delete'),
                      style: TextStyle(color: p.error, fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  /// The selected load, when there is one that still exists.
  int? get _sel =>
      (_selectedLoad != null &&
          _selectedLoad! >= 0 &&
          _selectedLoad! < _addedLoads.length)
      ? _selectedLoad
      : null;

  /// The same load at a new position, its length and value kept.
  BeamLoad _moved(BeamLoad l, double x) {
    final length = _length;
    switch (l.kind) {
      case LoadKind.point:
        return BeamLoad.point(x.clamp(0.0, length), l.p);
      case LoadKind.distributed:
        final span = (l.x2 - l.x1).abs();
        final a = x.clamp(0.0, math.max(0.0, length - span)).toDouble();
        return BeamLoad.distributed(a, a + span, l.w1, l.w2);
      case LoadKind.moment:
        return BeamLoad.couple(x.clamp(0.0, length), l.m);
    }
  }

  /// The same load with a new length, its start kept.
  BeamLoad _resized(BeamLoad l, double span) {
    if (l.kind != LoadKind.distributed) return l;
    final end = math.min(l.x1 + math.max(0.1, span), _length);
    return BeamLoad.distributed(l.x1, end, l.w1, l.w2);
  }

  /// The same load with a new magnitude.
  BeamLoad _revalued(BeamLoad l, double v) {
    switch (l.kind) {
      case LoadKind.point:
        return BeamLoad.point(l.x1, v);
      case LoadKind.distributed:
        return BeamLoad.distributed(l.x1, l.x2, v, l.w2);
      case LoadKind.moment:
        return BeamLoad.couple(l.x1, v);
    }
  }

  /// The same load, kept inside a beam that just changed length.
  BeamLoad _clamped(BeamLoad l, double length) {
    switch (l.kind) {
      case LoadKind.point:
        return BeamLoad.point(l.x1.clamp(0.0, length), l.p);
      case LoadKind.distributed:
        final a = l.x1.clamp(0.0, length);
        final b = l.x2.clamp(a, length);
        return BeamLoad.distributed(a, b, l.w1, l.w2);
      case LoadKind.moment:
        return BeamLoad.couple(l.x1.clamp(0.0, length), l.m);
    }
  }

  /// The load whose handle is under the finger, if any.
  int? _loadAt(BeamBox box, BeamModel model, Offset at) {
    for (var i = model.loads.length - 1; i >= 0; i--) {
      final handle = BeamSketchPainter.handleOf(
        box,
        model.loads[i],
        model.length,
      );
      if ((handle - at).distance < 22) return i;
    }
    // A finger on the beam under a load, not exactly on its handle, picks it
    // too: the arrow is 50 px tall and the handle is only its tip.
    if (at.dy > box.y - 56 && at.dy < box.y + 6) {
      for (var i = model.loads.length - 1; i >= 0; i--) {
        final l = model.loads[i];
        final x = box.xOf(l.x1, model.length);
        if ((at.dx - x).abs() < 14) return i;
      }
    }
    return null;
  }

  Widget _beamPanel(
    Palette p,
    InfluenceColors colors,
    BeamModel model,
    double section,
  ) {
    return SizedBox(
      height: 220,
      child: LayoutBuilder(
        builder: (context, c) {
          final box = beamBox(Size(c.maxWidth, 220));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (d) => _panDownAt = d.localPosition,
            onPanStart: (d) {
              final hit = _loadAt(box, model, _panDownAt ?? d.localPosition);
              setState(() {
                if (hit != null) {
                  _selectedLoad = hit;
                  _dragLoad = hit;
                  _addNotice = null;
                } else {
                  _dragging = true;
                }
              });
            },
            onPanUpdate: (d) {
              final x = box.metresOf(d.localPosition.dx, model.length);
              setState(() {
                if (_dragLoad != null && _dragLoad! < _addedLoads.length) {
                  _addedLoads[_dragLoad!] = _moved(_addedLoads[_dragLoad!], x);
                } else {
                  _pos = x;
                }
              });
            },
            onPanEnd: (_) => setState(() {
              _dragging = false;
              _dragLoad = null;
            }),
            onPanCancel: () => setState(() {
              _dragging = false;
              _dragLoad = null;
            }),
            onTapDown: (d) {
              final hit = _loadAt(box, model, d.localPosition);
              if (hit != null) {
                setState(() {
                  _selectedLoad = hit;
                  _addNotice = null;
                  _selectedSupport = null;
                });
                return;
              }
              for (var i = 0; i < model.spanEnds.length; i++) {
                final sx = box.xOf(model.spanEnds[i], model.length);
                if ((d.localPosition.dx - sx).abs() < 22 &&
                    d.localPosition.dy > box.y - 26) {
                  setState(() => _selectedSupport = i);
                  return;
                }
              }
              setState(() {
                _selectedSupport = null;
                _selectedLoad = null;
                _pos = box.metresOf(d.localPosition.dx, model.length);
              });
            },
            child: CustomPaint(
              painter: BeamSketchPainter(
                model: model,
                section: section,
                dragging: _dragging,
                colors: colors,
                background: p.surface,
                selectedLoad: _sel,
              ),
            ),
          );
        },
      ),
    );
  }

  // ------------------------------------------------- الجمالون الحر: المحرر ---

  /// The node and member editor: rows, pickers and a tap on the drawing.
  ///
  /// The text areas asked him to remember two syntaxes and told him he was
  /// wrong in a sentence about commas. A node is now a row with an x box and a
  /// y box, a member is two pickers, and a tap on the drawing puts a node where
  /// he tapped - so the model is built by looking at it, not by remembering
  /// how it is written.
  List<Widget> _trussEditor(Palette p) {
    return [
      Row(
        children: [
          _title(p, trf('Joints ({0})', ['${_joints.length}'])),
          const Spacer(),
          TextButton.icon(
            onPressed: _addNode,
            icon: const Icon(Icons.add, size: 16),
            label: Text(tr('joint')),
          ),
        ],
      ),
      Text(
        tr(
          'Every joint has an x and a y. Tap "Tap the drawing to add a joint" '
          'and the joint lands exactly where you tapped, and you can drag any '
          'joint on the drawing to move it.',
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.45),
      ),
      const SizedBox(height: 6),
      for (var i = 0; i < _joints.length; i++) _nodeRow(p, i),
      const SizedBox(height: 4),
      Row(
        children: [
          _title(p, trf('Members ({0})', ['${_pairs.length}'])),
          const Spacer(),
          TextButton.icon(
            onPressed: _addMember,
            icon: const Icon(Icons.add, size: 16),
            label: Text(tr('member')),
          ),
        ],
      ),
      for (var k = 0; k < _pairs.length; k++) _memberRow(p, k),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          _pick(
            p,
            tr('Tap the drawing to add a joint'),
            _placingNode,
            () => setState(() => _placingNode = !_placingNode),
          ),
          _pick(p, tr('Clear the selection'), _selectedJoint == null, () {
            setState(() => _selectedJoint = null);
          }),
        ],
      ),
    ];
  }

  Widget _nodeRow(Palette p, int i) {
    final selected = _selectedJoint == i;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: selected ? p.brand.withValues(alpha: 0.10) : p.surfaceAlt,
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: selected ? p.brand : p.border),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => _selectedJoint = selected ? null : i),
            child: SizedBox(
              width: 30,
              child: Text(
                'N${i + 1}',
                style: TextStyle(
                  color: selected ? p.brand : p.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Text('x', style: TextStyle(color: p.textSecondary, fontSize: 10)),
          _NumField(
            key: ValueKey('node-x-$i'),
            initial: _joints[i].x,
            onChanged: (v) => setState(() {
              _joints[i] = TrussJoint(v, _joints[i].y);
              _freeEdited = true;
            }),
          ),
          const SizedBox(width: 6),
          Text('y', style: TextStyle(color: p.textSecondary, fontSize: 10)),
          _NumField(
            key: ValueKey('node-y-$i'),
            initial: _joints[i].y,
            onChanged: (v) => setState(() {
              _joints[i] = TrussJoint(_joints[i].x, v);
              _freeEdited = true;
            }),
          ),
          const Spacer(),
          InkWell(
            onTap: () => _deleteNode(i),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close, size: 14, color: p.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _memberRow(Palette p, int k) {
    final (i, j) = _pairs[k];
    final from = i >= 0 && i < _joints.length ? i : 0;
    final to = j >= 0 && j < _joints.length ? j : (_joints.length > 1 ? 1 : 0);
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              'M${k + 1}',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            tr('from'),
            style: TextStyle(color: p.textSecondary, fontSize: 10),
          ),
          _nodePicker(
            p,
            from,
            (v) => setState(() {
              _pairs[k] = (v, _pairs[k].$2);
              _freeEdited = true;
            }),
          ),
          Text(
            tr('to'),
            style: TextStyle(color: p.textSecondary, fontSize: 10),
          ),
          _nodePicker(
            p,
            to,
            (v) => setState(() {
              _pairs[k] = (_pairs[k].$1, v);
              _freeEdited = true;
            }),
          ),
          const Spacer(),
          InkWell(
            onTap: () => setState(() {
              _pairs.removeAt(k);
              _freeEdited = true;
            }),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.close, size: 14, color: p.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _nodePicker(Palette p, int value, void Function(int) onPick) {
    final safe = value < _joints.length ? value : 0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: DropdownButton<int>(
        value: safe,
        isDense: true,
        underline: const SizedBox.shrink(),
        dropdownColor: p.surface,
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 11,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
        items: [
          for (var n = 0; n < _joints.length; n++)
            DropdownMenuItem<int>(value: n, child: Text('N${n + 1}')),
        ],
        onChanged: (v) {
          if (v != null) onPick(v);
        },
      ),
    );
  }

  /// A node where the frame is widest and lowest: the next one is beside the
  /// last, on the same line, which is where a chord node usually goes.
  void _addNode() {
    setState(() {
      final xs = _joints.map((j) => j.x);
      final ys = _joints.map((j) => j.y);
      final x = xs.isEmpty ? 0.0 : xs.reduce(math.max) + 4.0;
      final y = ys.isEmpty ? 0.0 : ys.reduce(math.min);
      _joints.add(TrussJoint(x, y));
      _selectedJoint = _joints.length - 1;
      _freeEdited = true;
      if (_pinJoint >= _joints.length) _pinJoint = 0;
      if (_rollerJoint >= _joints.length) _rollerJoint = _joints.length - 1;
    });
  }

  /// A node where he tapped, in metres.
  void _addNodeAt(double x, double y) {
    setState(() {
      _joints.add(TrussJoint(x, y));
      _selectedJoint = _joints.length - 1;
      _freeEdited = true;
    });
  }

  void _deleteNode(int i) {
    setState(() {
      _joints.removeAt(i);
      // Every member that used it goes with it, and the ones above it move
      // down with the list: a member pointing at a node that is no longer
      // there is not a shape, it is a mistake.
      _pairs = [
        for (final (a, b) in _pairs)
          if (a != i && b != i) (a > i ? a - 1 : a, b > i ? b - 1 : b),
      ];
      if (_selectedJoint == i) {
        _selectedJoint = null;
      } else if (_selectedJoint != null && _selectedJoint! > i) {
        _selectedJoint = _selectedJoint! - 1;
      }
      if (_pinJoint == i) _pinJoint = 0;
      if (_rollerJoint == i) _rollerJoint = 0;
      _freeEdited = true;
    });
  }

  void _addMember() {
    setState(() {
      if (_joints.length < 2) return;
      final a = _selectedJoint ?? 0;
      final b = (a + 1) % _joints.length;
      _pairs.add((a, b));
      _freeEdited = true;
    });
  }

  Widget _trussPanel(
    Palette p,
    InfluenceColors colors,
    TrussModel base,
    List<double> forces,
    String selected,
    LoadPath path,
  ) {
    return SizedBox(
      height: 250,
      child: LayoutBuilder(
        builder: (context, c) {
          final size = Size(c.maxWidth, 250);
          final box = TrussBox.of(base.joints, size);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (d) {
              final hit = _jointNear(box, base, d.localPosition);
              setState(() {
                if (hit != null) {
                  _selectedJoint = hit;
                  _dragNode = hit;
                  _freeEdited = true;
                } else {
                  _dragging = true;
                }
              });
            },
            onPanUpdate: (d) {
              final at = box.metresOf(d.localPosition);
              setState(() {
                if (_dragNode != null && _dragNode! < _joints.length) {
                  // A node follows the finger, to the nearest 0.1 m, so the
                  // coordinates he reads are the coordinates he drew.
                  _joints[_dragNode!] = TrussJoint(
                    (at.x * 10).roundToDouble() / 10,
                    (at.y * 10).roundToDouble() / 10,
                  );
                } else {
                  final hit = _jointNear(box, base, d.localPosition);
                  if (hit != null) _trussLoad = hit;
                }
              });
            },
            onPanEnd: (_) => setState(() {
              _dragging = false;
              _dragNode = null;
            }),
            onPanCancel: () => setState(() {
              _dragging = false;
              _dragNode = null;
            }),
            onTapDown: (d) {
              // Placing a node is a mode, so a tap that was meant to read the
              // shape does not add one: the mode is named on the editor row.
              if (_placingNode && _freeTruss) {
                final at = box.metresOf(d.localPosition);
                _addNodeAt(
                  (at.x * 10).roundToDouble() / 10,
                  (at.y * 10).roundToDouble() / 10,
                );
                return;
              }
              final hit = _jointNear(box, base, d.localPosition);
              if (hit == null) return;
              setState(() {
                _selectedJoint = hit;
                _trussLoad = hit.clamp(0, base.joints.length - 1);
              });
            },
            child: CustomPaint(
              painter: TrussPainter(
                model: base,
                forces: forces,
                loadJoint: _trussLoad.clamp(0, base.joints.length - 1),
                pathJoints: path.joints,
                selected: selected,
                colors: colors,
                background: p.surface,
                selectedJoint: _selectedJoint,
              ),
            ),
          );
        },
      ),
    );
  }

  /// The node under the finger, if any.
  int? _jointNear(TrussBox box, TrussModel model, Offset at) {
    for (var i = 0; i < model.joints.length; i++) {
      if ((box.at(model.joints[i]) - at).distance < 18) return i;
    }
    return null;
  }

  /// Load cases and the envelope: every case solved, and each extreme named.
  List<Widget> _envelope(Palette p, InfluenceColors colors, BeamModel model) {
    final ends = model.spanEnds;
    final deadLoads = <BeamLoad>[
      for (var i = 0; i < ends.length - 1; i++)
        if (_deadPer[i] > 0)
          BeamLoad.uniform(ends[i], ends[i + 1], _deadPer[i]),
    ];
    final liveLoads = <BeamLoad>[
      for (var i = 0; i < ends.length - 1; i++)
        if (_livePer[i] > 0)
          BeamLoad.uniform(ends[i], ends[i + 1], _livePer[i]),
    ];
    final env = buildEnvelope(
      model.withLoads(const []),
      dead: deadLoads,
      live: liveLoads,
      stations: 60,
    );
    if (!env.stable) {
      return [
        _card(p, [
          Text(
            trf('The envelope was not computed: {0}', [env.error ?? '']),
            style: TextStyle(color: p.error, fontSize: 12),
          ),
        ]),
      ];
    }
    final iMax = env.xAtGlobalMaxM, iMin = env.xAtGlobalMinM;
    return [
      _card(p, [
        _title(p, tr('Load cases and the envelope')),
        Text(
          trf('Every span carries its dead and live load. Cases solved: {0}', [
            '${env.caseCount}',
          ]),
          style: TextStyle(color: p.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          env.cases.map((c) => '• $c').join('   '),
          style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.5),
        ),
        if (model.spans.length < 2)
          Text(
            tr(
              'Alternating loading needs at least two spans, so the cases here '
              'are: dead, and dead + full live.',
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 10),
          ),
        for (var i = 0; i < model.spans.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(
                  trf('Span {0}', ['${i + 1}']),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  tr('dead'),
                  style: TextStyle(color: p.textSecondary, fontSize: 10.5),
                ),
                SizedBox(
                  width: 66,
                  child: TextFormField(
                    key: ValueKey('wd-$i-${_deadPer[i]}'),
                    initialValue: fmt(_deadPer[i]),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: p.textPrimary, fontSize: 11.5),
                    decoration: const InputDecoration(isDense: true),
                    onFieldSubmitted: (v) => setState(
                      () => _deadPer[i] = (double.tryParse(v) ?? _deadPer[i])
                          .clamp(0, 60),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  tr('live'),
                  style: TextStyle(color: p.textSecondary, fontSize: 10.5),
                ),
                SizedBox(
                  width: 66,
                  child: TextFormField(
                    key: ValueKey('wl-$i-${_livePer[i]}'),
                    initialValue: fmt(_livePer[i]),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: p.textPrimary, fontSize: 11.5),
                    decoration: const InputDecoration(isDense: true),
                    onFieldSubmitted: (v) => setState(
                      () => _livePer[i] = (double.tryParse(v) ?? _livePer[i])
                          .clamp(0, 60),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  unitOf('kN/m'),
                  style: TextStyle(color: p.textSecondary, fontSize: 10),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 170,
          child: CustomPaint(
            painter: EnvelopePainter(
              xs: env.xs,
              maxM: env.maxM,
              minM: env.minM,
              maxCase: env.maxMCase[iMax],
              minCase: env.minMCase[iMin],
              colors: colors,
              background: p.surface,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          tr('Tap a critical value to see the case that produced it.'),
          style: TextStyle(color: p.textSecondary, fontSize: 10),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            GestureDetector(
              onTap: () => setState(
                () => _shownCase = env.cases.indexOf(env.maxMCase[iMax]),
              ),
              child: _chipBox(
                p,
                tr('Largest positive M'),
                '${fmt(env.globalMaxM)} kNm',
                env.maxMCase[iMax],
              ),
            ),
            if (env.globalMinM < -0.005)
              GestureDetector(
                onTap: () => setState(
                  () => _shownCase = env.cases.indexOf(env.minMCase[iMin]),
                ),
                child: _chipBox(
                  p,
                  tr('Largest negative M'),
                  '${fmt(env.globalMinM)} kNm',
                  env.minMCase[iMin],
                ),
              ),
          ],
        ),
        if (_shownCase != null && _shownCase! < env.cases.length)
          _caseView(p, colors, model, env.cases[_shownCase!]),
        const SizedBox(height: 10),
        Text(
          tr('Supports - largest and smallest reaction, with the case'),
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        for (var k = 0; k < env.supportNames.length; k++)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              'R${env.supportNames[k]}: ${fmt(env.reactionMax[k])} (${env.reactionMaxCase[k]}) · '
              '${fmt(env.reactionMin[k])} (${env.reactionMinCase[k]})',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: p.textSecondary, fontSize: 10.5),
            ),
          ),
      ]),
    ];
  }

  /// The case behind a critical value, solved and drawn on its own, so the
  /// number in the envelope can be checked instead of trusted.
  Widget _caseView(
    Palette p,
    InfluenceColors colors,
    BeamModel model,
    String name,
  ) {
    final ends = model.spanEnds;
    final loads = beamCases(
      model.withLoads(const []),
      [
        for (var i = 0; i < ends.length - 1; i++)
          if (_deadPer[i] > 0)
            BeamLoad.uniform(ends[i], ends[i + 1], _deadPer[i]),
      ],
      [
        for (var i = 0; i < ends.length - 1; i++)
          if (_livePer[i] > 0)
            BeamLoad.uniform(ends[i], ends[i + 1], _livePer[i]),
      ],
    ).firstWhere((c) => c.$1 == name).$2;
    final s = solveBeam(model.withLoads(loads));
    if (!s.ok) return const SizedBox.shrink();
    final d = s.diagram(perSpan: 60);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          trf('Open case: {0}', [name]),
          style: TextStyle(
            color: p.accent,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(
          height: 120,
          child: CustomPaint(
            painter: DiagramPainter(
              stations: d.stations,
              kind: 'M',
              colors: colors,
              spanEnds: model.spanEnds,
              maxValue: d.maxM,
              minValue: d.minM,
              xAtMax: d.xAtMaxM,
              xAtMin: d.xAtMinM,
            ),
          ),
        ),
        Text(
          trf('This case alone: Mmin = {0} kNm · Mmax = {1} kNm', [
            fmt(d.minM),
            fmt(d.maxM),
          ]),
          textDirection: TextDirection.ltr,
          style: TextStyle(color: p.textSecondary, fontSize: 10.5),
        ),
      ],
    );
  }

  Widget _chipBox(Palette p, String label, String value, String source) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: p.surfaceAlt,
          borderRadius: BorderRadius.circular(Radii.control),
          border: Border.all(color: p.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: p.textSecondary, fontSize: 10)),
            Text(
              value,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: Type.tabular,
              ),
            ),
            Text(
              source,
              style: TextStyle(color: p.textSecondary, fontSize: 9.5),
            ),
          ],
        ),
      );

  /// One influence chart: its own axis, its own scale, its own peak.
  /// جدول كل الأعضاء مرة واحدة: أقصى شد وأقصى ضغط والموضع اللي بيديهم،
  /// وطريقة التحقق — المهندس بيبص عليه قبل أي رسمة.
  Widget _memberTableCard(
    Palette p,
    InfluenceColors colors,
    TrussModel base,
    LoadPath path,
  ) {
    final rows =
        <
          ({
            String member,
            double maxT,
            double maxTAt,
            double maxC,
            double maxCAt,
          })
        >[];
    for (final m in base.members) {
      final il = memberInfluenceLine(base, m.label, path: path);
      var maxV = 0.0, maxAt = 0.0, minV = 0.0, minAt = 0.0;
      for (var i = 0; i < il.values.length; i++) {
        final v = il.values[i] * _trussP;
        if (v > maxV) {
          maxV = v;
          maxAt = il.positions[i];
        }
        if (v < minV) {
          minV = v;
          minAt = il.positions[i];
        }
      }
      rows.add((
        member: m.label,
        maxT: maxV,
        maxTAt: maxAt,
        maxC: minV,
        maxCAt: minAt,
      ));
    }
    rows.sort(
      (a, b) => math
          .max(b.maxT.abs(), b.maxC.abs())
          .compareTo(math.max(a.maxT.abs(), a.maxC.abs())),
    );

    return _card(p, [
      _title(
        p,
        tr(
          'Every member at once - the largest tension, compression and load '
          'position',
        ),
      ),
      const SizedBox(height: 4),
      Text(
        trf(
          'The unit load travels the joints of the bottom chord, and the values '
          'are multiplied by the load P = {0} kN. The position is where the '
          'load gives the value.',
          [fmt(_trussP)],
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.45),
      ),
      const SizedBox(height: 6),
      _reportRow(p, [
        tr('Member'),
        tr('Largest tension'),
        tr('at'),
        tr('Largest compression'),
        tr('at'),
      ], header: true),
      for (final r in rows)
        _reportRow(p, [
          r.member,
          r.maxT.abs() < 1e-9 ? '—' : _minus(fmt(r.maxT)),
          r.maxT.abs() < 1e-9 ? '—' : '${fmt(r.maxTAt)} m',
          r.maxC.abs() < 1e-9 ? '—' : _minus(fmt(r.maxC)),
          r.maxC.abs() < 1e-9 ? '—' : '${fmt(r.maxCAt)} m',
        ], eq: _memberEq(r.member, r.maxT, r.maxTAt, r.maxC, r.maxCAt)),
      const SizedBox(height: 6),
      Text(
        trf(
          'Verification: {0} - every number in the table rests on an influence '
          'line computed by the same engine, and no number is without a method.',
          [
            _freeTruss
                ? tr('equilibrium at every joint + the degree of indeterminacy')
                : _style == TrussStyle.warren
                ? tr(
                    'a written closed solution (P/sinθ and P) + equilibrium '
                    'at every joint',
                  )
                : tr(
                    'equilibrium at every joint + the degree of indeterminacy',
                  ),
          ],
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.45),
      ),
    ]);
  }

  /// علامة ناقص حقيقية في كل رقم سالب على الشاشة.
  String _minus(String s) => s.replaceAll('-', '\u2212');

  /// ردود أفعال الجمالون بالمعادلة: الحل المغلق لكمرة بسيطة جنب رقم المحرك،
  /// والفرق مكتوب — الرقم اللي مالوش تعويض بيتاخد على الثقة.
  Widget _reactionEqCard(Palette p, TrussModel base, TrussSolution solution) {
    final supported = base.supports.keys.toList()..sort();
    if (supported.length != 2) return const SizedBox.shrink();
    final xs = base.joints.map((j) => j.x);
    final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
    final span = maxX - minX;
    if (span.abs() < 1e-9) return const SizedBox.shrink();
    final loadJoint = _trussLoad.clamp(0, base.joints.length - 1);
    final xLoad = base.joints[loadJoint].x - minX;
    final rows = <Widget>[];
    for (final j in supported) {
      final xi = base.joints[j].x - minX;
      final solver = solution.reactions[j]?.$2 ?? 0.0;
      String formula;
      double closed;
      String xPart;
      if (xi <= 1e-9) {
        formula = 'P·(L − x*)/L';
        xPart = '(${fmt(span)} − ${fmt(xLoad)})';
        closed = _trussP * (span - xLoad) / span;
      } else if (xi >= span - 1e-9) {
        formula = 'P·x*/L';
        xPart = fmt(xLoad);
        closed = _trussP * xLoad / span;
      } else {
        continue;
      }
      rows.add(
        EqText(
          Eq(
            symbol: 'R${String.fromCharCode(65 + j)}',
            formula: formula,
            subst: '${fmt(_trussP)}×$xPart/${fmt(span)}',
            result: fmt(closed),
            unit: unitOf('kN'),
            source: tr('Closed solution for a simple beam'),
          ),
          textColor: p.textPrimary,
          subtleColor: p.textSecondary,
        ),
      );
      rows.add(
        EqText(
          Eq(
            symbol: 'R${String.fromCharCode(65 + j)} (solver)',
            formula: 'matrix solve',
            subst: '',
            result: fmt(solver),
            unit: unitOf('kN'),
            source: tr(
              'The matrix solve for the same load - the two numbers have to '
              'match',
            ),
          ),
          textColor: p.textSecondary,
          subtleColor: p.textSecondary,
        ),
      );
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return _card(p, [
      _title(p, tr('Reactions - the closed solution beside the engine')),
      const SizedBox(height: 6),
      ...rows,
    ]);
  }

  /// معادلة صف العضو: القوة = الحمل × ترتيب خط التأثير عند موضع الحمل.
  Eq? _memberEq(
    String member,
    double maxT,
    double maxTAt,
    double maxC,
    double maxCAt,
  ) {
    final p = _trussP;
    if (p.abs() < 1e-12) return null;
    final parts = <String>[];
    if (maxT.abs() > 1e-9) parts.add('+${fmt(p)}×${fmt(maxT / p, digits: 4)}');
    if (maxC.abs() > 1e-9) parts.add('${fmt(p)}×${fmt(maxC / p, digits: 4)}');
    if (parts.isEmpty) return null;
    final dominant = maxT.abs() >= maxC.abs() ? maxT : maxC;
    final at = maxT.abs() >= maxC.abs() ? maxTAt : maxCAt;
    return Eq(
      symbol: 'N_$member',
      formula: 'P·η(x*)',
      subst: parts.join('  /  '),
      result: fmt(dominant),
      unit: unitOf('kN'),
      source: trf(
        'The member influence line - equilibrium at every joint with the load '
        'at {0} m',
        [fmt(at)],
      ),
    );
  }

  Widget _reportRow(
    Palette p,
    List<String> cells, {
    bool header = false,
    Eq? eq,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(
                flex: i == 0 ? 2 : 3,
                child: Text(
                  cells[i],
                  textDirection: i == 0 ? TextDirection.ltr : TextDirection.ltr,
                  style: TextStyle(
                    color: header ? p.textSecondary : p.textPrimary,
                    fontSize: header ? 9.5 : 10.5,
                    fontWeight: header ? FontWeight.w700 : FontWeight.w500,
                    fontFeatures: Type.tabular,
                  ),
                ),
              ),
          ],
        ),
        if (eq != null)
          Padding(
            padding: const EdgeInsets.only(top: 1, right: 2),
            child: EqText(
              eq,
              textColor: p.textSecondary,
              subtleColor: p.textSecondary,
              fontSize: 9,
              showSource: false,
            ),
          ),
      ],
    ),
  );

  /// عربة أحمال: أكتر من محور بيمشي مع بعض، والاستجابة = تركيب خطي على
  /// خط تأثير العزم عند المقطع.
  Widget _trainCard(
    Palette p,
    InfluenceColors colors,
    BeamModel model,
    InfluenceLine momentIl,
  ) {
    final sweep = trainSweep(
      il: momentIl,
      spanM: model.length,
      axles: _axles,
      spacingM: _axleSpacing,
      axleKN: _axleKN,
    );
    // The position the reader set, kept inside the distance the trolley can
    // actually travel, and the response read at that position: the same sum
    // the sweep makes, taken where the load is now.
    final reach = math.max(0.0, model.length - sweep.trainLengthM);
    final at = _trainAt.clamp(0.0, reach);
    var atValue = 0.0;
    for (var i = 0; i < (_axles < 1 ? 1 : _axles); i++) {
      atValue += _axleKN * momentIl.at(at + i * _axleSpacing);
    }
    return _card(p, [
      _title(
        p,
        trf('Axle train - the moment at the section {0} m', [fmt(_section)]),
      ),
      const SizedBox(height: 4),
      Text(
        trf(
          'The trolley moves as one piece: the response at any position is the '
          'sum of (axle load x the influence value there). Method: {0}.',
          [sweep.method],
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.45),
      ),
      const SizedBox(height: 6),
      _slider(
        p,
        tr('Number of axles'),
        _axles.toDouble(),
        1,
        4,
        (v) => setState(() => _axles = v.round()),
        unit: tr('axle'),
      ),
      _slider(
        p,
        tr('Axle spacing'),
        _axleSpacing,
        0.5,
        6,
        (v) => setState(() => _axleSpacing = v),
        unit: 'm',
      ),
      _slider(
        p,
        tr('Axle load'),
        _axleKN,
        10,
        200,
        (v) => setState(() => _axleKN = v),
        unit: unitOf('kN'),
      ),
      _slider(
        p,
        tr('Trolley position'),
        at,
        0,
        // A trolley longer than the beam cannot move; the row still needs a
        // width, so it takes the beam's own length and the value stays at 0.
        reach <= 1e-9 ? model.length : reach,
        (v) => setState(() => _trainAt = v),
        unit: 'm',
      ),
      Text(
        trf('Value at this position: {0} kNm', [fmt(atValue)]),
        textDirection: TextDirection.ltr,
        style: TextStyle(color: p.textPrimary, fontSize: 11, height: 1.45),
      ),
      const SizedBox(height: 4),
      _summary(p, [
        (
          tr('Largest positive moment'),
          '${fmt(sweep.maxValue)} kNm @ ${fmt(sweep.maxAtM)} m',
        ),
        (
          tr('Largest negative moment'),
          sweep.minValue.abs() < 1e-6
              ? 'none'
              : '${fmt(sweep.minValue)} kNm @ ${fmt(sweep.minAtM)} m',
        ),
        (tr('Trolley length'), '${fmt(sweep.trainLengthM)} m'),
      ]),
      Text(
        trf(
          'The position shown is where the trolley (its first axle) gives the '
          'value, not where the section is - the section is fixed at {0} m.',
          [fmt(_section)],
        ),
        style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 132,
        child: LayoutBuilder(
          builder: (context, box) => GestureDetector(
            key: const ValueKey('trolley-chart'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => setState(() {
              _trainAt = _metresAt(
                d.localPosition.dx,
                box.maxWidth,
                model.length,
                26.0,
              );
            }),
            onHorizontalDragUpdate: (d) => setState(() {
              _trainAt = _metresAt(
                d.localPosition.dx,
                box.maxWidth,
                model.length,
                26.0,
              );
            }),
            child: CustomPaint(
              painter: InfluencePainter(
                lines: [
                  InfluenceLine(tr('Trolley'), sweep.positions, sweep.values),
                ],
                span: model.length,
                colors: colors,
                background: p.surface,
                markerAt: at,
                markerText: 'x = ${fmt(at)} m',
              ),
            ),
          ),
        ),
      ),
      Text(
        tr(
          'Verification: linear superposition on the moment influence line, '
          'and the influence line itself is checked by a closed solution '
          '(simple beam: M = PL/4) and by equilibrium - the value here '
          'inherits that.',
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.45),
      ),
    ]);
  }

  /// The metre a finger is over, from its x on the chart.
  double _metresAt(double dx, double width, double span, double edge) {
    final usable = width - 2 * edge;
    if (usable <= 0) return 0;
    return ((dx - edge) / usable * span).clamp(0.0, span);
  }

  Widget _ilChart(
    Palette p,
    InfluenceColors colors,
    String title,
    List<InfluenceLine> lines,
    double span, {
    double? markerAt,
    String? markerText,
    ValueChanged<double>? onSeek,
  }) {
    if (lines.isEmpty) return const SizedBox.shrink();
    // The same 26 px the painter keeps clear at each end, so a finger on the
    // picture lands on the metre it points at.
    const edge = 26.0;
    Widget chart = CustomPaint(
      painter: InfluencePainter(
        lines: lines,
        span: span,
        colors: colors,
        background: p.surface,
        markerAt: markerAt,
        markerText: markerText,
      ),
    );
    if (onSeek != null) {
      chart = LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) =>
              onSeek(_metresAt(d.localPosition.dx, box.maxWidth, span, edge)),
          onHorizontalDragUpdate: (d) =>
              onSeek(_metresAt(d.localPosition.dx, box.maxWidth, span, edge)),
          child: chart,
        ),
      );
    }
    return _card(p, [
      _title(p, title),
      SizedBox(height: 150, child: chart),
      Wrap(
        textDirection: TextDirection.ltr,
        spacing: 12,
        runSpacing: 2,
        children: [
          for (final line in lines)
            Text(
              '${line.label}: max ${fmt(line.maxValue, digits: 3)} @ ${fmt(line.xAtMaxValue)} m · '
              'min ${fmt(line.minValue, digits: 3)}',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: p.textSecondary, fontSize: 10.5),
            ),
        ],
      ),
    ]);
  }

  /// The four kinds a single support can have. A hinge and a roller carry the
  /// same vertical load in a beam (there is no horizontal load to tell them
  /// apart); they part company in a frame, and the fixed end adds a moment.
  /// What every support is, in words, on the screen all the time.
  ///
  /// The drawing marks a fixed end with its own glyph and that was not enough:
  /// a tap on a support changed the model silently, the numbers moved, and the
  /// reader read the change as an arithmetic error. The type is written beside
  /// each support whether or not it is selected, and the way back to the
  /// symmetric beam is one press.
  /// What the beam is, in one line: a simple beam or a continuous one, how
  /// many spans and how long, and how many supports. A continuous beam's
  /// numbers were being read as a simple beam's, and nothing on the card said
  /// which one the reader was looking at.
  String _beamKindLine(BeamModel model) {
    final supports = model.supports.whereType<SupportKind>().length;
    final spans = model.spans.length;
    if (spans <= 1) {
      return trf('Simple beam - {0} m, {1} supports', [
        fmt(model.length),
        '$supports',
      ]);
    }
    return trf('Continuous beam - {0} spans x {1} m, {2} supports', [
      '$spans',
      fmt(model.spans.first),
      '$supports',
    ]);
  }

  Widget _supportStrip(Palette p) {
    final same = _isDefaultKinds;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < _kinds.length; i++)
            GestureDetector(
              key: ValueKey('support-type-$i'),
              onTap: () => setState(() => _selectedSupport = i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: _selectedSupport == i ? p.surfaceAlt : p.surface,
                  borderRadius: BorderRadius.circular(Radii.pill),
                  border: Border.all(
                    color: _selectedSupport == i ? p.brand : p.border,
                  ),
                ),
                child: Text(
                  '${String.fromCharCode(65 + i)} · ${_supportTypeName(_kinds[i])}',
                  style: TextStyle(
                    color: _kinds[i] == SupportKind.fixed
                        ? p.warning
                        : p.textPrimary,
                    fontSize: 10.5,
                    fontWeight: _kinds[i] == SupportKind.fixed
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          if (!same)
            GestureDetector(
              key: const ValueKey('restore-symmetric-beam'),
              onTap: () => setState(() {
                _kinds = _kindsFor(_pattern);
                _selectedSupport = null;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(Radii.pill),
                  border: Border.all(color: p.brand),
                ),
                child: Text(
                  tr('Restore the symmetric beam'),
                  style: TextStyle(
                    color: p.brand,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The type of one support as a word the reader can check.
  String _supportTypeName(SupportKind? kind) => switch (kind) {
    SupportKind.pin => tr('pinned'),
    SupportKind.roller => tr('on rollers'),
    SupportKind.fixed => tr('fixed'),
    null => tr('free support'),
  };

  /// Whether the supports are still the ones the chosen setup gave.
  bool get _isDefaultKinds {
    final standard = _kindsFor(_pattern);
    if (standard.length != _kinds.length) return false;
    for (var i = 0; i < standard.length; i++) {
      if (standard[i] != _kinds[i]) return false;
    }
    return true;
  }

  Widget _supportChooser(Palette p, int index) {
    final name = String.fromCharCode(65 + index);
    final labels = [
      tr('pinned'),
      tr('on rollers'),
      tr('fixed'),
      tr('free support'),
    ];
    final current = _kinds[index];
    final values = <SupportKind?>[
      SupportKind.pin,
      SupportKind.roller,
      SupportKind.fixed,
      null,
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(Radii.control),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trf('Support {0}', [name]),
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < labels.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _kinds[index] = values[i]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: current == values[i] ? p.brand : p.surface,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(
                        color: current == values[i] ? p.brand : p.border,
                      ),
                    ),
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        color: current == values[i] ? p.onBrand : p.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// A support that would have to pull down is a design verdict, not a number
  /// in a list: a pin or a roller cannot hold the beam, so it lifts off.
  /// A truss support is a pin or a roller: it carries compression only, so a
  /// downward reaction means the truss lifts off there.
  List<int> _trussUplift(TrussSolution s) => [
    for (final e in s.reactions.entries)
      if (e.value.$2 < -1e-6) e.key,
  ];

  Widget _trussUpliftCard(Palette p, TrussSolution s) {
    final joints = _trussUplift(s);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: p.warning.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Uplift at a support - the truss will lift'),
            style: TextStyle(
              color: p.warning,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            joints
                .map(
                  (j) => trf('Joint {0}: {1} kN in tension', [
                    '${j + 1}',
                    fmt(s.reactions[j]!.$2.abs()),
                  ]),
                )
                .join(' · '),
            style: TextStyle(color: p.textPrimary, fontSize: 11.5),
          ),
          Text(
            tr(
              'A pinned or roller support does not hold tension. The end needs '
              'a hold-down or a weight.',
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _upliftCard(Palette p, BeamSolution s) {
    final parts = <String>[
      for (final i in s.upliftSupports)
        trf('Support {0} = {1} kN in tension', [
          String.fromCharCode(65 + i),
          fmt(s.reactions[i].abs()),
        ]),
    ];
    final fixed = <String>[
      for (final i in s.tensionAtFixed)
        trf('Support {0} is fixed and takes {1} kN in tension', [
          String.fromCharCode(65 + i),
          fmt(s.reactions[i].abs()),
        ]),
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: p.warning.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('Uplift at a support - the beam will lift'),
            style: TextStyle(
              color: p.warning,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            parts.join(' · '),
            style: TextStyle(color: p.textPrimary, fontSize: 11.5, height: 1.5),
          ),
          Text(
            tr(
              'Pinned and roller supports carry compression only, not tension. '
              'The end needs a hold-down or a weight, or make the support fixed.',
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.5),
          ),
          if (fixed.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              fixed.join(' · '),
              style: TextStyle(color: p.textSecondary, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  /// An interior support with a negative moment over it: the beam is continuous
  /// there, and the top of the section is in tension. That is a detailing
  /// instruction, not just a number in the diagram.
  List<(int, double)> _hoggingAt(BeamModel model, BeamSolution s) => [
    for (var i = 1; i < model.supports.length - 1; i++)
      if (model.supports[i] != null && s.momentAt(model.spanEnds[i]) < -0.005)
        (i, s.momentAt(model.spanEnds[i])),
  ];

  Widget _hoggingCard(
    Palette p,
    BeamModel model,
    List<(int, double)> supports,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.info.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(Radii.card),
        border: Border.all(color: p.info.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'Negative moment over an internal support - the top fibre is in '
              'tension',
            ),
            style: TextStyle(
              color: p.info,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            supports
                .map(
                  (e) => trf('Support {0}: {1} kNm', [
                    String.fromCharCode(65 + e.$1),
                    fmt(e.$2),
                  ]),
                )
                .join(' · '),
            style: TextStyle(color: p.textPrimary, fontSize: 11.5),
          ),
          Text(
            tr(
              'The beam is continuous over the support, so the moment is '
              'negative and the top surface is in tension. Top steel over the '
              'support, wide enough, is what carries it - and this number is '
              'for that design, not a positive moment.',
            ),
            style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _summary(Palette p, List<(String, String)> entries) {
    return _card(p, [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in entries)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.surfaceAlt,
                borderRadius: BorderRadius.circular(Radii.control),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.$1,
                    style: TextStyle(color: p.textSecondary, fontSize: 10),
                  ),
                  Text(
                    e.$2,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: Type.tabular,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ]);
  }

  Widget _card(Palette p, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: p.surface,
      borderRadius: BorderRadius.circular(Radii.card),
      border: Border.all(color: p.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );

  Widget _title(Palette p, String text) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 2),
    child: Text(
      text,
      style: TextStyle(
        color: p.textPrimary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _small(Palette p, String text) => Text(
    text,
    textDirection: TextDirection.ltr,
    style: TextStyle(
      color: p.textSecondary,
      fontSize: 11,
      fontFeatures: Type.tabular,
    ),
  );

  Widget _pick(Palette p, String label, bool on, VoidCallback tap) =>
      GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: on ? p.brand : p.surfaceAlt,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: on ? p.brand : p.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: on ? p.onBrand : p.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );

  Widget _chips(
    Palette p,
    String label,
    List<String> items,
    int selected,
    void Function(int) onPick,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: p.textSecondary, fontSize: 11)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < items.length; i++)
                GestureDetector(
                  onTap: () => onPick(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: i == selected ? p.brand : p.surface,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      border: Border.all(
                        color: i == selected ? p.brand : p.border,
                      ),
                    ),
                    child: Text(
                      items[i],
                      style: TextStyle(
                        color: i == selected ? p.onBrand : p.textPrimary,
                        fontSize: 12,
                        fontWeight: i == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _slider(
    Palette p,
    String label,
    double value,
    double min,
    double max,
    void Function(double) onChanged, {
    String unit = '',
  }) {
    // The shared row: a slider and a typing box on one value (see
    // design/value_row.dart). The palette argument stays in the signature
    // because every call site passes it and the widget reads its colours from
    // the theme, which is the same palette the screen is drawn in.
    return ValueRow(
      label: label,
      value: value,
      min: min,
      max: max,
      unit: unit,
      onChanged: onChanged,
    );
  }
}

/// A compact number box for a row that has no slider: a node's x or y.
///
/// It keeps its own text, so typing in it does not rebuild it under the caret,
/// and it reports only when the text is a number. A node placed by a tap on the
/// drawing writes into it through [initial], which is why the value is synced
/// back when it changes from outside.
class _NumField extends StatefulWidget {
  const _NumField({super.key, required this.initial, required this.onChanged});

  final double initial;
  final ValueChanged<double> onChanged;

  @override
  State<_NumField> createState() => _NumFieldState();
}

class _NumFieldState extends State<_NumField> {
  late final TextEditingController _ctl = TextEditingController(
    text: formatNumber(widget.initial),
  );

  @override
  void didUpdateWidget(_NumField old) {
    super.didUpdateWidget(old);
    if ((widget.initial - old.initial).abs() > 1e-9) {
      final text = formatNumber(widget.initial);
      if (_ctl.text != text) _ctl.text = text;
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: p.hairline),
    );
    return SizedBox(
      width: 56,
      height: 26,
      child: TextField(
        controller: _ctl,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 11,
          color: p.ink,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: p.fill,
          contentPadding: const EdgeInsets.symmetric(vertical: 6),
          border: border,
          enabledBorder: border,
        ),
        onChanged: (raw) {
          final v = parseNumber(raw);
          if (v != null) widget.onChanged(v);
        },
      ),
    );
  }
}
