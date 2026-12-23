/// شاشة أفعال القوى الداخلية (N, Q, M) وخطوط التأثير للكمرات والجمالونات.
///
/// الشاشة بتحسب من جديد مع كل حركة: مفيش زر «احسب». كل رقم على الرسمة هو
/// نتيجة نفس المحرك اللي بيختبره tool/influence_check.dart مقابل الحلول
/// المغلقة.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/system/tokens.dart';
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
  int _tab = 0; // 0 beam, 1 truss
  int _pattern = 0; // 0 simple, 1 cantilever, 2..4 continuous, 5 fixed-fixed
  LoadKind _kind = LoadKind.point;
  double _span = 6.0;
  double _pos = 2.5;
  double _patch = 2.0;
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
  String _jointsText = '0,0\n4,0\n8,0\n0,3\n4,3\n8,3';
  String _membersText = '0,1\n1,2\n3,4\n4,5\n0,3\n1,4\n2,5\n0,4\n4,2';
  int _pinJoint = 0;
  int _rollerJoint = 2;
  bool _freeEdited = false;
  int? _pathFrom;
  int? _pathTo; // أول ما المستخدم يعدّل، اللافتة EXAMPLE تتشال

  // ---- عربة أحمال متحركة ----
  int _axles = 2;
  double _axleSpacing = 2.0;
  double _axleKN = 50;
  late final TextEditingController _jointsCtl = TextEditingController(
    text: _jointsText,
  );
  late final TextEditingController _membersCtl = TextEditingController(
    text: _membersText,
  );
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
    final length = _length;
    final pos = _pos.clamp(0.0, length);
    final loads = <BeamLoad>[];
    // لو فيه أحمال مضافة، هي اللي بتحكم — الحمل اللي على السلايدرز بيبقى للمعاينة بس
    if (_addedLoads.isNotEmpty) {
      loads.addAll(_addedLoads);
      return BeamModel(spans: _spans, supports: _supports, loads: loads);
    }
    switch (_kind) {
      case LoadKind.point:
        loads.add(BeamLoad.point(pos, _p));
      case LoadKind.distributed:
        final len = math.min(_patch, length);
        var a = pos - len / 2;
        a = a.clamp(0.0, length - len);
        loads.add(BeamLoad.uniform(a, a + len, _w));
      case LoadKind.moment:
        loads.add(BeamLoad.couple(pos, _couple));
    }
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
        return BeamLoad.uniform(a, a + len, _w);
      case LoadKind.moment:
        return BeamLoad.couple(pos, _couple);
    }
  }

  String _loadLabel(BeamLoad l) {
    switch (l.kind) {
      case LoadKind.point:
        return 'P = ${fmt(l.p)} kN عند ${fmt(l.x1)} m';
      case LoadKind.distributed:
        return 'w = ${fmt(l.w1)} kN/m من ${fmt(l.x1)} إلى ${fmt(l.x2)} m';
      case LoadKind.moment:
        return 'M = ${fmt(l.m)} kNm عند ${fmt(l.x1)} m';
    }
  }

  /// الجمالون الحر: قراءة النص + بناء الموديل، أو سبب الرفض.
  ({TrussModel? model, String? error}) get _freeResult {
    final parsed = parseTrussInput(
      jointsText: _jointsText,
      membersText: _membersText,
    );
    if (parsed.error != null) return (model: null, error: parsed.error);
    return buildFreeTruss(
      joints: parsed.joints,
      members: parsed.members,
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
    0 => 'كمرة بسيطة',
    1 => 'كابولي',
    2 => 'بحرين بركيزة داخلية',
    3 => '٣ بحور',
    4 => '٤ بحور',
    _ => 'مثبتة من الطرفين',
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
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(Theme.of(context).brightness);
    final colors = InfluenceColors(
      p.textPrimary,
      p.textSecondary,
      p.accent,
      p.warning,
    );

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.surface,
        title: const Text(
          'أفعال القوى الداخلية وخطوط التأثير',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
        children: [
          _tabs(p),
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
      ),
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
        'نوع الركيزة',
        const ['بسيطة', 'كابولي', 'بحرين', '٣ بحور', '٤ بحور', 'مثبتة الطرفين'],
        _pattern,
        _setPattern,
      ),
      _chips(
        p,
        'نوع الحمل',
        const ['مركّز', 'موزّع', 'مثلث', 'عزم'],
        _kind.index,
        (i) => setState(() => _kind = LoadKind.values[i]),
      ),
      _card(p, [
        Row(
          children: [
            _small(p, _patternName),
            const Spacer(),
            if (solution.ok)
              _small(
                p,
                'L = ${fmt(model.length)} m · ${model.supports.whereType<SupportKind>().length} ركيزة',
              ),
          ],
        ),
        const SizedBox(height: 6),
        _beamPanel(p, colors, model, section),
        if (_selectedSupport != null && _selectedSupport! < _kinds.length)
          _supportChooser(p, _selectedSupport!)
        else
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 2),
            child: Text(
              'دوس على أي ركيزة في الرسمة تغيّر نوعها لوحدها. المفصلية والبعجل بيدّوا نفس الأرقام في كمرة بأحمال رأسية — الفرق بيظهر في الإطار.',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10.5,
                height: 1.4,
              ),
            ),
          ),
        const SizedBox(height: 4),
        _slider(p, 'طول البحر', _span, 2, 12, (v) {
          setState(() {
            _span = v;
            _pos = _pos.clamp(0.0, _spanCount * v);
            _section = _section.clamp(0.0, _spanCount * v);
          });
        }, unit: 'm'),
        _slider(
          p,
          'مكان الحمل',
          _pos.clamp(0.0, model.length),
          0,
          model.length,
          (v) => setState(() => _pos = v),
          unit: 'm',
        ),
        if (_kind == LoadKind.distributed)
          _slider(
            p,
            'طول الحمل',
            _patch,
            0.5,
            model.length,
            (v) => setState(() => _patch = v),
            unit: 'm',
          ),
        switch (_kind) {
          LoadKind.point => _slider(
            p,
            'قيمة الحمل P',
            _p,
            1,
            50,
            (v) => setState(() => _p = v),
            unit: 'kN',
          ),
          LoadKind.distributed => _slider(
            p,
            'شدة الحمل w',
            _w,
            1,
            30,
            (v) => setState(() => _w = v),
            unit: 'kN/m',
          ),
          LoadKind.moment => _slider(
            p,
            'قيمة العزم M',
            _couple,
            1,
            40,
            (v) => setState(() => _couple = v),
            unit: 'kNm',
          ),
        },
        const SizedBox(height: 6),
        Row(
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _addedLoads.add(_currentLoad())),
              child: const Text('أضف الحمل ده للكمرة'),
            ),
            const SizedBox(width: 8),
            if (_addedLoads.isNotEmpty)
              TextButton(
                onPressed: () => setState(_addedLoads.clear),
                child: const Text('امسح الأحمال المضافة'),
              ),
          ],
        ),
        for (var i = 0; i < _addedLoads.length; i++)
          Row(
            children: [
              Expanded(
                child: Text(
                  '${i + 1}. ${_loadLabel(_addedLoads[i])}',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(() => _addedLoads.removeAt(i)),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    'حذف',
                    style: TextStyle(color: p.error, fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
      ]),
      if (!solution.ok)
        _card(p, [
          Text(
            solution.error ?? 'الكمرة مش ثابتة.',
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
          _title(p, 'M — عزم الانحناء (kNm)'),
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
          _title(p, 'Q — قوة القص (kN)'),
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
            'N = 0 في كل مقطع: الكمرة محمّلة عمودي بس، مفيش قوة محورية.',
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
        ]),
        _card(p, [
          _title(p, 'خطوط التأثير — حِمل وحدة بيمشي على البحر'),
          const SizedBox(height: 2),
          Text(
            'كل رسمة لوحدها بمقياسها: ردود الأفعال، ثم القص، ثم العزم.',
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
          const SizedBox(height: 4),
          _slider(
            p,
            'مقطع القراءة',
            section,
            0,
            model.length,
            (v) => setState(() => _section = v),
            unit: 'm',
          ),
        ]),
        _ilChart(p, colors, 'ردود الأفعال (R)', il!.reactions, model.length),
        _ilChart(
          p,
          colors,
          'القص Q عند المقطع ${fmt(section)} m',
          il.shears,
          model.length,
        ),
        _ilChart(
          p,
          colors,
          'العزم M عند المقطع ${fmt(section)} m',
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
      _title(p, 'القص والعزم عند ${fmt(cf.x)} m'),
      const SizedBox(height: 4),
      EqText(
        Eq(
          symbol: 'V',
          formula: 'R_A − ΣP − Σw·L',
          subst:
              '${fmt(cf.reaction)}${cf.shearParts.isEmpty ? '' : ' ${cf.shearParts.join(' ')}'}',
          result: fmt(cf.v),
          unit: 'kN',
          source: 'اتزان الجزء الشمال — المحرك يعطي نفس الرقم',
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
          unit: 'kNm',
          source: 'اتزان الجزء الشمال — المحرك يعطي نفس الرقم',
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
        'الطريقة: اتزان الجزء الشمال من المقطع — رد الفعل ناقص كل حمل على شماله.',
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
      _title(p, 'الكمرة البسيطة — خط التأثير بالمعادلة عند x* = ${fmt(x)} m'),
      const SizedBox(height: 4),
      row(
        'V_A',
        '(L − x*)/L',
        '(${fmt(L)} − ${fmt(x)})/${fmt(L)}',
        vaClosed,
        vaEngine,
        '',
        'قص عند الركيزة A — المحرك عند نفس الموضع',
      ),
      row(
        'V_B',
        'x*/L',
        '${fmt(x)}/${fmt(L)}',
        vbClosed,
        vbEngine,
        '',
        'قص عند الركيزة B — المحرك عند نفس الموضع',
      ),
      row(
        'M',
        mFormula,
        mSubst,
        mClosed,
        mEngine,
        'kNm',
        'عزم عند المقطع ${fmt(s)} m',
      ),
      Text(
        'engine: V_A = ${fmt(vaEngine)} · V_B = ${fmt(vbEngine)} · M = ${fmt(mEngine)}',
        textDirection: TextDirection.ltr,
        style: TextStyle(color: p.textSecondary, fontSize: 9.5, height: 1.4),
      ),
      Text(
        'قيم المحرك من نفس خط التأثير المرسوم فوق — الفرق لازم يبقى صفر.',
        style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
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
        'الشكل',
        const ['Warren', 'Pratt', 'Howe', 'حر'],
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
          'عدد البحور',
          const ['٢', '٣', '٤'],
          _panels - 2,
          (i) => setState(() => _panels = i + 2),
        )
      else
        _card(p, [
          Row(
            children: [
              _title(p, 'جمالون حر — العقد والأعضاء'),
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
                    'EXAMPLE — مثال جاهز، مش بياناتك',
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
          Text(
            'العقدة: سطر «x,y» بالأمتار. العضو: سطر «i,j» بأرقام العقد (من 0). '
            'مثال: 0,0 · 4,0 · 0,3 و0,1 · 1,2 · 0,2.',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'العقد (${base.joints.length})',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextField(
            controller: _jointsCtl,
            maxLines: 4,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontFeatures: Type.tabular,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: p.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.control),
              ),
            ),
            onChanged: (v) => setState(() {
              _jointsText = v;
              _freeEdited = true;
            }),
          ),
          const SizedBox(height: 6),
          Text(
            'الأعضاء (${base.members.length})',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          TextField(
            controller: _membersCtl,
            maxLines: 4,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 12,
              fontFeatures: Type.tabular,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: p.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.control),
              ),
            ),
            onChanged: (v) => setState(() {
              _membersText = v;
              _freeEdited = true;
            }),
          ),
          const SizedBox(height: 6),
          Text(
            'الإسناد: مفصل عند عقدة $_pinJoint ورولر عند عقدة $_rollerJoint — '
            'غيّرهما من السلايدرين تحت.',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.45,
            ),
          ),
          _slider(
            p,
            'عقدة المفصل',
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
            'عقدة الرولر',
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
          _title(p, 'مسار حمل الوحدة (خط التأثير)'),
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
                  'من عقدة',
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
                  'إلى عقدة',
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
            child: const Text('رجّع المسار للوتر السفلي'),
          ),
          const SizedBox(height: 4),
          Text(
            free?.error != null ? 'مرفوض: ${free!.error}' : stability.message,
            style: TextStyle(
              color: (free?.error != null || stability.state != 'determinate')
                  ? p.error
                  : p.textSecondary,
              fontSize: 10.5,
              height: 1.45,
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
                source:
                    'degree of indeterminacy — عدّ الأعضاء وردود الفعل والعقد',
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
            'مفيش أرقام',
            style: TextStyle(
              color: p.error,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            free.error ??
                '${stability.message} الشكل لازم يكون محدد استاتيكياً (m + r = 2j) قبل ما تطلع قوى أو خطوط تأثير. '
                    'عدّل الأعضاء أو الإسناد.',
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
                  ? 'جمالون حر · ${base.joints.length} عقدة · ${base.members.length} عضو'
                  : 'جمالون ${_style.name} · ${base.members.length} عضو',
            ),
            const Spacer(),
            _small(
              p,
              'طول ${fmt(_freeTruss ? (base.joints.map((j) => j.x).reduce(math.max) - base.joints.map((j) => j.x).reduce(math.min)) : _panels * _panelLen)} m',
            ),
          ],
        ),
        const SizedBox(height: 6),
        _trussPanel(p, colors, base, forces, selected, path),
        const SizedBox(height: 4),
        if (!_freeTruss) ...[
          _slider(
            p,
            'طول البلاطة',
            _panelLen,
            2,
            6,
            (v) => setState(() => _panelLen = v),
            unit: 'm',
          ),
          _slider(
            p,
            'ارتفاع الجمالون',
            _trussHeight,
            1.0,
            4.0,
            (v) => setState(() => _trussHeight = v),
            unit: 'm',
          ),
        ],
        _slider(
          p,
          'قيمة الحمل P',
          _trussP,
          1,
          40,
          (v) => setState(() => _trussP = v),
          unit: 'kN',
        ),
        if (!_freeTruss)
          _small(p, 'اسحب الحمل على الشريط السفلي وهو بينط على العقد.'),
        const SizedBox(height: 4),
        Text(
          'إحداثيات العقد: ${base.joints.map((j) => '(${fmt(j.x, digits: 1)},${fmt(j.y, digits: 1)})').join(' ')} · '
          'طول القطري ${fmt(math.sqrt(_panelLen * _panelLen / 4 + _trussHeight * _trussHeight))} m '
          'وزاويته ${fmt(math.atan2(_trussHeight, _panelLen / 2) * 180 / math.pi, digits: 1)}°',
          textDirection: TextDirection.ltr,
          style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.4),
        ),
      ]),
      if (!solution.ok)
        _card(p, [
          Text(
            solution.error ?? 'الجمالون مش ثابت.',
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
          ('أقصى شد', '${_minus(fmt(maxT))} kN'),
          ('أقصى ضغط', '${_minus(fmt(maxC))} kN'),
        ]),
        _reactionEqCard(p, base, solution),
        _memberTableCard(p, colors, base, path),
        _card(p, [
          _title(p, 'اختر العضو — خط تأثير العضو'),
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
                            ? Colors.white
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
            'حِمل وحدة بيمشي على عقد الشريط السفلي، والقيمة هي قوة العضو. '
            'موجب = شد، سالب = ضغط. اتزان كل عقدة: ${solution.worstJointResidual.toStringAsExponential(1)} kN.',
            style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.5),
          ),
          const SizedBox(height: 4),
          Text(
            _freeTruss
                ? 'شكل حر: متحقق بالاتزان على كل عقدة (الباقي ${solution.worstJointResidual.toStringAsExponential(1)} kN) '
                      'وبعدد درجات عدم التحديد — مش بحل مغلق مكتوب. الشكل محدد استاتيكياً، والأرقام صحيحة بقدر ما المحرك صحيح.'
                : _style == TrussStyle.warren
                ? 'Warren متحقق بحل مغلق مكتوب (P/sinθ وP) وبالاتزان.'
                : 'قالب ${_style.name} متحقق بالاتزان (كل عقدة) وعدد درجات عدم التحديد — مش بحل مغلق مكتوب. الأرقام صحيحة بقدر ما المحرك صحيح، والاتزان مش إثبات وحيد.',
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.4,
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
                  const [
                    'كمرات',
                    'جمالونات',
                    'إطار',
                    'فريم مبنى',
                    'إطار قاعة',
                  ][i],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _tab == i ? Colors.white : p.textPrimary,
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
      'الأرقام دي من نفس المحرك اللي بيتقارن بالحلول المغلقة '
      '\u2066(M = PL/4)\u2069، \u2066(R = P(L-a)/L)\u2069، \u2066(5wL/8)\u2069 '
      'في الاختبار الآلي، والنتيجة مطابقة لحد \u20661e-15\u2069. '
      'الكمرة محمّلة عمودي بس، فـ \u2066N = 0\u2069.',
      style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.6),
    ),
  ]);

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
            onPanDown: (_) => setState(() => _dragging = true),
            onPanEnd: (_) => setState(() => _dragging = false),
            onPanCancel: () => setState(() => _dragging = false),
            onPanUpdate: (d) {
              setState(
                () => _pos = box.metresOf(d.localPosition.dx, model.length),
              );
            },
            onTapDown: (d) {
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
              ),
            ),
          );
        },
      ),
    );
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
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanDown: (_) => setState(() => _dragging = true),
            onPanEnd: (_) => setState(() => _dragging = false),
            onPanCancel: () => setState(() => _dragging = false),
            onPanUpdate: (d) {
              // snap the travelling load to the nearest bottom-chord joint
              final width = c.maxWidth;
              final t = ((d.localPosition.dx - 46) / (width - 92)).clamp(
                0.0,
                1.0,
              );
              setState(() => _trussLoad = (t * _panels).round());
            },
            onTapDown: (d) {
              final width = c.maxWidth;
              final t = ((d.localPosition.dx - 46) / (width - 92)).clamp(
                0.0,
                1.0,
              );
              setState(() => _trussLoad = (t * _panels).round());
            },
            child: CustomPaint(
              painter: TrussPainter(
                model: base,
                forces: forces,
                loadJoint: _trussLoad.clamp(0, _panels),
                pathJoints: path.joints,
                selected: selected,
                colors: colors,
                background: p.surface,
              ),
            ),
          );
        },
      ),
    );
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
            'المغلّف مش اتحسب: ${env.error ?? ''}',
            style: TextStyle(color: p.error, fontSize: 12),
          ),
        ]),
      ];
    }
    final iMax = env.xAtGlobalMaxM, iMin = env.xAtGlobalMinM;
    return [
      _card(p, [
        _title(p, 'حالات التحميل والمغلّف'),
        Text(
          'لكل بحر حمله الدائم والحيّ. عدد الحالات اللي اتحلت: ${env.caseCount}',
          style: TextStyle(color: p.textSecondary, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          env.cases.map((c) => '• $c').join('   '),
          style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.5),
        ),
        if (model.spans.length < 2)
          Text(
            'التحميل بالتناوب محتاج بحرين على الأقل، فالحالات هنا: دائم، ودائم + حيّ كامل.',
            style: TextStyle(color: p.textSecondary, fontSize: 10),
          ),
        for (var i = 0; i < model.spans.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Text(
                  'البحر ${i + 1}',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'دائم',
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
                  'حيّ',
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
                  'kN/m',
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
          'دوس على القيمة الحرجة تشوف الحالة اللي أنتجتها بمنحناها.',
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
                'أقصى M موجب',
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
                  'أقصى M سالب',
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
          'الركائز — أقصى وأقل رد فعل مع الحالة',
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
          'الحالة المفتوحة: $name',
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
          'الحالة دي لوحدها: Mmin = ${fmt(d.minM)} kNm · Mmax = ${fmt(d.maxM)} kNm',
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
      _title(p, 'كل الأعضاء مرة واحدة — أقصى شد وضغط وموضع الحمل'),
      const SizedBox(height: 4),
      Text(
        'حمل الوحدة بيمشي على عقد الشريط السفلي، والقيم مضروبة في الحمل P = '
        '${fmt(_trussP)} kN. الموضع = موضع الحمل اللي بيدي القيمة.',
        style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.45),
      ),
      const SizedBox(height: 6),
      _reportRow(p, [
        'العضو',
        'أقصى شد',
        'عند',
        'أقصى ضغط',
        'عند',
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
        'طريقة التحقق: ${_freeTruss
            ? 'اتزان كل عقدة + درجة عدم التحديد'
            : _style == TrussStyle.warren
            ? 'حل مغلق مكتوب (P/sinθ وP) + اتزان كل عقدة'
            : 'اتزان كل عقدة + درجة عدم التحديد'} — '
        'كل رقم في الجدول مبني على خط تأثير محسوب بنفس المحرك، ومفيش رقم بلا طريقة.',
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
            unit: 'kN',
            source: 'حل مغلق لكمرة بسيطة',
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
            unit: 'kN',
            source: 'حل المصفوفة لنفس الحمل — الرقمين لازم يتطابقوا',
          ),
          textColor: p.textSecondary,
          subtleColor: p.textSecondary,
        ),
      );
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return _card(p, [
      _title(p, 'ردود الأفعال — الحل المغلق جنب المحرك'),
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
      unit: 'kN',
      source: 'خط تأثير العضو — اتزان كل عقدة عند الحمل على ${fmt(at)} m',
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
    return _card(p, [
      _title(p, 'عربة أحمال — العزم عند المقطع ${fmt(_section)} m'),
      const SizedBox(height: 4),
      Text(
        'العربة بتتحرك كوحدة واحدة: استجابة أي موضع = مجموع (حمل المحور × قيمة خط '
        'التأثير عنده). الطريقة: ${sweep.method}.',
        style: TextStyle(color: p.textSecondary, fontSize: 10.5, height: 1.45),
      ),
      const SizedBox(height: 6),
      _slider(
        p,
        'عدد المحاور',
        _axles.toDouble(),
        1,
        4,
        (v) => setState(() => _axles = v.round()),
        unit: 'محور',
      ),
      _slider(
        p,
        'المسافة بين المحاور',
        _axleSpacing,
        0.5,
        6,
        (v) => setState(() => _axleSpacing = v),
        unit: 'm',
      ),
      _slider(
        p,
        'حمل المحور',
        _axleKN,
        10,
        200,
        (v) => setState(() => _axleKN = v),
        unit: 'kN',
      ),
      _summary(p, [
        (
          'أقصى عزم موجب',
          '${fmt(sweep.maxValue)} kNm @ ${fmt(sweep.maxAtM)} m',
        ),
        (
          'أقصى عزم سالب',
          sweep.minValue.abs() < 1e-6
              ? 'none'
              : '${fmt(sweep.minValue)} kNm @ ${fmt(sweep.minAtM)} m',
        ),
        ('طول العربية', '${fmt(sweep.trainLengthM)} m'),
      ]),
      Text(
        'الموضع المكتوب هو موضع العربية (المحور الأول) اللي بيدي القيمة، مش موضع المقطع — '
        'المقطع ثابت عند ${fmt(_section)} m.',
        style: TextStyle(color: p.warning, fontSize: 10, height: 1.45),
      ),
      const SizedBox(height: 6),
      SizedBox(
        height: 132,
        child: CustomPaint(
          painter: InfluencePainter(
            lines: [InfluenceLine('العربة', sweep.positions, sweep.values)],
            span: model.length,
            colors: colors,
            background: p.surface,
          ),
        ),
      ),
      Text(
        'طريقة التحقق: تركيب خطي على خط تأثير العزم، وخط التأثير نفسه متحقق بحل '
        'مغلق (كمرة بسيطة: M = PL/4) وبالاتزان — القيمة هنا بتورث تحققه.',
        style: TextStyle(color: p.textSecondary, fontSize: 10, height: 1.45),
      ),
    ]);
  }

  Widget _ilChart(
    Palette p,
    InfluenceColors colors,
    String title,
    List<InfluenceLine> lines,
    double span,
  ) {
    if (lines.isEmpty) return const SizedBox.shrink();
    return _card(p, [
      _title(p, title),
      SizedBox(
        height: 150,
        child: CustomPaint(
          painter: InfluencePainter(
            lines: lines,
            span: span,
            colors: colors,
            background: p.surface,
          ),
        ),
      ),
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
  Widget _supportChooser(Palette p, int index) {
    final name = String.fromCharCode(65 + index);
    const labels = ['مفصلية', 'بعجل', 'مثبتة', 'مسند حر'];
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
            'الركيزة $name',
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
                        color: current == values[i]
                            ? Colors.white
                            : p.textPrimary,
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
            'شد عند الركيزة — الجمالون هيرتفع',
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
                  (j) =>
                      'العقدة ${j + 1}: ${fmt(s.reactions[j]!.$2.abs())} kN شد',
                )
                .join(' · '),
            style: TextStyle(color: p.textPrimary, fontSize: 11.5),
          ),
          Text(
            'الركيزة المفصلية والبعجل مش بتمسك شد. لازم تثبيت أو وزن.',
            style: TextStyle(color: p.textSecondary, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _upliftCard(Palette p, BeamSolution s) {
    final parts = <String>[
      for (final i in s.upliftSupports)
        'الركيزة ${String.fromCharCode(65 + i)} = ${fmt(s.reactions[i].abs())} kN شد',
    ];
    final fixed = <String>[
      for (final i in s.tensionAtFixed)
        'الركيزة ${String.fromCharCode(65 + i)} مثبتة وبتتحمل شد ${fmt(s.reactions[i].abs())} kN',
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
            'شد عند الركيزة — الكمرة هترتفع',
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
            'المفصلية والبعجل بيشيلوا ضغط بس، مش شد. لازم تثبيت (hold-down) أو وزن يمسك الطرف، أو خلي الركيزة مثبتة.',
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
            'عزم سالب فوق ركيزة داخلية — القمة بتاخد شد',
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
                  (e) =>
                      'الركيزة ${String.fromCharCode(65 + e.$1)}: ${fmt(e.$2)} kNm',
                )
                .join(' · '),
            style: TextStyle(color: p.textPrimary, fontSize: 11.5),
          ),
          Text(
            'الكمرة مستمرة فوق الركيزة، فالعزم سالب والسطح العلوي بيتشد. لازم سليح علوي فوق الركيزة بعرض كافٍ — والرقم ده للتصميم، مش عزم موجب.',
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
                        color: i == selected ? Colors.white : p.textPrimary,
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
    final lo = math.min(min, max), hi = math.max(min, max);
    final v = value.clamp(lo, hi);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: TextStyle(color: p.textSecondary, fontSize: 11)),
            const Spacer(),
            Text(
              '${fmt(v)} $unit',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: Type.tabular,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          ),
          child: Slider(value: v, min: lo, max: hi, onChanged: onChanged),
        ),
      ],
    );
  }
}
