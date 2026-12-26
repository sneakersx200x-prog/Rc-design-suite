// The canvas: a plan drawn at the size of a phone screen.
//
// It is a drawing sheet, not a form. The grid is the drawing grid in metres,
// the walls are drawn with their thickness, the dimensions sit outside the
// plan, and the crosshair is the pointer, exactly as on a CAD screen. One
// finger draws and picks; two fingers zoom and pan; the wheel zooms on a
// desktop. The canvas owns the pixels and nothing else: the document, the tool
// and the viewport come from the screen, so a tap and a test see the same
// drawing.

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../l10n.dart';
import '../drawing_units.dart';
import 'plan_doc.dart';
import 'plan_layers.dart';
import 'plan_legend.dart';
import '../l10n.dart' show tr;
import 'plan_geometry.dart';
import 'plan_axes.dart';
import 'plan_joints.dart';

/// What a finger does on the canvas.
enum PlanTool { select, wall, beam, column, opening, erase }

/// Model metres to screen pixels. Y is up in the drawing and down on the
/// screen, and that flip lives here and nowhere else.
class PlanViewport {
  const PlanViewport({this.pxPerM = 40, this.origin = Offset.zero});

  /// Pixels for one metre.
  final double pxPerM;

  /// Where the drawing's (0, 0) sits on the screen.
  final Offset origin;

  static const double minPxPerM = 5;
  static const double maxPxPerM = 300;

  Offset toScreen(Offset m) =>
      Offset(origin.dx + m.dx * pxPerM, origin.dy - m.dy * pxPerM);

  Offset toModel(Offset s) =>
      Offset((s.dx - origin.dx) / pxPerM, (origin.dy - s.dy) / pxPerM);

  /// Zoom to [next] while keeping the model point under [focalScreen] where it
  /// is. A zoom that walks the drawing off the screen is a zoom nobody uses.
  PlanViewport withScale(double next, Offset focalScreen) {
    final s = next.clamp(minPxPerM, maxPxPerM).toDouble();
    final m = toModel(focalScreen);
    return PlanViewport(
      pxPerM: s,
      origin: Offset(focalScreen.dx - m.dx * s, focalScreen.dy + m.dy * s),
    );
  }

  PlanViewport panned(Offset d) =>
      PlanViewport(pxPerM: pxPerM, origin: origin + d);

  /// The view that shows [model] whole, with room around it for the dimension
  /// lines that sit outside the plan.
  ///
  static PlanViewport fit(PlanBox model, Size size, {double pad = 22}) {
    final w = math.max(model.width, 0.5);
    final h = math.max(model.height, 0.5);
    final sw = math.max(size.width - 2 * pad, 40.0);
    final sh = math.max(size.height - 2 * pad, 40.0);
    final s = math.min(sw / w, sh / h).clamp(minPxPerM, maxPxPerM).toDouble();
    final c = model.center;
    return PlanViewport(
      pxPerM: s,
      origin: Offset(size.width / 2 - c.dx * s, size.height / 2 + c.dy * s),
    );
  }
}

/// Tracking in the app's own face. Arabic is a joined script: letter spacing
/// pulls the joins apart and the word reads as broken letters, so the spacing a
/// Latin label can carry is zero in Arabic. One function so every label on the
/// sheet answers the same way.
double planTracking(double latin) => isArabic ? 0 : latin;

class PlanCanvas extends StatefulWidget {
  const PlanCanvas({
    super.key,
    required this.doc,
    required this.tool,
    required this.viewport,
    required this.settings,
    required this.wallThicknessM,
    required this.columnSizeM,
    required this.onViewport,
    required this.onCursor,
    required this.onPlace,
    required this.onSize,
    this.anchor,
    this.cursor,
    this.snap,
    this.slab,
    this.selectedId,
    this.picked = const <String>{},
    this.pickMany = false,
    this.onDragBegin,
    this.onDragTo,
    this.onDragEnd,
    this.onHandleBegin,
    this.onHandleTo,
    this.onHandleEnd,
    this.showGrid = true,
    this.hidden = const <PlanLayer>{},
  });

  final PlanDoc doc;
  final PlanTool tool;
  final PlanViewport viewport;
  final SnapSettings settings;
  final double wallThicknessM;
  final double columnSizeM;

  final Offset? anchor;
  final Offset? cursor;
  final SnapHit? snap;

  /// A selected member dragged under the finger, in model metres.
  ///
  /// The canvas reports the finger; the screen owns the drawing, so it decides
  /// what moved and by how much. The gesture is reported as a whole - begin,
  /// move, end - so one drag costs one undo.
  final void Function(String id, Offset model)? onDragBegin;
  final void Function(Offset model)? onDragTo;
  final VoidCallback? onDragEnd;

  /// The end of a member picked up, in model metres.
  ///
  /// A drawing is corrected at its corners: the wall stays the wall, and one
  /// end of it goes where the finger puts it. It is a gesture of its own -
  /// begin, move, end - so the correction costs one undo, not one per frame.
  final void Function(String id, bool start, Offset model)? onHandleBegin;
  final void Function(Offset model)? onHandleTo;
  final VoidCallback? onHandleEnd;

  /// The project's slab outline in model metres, when the project has one: the
  /// area the chain solves, drawn so a hole has an edge to be put in.
  final List<Offset>? slab;

  final String? selectedId;

  /// The members picked together, when several are picked at once. They are
  /// drawn as picked: a member that is in the set but looks like every other
  /// member is a member the user cannot count.
  final Set<String> picked;

