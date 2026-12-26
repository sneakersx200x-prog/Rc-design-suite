import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'analysis/closed_form.dart';
import 'analysis/line_shapes.dart';
import 'analysis/line_envelope.dart';
import 'analysis/line_solver.dart';
import 'design/force_line_painters.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';

// The internal forces of a line: N, Q and M along it, and the influence line of
// any of them at a section the user picks.
//
// The load is dragged on the drawing and every panel follows in the same frame:
// the solve is one call in build(), and nothing waits for a button.
class ForceLineScreen extends StatefulWidget {
  const ForceLineScreen({
    super.key,
    this.initialKind = LineShapeKind.simple,
    this.initialLoad,
  });

  final LineShapeKind initialKind;

  /// The load the screen opens on. A test that needs a point moment, or a
  /// reader arriving from a link that names one, does not have to tap through
  /// the chips to get there.
  final ShapeLoad? initialLoad;

  @override
  State<ForceLineScreen> createState() => _ForceLineScreenState();
}

enum _InfluenceOf { reactionA, reactionB, shear, moment, axial }

class _ForceLineScreenState extends State<ForceLineScreen> {
  late LineShapeKind _kind = widget.initialKind;
  final double _spanM = 6;
  late ShapeLoad _load =
      widget.initialLoad ??
      const ShapeLoad(kind: LoadKind.point, kN: 100, atM: 3);
  _InfluenceOf _influenceOf = _InfluenceOf.moment;
  double? _sectionM;
  int _tab = 0;

  /// A drag runs a solve per pointer move, and the influence line costs about
  /// forty times a solve: at sixty samples the screen dropped to a few frames a
  /// second under the finger, which reads as a frozen screen. While the finger
  /// is down the line is sampled coarsely - the shape is the same, the ordinate
  /// is the same, only the resolution between breakpoints is lower - and the
  /// full line is computed again when the finger lifts.
  bool _dragging = false;
  int get _influenceSamples => _dragging ? 12 : 60;

  /// The supports the reader has set, or null while the shape's own stand.
  List<SupportKind>? _supports;

  LineShape get _baseShape => buildShape(_kind, spanM: _spanM);

  LineShape get _shape {
    final base = _baseShape;
    final s = _supports;
    return s == null ? base : base.withSupports(s);
  }

  @override
  Widget build(BuildContext context) {
    final shape = _shape;
    final sectionM = (_sectionM ?? shape.sectionM).clamp(
      0.0,
      shape.model.memberLength(shape.sectionMember),
    );
    final load = _snappedLoad(shape);

    LineSolution? solved;
    String? refusal;
    try {
      final memberLoads = _loadsFor(shape, load);
      if (memberLoads.isEmpty) {
        refusal = tr(
          'A truss carries its load at a joint, not between two joints. Move the load to a joint.',
        );
      } else {
        solved = solveLineModel(shape.model.withLoads(memberLoads));
      }
    } on UnstableStructure catch (e) {
      refusal = trf('Unstable: {0}', [e.toString()]);
    }

    return SheetScaffold(
      title: tr('Internal forces'),
      subtitle: tr('N · Q · M AND INFLUENCE LINES'),
      stateWord: tr('OWN ENGINE'),
      stateColor: context.palette.brand,
      tabs: [tr('DIAGRAMS'), tr('INFLUENCE LINES')],
      tabIndex: _tab,
      onTab: (i) => setState(() => _tab = i),
      children: [
        _shapePicker(),
        const SizedBox(height: 14),
        _structure(shape, load, solved, refusal),
        const SizedBox(height: 12),
        _loadControls(shape),
        const SizedBox(height: 10),
        _supportPicker(shape),
        if (refusal != null) ...[
          const SizedBox(height: 14),
          _refusalCard(refusal),
        ] else if (solved != null) ...[
          const SizedBox(height: 16),
          if (_tab == 0)
            ..._diagramPanels(shape, solved, load)
          else
            ..._influencePanels(shape, solved, load, sectionM),
        ],
      ],
    );
  }

