import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals, setEquals;
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/tokens.dart';
import 'draw_utils.dart';

/// Structural floor plan: slab panels, beams, columns, grid axes with bubbles
/// and architectural dimension strings. Grid positions are in metres.
class PlanPainter extends CustomPainter {
  PlanPainter({
    required this.t,
    required this.layers,
    required this.label,
    required this.xs,
    required this.ys,
  });

  final AppTokens t;
  final Set<PlanLayer> layers;
  final TextStyle label;
  final List<double> xs;
  final List<double> ys;

  static const double _ml = 34;
  static const double _mt = 34;
  static const double _mr = 54;
  static const double _mb = 46;

  String _fmt(double v) => v.toStringAsFixed(2);

  @override
  void paint(Canvas canvas, Size size) {
    final double w = xs.last;
    final double d = ys.last;
    final double availW = size.width - _ml - _mr;
    final double availH = size.height - _mt - _mb;
    if (availW <= 20 || availH <= 20) return;

    final double s = math.min(availW / w, availH / d);
    final double ox = _ml + (availW - w * s) / 2;
    final double oy = _mt + (availH - d * s) / 2;
    Offset p(double x, double y) => Offset(ox + x * s, oy + y * s);

    final double bw = math.max(0.25 * s, 4.0); // beam width in px

    // 1. CAD dot grid
    final List<Offset> dots = <Offset>[];
    for (double x = 8; x < size.width; x += 14) {
      for (double y = 8; y < size.height; y += 14) {
        dots.add(Offset(x, y));
      }
    }
    canvas.drawPoints(
      ui.PointMode.points,
      dots,
      Paint()
        ..color = t.text.op(t.isDark ? 0.10 : 0.13)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );

    // 2. slab panels (tint + hatch + id)
    if (layers.contains(PlanLayer.slabs)) {
      final Paint fill = Paint()..color = t.text.op(0.04);
      final Paint hatch = Paint()
        ..color = t.text.op(0.08)
        ..strokeWidth = 0.8;
      int n = 1;
      for (int j = 0; j < ys.length - 1; j++) {
        for (int i = 0; i < xs.length - 1; i++) {
          final Rect r = Rect.fromPoints(p(xs[i], ys[j]), p(xs[i + 1], ys[j + 1])).deflate(bw / 2);
          canvas.drawRect(r, fill);
          canvas.save();
          canvas.clipRect(r);
          for (double k = -r.height; k < r.width; k += 9) {
            canvas.drawLine(Offset(r.left + k, r.bottom), Offset(r.left + k + r.height, r.top), hatch);
          }
          canvas.restore();
          drawText(
            canvas,
            'S$n',
            r.center,
            label.copyWith(fontSize: 11, color: t.faint, fontWeight: FontWeight.w600),
          );
          n++;
        }
      }
    }

    // 3. beams along every grid line
    if (layers.contains(PlanLayer.beams)) {
      final Paint bf = Paint()..color = t.text.op(t.isDark ? 0.17 : 0.13);
      final Paint bs = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = t.text.op(0.55);
      for (final double x in xs) {
        final Rect r = Rect.fromLTRB(p(x, 0).dx - bw / 2, p(0, 0).dy - bw / 2, p(x, 0).dx + bw / 2, p(0, d).dy + bw / 2);
        canvas.drawRect(r, bf);
        canvas.drawRect(r, bs);
      }
      for (final double y in ys) {
        final Rect r = Rect.fromLTRB(p(0, 0).dx - bw / 2, p(0, y).dy - bw / 2, p(w, 0).dx + bw / 2, p(0, y).dy + bw / 2);
        canvas.drawRect(r, bf);
        canvas.drawRect(r, bs);
      }
    }

    // 4. grid axes (dash-dot) with bubbles
    if (layers.contains(PlanLayer.grid)) {
      final Paint ax = Paint()
        ..color = t.faint.op(0.9)
        ..strokeWidth = 0.8;
      for (int i = 0; i < xs.length; i++) {
        final double x = p(xs[i], 0).dx;
        drawDashDot(canvas, Offset(x, oy - 14), Offset(x, oy + d * s + 10), ax);
        _bubble(canvas, Offset(x, oy - 24), String.fromCharCode(65 + i));
      }
      for (int j = 0; j < ys.length; j++) {
        final double y = p(0, ys[j]).dy;
        drawDashDot(canvas, Offset(ox - 14, y), Offset(ox + w * s + 10, y), ax);
        _bubble(canvas, Offset(ox - 24, y), '${j + 1}');
      }
    }

    // 5. columns
    if (layers.contains(PlanLayer.columns)) {
      final double cs = math.max(0.5 * s, bw + 5);
      final Paint cf = Paint()..color = t.text;
      for (final double y in ys) {
        for (final double x in xs) {
          canvas.drawRect(Rect.fromCenter(center: p(x, y), width: cs, height: cs), cf);
        }
      }
    }

    // 6. dimension strings
    if (layers.contains(PlanLayer.dims)) {
      final Paint dp = Paint()
        ..color = t.blue
        ..strokeWidth = 0.9;
      final TextStyle dt = label.copyWith(fontSize: 10.5, color: t.blue, fontWeight: FontWeight.w600);

      final double yb1 = oy + d * s + 18;
      final double yb2 = yb1 + 15;
      for (int i = 0; i < xs.length - 1; i++) {
        _dimH(canvas, p(xs[i], 0).dx, p(xs[i + 1], 0).dx, yb1, oy + d * s + 5, _fmt(xs[i + 1] - xs[i]), dp, dt);
      }
      _dimH(canvas, ox, ox + w * s, yb2, oy + d * s + 5, _fmt(w), dp, dt);

      final double xr1 = ox + w * s + 18;
      final double xr2 = xr1 + 15;
      for (int j = 0; j < ys.length - 1; j++) {
        _dimV(canvas, p(0, ys[j]).dy, p(0, ys[j + 1]).dy, xr1, ox + w * s + 5, _fmt(ys[j + 1] - ys[j]), dp, dt);
      }
      _dimV(canvas, oy, oy + d * s, xr2, ox + w * s + 5, _fmt(d), dp, dt);
    }
  }