  /// Whether picking several is armed. In that mode a tap on a member that is
  /// not picked yet adds it, so the tap has to reach the screen: a down on such
  /// a member does not start a drag, or the tap would be swallowed as a drag
  /// that moved nothing.
  final bool pickMany;

  final bool showGrid;

  /// The layers switched off. An element on a hidden layer is not drawn, and
  /// nothing on it can be tapped: a layer that hides a wall but still answers
  /// for it is a layer that loses things.
  final Set<PlanLayer> hidden;

  final ValueChanged<PlanViewport> onViewport;
  final ValueChanged<Offset?> onCursor;
  final ValueChanged<Offset> onPlace;
  final ValueChanged<Size> onSize;

  @override
  State<PlanCanvas> createState() => _PlanCanvasState();
}

class _PlanCanvasState extends State<PlanCanvas> {
  final Map<int, Offset> _pointers = <int, Offset>{};
  Offset? _downPos;
  Offset? _lastCursorReported;
  bool _dragged = false;
  int _downAt = 0;
  PlanViewport? _panFrom;

  /// The member the finger picked up, while it is still held.
  String? _dragId;

  /// The member whose end is held, and which end: the handle a corner drag is
  /// working on. Null when the gesture is a whole-member drag.
  String? _handleId;

  double _pinchDist = 0;
  Offset _pinchFocal = Offset.zero;
  PlanViewport? _pinchFrom;

  bool get _drawingCursor =>
      widget.tool == PlanTool.wall && widget.anchor != null;

  void _report(Offset local) {
    if (_lastCursorReported == local) return;
    _lastCursorReported = local;
    widget.onCursor(widget.viewport.toModel(local));
  }

  void _beginPinch() {
    if (_pointers.length < 2) return;
    final pts = _pointers.values.toList();
    _pinchDist = (pts[0] - pts[1]).distance;
    _pinchFocal = (pts[0] + pts[1]) / 2;
    _pinchFrom = widget.viewport;
  }

  void _onDown(PointerDownEvent e) {
    _pointers[e.pointer] = e.localPosition;
    if (_pointers.length == 1) {
      _downPos = e.localPosition;
      _dragged = false;
      _panFrom = null;
      _dragId = null;
      _downAt = DateTime.now().microsecondsSinceEpoch;
      // In SELECT a finger that lands on a member picks it up: dragging it is
      // how a drawing is adjusted, and the alternative - four arrow buttons a
      // quarter metre at a time - is not adjusting, it is retyping.
      if (widget.tool == PlanTool.select && widget.onDragBegin != null) {
        final model = widget.viewport.toModel(e.localPosition);
        final tolM = 16 / widget.viewport.pxPerM;
        // A corner is inside the member it belongs to, so the corner is asked
        // first: a finger on the end of a wall is correcting the wall, not
        // sliding the whole of it.
        final corner = widget.onHandleBegin == null
            ? null
            : _cornerAt(model, tolM * 1.15);
        if (corner != null) {
          _handleId = corner.$1;
          widget.onHandleBegin!(corner.$1, corner.$2, model);
        } else {
          final hit = widget.doc.hitTest(model, tolM: tolM);
          // In pick-many a tap on a member that is not picked yet is a tap: it
          // has to reach the screen and add the member to the set. A member
          // that is already picked can be dragged, and dragging it drags the
          // set.
          final swallowed = widget.pickMany && !widget.picked.contains(hit?.id);
          if (hit != null && !swallowed) {
            _dragId = hit.id;
            widget.onDragBegin!(hit.id, model);
          }
        }
      }
    } else if (_pointers.length == 2) {
      _dragId = null;
      _beginPinch();
    }
    _report(e.localPosition);
  }

  /// The end of a member within [tolM] of [p], and which end it is: the corner
  /// a finger has landed on, or null when it landed on the member's body.
  ///
  /// The nearest corner wins, and a wall that is selected wins over one that is
  /// not, so a corner shared by two walls is corrected on the wall the user is
  /// working on.
  (String, bool)? _cornerAt(Offset p, double tolM) {
    (String, bool)? best;
    var bestD = tolM;
    for (final r in widget.doc.runs) {
      if (widget.hidden.contains(r.layer)) continue;
      final bonus = r.id == widget.selectedId ? -0.02 : 0;
      final da = (r.a - p).distance + bonus;
      final db = (r.b - p).distance + bonus;
      if (da < bestD) {
        bestD = da;
        best = (r.id, true);
      }
      if (db < bestD) {
        bestD = db;
        best = (r.id, false);
      }
    }
    return best;
  }

  void _onMove(PointerMoveEvent e) {
    if (!_pointers.containsKey(e.pointer)) return;
    _pointers[e.pointer] = e.localPosition;

    if (_pointers.length >= 2) {
      final pts = _pointers.values.toList();
      final d = (pts[0] - pts[1]).distance;
      final focal = (pts[0] + pts[1]) / 2;
      final from = _pinchFrom;
      if (from != null && _pinchDist > 1) {
        final zoomed = from.withScale(
          from.pxPerM * (d / _pinchDist),
          _pinchFocal,
        );
        widget.onViewport(zoomed.panned(focal - _pinchFocal));
      }
      return;
    }

    if (_downPos != null && (e.localPosition - _downPos!).distance > 5)
      _dragged = true;

    if (_handleId != null) {
      widget.onHandleTo?.call(widget.viewport.toModel(e.localPosition));
      _report(e.localPosition);
      return;
    }
    if (_dragId != null) {
      widget.onDragTo?.call(widget.viewport.toModel(e.localPosition));
      _report(e.localPosition);
      return;
    }

    if (_drawingCursor) {
      // The finger is the cursor: the rubber band follows it and the next tap
      // lands where it left off. Panning with one finger would make the point
      // impossible to place; two fingers still pan.
      _report(e.localPosition);
      return;
    }
    if (_dragged) {
      _panFrom ??= widget.viewport;
      widget.onViewport(_panFrom!.panned(e.localPosition - _downPos!));
    }
    _report(e.localPosition);
  }

