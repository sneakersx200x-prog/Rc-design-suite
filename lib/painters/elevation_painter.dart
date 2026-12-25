import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'draw_utils.dart';

/// Building elevation: footings, tie beam, columns, slabs, beams, parapet,
/// storey labels, level markers (right) and total height dimension (left).
class ElevationPainter extends CustomPainter {
  ElevationPainter({
    required this.t,
    required this.label,
    required this.levels,
    required this.xs,
    required this.storeyLabels,
  });

  final AppTokens t;
  final TextStyle label;
  final List<double> levels; // 0, 3.5, 6.5 ...
  final List<double> xs; // column lines, m
  final List<String> storeyLabels;

  static const double _ml = 46;
  static const double _mr = 76;
  static const double _mt = 14;
  static const double _mb = 12;

  static const double _slabT = 0.14; // m
  static const double _beamD = 0.70; // m
  static const double _colW = 0.50; // m
  static const double _parapet = 1.0; // m
  static const double _footW = 2.4; // m
  static const double _footT = 0.6; // m
  static const double _footTop = 0.9; // m below ground
  static const double _footBottom = _footTop + _footT;

  String _lvl(double v) => v == 0 ? '±0.00' : '+${v.toStringAsFixed(2)}';

  @override
  void paint(Canvas canvas, Size size) {
    final double w = xs.last;
    final double top = levels.last;
    final double totalH = top + _parapet + _footBottom + 0.2;
    final double availW = size.width - _ml - _mr;
    final double availH = size.height - _mt - _mb;
    if (availW <= 20 || availH <= 20) return;

    final double s = math.min(availW / w, availH / totalH);
    final double drawW = w * s;
    final double x0 = _ml + (availW - drawW) / 2;
    final double yTop = _mt + (availH - totalH * s) / 2;
    final double yGround = yTop + (top + _parapet) * s;

    double yOf(double level) => yGround - level * s;
    double xOf(double x) => x0 + x * s;

    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = t.text.op(0.75);
    final Paint lightFill = Paint()..color = t.text.op(0.10);
    final Paint soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = t.text.op(0.38);

    // ground line + soil hatch
    final Paint ground = Paint()
      ..strokeWidth = 1.6
      ..color = t.text;
    final double gx1 = x0 - 20;
    final double gx2 = x0 + drawW + 20;
    canvas.drawLine(Offset(gx1, yGround), Offset(gx2, yGround), ground);
    final Paint hatch = Paint()
      ..strokeWidth = 0.8
      ..color = t.text.op(0.30);
    for (double k = gx1 + 6; k < gx2; k += 7) {
      canvas.drawLine(Offset(k, yGround + 1), Offset(k - 5, yGround + 6), hatch);
    }

    // tie beam between footings
    final Rect tie = Rect.fromLTRB(xOf(0), yOf(-0.5), xOf(w), yOf(-_footTop));
    canvas.drawRect(tie, Paint()..color = t.text.op(0.06));
    canvas.drawRect(tie, soft);

    // footings + column stubs
    for (final double x in xs) {
      final Rect stub = Rect.fromLTRB(xOf(x) - _colW / 2 * s, yGround, xOf(x) + _colW / 2 * s, yOf(-_footTop));
      final Rect foot = Rect.fromLTRB(xOf(x) - _footW / 2 * s, yOf(-_footTop), xOf(x) + _footW / 2 * s, yOf(-_footBottom));
      canvas.drawRect(stub, lightFill);
      canvas.drawRect(foot, lightFill);
      canvas.drawRect(stub, line);
      canvas.drawRect(foot, line);
    }

    // beams under each floor slab (between columns)
    for (int i = 1; i < levels.length; i++) {
      final Rect beam = Rect.fromLTRB(x0, yOf(levels[i]), x0 + drawW, yOf(levels[i]) + _beamD * s);
      canvas.drawRect(beam, lightFill);
      canvas.drawRect(beam, soft);
    }

    // columns
    for (final double x in xs) {
      final Rect col = Rect.fromLTRB(xOf(x) - _colW / 2 * s, yOf(top), xOf(x) + _colW / 2 * s, yGround);
      canvas.drawRect(col, Paint()..color = t.surface);
      canvas.drawRect(col, Paint()..color = t.text.op(0.20));
      canvas.drawRect(col, line);
    }

    // slabs (solid) with small overhang
    final double slabH = math.max(_slabT * s, 2.2);
    for (int i = 1; i < levels.length; i++) {
      final double y = yOf(levels[i]);
      canvas.drawRect(
        Rect.fromLTRB(x0 - 0.3 * s, y - slabH, x0 + drawW + 0.3 * s, y),
        Paint()..color = t.text,
      );
    }

    // parapet
    final double pw = math.max(0.25 * s, 3.0);
    final double yRoof = yOf(top) - slabH;
    final Paint pf = Paint()..color = t.text.op(0.55);
    canvas.drawRect(Rect.fromLTRB(x0 - 0.3 * s, yRoof - _parapet * s, x0 - 0.3 * s + pw, yRoof), pf);
    canvas.drawRect(Rect.fromLTRB(x0 + drawW + 0.3 * s - pw, yRoof - _parapet * s, x0 + drawW + 0.3 * s, yRoof), pf);

    // storey labels in the middle bay
    final TextStyle st = label.copyWith(fontSize: 10.5, color: t.muted, fontWeight: FontWeight.w600);
    for (int i = 0; i < levels.length - 1 && i < storeyLabels.length; i++) {
      final double mid = (yOf(levels[i]) + yOf(levels[i + 1])) / 2 + 3;
      final String h = (levels[i + 1] - levels[i]).toStringAsFixed(2);
      drawText(canvas, '${storeyLabels[i]} · $h', Offset(x0 + drawW / 2, mid), st);
    }

    // level markers (right)
    final double mx = x0 + drawW + 0.3 * s + 24;
    final Paint lv = Paint()
      ..color = t.blue
      ..strokeWidth = 0.9;
    final TextStyle lt = label.copyWith(fontSize: 10.5, color: t.blue, fontWeight: FontWeight.w600);
    for (final double level in levels) {
      final double y = yOf(level);
      drawDashedLine(canvas, Offset(x0 + drawW + 0.3 * s + 3, y), Offset(mx + 14, y), lv, dash: 3, gap: 3);
      final Path tri = Path()
        ..moveTo(mx - 5, y - 7)
        ..lineTo(mx + 5, y - 7)
        ..lineTo(mx, y)
        ..close();
      canvas.drawPath(tri, Paint()..color = t.blue);
      drawText(canvas, _lvl(level), Offset(mx + 10, y - 7), lt, align: Alignment.centerLeft);
    }

    // total height dimension (left)
    final double dx = x0 - 26;
    canvas.drawLine(Offset(x0 - 6, yGround), Offset(dx - 4, yGround), lv);
    canvas.drawLine(Offset(x0 - 6, yOf(top)), Offset(dx - 4, yOf(top)), lv);
    canvas.drawLine(Offset(dx, yOf(top) - 4), Offset(dx, yGround + 4), lv);
    drawSlash(canvas, Offset(dx, yGround), lv);
    drawSlash(canvas, Offset(dx, yOf(top)), lv);
    drawTextRotated(canvas, top.toStringAsFixed(2), Offset(dx - 8, (yGround + yOf(top)) / 2), lt);
  }

  @override
  bool shouldRepaint(ElevationPainter old) {
    return old.t != t ||
        old.label != label ||
        !listEquals(old.levels, levels) ||
        !listEquals(old.xs, xs) ||
        !listEquals(old.storeyLabels, storeyLabels);
  }
}