  void _bubble(Canvas canvas, Offset c, String text) {
    canvas.drawCircle(c, 9, Paint()..color = t.surface);
    canvas.drawCircle(
      c,
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = t.muted,
    );
    drawText(canvas, text, c, label.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700, color: t.text));
  }

  void _dimH(Canvas canvas, double x1, double x2, double y, double extFrom, String text, Paint p, TextStyle style) {
    canvas.drawLine(Offset(x1, extFrom), Offset(x1, y + 4), p);
    canvas.drawLine(Offset(x2, extFrom), Offset(x2, y + 4), p);
    canvas.drawLine(Offset(x1 - 4, y), Offset(x2 + 4, y), p);
    drawSlash(canvas, Offset(x1, y), p);
    drawSlash(canvas, Offset(x2, y), p);
    drawText(canvas, text, Offset((x1 + x2) / 2, y - 7), style);
  }

  void _dimV(Canvas canvas, double y1, double y2, double x, double extFrom, String text, Paint p, TextStyle style) {
    canvas.drawLine(Offset(extFrom, y1), Offset(x + 4, y1), p);
    canvas.drawLine(Offset(extFrom, y2), Offset(x + 4, y2), p);
    canvas.drawLine(Offset(x, y1 - 4), Offset(x, y2 + 4), p);
    drawSlash(canvas, Offset(x, y1), p);
    drawSlash(canvas, Offset(x, y2), p);
    drawTextRotated(canvas, text, Offset(x - 7, (y1 + y2) / 2), style);
  }

  @override
  bool shouldRepaint(PlanPainter old) {
    return old.t != t ||
        old.label != label ||
        !setEquals(old.layers, layers) ||
        !listEquals(old.xs, xs) ||
        !listEquals(old.ys, ys);
  }
}