  void _onUp(PointerUpEvent e) {
    final wasSingle = _pointers.length == 1;
    final pos = _pointers[e.pointer] ?? e.localPosition;
    _pointers.remove(e.pointer);

    if (_pointers.isEmpty) {
      if (_handleId != null) {
        _handleId = null;
        widget.onHandleEnd?.call();
        _downPos = null;
        _dragged = false;
        _panFrom = null;
        _pinchFrom = null;
        return;
      }
      if (_dragId != null) {
        _dragId = null;
        widget.onDragEnd?.call();
        _downPos = null;
        _dragged = false;
        _panFrom = null;
        _pinchFrom = null;
        return;
      }
      final heldMs = (DateTime.now().microsecondsSinceEpoch - _downAt) / 1000;
      if (wasSingle && !_dragged && heldMs < 700) {
        widget.onPlace(widget.viewport.toModel(pos));
      }
      _downPos = null;
      _dragged = false;
      _panFrom = null;
      _pinchFrom = null;
      return;
    }
    // Two fingers went down to one: the finger left is finishing a gesture, not
    // starting a tap, so it must not place a point.
    _dragged = true;
    _beginPinch();
  }

  void _onCancel(PointerCancelEvent e) {
    _pointers.remove(e.pointer);
    if (_pointers.isEmpty) {
      _downPos = null;
      _dragged = false;
      _panFrom = null;
      _pinchFrom = null;
    }
  }

