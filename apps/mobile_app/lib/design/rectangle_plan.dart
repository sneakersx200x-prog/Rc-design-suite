import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../building_model.dart';
import 'tokens.dart';

// The plan as a rectangle he controls: the grid follows the rectangle, the
// columns sit on the intersections and can be tapped off or back on, and one
// bay can be marked as the stair. Everything here is a view of the model the
// loads already come from, so a change moves the areas and the loads at once.
class RectanglePlan extends StatelessWidget {
  const RectanglePlan({
    super.key,
    required this.model,
    required this.off,
    required this.stairBay,
    required this.onToggleColumn,
    required this.onTapBay,
    required this.markingStair,
  });

  final BuildingModel model;
  final Set<String> off;
  final (int, int)? stairBay;
  final void Function(int i, int j) onToggleColumn;
  final void Function(int i, int j) onTapBay;
  final bool markingStair;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final w = c.maxWidth;
      final h = math.min(300.0, w * model.depthM / math.max(0.1, model.widthM));
      return GestureDetector(
        onTapUp: (d) {
          final xs = model.xLines, ys = model.yLines;
          double u = d.localPosition.dx / w;
          double v = d.localPosition.dy / h;
          u = u.clamp(0.0, 1.0);
          v = v.clamp(0.0, 1.0);
          final x = u * model.widthM, y = v * model.depthM;
          // Nearest intersection wins when the tap is close to one.
          var bi = 0, bj = 0;
          var best = double.infinity;
          for (var i = 0; i < xs.length; i++) {
            for (var j = 0; j < ys.length; j++) {
              final d2 = math.pow(xs[i] - x, 2) + math.pow(ys[j] - y, 2);
              if (d2 < best) {
                best = d2.toDouble();
                bi = i;
                bj = j;
              }
            }
          }
          final hit = math.sqrt(best);
          if (markingStair) {
            var i = 0, j = 0;
            for (var k = 0; k < model.xSpans.length; k++) {
              if (x > xs[k]) i = k;
            }
            for (var k = 0; k < model.ySpans.length; k++) {
              if (y > ys[k]) j = k;
            }
            onTapBay(i, j);
          } else if (hit < 0.9) {
            onToggleColumn(bi, bj);
          }
        },
        child: CustomPaint(
          size: Size(w, h),
          painter: _PlanPainter(
            model: model,
            off: off,
            stairBay: stairBay,
            pal: context.palette,
          ),
        ),
      );
    },
  );
}

class _PlanPainter extends CustomPainter {
  _PlanPainter({
    required this.model,
    required this.off,
    required this.stairBay,
    required this.pal,
  });

  final BuildingModel model;
  final Set<String> off;
  final (int, int)? stairBay;

  /// The palette the plan is drawn in, handed in by the widget that builds
  /// it: a painter has no context to read one from.
  final SheetPalette pal;

  // The plan is a drawing, not a panel, and it used to be four fixed hexes:
  // a navy rectangle with white grid dots on a light page. Its ink is derived
  // from the page palette here, in one place, the same way the 3D viewport's
  // is, so a theme change cannot leave the drawing behind.
  Color get _ground => pal.card;
  Color get _grid => pal.hairline;
  Color get _ink => pal.ink;
  Color get _dim => pal.mutedDeep;
  Color get _accent => pal.brand;

  @override
  void paint(Canvas canvas, Size size) {
    final xs = model.xLines, ys = model.yLines;
    final sx = size.width / math.max(0.1, model.widthM);
    final sy = size.height / math.max(0.1, model.depthM);
    double px(double x) => x * sx;
    double py(double y) => y * sy;

    // The rectangle itself.
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawRect(rect, Paint()..color = _ground);
    canvas.drawRect(
      rect.deflate(0.5),
      Paint()
        ..color = _ink.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // The stair bay, filled under the grid so the lines stay readable.
    if (stairBay != null) {
      final (i, j) = stairBay!;
      if (i < model.xSpans.length && j < model.ySpans.length) {
        final r = Rect.fromLTRB(
          px(xs[i]),
          py(ys[j]),
          px(xs[i + 1]),
          py(ys[j + 1]),
        );
        canvas.drawRect(r, Paint()..color = _accent.withValues(alpha: 0.10));
        // Treads, so it reads as a stair and not as a tinted bay.
        final n = 8;
        for (var k = 1; k < n; k++) {
          final y = r.top + r.height * k / n;
          canvas.drawLine(
            Offset(r.left + 4, y),
            Offset(r.right - 4, y),
            Paint()
              ..color = _accent.withValues(alpha: 0.35)
              ..strokeWidth = 0.8,
          );
        }
        _text(canvas, 'STAIR', Offset(r.left + 5, r.top + 4), _accent, 9);
      }
    }

    // Grid lines.
    for (final x in xs) {
      canvas.drawLine(
        Offset(px(x), 0),
        Offset(px(x), size.height),
        Paint()
          ..color = _grid
          ..strokeWidth = 1,
      );
    }
    for (final y in ys) {
      canvas.drawLine(
        Offset(0, py(y)),
        Offset(size.width, py(y)),
        Paint()
          ..color = _grid
          ..strokeWidth = 1,
      );
    }

    // The columns the plan placed by hand: the same square, in the accent, so
    // a column he put down is on the plan he reads his building from. A plan
    // view that omits a column he placed is the same defect as a value that
    // never reached the model - one screen over.
    for (final c in model.drawnColumns ?? const <DrawnColumn>[]) {
      final centre = Offset(px(c.xM), py(c.yM));
      final square = Rect.fromCenter(center: centre, width: 9, height: 9);
      canvas.drawRect(square, Paint()..color = _accent);
      canvas.drawRect(
        square.inflate(2),
        Paint()
          ..color = _ground
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      _text(canvas, c.id, Offset(centre.dx + 7, centre.dy - 12), _accent, 8);
    }

    // Columns: on at every intersection unless he turned one off.
    for (var i = 0; i < xs.length; i++) {
      for (var j = 0; j < ys.length; j++) {
        final on = !off.contains('$i,$j');
        final centre = Offset(px(xs[i]), py(ys[j]));
        if (on) {
          canvas.drawRect(
            Rect.fromCenter(center: centre, width: 9, height: 9),
            Paint()..color = _ink,
          );
          canvas.drawRect(
            Rect.fromCenter(center: centre, width: 9, height: 9),
            Paint()
              ..color = _ground
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1,
          );
        } else {
          canvas.drawRect(
            Rect.fromCenter(center: centre, width: 9, height: 9),
            Paint()
              ..color = _dim
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1,
          );
        }
      }
    }

    // Dimensions along the edges.
    // Both dimensions inside the rectangle, clear of the edges and of the
    // corner columns.
    _text(
      canvas,
      '${model.widthM.toStringAsFixed(2)} m',
      Offset(size.width / 2 - 16, size.height - 15),
      _dim,
      9,
    );
    _text(
      canvas,
      '${model.depthM.toStringAsFixed(2)} m',
      Offset(size.width - 52, size.height - 15),
      _dim,
      9,
    );
  }

  void _text(Canvas canvas, String s, Offset at, Color colour, double size) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: colour,
          fontSize: size,
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _PlanPainter old) =>
      old.off != off || old.stairBay != stairBay || old.model != model;
}
