// The cap in plan: the outline, the piles on their grid, the column stub and
// the two dimensions a sheet gives, with the piles picked out in blue.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../pile_cap_engine.dart';
import 'bar_layer.dart';
import 'drawing_ink.dart';

class PileCapPlanDrawing extends StatelessWidget {
  const PileCapPlanDrawing({
    super.key,
    required this.input,
    required this.bottomX,
    required this.bottomY,
    required this.spacingXMm,
    required this.spacingYMm,
  });

  final PileCapInput input;

  /// The bottom steel the design put in each direction, and the spacing it put
  /// it at. A direction the design has not given is a layer with no count or no
  /// diameter: the drawing then prints a dash for it and draws no bar, because
  /// a bar drawn at an invented spacing is a spacing the design never stated.
  final BarLayer bottomX, bottomY;
  final double? spacingXMm, spacingYMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PlanPainter(
        input,
        DrawingInk.of(context),
        bottomX: bottomX,
        bottomY: bottomY,
        spacingX: spacingXMm,
        spacingY: spacingYMm,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _PlanPainter extends CustomPainter {
  _PlanPainter(
    this.i,
    this.inkSet, {
    required this.bottomX,
    required this.bottomY,
    required this.spacingX,
    required this.spacingY,
  });
  final PileCapInput i;
  final DrawingInk inkSet;
  final BarLayer bottomX, bottomY;
  final double? spacingX, spacingY;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 34.0;
    final s = math.min(
      (size.width - 2 * pad) / i.b,
      (size.height - 2 * pad - 18) / i.l,
    );
    final w = i.b * s, h = i.l * s;
    final r = Rect.fromLTWH((size.width - w) / 2, pad, w, h);

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = inkSet.face;
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = inkSet.hatch;
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = inkSet.dim;

    canvas.drawRect(r, Paint()..color = inkSet.hatch);
    canvas.drawRect(r, ink);

    // Pile grid: hairlines through the centres.
    final centres = <Offset>[];
    for (var k = 0; k < i.pileCount; k++) {
      final x = r.left + (i.pileX[k] / i.b) * w;
      final y = r.top + (i.pileY[k] / i.l) * h;
      centres.add(Offset(x, y));
    }
    for (final c in centres) {
      canvas.drawLine(Offset(c.dx, r.top), Offset(c.dx, r.bottom), soft);
      canvas.drawLine(Offset(r.left, c.dy), Offset(r.right, c.dy), soft);
    }

    // Column stub.
    final col = Rect.fromLTWH(
      r.left + (i.colX / i.b) * w - i.colB / 2 * s,
      r.top + (i.colY / i.l) * h - i.colH / 2 * s,
      i.colB * s,
      i.colH * s,
    );
    canvas.drawRect(col, Paint()..color = inkSet.hatch);
    canvas.drawRect(col, ink);

    // Piles.
    final rad = math.max(4.0, i.pileDia / 2 * s);
    for (final c in centres) {
      canvas.drawCircle(
        c,
        rad,
        Paint()..color = inkSet.mainBar.withValues(alpha: 0.18),
      );
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = inkSet.mainBar,
      );
    }

    // The bottom mesh, at the spacing the design computed: one direction runs
    // the length of the cap and is spaced along its width, the other the other
    // way. Exactly as many bars as the call names are drawn, so the number in
    // the call-out and the number on the drawing cannot disagree.
    final barInk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = inkSet.mainBar.withValues(alpha: 0.55);
    double first(double face, double coverMm, double diaMm) =>
        face + (coverMm + diaMm / 2) * s;
    final edge = first(r.left, i.coverMm, i.bottomBarMm);
    final top0 = first(r.top, i.coverMm, i.bottomBarMm);
    final alongX = <double>[];
    final spX = spacingX;
    // Below three pixels apart the bars are a hatch, not bars: the direction is
    // then left undrawn and its call still prints the design's number, so the
    // drawing never draws a mesh it cannot resolve.
    if (bottomX.known && spX != null && spX * s >= 3) {
      final step = spX * s;
      for (var k = 0; k < bottomX.count!; k++) {
        final x = edge + step * k;
        if (x > r.right - 2) break;
        alongX.add(x);
        canvas.drawLine(Offset(x, r.top + 2), Offset(x, r.bottom - 2), barInk);
      }
    }
    final alongY = <double>[];
    final spY = spacingY;
    if (bottomY.known && spY != null && spY * s >= 3) {
      final step = spY * s;
      for (var k = 0; k < bottomY.count!; k++) {
        final y = top0 + step * k;
        if (y > r.bottom - 2) break;
        alongY.add(y);
        canvas.drawLine(Offset(r.left + 2, y), Offset(r.right - 2, y), barInk);
      }
    }

    // b under, l at the left.
    final by = r.bottom + 16;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    canvas.drawLine(Offset(r.left, by - 4), Offset(r.left, by + 4), dim);
    canvas.drawLine(Offset(r.right, by - 4), Offset(r.right, by + 4), dim);
    // The engine's own getters name the sides the other way round from a sheet:
    // `b` is lengthMm and `l` is widthMm. The drawing prints what the numbers
    // are, not what the fields are called, so the long side reads L and the
    // short side B - the same letters the other drawings use.
    _label(canvas, 'L = ${_n(i.b)}', Offset(r.center.dx, by + 11));

    final lx = r.left - 14;
    canvas.drawLine(Offset(lx, r.top), Offset(lx, r.bottom), dim);
    canvas.drawLine(Offset(lx - 4, r.top), Offset(lx + 4, r.top), dim);
    canvas.drawLine(Offset(lx - 4, r.bottom), Offset(lx + 4, r.bottom), dim);
    _label(
      canvas,
      'B = ${_n(i.l)}',
      Offset(lx - 12, r.center.dy),
      rotate: -math.pi / 2,
    );

    // The steel, in code form, one call per direction. A direction the design
    // did not give reads a dash on a leader that points at nothing.
    final callX = bottomX.callAt(spX);
    final callY = bottomY.callAt(spY);
    _call(
      canvas,
      callX,
      Offset(r.left, r.top - 26),
      alongX.isEmpty ? null : Offset(alongX.first, r.top + 6),
    );
    _call(
      canvas,
      callY,
      Offset(r.right, r.top - 26),
      alongY.isEmpty ? null : Offset(r.right - 10, alongY.last),
      alignRight: true,
    );

    // The cover, from the face to the first bar, at the bottom left where the
    // b dimension leaves room for it.
    _label(canvas, 'c = ${_n(i.coverMm)}', Offset(r.left + 26, by + 26));
  }

  /// A call-out with a leader to the bar it names. No bar to point at means no
  /// leader: the dash stands on its own rather than pointing into the concrete.
  void _call(
    Canvas canvas,
    String text,
    Offset at,
    Offset? target, {
    bool alignRight = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: DrawingInk.tCallout,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: inkSet.text,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final origin = alignRight ? Offset(at.dx - tp.width, at.dy) : at;
    tp.paint(canvas, origin);
    if (target == null) return;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = inkSet.dim;
    canvas.drawLine(
      Offset(origin.dx + tp.width + 4, origin.dy + tp.height / 2),
      target,
      p,
    );
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _label(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['NotoSansArabic'],
          fontSize: DrawingInk.tCallout,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: inkSet.text,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PlanPainter old) =>
      old.i != i ||
      old.bottomX.count != bottomX.count ||
      old.bottomX.diaMm != bottomX.diaMm ||
      old.bottomY.count != bottomY.count ||
      old.bottomY.diaMm != bottomY.diaMm ||
      old.spacingX != spacingX ||
      old.spacingY != spacingY;
}
