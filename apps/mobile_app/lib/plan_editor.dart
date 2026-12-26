import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'design/tokens.dart';
import 'plan_editor/plan_geometry.dart' show lengthText;

/// One line he drew on the plan, in metres from the origin at the plan's
/// bottom-left corner, with what he decided it is once it was drawn.
///
/// A line is drawn first and named after: the finger knows where the part goes,
/// and the finger does not know what the part is. Naming it first would ask him
/// to choose a column before he has decided where the column stands.
class PlanDrawnLine {
  const PlanDrawnLine({
    required this.a,
    required this.b,
    this.kind = PlanLineKind.undecided,
  });

  /// The two ends, in metres, already snapped.
  final Offset a, b;

  /// What he said the line is. Undecided until he says.
  final PlanLineKind kind;

  double get lengthM => (b - a).distance;

  /// The length along each axis, which is what a plan is read by.
  double get dxM => b.dx - a.dx;
  double get dyM => b.dy - a.dy;

  bool get isHorizontal => (b.dy - a.dy).abs() < 1e-6;
  bool get isVertical => (b.dx - a.dx).abs() < 1e-6;

  PlanDrawnLine withKind(PlanLineKind k) => PlanDrawnLine(a: a, b: b, kind: k);
}

/// What a drawn line can become.
enum PlanLineKind {
  undecided('undecided'),
  column('column'),
  wall('wall'),
  beam('beam');

  const PlanLineKind(this.label);

  /// The word the screen prints, and the word the dictionary is keyed by.
  final String label;
}

/// A column on the surface: where it stands and what the project calls it.
///
/// A column is a point, not a line: the finger holds where the column stands.
class PlanColumnMark {
  const PlanColumnMark({required this.at, required this.id});

  final Offset at;
  final String id;
}

/// The plan he draws on: a grid with the metre on it, a finger that draws a
/// snapped line, the length in numbers while the line is being drawn, and an
/// undo that takes back the last line.
///
/// Nothing here touches the project. The lines come out of [onChanged] and the
/// screen decides what to store: a drawing surface that writes as it draws
/// cannot be undone, and a man drawing with a finger draws a wrong line often.
class PlanEditor extends StatefulWidget {
  const PlanEditor({
    super.key,
    this.initial = const <PlanDrawnLine>[],
    this.initialColumns = const <PlanColumnMark>[],
    this.columnSideM = 0.50,
    this.onChanged,
    this.onPoint,
    this.metresAcross = 20,
    this.metresDeep = 15,
    this.snapM = 0.25,
  });

  /// The lines already drawn, so the surface can be reopened on them.
  final List<PlanDrawnLine> initial;

  /// The columns the project already holds, so the surface opens on them.
  final List<PlanColumnMark> initialColumns;

  /// The side of a column, in metres, from the project: the square drawn is the
  /// column the project designs, not a mark of its own size.
  final double columnSideM;

  /// Every change to the drawing: a line added, a line named, a line undone.
  final ValueChanged<List<PlanDrawnLine>>? onChanged;

  /// A hold that did not move: a point, which is where a column would stand.
  final ValueChanged<Offset?>? onPoint;

  /// How much ground the surface shows before it is zoomed or panned.
  final double metresAcross, metresDeep;

  /// What the finger snaps to, in metres. A quarter metre is the finest a
  /// drawing on a phone can mean.
  final double snapM;

  @override
  State<PlanEditor> createState() => PlanEditorState();
}

/// The room the numbers take on each side of the drawing. The ground is fitted
/// inside these, so no number is ever printed off the edge of the surface.
/// How near the chain's first point the end has to come before it is that
/// point: 0.30 m at plan scale is the width of a thumb.
const double kChainSnapM = 0.30;

const double kPlanLeft = 34;
const double kPlanTop = 14;
const double kPlanRight = 24;
const double kPlanBottom = 18;

/// The box the plan is drawn in: the surface less the strips its numbers sit in.
Rect planPlot(Size size) => Rect.fromLTRB(
  kPlanLeft,
  kPlanTop,
  math.max(kPlanLeft + 1, size.width - kPlanRight),
  math.max(kPlanTop + 1, size.height - kPlanBottom),
);

class PlanEditorState extends State<PlanEditor> {
  late List<PlanDrawnLine> _lines;

