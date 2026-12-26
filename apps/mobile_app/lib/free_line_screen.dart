// The free shape: the engineer draws the nodes and the members, sets the
// supports, puts a load on a member, and reads the three diagrams. The engine
// is the same one the ready shapes use - a drawn frame, a drawn continuous beam
// and a drawn truss are one model with different members.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'analysis/free_shape.dart';
import 'app_state.dart';
import 'analysis/line_shapes.dart';
import 'analysis/line_envelope.dart';
import 'analysis/line_solver.dart';
import 'design/force_line_painters.dart';
import 'design/sheet_scaffold.dart';
import 'design/tokens.dart';
import 'l10n.dart';

/// Two points of a diagram this close are one point: a tolerance, not a
/// number anyone decided.
const double _samePointTolerance = 1e-9;

/// How close a finger has to land to pick a node, in pixels. A touch target,
/// not a number the engineering decides.
const double _tapRadiusPx = 22;

class FreeLineScreen extends StatefulWidget {
  const FreeLineScreen({super.key, this.initial});

  /// A drawing to open on, so a test (or a link) does not have to tap one out.
  final LineDraft? initial;

  @override
  State<FreeLineScreen> createState() => _FreeLineScreenState();
}

class _FreeLineScreenState extends State<FreeLineScreen> {
  late LineDraft _draft =
      widget.initial ??
      LineDraft.fromJson(AppState.instance.project?.value('line', 'draft'));

  /// The drawing belongs to the project: a line drawn once is drawn again
  /// tomorrow, and a drawing that is lost when the screen closes is a drawing
  /// nobody draws twice.
  void _save() {
    final p = AppState.instance.project;
    if (p == null) return;
    AppState.instance.touch('line', 'draft', _draft.toJson());
  }

  int? _selected;
  int? _loadMember;
  double _loadAtM = 3;
  double _loadKN = 100;
  LoadKind _loadKind = LoadKind.point;
  int? _dragNode;
  int _influenceMember = 0;
  ResponseKind _influenceKind = ResponseKind.moment;
  double? _sectionAtM;
  bool _confirmDelete = false;

  static const _worldM = 12.0; // the drawing is 12 m wide
  static const _heightM = 6.0;

  Offset _toWorld(Offset local, Size size) {
    final scale = size.width / _worldM;
    return Offset(
      snapToGrid(local.dx / scale),
      snapToGrid((size.height - local.dy) / scale),
    );
  }

  Offset _toScreen(Offset world, Size size) {
    final scale = size.width / _worldM;
    return Offset(world.dx * scale, size.height - world.dy * scale);
  }

  void _onTap(Offset local, Size size) {
    final w = _toWorld(local, size);
    // A tap near an existing node picks it; a second pick joins the two.
    for (var i = 0; i < _draft.nodes.length; i++) {
      final p = _toScreen(Offset(_draft.nodes[i].x, _draft.nodes[i].y), size);
      if ((p - local).distance < _tapRadiusPx) {
        _edit(() {
          if (_selected == null) {
            _selected = i;
          } else if (_selected == i) {
            _selected = null;
          } else {
            _draft = _draft.connect(_selected!, i);
            _loadMember ??= _draft.members.length - 1;
            _selected = null;
          }
        });
        return;
      }
    }
    _edit(() {
      _draft = _draft.addNode(w.dx, w.dy);
      _selected = _draft.nodes.length - 1;
    });
  }

  /// Every edit goes through here, so nothing is drawn that is not stored.
  void _edit(void Function() change) {
    setState(change);
    _save();
  }

  void _cycleSupport() {
    final i = _selected;
    if (i == null) return;
    _edit(() {
      final now = _draft.nodes[i].support;
      _draft = _draft.withSupport(i, switch (now) {
        SupportKind.free => SupportKind.pin,
        SupportKind.pin => SupportKind.roller,
        SupportKind.roller => SupportKind.fixed,
        SupportKind.fixed => SupportKind.free,
      });
    });
  }

