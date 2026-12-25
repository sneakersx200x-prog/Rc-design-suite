import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// Ring chart. [progress] (0..1) animates the sweep from the top.
class DonutPainter extends CustomPainter {
  DonutPainter({
    required this.values,
    required this.colors,
    required this.track,
    this.progress = 1.0,
    this.thickness = 22,
    this.gapDeg = 2.6,
  });

  final List<double> values;
  final List<Color> colors;
  final Color track;
  final double progress;
  final double thickness;
  final double gapDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final double side = size.shortestSide;
    final Offset c = size.center(Offset.zero);
    final double r = side / 2 - thickness / 2;
    if (r <= 0) return;
    final Rect rect = Rect.fromCircle(center: c, radius: r);

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..color = track,
    );

    final double total = values.fold<double>(0.0, (double a, double b) => a + b);
    if (total <= 0 || values.isEmpty) return;

    final int n = values.length;
    final double gap = n > 1 ? gapDeg * math.pi / 180.0 : 0.0;
    final double usable = 2 * math.pi - gap * n;
    double start = -math.pi / 2;
    for (int i = 0; i < n; i++) {
      final double full = usable * values[i] / total;
      final double sweep = full * progress;
      if (sweep > 0.002) {
        canvas.drawArc(
          rect,
          start + gap / 2,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = thickness
            ..strokeCap = StrokeCap.butt
            ..isAntiAlias = true
            ..color = colors[i % colors.length],
        );
      }
      start += full + gap;
    }
  }

  @override
  bool shouldRepaint(DonutPainter old) {
    return old.progress != progress ||
        old.thickness != thickness ||
        old.track != track ||
        !listEquals(old.values, values) ||
        !listEquals(old.colors, colors);
  }
}