  void _onSignal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      final factor = math.exp(-e.scrollDelta.dy / 320);
      widget.onViewport(
        widget.viewport.withScale(
          widget.viewport.pxPerM * factor,
          e.localPosition,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (size.width > 0 && size.height > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onSize(size);
          });
        }
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _onDown,
          onPointerMove: _onMove,
          onPointerUp: _onUp,
          onPointerCancel: _onCancel,
          onPointerSignal: _onSignal,
          child: MouseRegion(
            cursor: SystemMouseCursors.precise,
            onHover: (e) => _report(e.localPosition),
            onExit: (_) {
              _lastCursorReported = null;
              widget.onCursor(null);
            },
            child: CustomPaint(
              size: Size.infinite,
              painter: PlanPainter(
                doc: widget.doc,
                viewport: widget.viewport,
                settings: widget.settings,
                anchor: widget.anchor,
                cursor: widget.cursor,
                snap: widget.snap,
                selectedId: widget.selectedId,
                picked: widget.picked,
                pickMany: widget.pickMany,
                slab: widget.slab,
                wallThicknessM: widget.wallThicknessM,
                columnSizeM: widget.columnSizeM,
                tool: widget.tool,
                // The plan is drawn on the CAD ground, not on the app's paper:
                // the same palette on every theme, so a line that is visible in
                // one build is visible in all of them.
                palette: SheetPalette.cad,
                hidden: widget.hidden,
                showGrid: widget.showGrid,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// One number on a dimension line, waiting for every line on the sheet to be
/// drawn before it is put down.
class _DimText {
  const _DimText(this.pos, this.angle, this.text, this.color, this.size);
  final Offset pos;
  final double angle;
  final String text;
  final Color color;
  final double size;
}

/// The drawing itself.
class PlanPainter extends CustomPainter {
  PlanPainter({
    required this.doc,
    required this.viewport,
    required this.settings,
    required this.tool,
    required this.palette,
    required this.wallThicknessM,
    required this.columnSizeM,
    this.slab,
    this.anchor,
    this.cursor,
    this.snap,
    this.selectedId,
    this.picked = const <String>{},
    this.pickMany = false,
    this.showGrid = true,
    this.hidden = const <PlanLayer>{},
  });

  final PlanDoc doc;
  final PlanViewport viewport;
  final SnapSettings settings;
  final PlanTool tool;
  final SheetPalette palette;
  final double wallThicknessM;
  final double columnSizeM;

  /// The project's slab outline in model metres: the area the chain solves.
  final List<Offset>? slab;

  final Offset? anchor;
  final Offset? cursor;
  final SnapHit? snap;
  final String? selectedId;

  /// The members picked together, when several are picked at once.
  final Set<String> picked;
  final bool pickMany;
  final bool showGrid;

  /// The layers switched off. An element on a hidden layer is not drawn, and
  /// nothing on it can be tapped: a layer that hides a wall but still answers
  /// for it is a layer that loses things.
  final Set<PlanLayer> hidden;

  @override
  void paint(Canvas canvas, Size size) {
    // The drawing ground, painted by the drawing and not by the card behind it:
    // the sheet is black whatever theme the rest of the app is in, and every
    // line on it is drawn to be read against black.
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.ground);
    if (showGrid) _grid(canvas, size);
    _axes(canvas, size);
    _slabEdge(canvas, size);
    _beams(canvas);
    _walls(canvas);
    _columns(canvas);
    _openings(canvas);
    _corners(canvas);
    _dimensions(canvas, size);
    _pending(canvas);
    _scaleBar(canvas, size);
    _legend(canvas, size);
    _cursorMark(canvas, size);
  }

  // ---- the drawing grid ---------------------------------------------------
  void _grid(Canvas canvas, Size size) {
    // The grid is the drawing grid in metres, but a quarter-metre grid on a
    // 12 m plan is five pixels apart, which is not a grid, it is a haze. The
    // level doubles until the lines are far enough apart to read, so zooming
    // out coarsens the paper instead of greying it.
    var step = settings.gridStepM;
    var pxStep = step * viewport.pxPerM;
    var level = 0;
    while (pxStep < 8 && level < 7) {
      step *= 2;
      pxStep = step * viewport.pxPerM;
      level++;
    }
    if (pxStep < 6) return;

    final a = viewport.toModel(Offset.zero);
    final b = viewport.toModel(Offset(size.width, size.height));
    final left = math.min(a.dx, b.dx), right = math.max(a.dx, b.dx);
    final bottom = math.min(a.dy, b.dy), top = math.max(a.dy, b.dy);

    final minor = Paint()
      ..color = palette.fill.withValues(alpha: 0.07)
      ..strokeWidth = 1;
    final major = Paint()
      ..color = palette.fill.withValues(alpha: 0.15)
      ..strokeWidth = 1;

    final i0 = (left / step).floor();
    final i1 = (right / step).ceil();
    for (var i = i0; i <= i1; i++) {
      final sx = viewport.toScreen(Offset(i * step, 0)).dx;
      canvas.drawLine(
        Offset(sx, 0),
        Offset(sx, size.height),
        i % 4 == 0 ? major : minor,
      );
    }
    final j0 = (bottom / step).floor();
    final j1 = (top / step).ceil();
    for (var j = j0; j <= j1; j++) {
      final sy = viewport.toScreen(Offset(0, j * step)).dy;
      canvas.drawLine(
        Offset(0, sy),
        Offset(size.width, sy),
        j % 4 == 0 ? major : minor,
      );
    }
  }

  /// The set-out axes: the grid lines a wall or a column of this sheet lies
  /// along, named the way a drawing names them - letters one way, numbers the
  /// other. The line runs across the sheet and its name sits in a bubble at the
  /// edge, so the name is where the reader looks for it whatever the zoom.
  void _axes(Canvas canvas, Size size) {
    final axes = PlanAxes.of(doc, gridStepM: settings.gridStepM);
    if (axes.isEmpty) return;
    final line = Paint()
      ..color = palette.mutedDeep.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    final fill = Paint()..color = palette.ground;
    final ring = Paint()
      ..color = palette.mutedDeep.withValues(alpha: 0.75)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const r = 8.0;
    void bubble(Offset c, String label) {
      canvas.drawCircle(c, r, fill);
      canvas.drawCircle(c, r, ring);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      _text(canvas, label, palette.mutedDeep, MTypeDrawing.dim);
      canvas.restore();
    }

    for (final a in axes.vertical) {
      final sx = viewport.toScreen(Offset(a.at, 0)).dx;
      if (sx < -r || sx > size.width + r) continue;
      _dashed(
        canvas,
        Offset(sx, 0),
        Offset(sx, size.height),
        line,
        dash: 9,
        gap: 5,
      );
      bubble(
        Offset(sx.clamp(r + 1, math.max(r + 1, size.width - r - 1)), r + 2),
        a.label,
      );
    }
    for (final a in axes.horizontal) {
      final sy = viewport.toScreen(Offset(0, a.at)).dy;
      if (sy < -r || sy > size.height + r) continue;
      _dashed(
        canvas,
        Offset(0, sy),
        Offset(size.width, sy),
        line,
        dash: 9,
        gap: 5,
      );
      bubble(
        Offset(r + 2, sy.clamp(r + 1, math.max(r + 1, size.height - r - 1))),
        a.label,
      );
    }
  }

  Path _wallPath(PlanRun w, {double? thicknessM, bool joints = true}) {
    // The drawn box is the wall after its joints: two boxes meeting at a
    // corner cross inside concrete that is poured as one piece, and the lines
    // that cross are lines a fixer has to disbelieve.
    final ends = joints ? PlanJoints.of(doc, w) : (a: w.a, b: w.b);
    final a = viewport.toScreen(ends.a);
    final b = viewport.toScreen(ends.b);
    final d = b - a;
    final len = d.distance;
    if (len < 1e-6) return Path();
    final half = (thicknessM ?? w.thicknessM) * viewport.pxPerM / 2;
    final n = Offset(-d.dy / len, d.dx / len) * half;
    return Path()..addPolygon([a + n, b + n, b - n, a - n], true);
  }

  /// A beam is above the slab, so it is drawn the way a drawing draws what is
  /// overhead: two dashed edges at its width and a dashed centre line. Its own
  /// number is the width it is drawn at, which is the width the member is.
  void _beams(Canvas canvas) {
    if (hidden.contains(PlanLayer.beams)) return;
    for (final b in doc.beams) {
      final selected = b.id == selectedId;
      final colour = selected
          ? MColors.selection
          : palette.ink.withValues(alpha: 0.75);
      final edge = Paint()
        ..color = colour
        ..strokeWidth = selected ? 1.8 : 1.0
        ..style = PaintingStyle.stroke;
      final a = viewport.toScreen(b.a);
      final c = viewport.toScreen(b.b);
      final d = c - a;
      final len = d.distance;
      if (len < 1e-6) continue;
      final half = b.thicknessM * viewport.pxPerM / 2;
      final n = Offset(-d.dy / len, d.dx / len) * half;
      _dashed(canvas, a + n, c + n, edge, dash: 7, gap: 3.5);
      _dashed(canvas, a - n, c - n, edge, dash: 7, gap: 3.5);
      _dashed(
        canvas,
        a,
        c,
        Paint()
          ..color = colour.withValues(alpha: 0.45)
          ..strokeWidth = 1,
        dash: 2,
        gap: 5,
      );
    }
  }

  /// A hole in the floor: its edges, and the two diagonals that say on a plan
  /// that this is a void and not a slab.
  void _openings(Canvas canvas) {
    if (hidden.contains(PlanLayer.openings)) return;
    for (final o in doc.openings) {
      final selected = o.id == selectedId;
      final colour = selected
          ? MColors.selection
          : palette.ink.withValues(alpha: 0.65);
      final r = Rect.fromPoints(
        viewport.toScreen(o.box.bottomLeft),
        viewport.toScreen(o.box.topRight),
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = palette.ground.withValues(alpha: 0.55)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRect(
        r,
        Paint()
          ..color = colour
          ..strokeWidth = selected ? 1.8 : 1.0
          ..style = PaintingStyle.stroke,
      );
      final diag = Paint()
        ..color = colour.withValues(alpha: 0.7)
        ..strokeWidth = 0.9;
      canvas.drawLine(r.topLeft, r.bottomRight, diag);
      canvas.drawLine(r.topRight, r.bottomLeft, diag);
    }
  }

  /// The two ends of the picked member, drawn as the squares a finger takes
  /// hold of.
  ///
  /// Without them the corner drag is a gesture nobody can find: the drawing
  /// answers a finger on its end, and nothing on the sheet says so. They are
  /// drawn for the picked member only, because a drawing covered in handles is
  /// a drawing nobody can read.
  void _corners(Canvas canvas) {
    final id = selectedId;
    if (id == null) return;
    final run = doc.runs.where((r) => r.id == id).firstOrNull;
    if (run == null) return;
    if (hidden.contains(run.layer)) return;
    final fill = Paint()..color = palette.ground;
    final edge = Paint()
      ..color = MColors.selection
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    for (final p in [run.a, run.b]) {
      final c = viewport.toScreen(p);
      final r = Rect.fromCenter(center: c, width: 9, height: 9);
      canvas.drawRect(r, fill);
      canvas.drawRect(r, edge);
    }
  }

  void _walls(Canvas canvas) {
    if (hidden.contains(PlanLayer.walls)) return;
    for (final w in doc.walls) {
      final selected = w.id == selectedId || picked.contains(w.id);
      final path = _wallPath(w);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = (selected ? MColors.selection : palette.ink).withValues(
            alpha: selected ? 0.20 : 0.12,
          ),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.0 : 1.1
          ..color = selected
              ? MColors.selection
              : palette.ink.withValues(alpha: 0.80),
      );
    }
  }

  void _columns(Canvas canvas) {
    if (hidden.contains(PlanLayer.columns)) return;
    for (final c in doc.columns) {
      final selected = c.id == selectedId;
      final p = viewport.toScreen(c.at);
      final side = math.max(c.sizeM * viewport.pxPerM, 7.0);
      final r = Rect.fromCenter(center: p, width: side, height: side);
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.fill
          ..color = (selected ? MColors.selection : palette.ink).withValues(
            alpha: selected ? 0.85 : 0.78,
          ),
      );
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? 2.0 : 1.0
          ..color = selected ? MColors.selection : palette.ink,
      );
    }
  }

  // ---- dimensions ---------------------------------------------------------
  void _dimensions(Canvas canvas, Size size) {
    final centroid = doc.centroid;
    // The overall set-out lines, drawn once below and once to the left. A run
    // whose length is already stated there is not stated a second time: the
    // sheet carried 12000 three times and 8000 twice, and a drawing that repeats
    // a dimension reads as three different dimensions.
    final out = doc.setOut;
    final overallW = out?.width;
    final overallH = out?.height;
    bool sameAsOverall(double lengthM) {
      const tol = 0.001;
      final w = overallW;
      final h = overallH;
      return (w != null && (lengthM - w).abs() <= tol) ||
          (h != null && (lengthM - h).abs() <= tol);
    }

    final texts = <_DimText>[];
    for (final w in doc.runs) {
      if (sameAsOverall(w.lengthM)) continue;
      final a = viewport.toScreen(w.a);
      final b = viewport.toScreen(w.b);
      final d = b - a;
      final len = d.distance;
      if (len < 34) continue; // a dimension that does not fit is not drawn
      var n = Offset(-d.dy / len, d.dx / len);
      if (centroid != null) {
        final cs = viewport.toScreen(centroid);
        final mid = (a + b) / 2;
        // The dimension line goes outside the plan, not across it.
        if ((mid + n * 8 - cs).distance < (mid - n * 8 - cs).distance) n = -n;
      }
      final off = n * (w.thicknessM * viewport.pxPerM / 2 + 12);
      _dimension(
        canvas,
        a,
        b,
        off,
        lengthText(w.lengthM),
        color: w.id == selectedId
            ? MColors.selection
            : palette.ink.withValues(alpha: 0.62),
        later: texts,
      );
    }

    final bounds = out;
    if (bounds == null || doc.walls.length < 2) return;
    final bl = viewport.toScreen(bounds.bottomLeft);
    final tr = viewport.toScreen(bounds.topRight);
    // Overall width along the bottom, overall depth up the left, in the accent
    // colour so the two numbers that set the building out read first.
    _dimension(
      canvas,
      bl,
      Offset(tr.dx, bl.dy),
      const Offset(0, 26),
      lengthText(bounds.width),
      color: palette.ink.withValues(alpha: 0.78),
      fontSize: 9.5,
      tick: true,
      later: texts,
    );
    _dimension(
      canvas,
      bl,
      Offset(bl.dx, tr.dy),
      const Offset(-26, 0),
      lengthText(bounds.height),
      color: palette.ink.withValues(alpha: 0.78),
      fontSize: 9.5,
      tick: true,
      later: texts,
    );
    for (final t in texts) {
      _drawDimText(canvas, t);
    }
  }

  void _dimension(
    Canvas canvas,
    Offset a,
    Offset b,
    Offset off,
    String text, {
    required Color color,
    double fontSize = 8.5,
    bool tick = false,
    List<_DimText>? later,
  }) {
    final pa = a + off;
    final pb = b + off;
    final line = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..strokeWidth = 0.9
      ..style = PaintingStyle.stroke;

    // Extension lines: a short gap from the wall, then just past the dimension
    // line, which is how a drawing separates the two.
    final gapA = off * 0.35;
    canvas.drawLine(a + gapA, pa + off * 0.18, line);
    canvas.drawLine(b + gapA, pb + off * 0.18, line);
    canvas.drawLine(pa, pb, line);

    final d = pb - pa;
    final len = d.distance;
    if (len < 6) return;
    final dir = d / len;
    final nrm = Offset(-dir.dy, dir.dx);
    final tickLen = tick ? 5.0 : 3.5;
    final t = (dir + nrm) * tickLen;
    canvas.drawLine(pa - t, pa + t, line);
    canvas.drawLine(pb - t, pb + t, line);

    // The text runs along the dimension line, and sits on the far side of it
    // from the drawing: below a bottom dimension, left of a left one. Reading
    // it never means looking through a wall.
    var angle = math.atan2(dir.dy, dir.dx);
    if (angle > math.pi / 2 + 1e-6 || angle < -math.pi / 2 - 1e-6)
      angle += math.pi;
    final mid = (pa + pb) / 2;
    final offLen = off.distance;
    final outward = offLen < 1e-6 ? nrm : off / offLen;
    final textPos = mid + outward * (fontSize * 0.85);
    // A number is never drawn under a line. Every dimension line on the sheet
    // is drawn first and every number after them, so the overall set-out line
    // cannot run through a bay's number: a line across the middle of the
    // digits is a dimension that cannot be read, in print or on the phone.
    if (later != null) {
      later.add(_DimText(textPos, angle, text, color, fontSize));
      return;
    }
    _drawDimText(canvas, _DimText(textPos, angle, text, color, fontSize));
  }

  void _drawDimText(Canvas canvas, _DimText t) {
    canvas.save();
    canvas.translate(t.pos.dx, t.pos.dy);
    canvas.rotate(t.angle);
    _text(canvas, t.text, t.color, t.size, mask: palette.ground);
    canvas.restore();
  }

  /// A string on the drawing with its own background, so a dimension stays
  /// readable where it crosses a wall.
  void _text(
    Canvas canvas,
    String s,
    Color color,
    double size, {
    Color? mask,
    FontWeight weight = FontWeight.w600,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: planTracking(0.2),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final r = Rect.fromCenter(
      center: Offset.zero,
      width: tp.width + 5,
      height: tp.height + 1.5,
    );
    if (mask != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(2.5)),
        Paint()..color = mask.withValues(alpha: 0.82),
      );
    }
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  }