  void _addLoad() {
    final m = _loadMember;
    if (m == null || m >= _draft.members.length) return;
    final l = _draft.model.memberLength(m);
    final at = _loadAtM.clamp(0.0, l);
    _edit(() {
      _draft = _draft.clearLoads().addLoad(switch (_loadKind) {
        LoadKind.point => PointLoad(member: m, atM: at, kN: _loadKN),
        LoadKind.uniform => UniformLoad(
          member: m,
          fromM: 0,
          toM: l,
          kNPerM: _loadKN / 10,
        ),
        LoadKind.partial => UniformLoad(
          member: m,
          fromM: at.clamp(0.0, l),
          toM: (at + l / 2).clamp(0.0, l),
          kNPerM: _loadKN / 10,
        ),
        LoadKind.moment => PointMoment(member: m, atM: at, kNm: _loadKN),
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = MTypeSheet.of(context);
    final refusal = _draft.refusal;
    LineSolution? solved;
    String? unstable;
    LineEnvelope? env;
    InfluenceLine? influence;
    if (refusal == null) {
      final shape = _draft.toShape();
      if (shape != null) {
        try {
          solved = solveLineModel(shape.model);
          env = envelopeOfModel(shape.model, shape.path, shape.model.loads);
          final m = _influenceMember.clamp(0, shape.model.members.length - 1);
          final at = (_sectionAtM ?? shape.model.memberLength(m) / 2).clamp(
            0.0,
            shape.model.memberLength(m),
          );
          influence = influenceAtSection(
            shape.model,
            m,
            at,
            _influenceKind,
            path: shape.path,
            // The line is straight between a node and the section, so the
            // breakpoints are the whole curve: drawing the breakpoints alone
            // means the picture and the printed peak cannot disagree.
            samples: 0,
          );
        } on UnstableStructure catch (e) {
          unstable = e.toString();
        }
      }
    }

    return SheetScaffold(
      title: tr('Internal forces'),
      subtitle: tr('DRAWN LINE'),
      stateWord: tr('OWN ENGINE'),
      stateColor: p.brand,
      tabs: const [],
      tabIndex: 0,
      onTab: (_) {},
      children: [
        Text(
          tr(
            'Tap an empty space to place a node. Tap one node, then another, to join them with a member. Tap a node and press Support to change what holds it.',
          ),
          style: t.unit.copyWith(height: 1.5),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: p.fill.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.hairline),
          ),
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            height: 240,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, c) {
                final size = Size(c.maxWidth, c.maxHeight);
                return GestureDetector(
                  key: const ValueKey('free-line-canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _onTap(d.localPosition, size),
                  onPanStart: (d) {
                    for (var i = 0; i < _draft.nodes.length; i++) {
                      final p = _toScreen(
                        Offset(_draft.nodes[i].x, _draft.nodes[i].y),
                        size,
                      );
                      if ((p - d.localPosition).distance < _tapRadiusPx) {
                        _edit(() {
                          _dragNode = i;
                          _selected = i;
                        });
                        return;
                      }
                    }
                  },
                  onPanUpdate: (d) {
                    final i = _dragNode;
                    if (i == null) return;
                    final w = _toWorld(d.localPosition, size);
                    _edit(() {
                      _draft = _draft.moveNode(
                        i,
                        w.dx.clamp(0.0, _worldM),
                        w.dy.clamp(0.0, _heightM),
                      );
                    });
                  },
                  onPanEnd: (_) => setState(() => _dragNode = null),
                  child: CustomPaint(
                    size: size,
                    painter: _DraftPainter(
                      draft: _draft,
                      selected: _selected,
                      palette: p,
                      toScreen: (o) => _toScreen(o, size),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _button('free-support', tr('Support'), _cycleSupport),
            for (final k in const [
              LoadKind.point,
              LoadKind.uniform,
              LoadKind.partial,
              LoadKind.moment,
            ])
              _button('free-load-kind-${k.name}', tr(_kindWord(k)), () {
                setState(() => _loadKind = k);
                _addLoad();
              }),
            _button('free-load', tr('Put the load on the last member'), () {
              _edit(() {
                _loadMember = _draft.members.isEmpty
                    ? null
                    : _draft.members.length - 1;
                _loadAtM = _loadMember == null
                    ? 3
                    : _draft.model.memberLength(_loadMember!) / 2;
              });
              _addLoad();
            }),
            _button(
              'free-delete-member',
              _confirmDelete
                  ? tr('Confirm delete')
                  : tr('Delete the last member'),
              () {
                if (!_confirmDelete) {
                  setState(() => _confirmDelete = true);
                  return;
                }
                _edit(() {
                  if (_draft.members.isNotEmpty) {
                    _draft = _draft.removeMember(_draft.members.length - 1);
                    _loadMember = _draft.members.isEmpty
                        ? null
                        : _draft.members.length - 1;
                  }
                  _confirmDelete = false;
                });
              },
            ),
            _button('free-clear', tr('Clear'), () {
              _edit(() {
                _draft = const LineDraft();
                _selected = null;
                _loadMember = null;
              });
            }),
          ],
        ),
        const SizedBox(height: 14),
        if (refusal != null)
          _card(tr(refusal), p.review)
        else if (unstable != null)
          _card(trf('Unstable: {0}', [unstable]), p.fail)
        else if (solved != null) ...[
          _card(
            trf('{0} nodes, {1} members, {2} load cases in the envelope', [
              '${_draft.nodes.length}',
              '${_draft.members.length}',
              '${env?.caseCount ?? 0}',
            ]),
            p.muted,
          ),
          const SizedBox(height: 12),
          _diagram(
            tr('Bending moment M'),
            unitOf('kN·m'),
            solved.moment,
            p.diagramMoment,
            env,
            (e) => (e.maxM, e.minM),
          ),
          const SizedBox(height: 12),
          _diagram(
            tr('Shear Q'),
            unitOf('kN'),
            solved.shear,
            p.diagramShear,
            env,
            (e) => (e.maxQ, e.minQ),
          ),
          const SizedBox(height: 12),
          _diagram(
            tr('Axial force N'),
            unitOf('kN'),
            solved.axial,
            p.diagramAxial,
            env,
            (e) => (e.maxN, e.minN),
          ),
          if (influence != null) ...[
            const SizedBox(height: 14),
            _influencePanel(influence),
          ],
        ],
        // Room for the sheet's own band, which sits above the bottom of the
        // screen: a diagram that runs under it is a diagram nobody can read.
        const SizedBox(height: 88),
      ],
    );
  }

  /// The influence line of the bending moment at the middle of the member the
  /// reader last touched. It is the same computation the ready shapes use: a
  /// unit load walked along the drawn path, solved each time.
  Widget _influencePanel(InfluenceLine line) {
    final points = [
      for (var i = 0; i < line.positions.length; i++)
        DiagramPoint(line.positions[i], line.ordinates[i]),
    ];
    return Container(
      key: const ValueKey('free-influence'),
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.hairline),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trf('Influence line: {0} at {1} m on member {2}', [
              _kindLabel(_influenceKind),
              _fmt(line.atM),
              '${line.member + 1}',
            ]),
            style: MTypeSheet.of(context).item,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final k in const [
                ResponseKind.moment,
                ResponseKind.shear,
                ResponseKind.axial,
              ])
                _button('free-influence-${k.name}', tr(_kindLabel(k)), () {
                  _edit(() => _influenceKind = k);
                }),
              _button('free-section-back', '−', () {
                _edit(() {
                  final m = _influenceMember.clamp(
                    0,
                    _draft.members.length - 1,
                  );
                  final l = _draft.model.memberLength(m);
                  _sectionAtM = ((_sectionAtM ?? l / 2) - 0.5).clamp(0.0, l);
                });
              }),
              _button('free-section-fwd', '+', () {
                _edit(() {
                  final m = _influenceMember.clamp(
                    0,
                    _draft.members.length - 1,
                  );
                  final l = _draft.model.memberLength(m);
                  _sectionAtM = ((_sectionAtM ?? l / 2) + 0.5).clamp(0.0, l);
                });
              }),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              size: Size.infinite,
              painter: LineDiagramPainter(
                points: points,
                unit: _influenceKind == ResponseKind.moment ? 'm' : 'kN/kN',
                fill: switch (_influenceKind) {
                  ResponseKind.moment => context.palette.diagramMoment,
                  ResponseKind.shear => context.palette.diagramShear,
                  ResponseKind.axial => context.palette.diagramAxial,
                },
                palette: context.palette,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            // Two decimals: the peak is read off the sampled line, so a
            // one-decimal peak hides the difference between 0.54 and 0.58.
            trf('Peak ordinate {0} m at {1} m along the line', [
              _fmt2(
                line.maxOrdinate.abs() >= line.minOrdinate.abs()
                    ? line.maxOrdinate
                    : line.minOrdinate,
              ),
              _fmt2(
                line.maxOrdinate.abs() >= line.minOrdinate.abs()
                    ? line.maxAtM
                    : line.minAtM,
              ),
            ]),
            style: MTypeSheet.of(context).unit,
          ),
          Text(
            tr(
              'The curve is drawn between the nodes and the section; the peak is read at the section.',
            ),
            style: MTypeSheet.of(context).unit,
          ),
        ],
      ),
    );
  }

  String _fmt(double v) => v.toStringAsFixed(1);

  String _fmt2(double v) => v.toStringAsFixed(2);

  String _kindLabel(ResponseKind k) => switch (k) {
    ResponseKind.moment => tr('Moment'),
    ResponseKind.shear => tr('Shear'),
    ResponseKind.axial => tr('Axial'),
  };

  String _kindWord(LoadKind k) => switch (k) {
    LoadKind.point => tr('Point'),
    LoadKind.uniform => tr('Uniform'),
    LoadKind.partial => tr('Partial'),
    LoadKind.moment => tr('Moment'),
  };

  Widget _button(String key, String label, VoidCallback onTap) =>
      GestureDetector(
        key: ValueKey(key),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: context.palette.fill.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.palette.hairline),
          ),
          child: Text(label, style: MTypeSheet.of(context).meta),
        ),
      );

  Widget _card(String text, Color color) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.5)),
    ),
    padding: const EdgeInsets.all(11),
    child: Text(text, style: MTypeSheet.of(context).unit.copyWith(height: 1.5)),
  );

  Widget _diagram(
    String title,
    String unit,
    List<MemberDiagram> diagrams,
    Color color,
    LineEnvelope? env,
    (double, double) Function(EnvelopePoint) pick,
  ) {
    final points = <DiagramPoint>[];
    final band = <(double, double, double)>[];
    var acc = 0.0;
    for (var m = 0; m < diagrams.length; m++) {
      for (final pt in diagrams[m].points) {
        // The end of one member and the start of the next are one point of the
        // line: the drawing printed its number twice there.
        final at = acc + pt.atM;
        if (points.isNotEmpty &&
            (points.last.atM - at).abs() < _samePointTolerance &&
            (points.last.value - pt.value).abs() < _samePointTolerance) {
          continue;
        }
        points.add(DiagramPoint(at, pt.value));
      }
      final e = env?.of(m);
      if (e != null) {
        for (final ep in e.points) {
          final (hi, lo) = pick(ep);
          band.add((acc + ep.atM, hi, lo));
        }
      }
      acc += _draft.model.memberLength(m);
    }
    if (points.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: context.palette.fill.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.palette.hairline),
      ),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: MTypeSheet.of(context).item)),
              Text(
                '${_fmt(points.map((e) => e.value).reduce(math.max))} / '
                '${_fmt(points.map((e) => e.value).reduce(math.min))} $unit',
                style: MTypeSheet.of(context).meta.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 150,
            width: double.infinity,
            child: CustomPaint(
              size: Size.infinite,
              painter: LineDiagramPainter(
                points: points,
                unit: unit,
                fill: color,
                stroke: color == context.palette.diagramShear
                    ? DiagramStroke.dashed
                    : color == context.palette.diagramAxial
                    ? DiagramStroke.dotted
                    : DiagramStroke.solid,
                band: band,
                palette: context.palette,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftPainter extends CustomPainter {
  _DraftPainter({
    required this.draft,
    required this.selected,
    required this.palette,
    required this.toScreen,
  });

  final LineDraft draft;
  final int? selected;
  final SheetPalette palette;
  final Offset Function(Offset) toScreen;

  @override
  void paint(Canvas canvas, Size size) {
    final member = Paint()
      ..color = palette.ink
      ..strokeWidth = 2;
    for (final m in draft.members) {
      final a = draft.nodes[m.i], b = draft.nodes[m.j];
      canvas.drawLine(
        toScreen(Offset(a.x, a.y)),
        toScreen(Offset(b.x, b.y)),
        member,
      );
    }
    for (var i = 0; i < draft.nodes.length; i++) {
      final n = draft.nodes[i];
      final c = toScreen(Offset(n.x, n.y));
      final paint = Paint()
        ..color = selected == i ? palette.brand : palette.ink
        ..style = PaintingStyle.fill;
      canvas.drawCircle(c, 4.5, paint);
      // The support, drawn as the symbol a reader knows.
      final s = Paint()
        ..color = palette.inkSoft
        ..strokeWidth = 1.6;
      switch (n.support) {
        case SupportKind.fixed:
          canvas.drawLine(c + const Offset(-8, 10), c + const Offset(8, 10), s);
          for (var k = -8; k <= 8; k += 4) {
            canvas.drawLine(
              c + Offset(k.toDouble(), 10),
              c + Offset(k.toDouble() - 3, 16),
              s,
            );
          }
        case SupportKind.pin:
          final path = Path()
            ..moveTo(c.dx, c.dy + 2)
            ..lineTo(c.dx - 7, c.dy + 12)
            ..lineTo(c.dx + 7, c.dy + 12)
            ..close();
          canvas.drawPath(path, Paint()..color = palette.inkSoft);
        case SupportKind.roller:
          canvas.drawCircle(
            c + const Offset(0, 10),
            4,
            Paint()..color = palette.inkSoft,
          );
        case SupportKind.free:
          break;
      }
    }
    // The load, on its member.
    for (final l in draft.loads) {
      if (l is! PointLoad) continue;
      final m = draft.members[l.member];
      final a = draft.nodes[m.i], b = draft.nodes[m.j];
      final len = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2));
      final f = len == 0 ? 0.0 : l.atM / len;
      final at = Offset(a.x + (b.x - a.x) * f, a.y + (b.y - a.y) * f);
      final c = toScreen(at);
      final arrow = Paint()
        ..color = palette.diagramShear
        ..strokeWidth = 2;
      canvas.drawLine(c + const Offset(0, -26), c + const Offset(0, -4), arrow);
      final head = Path()
        ..moveTo(c.dx, c.dy - 2)
        ..lineTo(c.dx - 5, c.dy - 12)
        ..lineTo(c.dx + 5, c.dy - 12)
        ..close();
      canvas.drawPath(head, Paint()..color = palette.diagramShear);
    }
  }

  @override
  bool shouldRepaint(_DraftPainter old) =>
      old.draft != draft || old.selected != selected;
}