  /// A uniform load is a load on the line, so it covers every span of it: a
  /// continuous beam carrying its own load is not a beam loaded on one span.
  /// The other three are on one member, where the user put them.
  List<MemberLoad> _loadsFor(LineShape shape, ShapeLoad load) {
    if (load.kind == LoadKind.uniform) {
      return [
        for (final m in shape.path)
          UniformLoad(
            member: m,
            fromM: 0,
            toM: shape.model.memberLength(m),
            kNPerM: load.kN,
          ),
      ];
    }
    final one = loadOn(shape, load, shape.path.first, tr: tr);
    return [if (one != null) one];
  }

  // A truss takes its load at a joint: the position snaps there instead of the
  // screen quietly putting it where the truss cannot carry it.
  ShapeLoad _snappedLoad(LineShape shape) {
    if (!shape.isTruss) return _load;
    final len = shape.model.memberLength(shape.path.first);
    final half = len / 2;
    return _load.copyWith(atM: _load.atM < half ? 0 : len);
  }

  Widget _shapePicker() {
    const kinds = LineShapeKind.values;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final k in kinds)
          GestureDetector(
            key: ValueKey('shape-${k.name}'),
            onTap: () => setState(() {
              _kind = k;
              _sectionM = null;
              _load = _load.copyWith(
                atM: k == LineShapeKind.cantilever ? _spanM : _spanM / 2,
              );
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: k == _kind
                    ? context.palette.brand.withValues(alpha: 0.14)
                    : Colors.transparent,
                border: Border.all(
                  color: k == _kind
                      ? context.palette.brand
                      : context.palette.hairline,
                ),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _shapeName(k),
                style: MTypeSheet.of(context).meta.copyWith(
                  color: k == _kind
                      ? context.palette.brand
                      : context.palette.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _shapeName(LineShapeKind k) => switch (k) {
    LineShapeKind.simple => tr('Simple'),
    LineShapeKind.cantilever => tr('Cantilever'),
    LineShapeKind.propped => tr('Propped'),
    LineShapeKind.fixedFixed => tr('Fixed ends'),
    LineShapeKind.overhang => tr('Overhanging'),
    LineShapeKind.continuous2 => tr('2 spans'),
    LineShapeKind.continuous3 => tr('3 spans'),
    LineShapeKind.truss => tr('Truss'),
  };

  Widget _structure(
    LineShape shape,
    ShapeLoad load,
    LineSolution? solved,
    String? refusal,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.hairline),
      ),
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        height: 150,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, c) {
            return GestureDetector(
              key: const ValueKey('force-line-drag'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => setState(() => _dragging = true),
              onHorizontalDragEnd: (_) => setState(() => _dragging = false),
              onHorizontalDragCancel: () => setState(() => _dragging = false),
              onHorizontalDragUpdate: (d) {
                if (shape.isTruss) return;
                final len = shape.model.memberLength(shape.path.first);
                const padL = 26.0, padR = 26.0;
                final usable = math.max(1.0, c.maxWidth - padL - padR);
                final x = (d.localPosition.dx - padL).clamp(0.0, usable);
                setState(() => _load = _load.copyWith(atM: len * x / usable));
              },
              child: CustomPaint(
                size: Size.infinite,
                painter: LineStructurePainter(
                  shape: shape,
                  load: load,
                  solved: solved,
                  refusal: refusal,
                  onLoadMoved: (_) {},
                  palette: context.palette,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _loadControls(LineShape shape) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (final k in LoadKind.values) ...[
              GestureDetector(
                key: ValueKey('load-${k.name}'),
                onTap: () => setState(
                  () => _load = _load.copyWith(kind: k, lengthM: _spanM / 3),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: k == _load.kind
                        ? context.palette.brand.withValues(alpha: 0.14)
                        : Colors.transparent,
                    border: Border.all(
                      color: k == _load.kind
                          ? context.palette.brand
                          : context.palette.hairline,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _loadName(k),
                    style: MTypeSheet.of(context).meta.copyWith(
                      color: k == _load.kind
                          ? context.palette.brand
                          : context.palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                trf('{0} · {1} kN · at {2} m', [
                  _loadName(_load.kind),
                  _load.kN.toStringAsFixed(0),
                  _load.atM.toStringAsFixed(2),
                ]),
                style: MTypeSheet.of(context).meta,
              ),
            ),
            _step(
              '−',
              () => setState(
                () => _load = _load.copyWith(kN: math.max(1, _load.kN - 10)),
              ),
            ),
            _step(
              '+',
              () => setState(() => _load = _load.copyWith(kN: _load.kN + 10)),
            ),
          ],
        ),
      ],
    );
  }

  String _loadName(LoadKind k) => switch (k) {
    LoadKind.point => tr('Point'),
    LoadKind.uniform => tr('Uniform'),
    LoadKind.partial => tr('Partial'),
    LoadKind.moment => tr('Moment'),
  };

  Widget _step(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 26,
      height: 22,
      margin: const EdgeInsets.only(left: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.hairline),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: MTypeSheet.of(context).item
            .copyWith(color: context.palette.ink, fontWeight: FontWeight.w700),
      ),
    ),
  );

  Widget _refusalCard(String refusal) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.palette.fail.withValues(alpha: 0.10),
        border: Border.all(color: context.palette.fail.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('NO RESULT'),
            style: MTypeSheet.of(context).section
                .copyWith(color: context.palette.fail),
          ),
          const SizedBox(height: 6),
          Text(
            refusal,
            style: MTypeSheet.of(context).item
                .copyWith(color: context.palette.ink, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'A missing value is not zero: the structure is not solved, so nothing is drawn.',
            ),
            style: MTypeSheet.of(context).unit,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // The three diagrams
  // ---------------------------------------------------------------------------

  List<Widget> _diagramPanels(
    LineShape shape,
    LineSolution solved,
    ShapeLoad load,
  ) {
    // The envelope of every case, drawn behind the case on the screen. A line
    // is designed on the range, not on the one position the reader happens to
    // be looking at.
    LineEnvelope? env;
    try {
      env = envelopeOf(shape, load);
    } on UnstableStructure {
      env = null;
    }
    List<(double, double, double)>? bandOf(
      double Function(EnvelopePoint) hi,
      double Function(EnvelopePoint) lo,
    ) {
      final e = env;
      if (e == null) return null;
      final out = <(double, double, double)>[];
      var acc = 0.0;
      for (final m in shape.path) {
        final me = e.of(m);
        if (me != null) {
          for (final p in me.points) {
            out.add((acc + p.atM, hi(p), lo(p)));
          }
        }
        acc += shape.model.memberLength(m);
      }
      return out;
    }

    final n = _alongPath(shape, solved, (s, m) => s.axial[m]);
    final q = _alongPath(shape, solved, (s, m) => s.shear[m]);
    final mm = _alongPath(shape, solved, (s, m) => s.moment[m]);
    return [
      _legend(),
      const SizedBox(height: 12),
      _panel(
        key: 'nfd',
        title: tr('Axial force N'),
        unit: unitOf('kN'),
        points: n,
        color: context.palette.diagramAxial,
        stroke: DiagramStroke.dotted,
        band: bandOf((p) => p.maxN, (p) => p.minN),
        whenZero: tr(
          'N is zero everywhere: this line carries no axial load, so there is '
          'no axial diagram to draw.',
        ),
      ),
      const SizedBox(height: 16),
      _panel(
        key: 'sfd',
        title: tr('Shear Q'),
        unit: unitOf('kN'),
        points: q,
        color: context.palette.diagramShear,
        stroke: DiagramStroke.dashed,
        band: bandOf((p) => p.maxQ, (p) => p.minQ),
        whenZero: tr(
          'Q is zero everywhere: this line carries no transverse load, so there '
          'is no shear diagram to draw.',
        ),
      ),
      const SizedBox(height: 16),
      _panel(
        key: 'bmd',
        title: tr('Bending moment M'),
        unit: unitOf('kN·m'),
        points: mm,
        color: context.palette.diagramMoment,
        band: bandOf((p) => p.maxM, (p) => p.minM),
        whenZero: tr(
          'M is zero everywhere: this line carries no load, so there is no '
          'bending diagram to draw.',
        ),
      ),
      if (env != null) ...[const SizedBox(height: 16), _envelopeTable(env)],
      const SizedBox(height: 14),
      Text(
        tr(
          'The three diagrams come from one solve of the line as it is drawn: the loads in their '
          'positions, the supports as they are set, and the values written at every point where the '
          'diagram changes and at every extreme.',
        ),
        style: MTypeSheet.of(context).unit.copyWith(height: 1.4),
      ),
      const SizedBox(height: 14),
      _verificationBlock(shape, load, solved),
    ];
  }

  /// Which curve is which, in the colours and strokes the three panels use.
  Widget _legend() {
    final p = context.palette;
    final t = MTypeSheet.of(context);
    Widget entry(String label, Color colour, DiagramStroke stroke) => Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 8,
            child: CustomPaint(
              painter: _LegendStroke(colour: colour, stroke: stroke),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: t.unit.copyWith(
              color: p.inkSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    return Row(
      key: const ValueKey('diagram-legend'),
      children: [
        entry('M', p.diagramMoment, DiagramStroke.solid),
        entry('Q', p.diagramShear, DiagramStroke.dashed),
        entry('N', p.diagramAxial, DiagramStroke.dotted),
      ],
    );
  }

  /// The diagram of one action along the whole path, its chainage counted from
  /// the first member's i end.
  List<DiagramPoint> _alongPath(
    LineShape shape,
    LineSolution solved,
    MemberDiagram Function(LineSolution, int) of,
  ) {
    final out = <DiagramPoint>[];
    var acc = 0.0;
    for (final m in shape.path) {
      final d = of(solved, m);
      for (final p in d.points) {
        // The end of one member and the start of the next are the same point
        // of the line: the diagram printed its number twice there, which reads
        // as two values where the structure has one.
        if (out.isNotEmpty &&
            (out.last.atM - (acc + p.atM)).abs() < 1e-9 &&
            (out.last.value - p.value).abs() < 1e-9) {
          continue;
        }
        out.add(DiagramPoint(acc + p.atM, p.value));
      }
      acc += shape.model.memberLength(m);
    }
    return out;
  }

  /// The envelope's extremes as numbers, one row per member, under the
  /// drawings: the band shows the range, this says what the range is.
  Widget _envelopeTable(LineEnvelope env) {
    final t = MTypeSheet.of(context);
    final p = context.palette;
    String f(double v) => v.toStringAsFixed(1);
    return Container(
      key: const ValueKey('envelope-table'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.hairline),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trf('Envelope over {0} load cases', ['${env.caseCount}']),
            style: t.item.copyWith(fontWeight: FontWeight.w700, fontSize: 12),
          ),
          const SizedBox(height: 6),
          for (final m in env.members)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'M${m.member + 1}   '
                'M ${f(m.minM)} … ${f(m.maxM)} kN·m   '
                'Q ${f(m.minQ)} … ${f(m.maxQ)} kN   '
                'N ${f(m.minN)} … ${f(m.maxN)} kN',
                style: t.unit.copyWith(
                  height: 1.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// One row of support chips per node: the engineer's decision, not the
  /// shape's. A support changed here changes the structure, and a structure
  /// with no load path is refused by the engine rather than drawn.
  Widget _supportPicker(LineShape shape) {
    final t = MTypeSheet.of(context);
    String word(SupportKind k) => switch (k) {
      SupportKind.fixed => tr('Fixed'),
      SupportKind.pin => tr('Pin'),
      SupportKind.roller => tr('Roller'),
      SupportKind.free => tr('Free'),
    };
    return Wrap(
      key: const ValueKey('support-picker'),
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var n = 0; n < shape.model.nodes.length; n++)
          GestureDetector(
            key: ValueKey('support-node-$n'),
            onTap: () => setState(() {
              final current = [
                for (final node in _shape.model.nodes) node.support,
              ];
              current[n] = switch (current[n]) {
                SupportKind.pin => SupportKind.roller,
                SupportKind.roller => SupportKind.fixed,
                SupportKind.fixed => SupportKind.free,
                SupportKind.free => SupportKind.pin,
              };
              _supports = current;
            }),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: context.palette.fill.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: context.palette.hairline),
              ),
              child: Text(
                '${n + 1} · ${word(shape.model.nodes[n].support)}',
                style: t.meta.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }

  Widget _panel({
    required String key,
    required String title,
    required String unit,
    required List<DiagramPoint> points,
    required Color color,
    bool labelEveryPoint = true,
    DiagramStroke stroke = DiagramStroke.solid,
    String? whenZero,
    List<(double, double, double)>? band,
  }) {
    var maxV = 0.0, minV = 0.0;
    for (final p in points) {
      maxV = math.max(maxV, p.value);
      minV = math.min(minV, p.value);
    }
    return Column(
      key: ValueKey('panel-$key'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: MTypeSheet.of(context).item
                    .copyWith(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            Text(
              '${tr('max')} ${maxV.toStringAsFixed(1)} / '
              '${tr('min')} ${minV.toStringAsFixed(1)} $unit',
              style: MTypeSheet.of(context).meta
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ],
        ),
        const SizedBox(height: 2),
        const _Badge(),
        const SizedBox(height: 6),
        // A diagram that is zero everywhere is not a diagram: five zeroes on a
        // flat line read as a drawing that failed, and the reader cannot tell
        // an answer from a defect. The screen says the answer in words instead.
        if (whenZero != null && maxV.abs() < 1e-9 && minV.abs() < 1e-9)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: context.palette.fill.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.hairline),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
            child: Text(
              whenZero,
              style: MTypeSheet.of(context).unit.copyWith(height: 1.5),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: context.palette.fill.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.palette.hairline),
            ),
            padding: const EdgeInsets.all(6),
            child: SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                size: Size.infinite,
                painter: LineDiagramPainter(
                  points: points,
                  unit: unit,
                  fill: color,
                  labelEveryPoint: labelEveryPoint,
                  stroke: stroke,
                  palette: context.palette,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// What this engine was checked against, computed from the inputs that are on
  /// the screen: the same load position, the same span, the same magnitude. A
  /// block that quoted a case the screen was not showing would say "verified"
  /// about something else, which is worse than saying nothing.
  Widget _verificationBlock(
    LineShape shape,
    ShapeLoad load,
    LineSolution solved,
  ) {
    final t = MTypeSheet.of(context);
    final p = context.palette;
    final check = closedFormCheck(shape, load, solved);
    final span = shape.model.memberLength(shape.path.first);
    final ratio = span == 0 ? 0.0 : load.atM / span;

    Widget shell(List<Widget> children) => Container(
      key: const ValueKey('verification'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.fill.withValues(alpha: 0.04),
        border: Border.all(color: p.hairline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );

    if (check == null) {
      return shell([
        Text(tr('VERIFIED AGAINST'), style: t.section),
        const SizedBox(height: 6),
        Text(
          tr(
            shape.supportsChanged
                ? 'No closed form for this support arrangement, so the engine is not cross-checked here. The formula on this screen is written for the supports the shape ships with.'
                : 'No closed form on this screen covers this shape with this load, so nothing is claimed here. The engine is held by its own reference tests: the simple beam, the cantilever, the fixed-ended beam, two and three equal spans, and the reference triangle of an influence line.',
          ),
          style: t.unit.copyWith(height: 1.45),
        ),
      ]);
    }

    final agree = check.agrees;
    return shell([
      Row(
        children: [
          Text(tr('VERIFIED AGAINST'), style: t.section),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: agree ? p.pass : p.fail),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              agree
                  ? tr('AGREES TO 1e-6')
                  : trf('DISAGREES BY {0}', [
                      check.maxDifference.toStringAsExponential(2),
                    ]),
              style: t.unit.copyWith(
                color: agree ? p.pass : p.fail,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        trf('{0} · {1} kN · at {2} m ({3}L)', [
          tr(check.caseKey),
          load.kN.toStringAsFixed(0),
          load.atM.toStringAsFixed(2),
          ratio.toStringAsFixed(2),
        ]),
        style: t.item.copyWith(color: p.ink),
      ),
      const SizedBox(height: 2),
      Text(check.expression, style: t.unit.copyWith(height: 1.4)),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(flex: 5, child: Text(tr('Quantity'), style: t.unit)),
          Expanded(
            flex: 3,
            child: Text(
              tr('Closed form'),
              style: t.unit,
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              tr('This engine'),
              style: t.unit,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
      for (final row in check.rows)
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            children: [
              Expanded(flex: 5, child: Text(tr(row.label), style: t.item)),
              Expanded(
                flex: 3,
                child: Text(
                  row.reference.toStringAsFixed(3),
                  style: t.value.copyWith(fontSize: 12),
                  textAlign: TextAlign.right,
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  row.engine.toStringAsFixed(3),
                  style: t.value.copyWith(fontSize: 12),
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
    ]);
  }

  // ---------------------------------------------------------------------------
  // The influence line
  // ---------------------------------------------------------------------------

  List<Widget> _influencePanels(
    LineShape shape,
    LineSolution solved,
    ShapeLoad load,
    double sectionM,
  ) {
    final model = shape.model.withLoads([
      ?loadOn(shape, load, shape.path.first, tr: tr),
    ]);
    final supportNodes = [
      for (var n = 0; n < shape.model.nodes.length; n++)
        if (shape.model.nodes[n].support != SupportKind.free) n,
    ];
    final InfluenceLine line;
    try {
      line = switch (_influenceOf) {
        _InfluenceOf.reactionA => influenceOfReaction(
          model,
          supportNodes.first,
          path: shape.path,
          samples: _influenceSamples,
        ),
        _InfluenceOf.reactionB => influenceOfReaction(
          model,
          supportNodes.last,
          path: shape.path,
          samples: _influenceSamples,
        ),
        _InfluenceOf.shear => influenceAtSection(
          model,
          shape.sectionMember,
          sectionM,
          ResponseKind.shear,
          path: shape.path,
          samples: _influenceSamples,
        ),
        _InfluenceOf.moment => influenceAtSection(
          model,
          shape.sectionMember,
          sectionM,
          ResponseKind.moment,
          path: shape.path,
          samples: _influenceSamples,
        ),
        _InfluenceOf.axial => influenceAtSection(
          model,
          shape.sectionMember,
          sectionM,
          ResponseKind.axial,
          path: shape.path,
          samples: _influenceSamples,
        ),
      };
    } on UnstableStructure catch (e) {
      return [
        _refusalCard(trf('Unstable: {0}', [e.toString()])),
      ];
    }

    final unit = switch (_influenceOf) {
      _InfluenceOf.reactionA || _InfluenceOf.reactionB => '',
      _InfluenceOf.shear || _InfluenceOf.axial => 'kN/kN',
      _InfluenceOf.moment => 'm',
    };

    // Where the live load is, in the path's own chainage.
    final loadChain = _chainageOf(shape, load);

    final points = [
      for (var i = 0; i < line.positions.length; i++)
        DiagramPoint(line.positions[i], line.ordinates[i]),
    ];

    return [
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final k in _InfluenceOf.values)
            GestureDetector(
              key: ValueKey('infl-${k.name}'),
              onTap: () => setState(() => _influenceOf = k),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: k == _influenceOf
                      ? context.palette.brand.withValues(alpha: 0.14)
                      : Colors.transparent,
                  border: Border.all(
                    color: k == _influenceOf
                        ? context.palette.brand
                        : context.palette.hairline,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _influenceName(k),
                  style: MTypeSheet.of(context).meta.copyWith(
                    color: k == _influenceOf
                        ? context.palette.brand
                        : context.palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: Text(
              trf('Section at {0} m on member {1}', [
                sectionM.toStringAsFixed(2),
                '${shape.sectionMember + 1}',
              ]),
              style: MTypeSheet.of(context).meta,
            ),
          ),
          _step(
            '−',
            () => setState(() => _sectionM = math.max(0, sectionM - 0.5)),
          ),
          _step('+', () => setState(() => _sectionM = sectionM + 0.5)),
        ],
      ),
      const SizedBox(height: 10),
      _panel(
        key: 'influence',
        title: trf('Influence line · {0}', [_influenceName(_influenceOf)]),
        unit: unit,
        points: points,
        // The line carries the colour of the action it belongs to, so the same
        // curve is the same colour here and in the diagrams beside it.
        color: switch (_influenceOf) {
          _InfluenceOf.moment => context.palette.diagramMoment,
          _InfluenceOf.shear => context.palette.diagramShear,
          _InfluenceOf.axial => context.palette.diagramAxial,
          _InfluenceOf.reactionA ||
          _InfluenceOf.reactionB => context.palette.brand,
        },
        stroke: switch (_influenceOf) {
          _InfluenceOf.moment => DiagramStroke.solid,
          _InfluenceOf.shear => DiagramStroke.dashed,
          _InfluenceOf.axial => DiagramStroke.dotted,
          _InfluenceOf.reactionA ||
          _InfluenceOf.reactionB => DiagramStroke.solid,
        },
        labelEveryPoint: false,
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.palette.fill.withValues(alpha: 0.04),
          border: Border.all(color: context.palette.hairline),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('AT THE LIVE LOAD'), style: MTypeSheet.of(context).section),
            const SizedBox(height: 6),
            _valueRow(
              tr('Ordinate under the load'),
              line.at(loadChain).toStringAsFixed(3),
              unit.isEmpty ? '—' : unit,
            ),
            _valueRow(
              tr('Extreme over the line'),
              '${line.maxOrdinate.toStringAsFixed(3)} / ${line.minOrdinate.toStringAsFixed(3)}',
              unit.isEmpty ? '—' : unit,
            ),
            _valueRow(
              tr('Extreme at'),
              '${line.maxAtM.toStringAsFixed(2)} m',
              '',
            ),
            const SizedBox(height: 8),
            Text(
              tr(
                'The ordinate is the response per unit of moving load: multiply it by a load in that '
                'position to get that load\'s share of the section response. The extreme over the line is '
                'the worst position a single load can take.',
              ),
              style: MTypeSheet.of(context).unit.copyWith(height: 1.4),
            ),
          ],
        ),
      ),
    ];
  }

  String _influenceName(_InfluenceOf k) => switch (k) {
    _InfluenceOf.reactionA => tr('Reaction A'),
    _InfluenceOf.reactionB => tr('Reaction B'),
    _InfluenceOf.shear => tr('Shear at section'),
    _InfluenceOf.moment => tr('Moment at section'),
    _InfluenceOf.axial => tr('Axial at section'),
  };

  double _chainageOf(LineShape shape, ShapeLoad load) {
    var acc = 0.0;
    for (final m in shape.path) {
      if (m == shape.path.first)
        return acc + load.atM.clamp(0.0, shape.model.memberLength(m));
      acc += shape.model.memberLength(m);
    }
    return load.atM;
  }

  Widget _valueRow(String label, String value, String unit) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: MTypeSheet.of(context).item)),
          Text(
            value,
            style: MTypeSheet.of(context).value.copyWith(
              fontSize: 14,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (unit.isNotEmpty) ...[
            const SizedBox(width: 4),
            Text(unit, style: MTypeSheet.of(context).unit),
          ],
        ],
      ),
    );
  }
}

/// The label every panel carries: these numbers are arithmetic, checked against
/// closed-form answers, and no clause of the code decides them.
class _Badge extends StatelessWidget {
  const _Badge();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          border: Border.all(
            color: context.palette.review.withValues(alpha: 0.6),
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          tr('ARITHMETIC ONLY'),
          style: MTypeSheet.of(context).unit.copyWith(
            color: context.palette.review,
            fontWeight: FontWeight.w700,
            letterSpacing: track(0.6),
          ),
        ),
      ),
    );
  }
}

/// A short sample of one curve's stroke, for the legend.
class _LegendStroke extends CustomPainter {
  const _LegendStroke({required this.colour, required this.stroke});
  final Color colour;
  final DiagramStroke stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = colour
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    switch (stroke) {
      case DiagramStroke.solid:
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      case DiagramStroke.dashed:
        for (var x = 0.0; x < size.width; x += 9) {
          canvas.drawLine(
            Offset(x, y),
            Offset(math.min(x + 5, size.width), y),
            paint,
          );
        }
      case DiagramStroke.dotted:
        for (var x = 1.0; x < size.width; x += 5) {
          canvas.drawCircle(Offset(x, y), 1.2, Paint()..color = colour);
        }
    }
  }

  @override
  bool shouldRepaint(_LegendStroke old) =>
      old.colour != colour || old.stroke != stroke;
}
