import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Thin horizontal composition bar. Segments use one hue with a fading
/// opacity ramp (or explicit [colors]).
class StackedBarPainter extends CustomPainter {
  StackedBarPainter({
    required this.values,
    required this.color,
    required this.track,
    this.colors,
    this.gap = 2.0,
  });

  final List<double> values;
  final Color color;
  final Color track;
  final List<Color>? colors;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final double r = size.height / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r)),
      Paint()..color = track,
    );

    final double total = values.fold<double>(0.0, (double a, double b) => a + b);
    if (total <= 0 || values.isEmpty) return;

    final int n = values.length;
    final double usable = size.width - gap * (n - 1);
    double x = 0;
    for (int i = 0; i < n; i++) {
      final double w = usable * values[i] / total;
      final double o = n <= 1 ? 1.0 : 1.0 - 0.7 * i / (n - 1);
      final Color c = colors != null ? colors![i % colors!.length] : color.op(o);
      final Radius left = i == 0 ? Radius.circular(r) : const Radius.circular(1.5);
      final Radius right = i == n - 1 ? Radius.circular(r) : const Radius.circular(1.5);
      final RRect seg = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, 0, w, size.height),
        topLeft: left,
        bottomLeft: left,
        topRight: right,
        bottomRight: right,
      );
      canvas.drawRRect(seg, Paint()..color = c);
      x += w + gap;
    }
  }

  @override
  bool shouldRepaint(StackedBarPainter old) {
    return old.color != color ||
        old.track != track ||
        old.gap != gap ||
        !listEquals(old.values, values) ||
        !listEquals(old.colors, colors);
  }
}