  /// Pixels per metre. The ground is fitted to the box the surface is given, so
  /// a short surface still shows the whole plan; the zoom multiplies the fit.
  double _zoom = 1;
  double _fit = 28;

  /// The ground the surface has been slid by, in pixels.
  Offset _pan = Offset.zero;

  /// The line under the finger, before it is let go.
  Offset? _from;
  Offset? _to;

  /// The first point of the chain being drawn, and the last one it reached.
  /// A side starts where the last side ended, so an outline is drawn without
  /// re-picking its start every time, and it closes when the finger comes back
  /// to the first point.
  Offset? _chainStart;
  Offset? _chainEnd;

  /// Whether the live end is on the chain's first point: the ring says it will
  /// close before the finger is lifted.
  bool _snapToStart = false;

  /// The point the last hold left: a hold that does not move draws no line, and
  /// the place it happened is where a column would stand.
  Offset? _point;

  /// The point of the last hold, when it did not move. Null once a line is
  /// drawn: the line is the drawing's answer, not the point.
  Offset? get lastPoint => _point;

  /// Forgets the point, after it has been written or dropped.
  void clearPoint() {
    if (_point == null) return;
    setState(() => _point = null);
    widget.onPoint?.call(null);
  }

  /// Whether a chain is open, and where it started.
  bool get chainOpen => _chainStart != null;

  /// Whether the finger has been held long enough that the surface is drawing.
  /// A drag that starts moving at once belongs to the page: the surface is one
  /// band of a screen he scrolls, and a wall he did not mean is a wall in his
  /// project.
  bool _armed = false;

  /// The fingers on the surface, for the two-finger zoom.
  final Map<int, Offset> _fingers = {};
  double _pinchBase = 0;
  double _zoomAtPinchStart = 1;

  /// The lines undo took back, newest last, so redo can put them back.
  final List<PlanDrawnLine> _undone = [];

  /// How many lines were on the surface when it opened. Those are the
  /// project's: undo takes back what he drew, not what the project holds.
  int _floor = 0;

  @override
  void initState() {
    super.initState();
    _lines = [...widget.initial];
    _floor = _lines.length;
  }

  /// The size the surface was last laid out at, so callers can ask where a
  /// point of the plan is on the screen instead of guessing it.
  Size _size = Size.zero;

  /// Where a metre of the plan lands on the surface, as last laid out.
  Offset toScreen(Offset m) => _toScreen(m, _size);

  /// Where a point of the surface lands in the plan, as last laid out.
  Offset toMetres(Offset px) => _toPlan(px, _size);

  /// The lines, as they stand.
  List<PlanDrawnLine> get lines => List.unmodifiable(_lines);

  double get pixelsPerMetre => _fit * _zoom;

  /// Where a point of the plan lands on the canvas: the plot box, centred on
  /// the plan's own centre, so the ground sits inside the numbers' strips.
  Offset _toScreen(Offset m, Size size) {
    final plot = planPlot(size);
    return Offset(
      plot.center.dx +
          (m.dx - widget.metresAcross / 2) * pixelsPerMetre +
          _pan.dx,
      plot.center.dy +
          (widget.metresDeep / 2 - m.dy) * pixelsPerMetre +
          _pan.dy,
    );
  }

  /// Where a point on the canvas lands in the plan. The plan's y runs up the
  /// page, so the screen's y runs down it.
  Offset _toPlan(Offset px, Size size) {
    final plot = planPlot(size);
    return Offset(
      (px.dx - plot.center.dx - _pan.dx) / pixelsPerMetre +
          widget.metresAcross / 2,
      widget.metresDeep / 2 -
          (px.dy - plot.center.dy - _pan.dy) / pixelsPerMetre,
    );
  }

  /// The nearest point the finger may draw to. Snapping is what makes a line
  /// drawn with a thumb a line an engineer can read: 5.00 m, not 4.87.
  Offset _snap(Offset m) {
    final s = widget.snapM;
    return Offset(
      (m.dx / s).roundToDouble() * s,
      (m.dy / s).roundToDouble() * s,
    );
  }

  void _emit() {
    setState(() {});
    widget.onChanged?.call(List.unmodifiable(_lines));
  }

