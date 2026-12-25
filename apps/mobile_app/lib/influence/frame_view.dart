/// The frame tab: the engineer draws nodes and members, sets a section for each
/// member and a type for each support, and the same data drives the drawing
/// (with real b×h) and the analysis.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/system/tokens.dart';
import '../l10n.dart';
import 'beam_solver.dart';
import 'frame_model.dart';
import 'frame_painter.dart';
import 'frame_solver.dart';
import 'influence_line.dart';
import 'influence_painters.dart';

class _DraftMember {
  _DraftMember(this.i, this.j, this.b, this.h);
  final int i, j;
  double b, h;

  /// A transverse load on the member itself: uniform over its length, or a
  /// single concentrated load whose place is set on the member's card.
  MemberLoad? load;
}

class FrameView extends StatefulWidget {
  const FrameView({super.key, this.initialMember});

  /// Opens with this member selected, so its N/Q/M and influence line are on
  /// screen. Used by the dev route and the screenshot test.
  final int? initialMember;

  @override
  State<FrameView> createState() => _FrameViewState();
}

class _FrameViewState extends State<FrameView> {
  final List<FrameNode> _nodes = [];
  final List<_DraftMember> _members = [];
  final Map<int, FrameSupport> _supports = {};
  final Map<int, (double, double, double)> _loads = {};

  int? _selectedNode;
  int? _selectedMember;
  double _slab = 0.20;
  bool _dragging = false;
  bool _placingSupport = false;
  double _targetFrac = 0.5;

  @override
  void initState() {
    super.initState();
    _template();
    _selectedMember = widget.initialMember;
  }

  /// A two-bay, two-storey frame to start from: columns fixed at the base.
  void _template() {
    _nodes
      ..clear()
      ..addAll(const [
        FrameNode(0, 0),
        FrameNode(4, 0),
        FrameNode(8, 0),
        FrameNode(0, 3),
        FrameNode(4, 3),
        FrameNode(8, 3),
        FrameNode(0, 6),
        FrameNode(4, 6),
        FrameNode(8, 6),
      ]);
    _members
      ..clear()
      ..addAll([
        _DraftMember(0, 3, 0.30, 0.50),
        _DraftMember(1, 4, 0.30, 0.50),
        _DraftMember(2, 5, 0.30, 0.50),
        _DraftMember(3, 6, 0.30, 0.50),
        _DraftMember(4, 7, 0.30, 0.50),
        _DraftMember(5, 8, 0.30, 0.50),
        _DraftMember(3, 4, 0.25, 0.60),
        _DraftMember(4, 5, 0.25, 0.60),
        _DraftMember(6, 7, 0.25, 0.60),
        _DraftMember(7, 8, 0.25, 0.60),
      ]);
    _supports
      ..clear()
      ..addAll({
        0: FrameSupport.fixed,
        1: FrameSupport.fixed,
        2: FrameSupport.fixed,
      });
    _loads
      ..clear()
      ..addAll({
        6: (0.0, -20.0, 0.0),
        7: (0.0, -30.0, 0.0),
        8: (0.0, -20.0, 0.0),
      });
    _selectedNode = null;
    _selectedMember = null;
  }