  // ---- what is being drawn ------------------------------------------------
  void _pending(Canvas canvas) {
    final a0 = anchor;
    final c0 = snap?.point ?? cursor;
    if (a0 == null || c0 == null) return;
    final a = viewport.toScreen(a0);
    final b = viewport.toScreen(c0);
    if ((b - a).distance < 0.5) return;

    if (tool == PlanTool.wall) {
      final preview = PlanRun(
        id: '_',
        a: a0,
        b: c0,
        thicknessM: wallThicknessM,
      );
      final path = _wallPath(preview);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = MColors.selection.withValues(alpha: 0.10),
      );
      _dashed(
        canvas,
        a,
        b,
        Paint()
          ..color = MColors.selection
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke,
      );

      // The dimension he is drawing to, on the drawing, before it exists.
      final d = b - a;
      final len = d.distance;
      final n = Offset(-d.dy / len, d.dx / len);
      final label =
          '${lengthText(segmentLength(a0, c0))}  ·  ${angleText(segmentAngleDeg(a0, c0))}°';
      final off = n * 20;
      _dimension(
        canvas,
        a,
        b,
        off,
        label,
        color: palette.ink.withValues(alpha: 0.78),
        fontSize: 9.5,
      );
    } else if (tool == PlanTool.beam) {
      final preview = PlanRun(
        id: '_',
        a: a0,
        b: c0,
        thicknessM: wallThicknessM,
        layer: PlanLayer.beams,
      );
      final path = _wallPath(preview);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = MColors.selection.withValues(alpha: 0.08),
      );
      _dashed(
        canvas,
        a,
        b,
        Paint()
          ..color = MColors.selection
          ..strokeWidth = 1.4
          ..style = PaintingStyle.stroke,
        dash: 7,
        gap: 3.5,
      );
      final d = b - a;
      final len = d.distance;
      final n = Offset(-d.dy / len, d.dx / len);
      _dimension(
        canvas,
        a,
        b,
        n * 20,
        lengthText(segmentLength(a0, c0)),
        color: palette.ink.withValues(alpha: 0.78),
        fontSize: 9.5,
      );
    } else if (tool == PlanTool.opening) {
      final r = Rect.fromPoints(a, b);
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = MColors.selection,
      );
      canvas.drawLine(
        r.topLeft,
        r.bottomRight,
        Paint()..color = MColors.selection.withValues(alpha: 0.7),
      );
      canvas.drawLine(
        r.topRight,
        r.bottomLeft,
        Paint()..color = MColors.selection.withValues(alpha: 0.7),
      );
      _text(
        canvas,
        lengthText(segmentLength(a0, c0)),
        MColors.selection,
        9,
        mask: palette.ground,
      );
    } else {
      _dashed(
        canvas,
        a,
        b,
        Paint()
          ..color = MColors.selection.withValues(alpha: 0.6)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );
    }

    // The point the wall starts from.
    canvas.drawCircle(a, 3.2, Paint()..color = MColors.selection);
    canvas.drawCircle(
      a,
      6,
      Paint()
        ..color = MColors.selection.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _dashed(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint, {
    double dash = 6,
    double gap = 4,
  }) {
    final total = (b - a).distance;
    if (total < 0.5) return;
    final dir = (b - a) / total;
    var t = 0.0;
    while (t < total) {
      final end = math.min(t + dash, total);
      canvas.drawLine(a + dir * t, a + dir * end, paint);
      t = end + gap;
    }
  }

  // ---- the scale ----------------------------------------------------------
  /// A bar of one round length, so a zoom is a number and not a feeling.
  void _scaleBar(Canvas canvas, Size size) {
    const candidates = [0.25, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0];
    var metres = candidates.last;
    for (final c in candidates) {
      final px = c * viewport.pxPerM;
      if (px >= 42 && px <= 110) {
        metres = c;
        break;
      }
    }
    final px = metres * viewport.pxPerM;
    if (px < 18) return;
    final x0 = 12.0;
    final y = size.height - 12;
    final paint = Paint()
      ..color = palette.mutedDeep.withValues(alpha: 0.85)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(x0, y), Offset(x0 + px, y), paint);
    canvas.drawLine(Offset(x0, y - 3), Offset(x0, y + 3), paint);
    canvas.drawLine(Offset(x0 + px, y - 3), Offset(x0 + px, y + 3), paint);

    final tp = TextPainter(
      text: TextSpan(
        // The bar is measured in the same millimetres as the dimensions it
        // sits beside: a scale that says "2 m" under a drawing that says 2000
        // is the screen asking him to convert to read one picture.
        text: dimTextOfMetres(metres),
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: 8,
          fontWeight: FontWeight.w600,
          letterSpacing: planTracking(0.4),
          color: palette.mutedDeep,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x0, y - tp.height - 3));
  }

  /// The slab the engine solves, as the sheet's faint edge.
  void _slabEdge(Canvas canvas, Size size) {
    final pts = slab;
    if (pts == null || pts.length < 3) return;
    final paint = Paint()
      ..color = palette.mutedDeep.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < pts.length; i++) {
      final a = viewport.toScreen(pts[i]);
      final b = viewport.toScreen(pts[(i + 1) % pts.length]);
      _dashed(canvas, a, b, paint, dash: 7, gap: 4);
    }
  }

  // ---- the key ------------------------------------------------------------
  /// The drawing's key, above the scale bar. Only what is on the sheet: an
  /// entry for an element the drawing does not hold is an entry that invents
  /// one.
  void _legend(Canvas canvas, Size size) {
    final entries = planLegend(doc, hasSlab: slab != null);
    if (entries.isEmpty) return;
    // A key is read, not measured: its words are the sheet's reading size
    // (9.5), not the drawing's 7.5. Arabic at 7.5 on a 360 px screen is not
    // small text, it is unreadable text, and a key nobody reads is a key that
    // is not there.
    //
    // The family and its Arabic fallback are written here, not taken from the
    // theme: a painter draws with the style it is handed and inherits nothing,
    // and the first version of this change dropped them - every word in the key
    // came out as an empty box, which is exactly the defect a render finds and
    // a passing test does not.
    final scale = MTypeSheet.forPalette(palette);
    TextStyle line(bool lead) => scale.unit.copyWith(
      fontFamily: 'Manrope',
      fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
      fontWeight: lead ? FontWeight.w600 : FontWeight.w500,
      color: lead ? palette.mutedDeep.withValues(alpha: 0.9) : palette.muted,
    );
    const x0 = 12.0;
    const gutter = 6.0;
    const symbolW = 18.0;
    final textLeft = x0 + symbolW + gutter;
    // The key never runs off the sheet: the sentence wraps inside the panel it
    // is drawn in, and the panel is never wider than the sheet.
    final textMax = math.max(40.0, size.width - textLeft - 10);
    final rows =
        <({PlanLegendEntry e, TextPainter lead, TextPainter? detail})>[];
    var totalH = 6.0;
    var widest = 0.0;
    for (final e in entries) {
      final lead = TextPainter(
        text: TextSpan(text: tr(e.label), style: line(true)),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: textMax);
      TextPainter? detail;
      if (e.detail != null) {
        detail = TextPainter(
          text: TextSpan(text: tr(e.detail!), style: line(false)),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: textMax);
      }
      widest = math.max(widest, math.max(lead.width, detail?.width ?? 0));
      totalH += lead.height + (detail == null ? 0 : detail.height) + 4;
      rows.add((e: e, lead: lead, detail: detail));
    }
    final panelW = math.min(
      symbolW + gutter + widest + 12,
      size.width - x0 - 2,
    );
    final panel = Rect.fromLTWH(
      x0 - 6,
      size.height - 30 - totalH,
      panelW,
      totalH,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, const Radius.circular(4)),
      Paint()..color = palette.ground.withValues(alpha: 0.9),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(panel, const Radius.circular(4)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = palette.fill.withValues(alpha: 0.10),
    );
    var y = panel.top + 4;
    for (final row in rows) {
      final e = row.e;
      final mid = y + row.lead.height / 2;
      final ink = palette.mutedDeep.withValues(alpha: 0.9);
      final paint = Paint()
        ..color = ink
        ..strokeWidth = 1.1
        ..style = PaintingStyle.stroke;
      final left = x0;
      final right = x0 + symbolW;
      switch (e.symbol) {
        case PlanLegendSymbol.wall:
          canvas.drawLine(
            Offset(left, mid - 2.5),
            Offset(right, mid - 2.5),
            paint,
          );
          canvas.drawLine(
            Offset(left, mid + 2.5),
            Offset(right, mid + 2.5),
            paint,
          );
        case PlanLegendSymbol.column:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset((left + right) / 2, mid),
              width: 7,
              height: 7,
            ),
            paint,
          );
        case PlanLegendSymbol.beam:
          _dashed(
            canvas,
            Offset(left, mid),
            Offset(right, mid),
            paint,
            dash: 4,
            gap: 2.5,
          );
        case PlanLegendSymbol.slab:
          _dashed(
            canvas,
            Offset(left, mid - 3),
            Offset(right, mid - 3),
            paint,
            dash: 4,
            gap: 2.5,
          );
          _dashed(
            canvas,
            Offset(left, mid + 3),
            Offset(right, mid + 3),
            paint,
            dash: 4,
            gap: 2.5,
          );
        case PlanLegendSymbol.opening:
          final r = Rect.fromCenter(
            center: Offset((left + right) / 2, mid),
            width: 12,
            height: 8,
          );
          canvas.drawRect(r, paint);
          canvas.drawLine(r.topLeft, r.bottomRight, paint);
          canvas.drawLine(r.topRight, r.bottomLeft, paint);
      }
      row.lead.paint(canvas, Offset(textLeft, y));
      var next = y + row.lead.height;
      if (row.detail != null) {
        // The sentence under the word: the same reading size, a quieter ink.
        // Hierarchy by ink, not by size - a sentence in Arabic under 9.5 is the
        // thing this key just stopped doing.
        row.detail!.paint(canvas, Offset(textLeft, next));
        next += row.detail!.height;
      }
      y = next + 4;
    }
  }

  // ---- the cursor ---------------------------------------------------------
  void _cursorMark(Canvas canvas, Size size) {
    final c = cursor;
    if (c == null) return;
    final p = viewport.toScreen(c);
    final hair = Paint()
      ..color = palette.ink.withValues(alpha: 0.16)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, p.dy), Offset(size.width, p.dy), hair);
    canvas.drawLine(Offset(p.dx, 0), Offset(p.dx, size.height), hair);

    final kind = snap?.kind ?? SnapKind.free;
    final at = snap?.point != null ? viewport.toScreen(snap!.point) : p;
    final paint = Paint()
      ..color = MColors.selection
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    switch (kind) {
      case SnapKind.endpoint:
        canvas.drawRect(
          Rect.fromCenter(center: at, width: 9, height: 9),
          paint,
        );
      case SnapKind.midpoint:
        final path = Path()
          ..moveTo(at.dx, at.dy - 5.5)
          ..lineTo(at.dx + 5.5, at.dy + 4)
          ..lineTo(at.dx - 5.5, at.dy + 4)
          ..close();
        canvas.drawPath(path, paint);
      case SnapKind.perpendicular:
        canvas.drawLine(
          at + const Offset(-4, 4),
          at + const Offset(4, 4),
          paint,
        );
        canvas.drawLine(
          at + const Offset(-4, 4),
          at + const Offset(-4, -4),
          paint,
        );
        canvas.drawLine(at + const Offset(-4, 4), at, paint);
      case SnapKind.onWall:
        canvas.drawCircle(at, 4.5, paint);
      case SnapKind.grid:
        canvas.drawLine(
          at + const Offset(-4, 0),
          at + const Offset(4, 0),
          paint,
        );
        canvas.drawLine(
          at + const Offset(0, -4),
          at + const Offset(0, 4),
          paint,
        );
      case SnapKind.free:
        break;
    }
    // The exact point, always, so a snap is never a guess.
    canvas.drawCircle(at, 1.6, Paint()..color = MColors.selection);
  }

  @override
  bool shouldRepaint(covariant PlanPainter old) =>
      old.doc != doc ||
      old.viewport.pxPerM != viewport.pxPerM ||
      old.viewport.origin != viewport.origin ||
      old.cursor != cursor ||
      old.anchor != anchor ||
      old.snap?.kind != snap?.kind ||
      old.snap?.point != snap?.point ||
      old.selectedId != selectedId ||
      old.slab != slab ||
      old.settings.grid != settings.grid ||
      old.picked.length != picked.length ||
      !old.picked.containsAll(picked) ||
      old.settings.gridStepM != settings.gridStepM ||
      old.tool != tool ||
      old.wallThicknessM != wallThicknessM ||
      old.columnSizeM != columnSizeM ||
      old.showGrid != showGrid;
}