  /// Takes back the last line. The undo is the reason the drawing surface does
  /// not write to the project: a line drawn wrong is drawn again, not edited.
  void undo() {
    if (_point != null) {
      clearPoint();
      return;
    }
    if (!canUndo) return;
    _undone.add(_lines.removeLast());
    _emit();
  }

  /// Puts back the last line undo took. Drawing again clears it: a redo that
  /// jumps over a new line would put the drawing out of the order it was made.
  void redo() {
    if (_undone.isEmpty) return;
    _lines.add(_undone.removeLast());
    _emit();
  }

  /// Whether there is a line he drew to take back, and one to put back.
  bool get canUndo => _lines.length > _floor;
  bool get canRedo => _undone.isNotEmpty;

  /// Puts the surface back to the lines the project holds, after a line has
  /// been written: the drawing and the project are one thing again.
  void reset(List<PlanDrawnLine> lines) {
    setState(() {
      _lines = [...lines];
      _floor = _lines.length;
      _undone.clear();
      _point = null;
    });
  }

  /// Names the last line, which is the step after drawing it.
  void nameLast(PlanLineKind kind) {
    if (_lines.isEmpty) return;
    _lines[_lines.length - 1] = _lines.last.withKind(kind);
    _emit();
  }

  /// The finger has been held: the surface starts drawing here.
  void _arm(Offset local, Size size) {
    // A side starts at the end of the last one. The finger says which way it
    // goes, not where it starts: picking the start again every time is a corner
    // he has to hit twice.
    final at = _chainEnd ?? _snap(_toPlan(local, size));
    HapticFeedback.selectionClick();
    setState(() {
      _armed = true;
      _from = at;
      _to = at;
    });
  }

  void _drag(Offset local, Size size) {
    if (!_armed) return;
    final raw = _snap(_toPlan(local, size));
    // Near the chain's first point, the end is that point: the outline closes,
    // and the ring says so before the finger is lifted.
    final start = _chainStart;
    final closing = start != null && (raw - start).distance <= kChainSnapM;
    setState(() {
      _to = closing ? start : raw;
      _snapToStart = closing;
    });
  }

  void _letGo() {
    final from = _from, to = _to;
    final closing = _snapToStart;
    setState(() {
      _armed = false;
      _from = null;
      _to = null;
      _snapToStart = false;
    });
    // A hold is not a line: a line with no length is not drawn. Where it
    // happened is a point, and a point is what a column stands on - but only
    // when no chain is open, because a hold in the middle of an outline is the
    // finger resting, not a column.
    if (from == null || to == null || (to - from).distance < 1e-9) {
      if (from != null && _chainStart == null && _chainEnd == null) {
        setState(() => _point = from);
        widget.onPoint?.call(from);
      }
      return;
    }
    if (_point != null) {
      setState(() => _point = null);
      widget.onPoint?.call(null);
    }
    _lines.add(PlanDrawnLine(a: from, b: to));
    _undone.clear();
    _chainStart ??= from;
    _chainEnd = closing ? null : to;
    if (closing) _chainStart = null;
    _emit();
  }

  /// Ends the chain where it is: the next side starts where the finger lands,
  /// so a plan made of several separate outlines is possible.
  void endChain() {
    if (_chainStart == null && _chainEnd == null) return;
    setState(() {
      _chainStart = null;
      _chainEnd = null;
      _snapToStart = false;
    });
  }

  void _fingerDown(PointerDownEvent e) {
    _fingers[e.pointer] = e.localPosition;
    if (_fingers.length != 2) return;
    final two = _fingers.values.toList();
    _pinchBase = (two[0] - two[1]).distance;
    _zoomAtPinchStart = _zoom;
  }

  void _fingerMove(PointerMoveEvent e) {
    if (!_fingers.containsKey(e.pointer)) return;
    _fingers[e.pointer] = e.localPosition;
    if (_fingers.length < 2 || _pinchBase <= 0) return;
    final two = _fingers.values.toList();
    final now = (two[0] - two[1]).distance;
    setState(
      () => _zoom = (_zoomAtPinchStart * now / _pinchBase).clamp(0.4, 4.0),
    );
  }

