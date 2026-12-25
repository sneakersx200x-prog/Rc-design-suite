import 'package:flutter/material.dart';

import 'draw_utils.dart';

/// Value marker on a scale with a highlighted "usual range" zone.
class RangeBarPainter extends CustomPainter {
  RangeBarPainter({
    required this.value,
    required this.scaleMin,
    required this.scaleMax,
    required this.typicalMin,
    required this.typicalMax,
    required this.track,
    required this.zone,
    required this.marker,
    required this.ring,
    required this.tickLabel,
    required this.minLabel,
    required this.maxLabel,
  });

  final double value;
  final double scaleMin;
  final double scaleMax;
  final double typicalMin;
  final double typicalMax;
  final Color track;
  final Color zone;
  final Color marker;
  final Color ring;
  final TextStyle tickLabel;
  final String minLabel;
  final String maxLabel;

  double _pos(double v, double width) {
    final double f = (v - scaleMin) / (scaleMax - scaleMin);
    final double c = f < 0.0 ? 0.0 : (f > 1.0 ? 1.0 : f);
    return c * width;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const double h = 8;
    const double cy = 9;
    final RRect trackR = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, cy - h / 2, size.width, h),
      const Radius.circular(4),
    );
    canvas.drawRRect(trackR, Paint()..color = track);

    final double x1 = _pos(typicalMin, size.width);
    final double x2 = _pos(typicalMax, size.width);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(x1, cy - h / 2, x2, cy + h / 2),
        const Radius.circular(4),
      ),
      Paint()..color = zone,
    );

    // range end ticks + labels
    final Paint tick = Paint()
      ..color = tickLabel.color ?? Colors.grey
      ..strokeWidth = 1;
    canvas.drawLine(Offset(x1, cy + h / 2 + 2), Offset(x1, cy + h / 2 + 5), tick);
    canvas.drawLine(Offset(x2, cy + h / 2 + 2), Offset(x2, cy + h / 2 + 5), tick);
    drawText(canvas, minLabel, Offset(x1, cy + h / 2 + 12), tickLabel);
    drawText(canvas, maxLabel, Offset(x2, cy + h / 2 + 12), tickLabel);

    // marker
    final double mx = _pos(value, size.width);
    canvas.drawCircle(Offset(mx, cy), 8.5, Paint()..color = ring);
    canvas.drawCircle(Offset(mx, cy), 5.5, Paint()..color = marker);
  }

  @override
  bool shouldRepaint(RangeBarPainter old) {
    return old.value != value ||
        old.scaleMin != scaleMin ||
        old.scaleMax != scaleMax ||
        old.typicalMin != typicalMin ||
        old.typicalMax != typicalMax ||
        old.track != track ||
        old.zone != zone ||
        old.marker != marker ||
        old.ring != ring ||
        old.tickLabel != tickLabel ||
        old.minLabel != minLabel ||
        old.maxLabel != maxLabel;
  }
}