  FrameModel get _model => FrameModel(
    nodes: List<FrameNode>.unmodifiable(_nodes),
    members: [
      for (final m in _members)
        FrameMember(
          m.i,
          m.j,
          label: '${m.i + 1}-${m.j + 1}',
          // a concrete section: E is the same for every member, so the
          // ratio that matters is the section's own A and I
          ea: m.b * m.h,
          ei: m.b * m.h * m.h * m.h / 12,
          loads: [if (m.load != null) m.load!],
        ),
    ],
    supports: Map<int, FrameSupport>.unmodifiable(_supports),
    nodalLoads: Map<int, (double, double, double)>.unmodifiable(_loads),
  );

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
    final model = _model;
    final solution = solveFrame(model);
    final sections = [for (final m in _members) (m.b, m.h)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(p, [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr('Frame - draw joints and members'),
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                trf('{0} joints · {1} members', [
                  '${_nodes.length}',
                  '${_members.length}',
                ]),
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Tap the empty space to add a joint, tap a joint and then another to make a member, drag a joint to move it, tap a member to select it.',
            ),
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 10.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 300,
            child: LayoutBuilder(
              builder: (context, c) {
                final box = fitFrame(_nodes, Size(c.maxWidth, 300));
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _tap(box, d.localPosition),
                  onPanStart: (d) {
                    final hit = _nodeAt(box, d.localPosition);
                    if (hit != null) {
                      setState(() {
                        _dragging = true;
                        _selectedNode = hit;
                      });
                    }
                  },
                  onPanUpdate: (d) {
                    if (!_dragging || _selectedNode == null) return;
                    final (mx, my) = box.model(
                      d.localPosition.dx,
                      d.localPosition.dy,
                    );
                    setState(() {
                      _nodes[_selectedNode!] = FrameNode(_snap(mx), _snap(my));
                    });
                  },
                  onPanEnd: (_) => setState(() => _dragging = false),
                  onPanCancel: () => setState(() => _dragging = false),
                  child: CustomPaint(
                    painter: FramePainter(
                      model: model,
                      sections: sections,
                      selectedNode: _selectedNode,
                      selectedMember: _selectedMember,
                      colors: colors,
                      background: p.surface,
                      slab: _slab,
                      showLineModel: false,
                    ),
                  ),
                );
              },
            ),
          ),
          Wrap(
            spacing: 4,
            runSpacing: 2,
            children: [
              TextButton(
                onPressed: () => setState(_template),
                child: Text(tr('Frame example')),
              ),
              TextButton(
                onPressed: _selectedMember == null
                    ? null
                    : () => setState(() {
                        _members.removeAt(_selectedMember!);
                        _selectedMember = null;
                      }),
                child: Text(tr('Delete the member')),
              ),
              TextButton(
                onPressed: _selectedNode == null ? null : _deleteNode,
                child: Text(tr('Delete the joint')),
              ),
            ],
          ),
        ]),
        if (_selectedNode != null) _nodeControls(p),
        if (_selectedMember != null) _memberControls(p),
        _card(p, [
          Row(
            children: [
              Text(
                tr('Slab thickness'),
                style: TextStyle(color: p.textSecondary, fontSize: 11),
              ),
              Expanded(
                child: Slider(
                  value: _slab,
                  min: 0.12,
                  max: 0.30,
                  divisions: 9,
                  onChanged: (v) => setState(() => _slab = v),
                ),
              ),
              Text(
                '${fmt(_slab)} m',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ]),
        _card(p, [
          Text(
            model.standing,
            style: TextStyle(
              color: model.staticIndeterminacy < 0
                  ? p.warning
                  : p.textSecondary,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ]),
        if (!solution.ok)
          _card(p, [
            Text(
              solution.error ?? tr('The frame is not stable.'),
              style: TextStyle(
                color: p.error,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ])
        else ...[
          _card(p, [
            _FrameBadge(p),
            const SizedBox(height: 4),
            Text(
              tr(
                'Direct stiffness on the plane frame: the reactions and N, Q and M '
                'are arithmetic, checked against closed solutions and equilibrium '
                'in the automated test. No clause of the code decides them.',
              ),
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              trf('Equilibrium of the frame: {0} kN', [
                solution.globalResidual.toStringAsExponential(1),
              ]),
              style: TextStyle(color: p.textSecondary, fontSize: 11),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in solution.reactions.entries)
                  _chip(p, 'R${e.key + 1}', '${fmt(e.value.$2)} kN'),
              ],
            ),
          ]),
          if (_selectedMember != null)
            _memberOutput(p, colors, solution, _selectedMember!),
        ],
      ],
    );
  }

  void _deleteNode() {
    final n = _selectedNode!;
    setState(() {
      _members.removeWhere((m) => m.i == n || m.j == n);
      _supports.remove(n);
      _loads.remove(n);
      _nodes.removeAt(n);
      for (var i = 0; i < _members.length; i++) {
        final m = _members[i];
        _members[i] = _DraftMember(
          m.i > n ? m.i - 1 : m.i,
          m.j > n ? m.j - 1 : m.j,
          m.b,
          m.h,
        );
      }
      final s2 = <int, FrameSupport>{};
      _supports.forEach((k, v) => s2[k > n ? k - 1 : k] = v);
      _supports
        ..clear()
        ..addAll(s2);
      final l2 = <int, (double, double, double)>{};
      _loads.forEach((k, v) => l2[k > n ? k - 1 : k] = v);
      _loads
        ..clear()
        ..addAll(l2);
      _selectedNode = null;
    });
  }

  void _tap(FrameBox box, Offset at) {
    final hit = _nodeAt(box, at);
    if (hit != null) {
      setState(() {
        if (_selectedNode != null && _selectedNode != hit) {
          final from = _selectedNode!;
          final exists = _members.any(
            (m) => (m.i == from && m.j == hit) || (m.i == hit && m.j == from),
          );
          if (!exists) {
            final a = _nodes[from], b = _nodes[hit];
            final vertical = (b.y - a.y).abs() > (b.x - a.x).abs();
            _members.add(
              _DraftMember(
                from,
                hit,
                vertical ? 0.30 : 0.25,
                vertical ? 0.50 : 0.60,
              ),
            );
          }
          _selectedNode = hit;
        } else {
          _selectedNode = hit;
          _selectedMember = null;
        }
      });
      return;
    }
    for (var i = 0; i < _members.length; i++) {
      final m = _members[i];
      final a = box.at(_nodes[m.i].x, _nodes[m.i].y);
      final b = box.at(_nodes[m.j].x, _nodes[m.j].y);
      if (_distanceToSegment(at, a, b) < 12) {
        if (_placingSupport) {
          _splitAt(i, at, a, b);
          return;
        }
        setState(() {
          _selectedMember = i;
          _selectedNode = null;
        });
        return;
      }
    }
    final (mx, my) = box.model(at.dx, at.dy);
    setState(() {
      _nodes.add(FrameNode(_snap(mx), _snap(my)));
      _selectedNode = _nodes.length - 1;
      _selectedMember = null;
    });
  }

  /// A support in the middle of a member is a new node: the member is split
  /// there, both halves keep the same section, and the node gets the support.
  void _splitAt(int index, Offset tap, Offset aPix, Offset bPix) {
    final m = _members[index];
    final ab = bPix - aPix;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 < 1e-9) return;
    final t = (((tap - aPix).dx * ab.dx + (tap - aPix).dy * ab.dy) / len2)
        .clamp(0.08, 0.92);
    final a = _nodes[m.i], b = _nodes[m.j];
    setState(() {
      // the point stays exactly on the member, so a sloped member stays straight
      _nodes.add(FrameNode(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t));
      final k = _nodes.length - 1;
      _members.removeAt(index);
      _members.add(_DraftMember(m.i, k, m.b, m.h));
      _members.add(_DraftMember(k, m.j, m.b, m.h));
      _supports[k] = FrameSupport.pin;
      _selectedNode = k;
      _selectedMember = null;
      _placingSupport = false;
    });
  }

  int? _nodeAt(FrameBox box, Offset at) {
    for (var i = 0; i < _nodes.length; i++) {
      final p = box.at(_nodes[i].x, _nodes[i].y);
      if ((p - at).distance < 18) return i;
    }
    return null;
  }

  double _snap(double v) => (v / 0.5).round() * 0.5;

  double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 < 1e-9) return (p - a).distance;
    final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(
      0.0,
      1.0,
    );
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }

  /// The drawn length of member [index], the distance its point load is
  /// placed along.
  double _memberLengthOf(int index) {
    final m = _members[index];
    final a = _nodes[m.i], b = _nodes[m.j];
    return math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
  }

  Widget _nodeControls(Palette p) {
    final n = _selectedNode!;
    final kind = _supports[n];
    final load = _loads[n]?.$2 ?? 0.0;
    return _card(p, [
      Text(
        trf('Joint {0}', ['${n + 1}']),
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (label, value) in [
            (tr('fixed'), FrameSupport.fixed),
            (tr('pinned'), FrameSupport.pin),
            (tr('on rollers'), FrameSupport.roller),
          ])
            _pick(
              p,
              label,
              kind == value,
              () => setState(() => _supports[n] = value),
            ),
          _pick(
            p,
            tr('no support'),
            kind == null,
            () => setState(() => _supports.remove(n)),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final v in [0.0, -10.0, -20.0, -30.0])
            _pick(
              p,
              trf('Load {0} kN', [fmt(v)]),
              (load - v).abs() < 1e-9,
              () => setState(() => _loads[n] = (0.0, v, 0.0)),
            ),
        ],
      ),
    ]);
  }

  /// Set a member's length by typing it: the far node moves along the same
  /// direction, so the slope the engineer drew is kept.
  void _setLength(int index, double target) {
    final m = _members[index];
    final a = _nodes[m.i], b = _nodes[m.j];
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-9 || target <= 0.05) return;
    setState(
      () => _nodes[m.j] = FrameNode(
        a.x + dx / len * target,
        a.y + dy / len * target,
      ),
    );
  }

  /// Turn a member to a typed angle (degrees from the +x axis), keeping its
  /// length. Dragging a node writes the same number.
  void _setAngle(int index, double degrees) {
    final m = _members[index];
    final a = _nodes[m.i], b = _nodes[m.j];
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-9) return;
    final r = degrees * math.pi / 180;
    setState(
      () => _nodes[m.j] = FrameNode(
        a.x + len * math.cos(r),
        a.y + len * math.sin(r),
      ),
    );
  }

  Widget _memberControls(Palette p) {
    final m = _members[_selectedMember!];
    final a = _nodes[m.i], b = _nodes[m.j];
    final length = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
    final angle = math.atan2(b.y - a.y, b.x - a.x) * 180 / math.pi;
    return _card(p, [
      Text(
        trf('Member {0}-{1}', ['${m.i + 1}', '${m.j + 1}']),
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 6),
      Row(
        children: [
          Text(
            tr('Member length'),
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 78,
            child: TextFormField(
              key: ValueKey(
                'len-${_selectedMember!}-${length.toStringAsFixed(3)}',
              ),
              initialValue: length.toStringAsFixed(2),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textDirection: TextDirection.ltr,
              style: TextStyle(color: p.textPrimary, fontSize: 12),
              decoration: const InputDecoration(isDense: true, suffixText: 'm'),
              onFieldSubmitted: (v) =>
                  _setLength(_selectedMember!, double.tryParse(v) ?? length),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            tr('Angle'),
            style: TextStyle(color: p.textSecondary, fontSize: 11),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 78,
            child: TextFormField(
              key: ValueKey(
                'ang-${_selectedMember!}-${angle.toStringAsFixed(2)}',
              ),
              initialValue: angle.toStringAsFixed(1),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              textDirection: TextDirection.ltr,
              style: TextStyle(color: p.textPrimary, fontSize: 12),
              decoration: const InputDecoration(isDense: true, suffixText: '°'),
              onFieldSubmitted: (v) =>
                  _setAngle(_selectedMember!, double.tryParse(v) ?? angle),
            ),
          ),
        ],
      ),
      Text(
        tr(
          'Type the number or drag the joint - the two keep each other right.',
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10),
      ),
      _slider(
        p,
        tr('Width b'),
        m.b,
        0.20,
        0.60,
        (v) => setState(() => m.b = v),
      ),
      _slider(
        p,
        tr('Depth h'),
        m.h,
        0.30,
        1.20,
        (v) => setState(() => m.h = v),
      ),
      Text(
        trf(
          'The change goes into the analysis itself: A = {0} m² and I = {1} m⁴.',
          [
            fmt(m.b * m.h, digits: 3),
            fmt(m.b * m.h * m.h * m.h / 12, digits: 4),
          ],
        ),
        style: TextStyle(color: p.textSecondary, fontSize: 10.5),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          _pick(
            p,
            tr('no load'),
            m.load == null,
            () => setState(() => m.load = null),
          ),
          _pick(
            p,
            tr('distributed -10'),
            m.load?.isPoint == false && (m.load?.q1 ?? 0) == -10,
            () => setState(() => m.load = const MemberLoad.uniform(-10)),
          ),
          _pick(
            p,
            tr('distributed -20'),
            m.load?.isPoint == false && (m.load?.q1 ?? 0) == -20,
            () => setState(() => m.load = const MemberLoad.uniform(-20)),
          ),
          _pick(
            p,
            tr('point -20'),
            m.load?.isPoint == true,
            () => setState(
              () => m.load = MemberLoad.point(
                math.sqrt(
                      math.pow(_nodes[m.j].x - _nodes[m.i].x, 2) +
                          math.pow(_nodes[m.j].y - _nodes[m.i].y, 2),
                    ) /
                    2,
                -20,
              ),
            ),
          ),
        ],
      ),
      if (m.load?.isPoint == true)
        _slider(
          p,
          tr('Load position'),
          m.load!.a,
          0,
          _memberLengthOf(_selectedMember!),
          (v) => setState(() => m.load = MemberLoad.point(v, m.load!.p)),
        ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () =>
                  setState(() => _placingSupport = !_placingSupport),
              child: Text(
                _placingSupport
                    ? tr('Tap the member where you want the support')
                    : tr('Add a support at a point'),
              ),
            ),
          ),
        ],
      ),
    ]);
  }

  Widget _memberOutput(
    Palette p,
    InfluenceColors colors,
    FrameSolution s,
    int index,
  ) {
    final stations = s.memberDiagram(index);
    if (stations.isEmpty) return const SizedBox.shrink();
    var maxN = 0.0, minN = 0.0, maxM = 0.0, minM = 0.0, maxQ = 0.0;
    for (final st in stations) {
      maxN = math.max(maxN, st.n);
      minN = math.min(minN, st.n);
      maxM = math.max(maxM, st.m);
      minM = math.min(minM, st.m);
      maxQ = math.max(maxQ, st.q.abs());
    }
    final beamStations = [
      for (final st in stations) BeamStation(st.x, st.q, st.m),
    ];
    final length = stations.last.x;
    final maxQv = stations.map((s) => s.q).reduce(math.max);
    final minQv = stations.map((s) => s.q).reduce(math.min);
    return _card(p, [
      Text(
        trf('Member {0}-{1} - N, Q and M', [
          '${_members[index].i + 1}',
          '${_members[index].j + 1}',
        ]),
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip(p, 'N', '${fmt(minN)} … ${fmt(maxN)} kN'),
          _chip(p, 'Qmax', '${fmt(maxQ)} kN'),
          _chip(p, 'Mmax', '${fmt(maxM)} kNm'),
          _chip(p, 'Mmin', '${fmt(minM)} kNm'),
        ],
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 120,
        child: CustomPaint(
          painter: DiagramPainter(
            stations: beamStations,
            kind: 'M',
            colors: colors,
            spanEnds: [0, length],
            maxValue: maxM,
            minValue: minM,
            xAtMax: stations.reduce((a, b) => a.m >= b.m ? a : b).x,
            xAtMin: stations.reduce((a, b) => a.m <= b.m ? a : b).x,
          ),
        ),
      ),
      SizedBox(
        height: 120,
        child: CustomPaint(
          painter: DiagramPainter(
            stations: beamStations,
            kind: 'Q',
            colors: colors,
            spanEnds: [0, length],
            maxValue: maxQv,
            minValue: minQv,
            xAtMax: stations.reduce((a, b) => a.q >= b.q ? a : b).x,
            xAtMin: stations.reduce((a, b) => a.q <= b.q ? a : b).x,
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        trf('Influence line - a unit load travelling member {0}-{1}', [
          '${_members[index].i + 1}',
          '${_members[index].j + 1}',
        ]),
        style: TextStyle(
          color: p.textPrimary,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
      Row(
        children: [
          Text(
            tr('Section at'),
            style: TextStyle(color: p.textSecondary, fontSize: 10.5),
          ),
          Expanded(
            child: Slider(
              value: _targetFrac,
              min: 0.05,
              max: 0.95,
              onChanged: (v) => setState(() => _targetFrac = v),
            ),
          ),
          Text(
            '${fmt(_targetFrac * length)} m',
            textDirection: TextDirection.ltr,
            style: TextStyle(color: p.textPrimary, fontSize: 10.5),
          ),
        ],
      ),
      _frameIl(p, colors, s, index, _targetFrac * length, 'M'),
      _frameIl(p, colors, s, index, _targetFrac * length, 'Q'),
    ]);
  }

  Widget _frameIl(
    Palette p,
    InfluenceColors colors,
    FrameSolution s,
    int member,
    double targetX,
    String kind,
  ) {
    final il = frameInfluence(
      FrameModel(
        nodes: List<FrameNode>.unmodifiable(_nodes),
        members: [
          for (final m in _members)
            FrameMember(
              m.i,
              m.j,
              label: '${m.i + 1}-${m.j + 1}',
              ea: m.b * m.h,
              ei: m.b * m.h * m.h * m.h / 12,
            ),
        ],
        supports: Map<int, FrameSupport>.unmodifiable(_supports),
      ),
      pathMember: member,
      targetMember: member,
      targetX: targetX,
      steps: 18,
    );
    final values = kind == 'M' ? il.m : il.q;
    if (values.isEmpty) return const SizedBox.shrink();
    final line = InfluenceLine('$kind @ ${fmt(targetX)}', il.positions, values);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 110,
          child: CustomPaint(
            painter: InfluencePainter(
              lines: [line],
              span: il.positions.isEmpty ? 1 : il.positions.last,
              colors: colors,
              background: p.surface,
            ),
          ),
        ),
        Text(
          '$kind: \u2066max ${fmt(kind == 'M' ? il.maxM : il.maxQ)}\u2069 · '
          '\u2066min ${fmt(kind == 'M' ? il.minM : il.minQ)}\u2069',
          style: TextStyle(color: p.textSecondary, fontSize: 10),
        ),
      ],
    );
  }

  Widget _chip(Palette p, String label, String value) => Container(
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
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            fontFeatures: Type.tabular,
          ),
        ),
      ],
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
            textDirection: label.contains('kN') ? TextDirection.ltr : null,
            style: TextStyle(
              // The palette's own answer, not a hardcoded white: on the
              // dark sheet the brand is the pale selection blue, and white
              // on pale blue is a label nobody can read.
              color: on ? p.onBrand : p.textPrimary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );

  Widget _slider(
    Palette p,
    String label,
    double value,
    double min,
    double max,
    void Function(double) onChanged,
  ) {
    return Row(
      children: [
        Text(label, style: TextStyle(color: p.textSecondary, fontSize: 11)),
        Expanded(
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
        Text(
          '${fmt(value)} m',
          textDirection: TextDirection.ltr,
          style: TextStyle(
            color: p.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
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
}

/// The label the frame's numbers carry: arithmetic, checked against closed
/// answers, and no clause of the code decides them.
class _FrameBadge extends StatelessWidget {
  const _FrameBadge(this.p);
  final Palette p;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          border: Border.all(color: p.warning.withValues(alpha: 0.6)),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          tr('ARITHMETIC ONLY'),
          style: TextStyle(
            color: p.warning,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }
}