  void _fingerUp(PointerEvent e) {
    _fingers.remove(e.pointer);
    _pinchBase = 0;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette.asPalette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        _size = size;
        // The ground fits the box it is given: 20 m across in a 300 px box is
        // 15 px to the metre, and the plan is whole instead of cropped.
        final plot = planPlot(size);
        _fit = math.min(
          plot.width / widget.metresAcross,
          plot.height / widget.metresDeep,
        );
        return Listener(
          onPointerDown: _fingerDown,
          onPointerMove: _fingerMove,
          onPointerUp: _fingerUp,
          onPointerCancel: _fingerUp,
          onPointerSignal: (e) {
            if (e is! PointerScrollEvent) return;
            setState(
              () => _zoom = (_zoom * math.exp(-e.scrollDelta.dy / 320)).clamp(
                0.4,
                4.0,
              ),
            );
          },
          // Drawing is a long press and then a drag, and the long press is the
          // only gesture the surface claims: a drag that starts moving belongs
          // to the page, so scrolling over the surface scrolls and a wall he
          // did not mean is never drawn. Two fingers zoom through the listener,
          // which does not compete for the gesture at all.
          child: RawGestureDetector(
            gestures: {
              LongPressGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<
                    LongPressGestureRecognizer
                  >(
                    () => LongPressGestureRecognizer(
                      duration: const Duration(milliseconds: 200),
                      debugOwner: this,
                    ),
                    (r) {
                      r.onLongPressStart = (d) => _arm(d.localPosition, size);
                      r.onLongPressMoveUpdate = (d) =>
                          _drag(d.localPosition, size);
                      r.onLongPressEnd = (d) => _letGo();
                      r.onLongPressCancel = _letGo;
                    },
                  ),
            },
            child: CustomPaint(
              size: size,
              painter: PlanEditorPainter(
                lines: _lines,
                from: _from,
                to: _to,
                armed: _armed,
                chainStart: _chainStart,
                snapToStart: _snapToStart,
                columns: widget.initialColumns,
                columnSideM: widget.columnSideM,
                point: _point,
                toScreen: _toScreen,
                pixelsPerMetre: pixelsPerMetre,
                snapM: widget.snapM,
                grid: p.brand,
                ink: p.textPrimary,
                soft: p.textSecondary,
                panel: p.background,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The grid, the lines, and the line under the finger with its length on it.
class PlanEditorPainter extends CustomPainter {
  PlanEditorPainter({
    required this.lines,
    required this.from,
    required this.to,
    this.armed = false,
    this.chainStart,
    this.snapToStart = false,
    this.columns = const <PlanColumnMark>[],
    this.columnSideM = 0.50,
    this.point,
    required this.toScreen,
    required this.pixelsPerMetre,
    required this.snapM,
    required this.grid,
    required this.ink,
    required this.soft,
    required this.panel,
  });

  final List<PlanDrawnLine> lines;
  final Offset? from, to;

  /// Whether the finger has been held long enough that this is a line.
  final bool armed;

  /// The first point of the chain being drawn, when one is open: the ring there
  /// is where the outline will close.
  final Offset? chainStart;

  /// Whether the live end is on that point, which is the moment before it
  /// closes.
  final bool snapToStart;

  /// The columns the project holds, and the side they are drawn at.
  final List<PlanColumnMark> columns;
  final double columnSideM;

  /// The point the last hold left, when it did not move: where a column would
  /// stand if he places one.
  final Offset? point;

  final Offset Function(Offset m, Size size) toScreen;

  /// Pixels to the metre: the scale the grid is drawn at, and the one a drawn
  /// length is read back with.
  final double pixelsPerMetre;
  final double snapM;
  final Color grid, ink, soft, panel;

  @override
  void paint(Canvas canvas, Size size) {
    final paper = Paint()..color = panel;
    canvas.drawRect(Offset.zero & size, paper);

    // The grid: a hairline every half metre and a full line every metre, with
    // the metre numbered along the bottom. The numbers are what make the grid a
    // scale and not a texture.
    final fine = Paint()
      ..color = grid.withValues(alpha: 0.10)
      ..strokeWidth = 0.6;
    final metre = Paint()
      ..color = grid.withValues(alpha: 0.22)
      ..strokeWidth = 1.0;

    final plot = planPlot(size);
    final origin = toScreen(Offset.zero, size);
    final step = snapM < 0.5 ? 0.5 : snapM;
    // How often a number is written: every metre only when a metre is wide
    // enough to hold one, and every two or five when it is not.
    final every = pixelsPerMetre >= 44
        ? 1
        : pixelsPerMetre >= 22
        ? 2
        : 5;
    // The ground the plot is showing, in metres, so the grid follows the pan
    // and covers what is behind the origin as well as what is in front of it.
    final leftM = (plot.left - origin.dx) / pixelsPerMetre;
    final rightM = (plot.right - origin.dx) / pixelsPerMetre;
    // The plan's y runs up the page and the canvas's runs down it, so the
    // ground on show runs from the bottom of the plot up to its top.
    final topM = (origin.dy - plot.top) / pixelsPerMetre;
    final bottomM = (origin.dy - plot.bottom) / pixelsPerMetre;

    // The grid stays inside the plot box: the strips around it belong to the
    // numbers, and a gridline running under them would be a line he cannot draw
    // on.
    canvas.save();
    canvas.clipRect(plot);
    for (var m = (leftM / step).floor() * step; m <= rightM; m += step) {
      final x = origin.dx + m * pixelsPerMetre;
      final onMetre = (m - m.roundToDouble()).abs() < 1e-9;
      canvas.drawLine(
        Offset(x, plot.top),
        Offset(x, plot.bottom),
        onMetre ? metre : fine,
      );
    }
    for (var m = (bottomM / step).floor() * step; m <= topM; m += step) {
      final y = origin.dy - m * pixelsPerMetre;
      final onMetre = (m - m.roundToDouble()).abs() < 1e-9;
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        onMetre ? metre : fine,
      );
    }
    canvas.restore();

    // The strips, drawn over the grid: the numbers sit on paper, not on the
    // lines they are measuring against.
    final strip = Paint()..color = panel;
    canvas.drawRect(Rect.fromLTWH(0, 0, kPlanLeft, size.height), strip);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, kPlanTop), strip);
    canvas.drawRect(
      Rect.fromLTWH(size.width - kPlanRight, 0, kPlanRight, size.height),
      strip,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, plot.bottom, size.width, kPlanBottom),
      strip,
    );

    // A number is written only where its whole text fits: a cut number reads as
    // a smaller one, which is worse than no number.
    for (var m = (leftM / step).floor() * step; m <= rightM; m += step) {
      final onMetre = (m - m.roundToDouble()).abs() < 1e-9;
      if (!onMetre || m == 0 || m % every != 0) continue;
      final x = origin.dx + m * pixelsPerMetre + 2;
      if (x > size.width - kPlanRight - 2) continue;
      _label(
        canvas,
        '${m.toStringAsFixed(0)} m',
        Offset(x, plot.bottom + 4),
        soft,
      );
    }
    for (var m = (bottomM / step).floor() * step; m <= topM; m += step) {
      final onMetre = (m - m.roundToDouble()).abs() < 1e-9;
      if (!onMetre || m == 0 || m % every != 0) continue;
      final y = origin.dy - m * pixelsPerMetre - 6;
      if (y < 2) continue;
      _label(canvas, '${m.toStringAsFixed(0)}', Offset(6, y), soft);
    }

    // The columns the project holds: a square of the project's column size,
    // because the plan is a view of the building and a column drawn at some
    // other size would be a different building.
    final half = columnSideM / 2 * pixelsPerMetre;
    for (final c in columns) {
      final at = toScreen(c.at, size);
      final rect = Rect.fromCenter(
        center: at,
        width: half * 2,
        height: half * 2,
      );
      canvas.drawRect(rect, Paint()..color = ink.withValues(alpha: 0.18));
      canvas.drawRect(
        rect,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      // Beside the square, not under it: the bottom row's label landed on the
      // axis numbers, and "C4" printed over "5 m" is neither.
      _label(canvas, c.id, Offset(rect.right + 3, rect.center.dy - 6), soft);
    }

    // The point a hold left, which is where a column would stand: a square the
    // size of the column the project designs, so the mark is the column.
    final pt = point;
    if (pt != null) {
      final at = toScreen(pt, size);
      final rect = Rect.fromCenter(
        center: at,
        width: half * 2,
        height: half * 2,
      );
      canvas.drawRect(
        rect,
        Paint()
          ..color = grid
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      canvas.drawCircle(at, 2.0, Paint()..color = grid);
    }

    // The drawn lines, in the ink of the page, with their lengths on them.
    for (final l in lines) {
      final a = toScreen(l.a, size);
      final b = toScreen(l.b, size);
      final paint = Paint()
        ..color = ink
        ..strokeWidth = l.kind == PlanLineKind.beam ? 1.4 : 2.0
        ..strokeCap = StrokeCap.round;
      if (l.kind == PlanLineKind.beam) {
        // Dashed: a member is not a wall, and the plan he draws on says which
        // line is which without a legend.
        final run = (b - a).distance;
        if (run > 1e-9) {
          final dir = (b - a) / run;
          const dash = 6.0, gap = 4.0;
          for (var t = 0.0; t < run; t += dash + gap) {
            final e = (t + dash).clamp(0.0, run);
            canvas.drawLine(a + dir * t, a + dir * e, paint);
          }
        }
      } else {
        canvas.drawLine(a, b, paint);
      }
      canvas.drawCircle(a, 2.4, Paint()..color = ink);
      canvas.drawCircle(b, 2.4, Paint()..color = ink);
      // Above the line, and never on the axis: a length printed on the metre
      // it is measuring against is a number the eye reads twice and wrong once.
      _label(
        canvas,
        _lengthText(
          l.lengthM,
          l.dxM,
          l.dyM,
          straight: l.isHorizontal || l.isVertical,
        ),
        Offset(
          ((a.dx + b.dx) / 2 + 4).clamp(
            kPlanLeft + 2,
            size.width - kPlanRight - 58,
          ),
          ((a.dy + b.dy) / 2 - 16).clamp(kPlanTop + 2, plot.bottom - 14),
        ),
        ink,
      );
    }

    // The chain's first point, and a bigger ring on it when the end is there:
    // the outline says it will close before the finger is lifted.
    final start = chainStart;
    if (start != null) {
      final at = toScreen(start, size);
      canvas.drawCircle(
        at,
        snapToStart ? 12 : 7,
        Paint()
          ..color = grid.withValues(alpha: snapToStart ? 0.95 : 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      if (snapToStart) canvas.drawCircle(at, 3.0, Paint()..color = grid);
    }

    // The line under the finger: the length while it is being drawn, not after.
    final f = from, t = to;
    if (f != null && t != null) {
      final a = toScreen(f, size);
      final b = toScreen(t, size);
      // The ring is the sign that the hold has taken: it is drawn before the
      // line, so he knows the surface is listening before he moves his thumb.
      if (armed) {
        canvas.drawCircle(
          a,
          9,
          Paint()
            ..color = grid.withValues(alpha: 0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.drawCircle(a, 2.0, Paint()..color = grid);
      }
      final live = (t - f).distance;
      final paint = Paint()
        ..color = ink.withValues(alpha: 0.75)
        ..strokeWidth = 1.6;
      canvas.drawLine(a, b, paint);
      canvas.drawCircle(a, 3.0, Paint()..color = ink);
      canvas.drawCircle(b, 3.0, Paint()..color = ink);
      // The length, and the two spans it is made of: a line 5.00 m long that
      // runs 3.00 across and 4.00 up is a different line from one that runs
      // 5.00 across, and a plan is read by both.
      final dx = t.dx - f.dx, dy = t.dy - f.dy;
      _label(
        canvas,
        _lengthText(live, dx, dy, straight: dx.abs() < 1e-9 || dy.abs() < 1e-9),
        Offset(math.min(a.dx, b.dx) + 6, math.min(a.dy, b.dy) - 18),
        ink,
      );
    }
  }

  /// The length, and the spans it is made of only when it is a diagonal: a
  /// straight line has one number, and two brackets around it on a line that
  /// runs along the grid are noise a man has to read past.
  static String _lengthText(
    double lengthM,
    double dxM,
    double dyM, {
    required bool straight,
  }) => straight
      ? lengthText(lengthM)
      : '${lengthText(lengthM)} '
            '(${lengthText(dxM.abs())} x ${lengthText(dyM.abs())})';

  void _label(Canvas canvas, String text, Offset at, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant PlanEditorPainter old) =>
      old.lines != lines ||
      old.from != from ||
      old.to != to ||
      old.point != point ||
      old.columns != columns ||
      old.columnSideM != columnSideM;
}
