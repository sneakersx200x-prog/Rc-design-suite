// Draws one StairView: the geometry comes from stair_drawings.dart, this only
// puts it on a canvas at whatever size the card gives it.
//
// The geometry is in millimetres, so the scale is one number and the whole view
// shrinks or grows together: nothing here nudges a line to make it fit, because
// a drawing that lies about its proportions is worse than a small one.

import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';
import '../stair_drawings.dart';

class StairViewBox extends StatelessWidget {
  const StairViewBox({
    super.key,
    required this.view,
    this.height = 260,
    this.padding = 10,
  });

  final StairView view;
  final double height;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: p.ground.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.grid),
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: CustomPaint(
          painter: _StairViewPainter(
            view: view,
            ink: p.ink,
            soft: p.inkSoft,
            muted: p.muted,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _StairViewPainter extends CustomPainter {
  _StairViewPainter({
    required this.view,
    required this.ink,
    required this.soft,
    required this.muted,
  });

  final StairView view;
  final Color ink, soft, muted;

  @override
  void paint(Canvas canvas, Size size) {
    final wMm = math.max(view.widthMm, 1.0);
    final hMm = math.max(view.heightMm, 1.0);
    final scale = math.min(size.width / wMm, size.height / hMm);

    // Centre the drawing in the box, and flip y: the geometry has +y up, the
    // canvas has +y down.
    final dx = (size.width - wMm * scale) / 2;
    final dy = (size.height - hMm * scale) / 2;
    // The geometry is not obliged to start at the origin: the side view runs
    // back under the bottom landing, so its x goes negative. Both offsets come
    // from the geometry itself, or the drawing hangs off its own box.
    final minX = _minX();
    final minY = _minY();
    Offset at(SheetPoint p) =>
        Offset(dx + (p.x - minX) * scale, dy + (minY + hMm - p.y) * scale);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = ink.withValues(alpha: 0.85);
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = ink.withValues(alpha: 0.55);
    final strong = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = ink;
    final dimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = muted.withValues(alpha: 0.9);

    for (final s in view.segs) {
      final paint = s.strong ? strong : (s.dashed ? thin : line);
      if (s.dashed) {
        _dashed(canvas, at(s.a), at(s.b), paint);
      } else {
        canvas.drawLine(at(s.a), at(s.b), paint);
      }
    }

    // Bars cut across their axis: a circle at the bar's own diameter. It is the
    // only shape on the drawing a cover dimension can be measured to.
    for (final c in view.circles) {
      canvas.drawCircle(
        at(c.centre),
        math.max(0.8, c.diaMm / 2 * scale),
        c.layer == SheetLayer.rebar ? strong : line,
      );
    }

    for (final d in view.dims) {
      _dimension(canvas, d, at, dimPaint, scale);
    }

    for (final a in view.arrows) {
      _arrow(canvas, at(a.from), at(a.to), line);
      if (a.label.isNotEmpty) {
        _text(
          canvas,
          a.label,
          at(a.to) + const Offset(4, -4),
          heightMm: 45,
          scale: scale,
          color: soft,
          align: SheetAlign.left,
        );
      }
    }

    for (final t in view.texts) {
      _text(
        canvas,
        t.text,
        at(t.at),
        heightMm: t.heightMm,
        scale: scale,
        color: t.bold ? ink : soft,
        align: t.align,
        bold: t.bold,
      );
    }
  }

  double _minX() {
    var m = double.infinity;
    for (final s in view.segs) {
      m = math.min(m, math.min(s.a.x, s.b.x));
    }
    for (final t in view.texts) {
      m = math.min(m, t.at.x);
    }
    for (final d in view.dims) {
      m = math.min(m, math.min(d.a.x, d.b.x) - d.offset);
    }
    return m.isFinite ? m : 0;
  }

  double _minY() {
    var m = double.infinity;
    for (final s in view.segs) {
      m = math.min(m, math.min(s.a.y, s.b.y));
    }
    for (final t in view.texts) {
      m = math.min(m, t.at.y);
    }
    for (final d in view.dims) {
      m = math.min(m, math.min(d.a.y, d.b.y) - d.offset);
    }
    return m.isFinite ? m : 0;
  }

  void _dimension(
    Canvas canvas,
    SheetDim d,
    Offset Function(SheetPoint) at,
    Paint paint,
    double scale,
  ) {
    final a = at(d.a);
    final b = at(d.b);
    final dir = (b - a);
    final len = dir.distance;
    if (len < 1e-6) return;
    // The sign of the offset is which side of the measured line the dimension
    // sits on, and it is kept: a run measured under a flight stays under it.
    final n = Offset(-dir.dy / len, dir.dx / len) * d.offset;
    final a2 = a + n;
    final b2 = b + n;
    canvas.drawLine(a2, b2, paint);
    // Ticks at both ends, across the dimension line.
    final t = Offset(dir.dx / len, dir.dy / len) * 4;
    final nn = Offset(-dir.dy / len, dir.dx / len) * 4;
    canvas.drawLine(a2 - nn - t, a2 + nn + t, paint);
    canvas.drawLine(b2 - nn - t, b2 + nn + t, paint);
    // The label is placed so it reads on a phone: a dimension whose number is
    // 42 mm of sheet at a scale of 0.05 is two pixels, and a dimension with an
    // unreadable number is a line. The model keeps its paper sizes; this is the
    // screen drawing the same number larger.
    _text(
      canvas,
      d.text,
      Offset((a2.dx + b2.dx) / 2, (a2.dy + b2.dy) / 2),
      heightMm: math.max(42, 9 / scale),
      scale: scale,
      color: muted,
      align: SheetAlign.centre,
    );
  }

  void _arrow(Canvas canvas, Offset from, Offset to, Paint paint) {
    canvas.drawLine(from, to, paint);
    final dir = to - from;
    final len = dir.distance;
    if (len < 1e-6) return;
    final u = dir / len;
    final left = Offset(-u.dy, u.dx);
    const head = 7.0;
    final p1 = to - u * head + left * head * 0.5;
    final p2 = to - u * head - left * head * 0.5;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = paint.color);
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final total = (b - a).distance;
    if (total < 1e-6) return;
    final u = (b - a) / total;
    const dash = 6.0, gap = 4.0;
    var t = 0.0;
    while (t < total) {
      final end = math.min(t + dash, total);
      canvas.drawLine(a + u * t, a + u * end, paint);
      t = end + gap;
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    required double heightMm,
    required double scale,
    required Color color,
    SheetAlign align = SheetAlign.left,
    bool bold = false,
  }) {
    final size = math.max(6.0, heightMm * scale);
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: size,
          height: lineHeight(1.1),
          color: color,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
    )..layout(maxWidth: 240);
    final offset = switch (align) {
      SheetAlign.left => Offset(at.dx, at.dy - tp.height),
      SheetAlign.centre => Offset(at.dx - tp.width / 2, at.dy - tp.height),
      SheetAlign.right => Offset(at.dx - tp.width, at.dy - tp.height),
    };
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_StairViewPainter old) => old.view != view;
}
