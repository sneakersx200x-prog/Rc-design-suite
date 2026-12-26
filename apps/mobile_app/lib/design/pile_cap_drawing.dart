// The cap in plan: the outline, the piles on their grid, the column stub and
// the two dimensions a sheet gives, with the piles picked out in blue.

import 'dart:math' as math;
import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../pile_cap_engine.dart';
import 'bar_layer.dart';
import 'tokens.dart';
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
        fail: context.palette.fail,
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
    required this.fail,
  });
  final PileCapInput i;
  final DrawingInk inkSet;
  final BarLayer bottomX, bottomY;
  final double? spacingX, spacingY;

  /// The fail colour of the sheet the drawing sits on: a layout that cannot be
  /// built is printed in it, not drawn quietly.
  final Color fail;

  @override
  void paint(Canvas canvas, Size size) {
    // Room above the cap for two call lines: a call that carries a failure
    // reason is long, and two of them on one line collide.
    const pad = 54.0;
    final s = math.min(
      (size.width - 2 * pad) / i.l,
      (size.height - 2 * pad - 18) / i.b,
    );
    final w = i.l * s, h = i.b * s;
    final r = Rect.fromLTWH((size.width - w) / 2, pad, w, h);

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wFace
      ..color = inkSet.face;
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = inkSet.hatch;
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = inkSet.dim;

    canvas.drawRect(r, Paint()..color = inkSet.hatch);
    canvas.drawRect(r, ink);

    // Pile grid: hairlines through the centres.
    final centres = <Offset>[];
    for (var k = 0; k < i.pileCount; k++) {
      final x = r.left + (i.pileX[k] / i.l) * w;
      final y = r.top + (i.pileY[k] / i.b) * h;
      centres.add(Offset(x, y));
    }
    for (final c in centres) {
      canvas.drawLine(Offset(c.dx, r.top), Offset(c.dx, r.bottom), soft);
      canvas.drawLine(Offset(r.left, c.dy), Offset(r.right, c.dy), soft);
    }

    // Column stub.
    final col = Rect.fromLTWH(
      r.left + (i.colX / i.l) * w - i.colB / 2 * s,
      r.top + (i.colY / i.b) * h - i.colH / 2 * s,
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
          ..strokeWidth = DrawingInk.wBar
          ..color = inkSet.mainBar,
      );
    }

    // The bottom mesh, at the spacing the design computed: one direction runs
    // the length of the cap and is spaced along its width, the other the other
    // way. Exactly as many bars as the call names are drawn, so the number in
    // the call-out and the number on the drawing cannot disagree.
    // Every bar is drawn. A bar left out to keep the picture tidy is a bar the
    // fixer does not place, and a cap plan is worked from, not looked at.
    final barInk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wBar
      ..color = inkSet.mainBar.withValues(alpha: 0.85);
    double first(double face, double coverMm, double diaMm) =>
        face + (coverMm + diaMm / 2) * s;
    final edge = first(r.left, i.coverMm, i.bottomBarMm);
    final top0 = first(r.top, i.coverMm, i.bottomBarMm);
    // The engine's X-direction steel is spread across the cap's width
    // (`spacingX = (widthMm - 2c) / (barsX - 1)`), so on the plan it is a row of
    // horizontal bars; the Y-direction steel is spread along the length and
    // draws as vertical bars. The two were the other way round, which put each
    // call on the wrong bars.
    final alongX = <double>[];
    final spX = spacingX;
    if (bottomX.known && spX != null && spX > 0) {
      final step = spX * s;
      for (var k = 0; k < bottomX.count!; k++) {
        final y = top0 + step * k;
        if (y > r.bottom - 2) break;
        alongX.add(y);
        canvas.drawLine(Offset(r.left + 2, y), Offset(r.right - 2, y), barInk);
      }
    }
    final alongY = <double>[];
    final spY = spacingY;
    if (bottomY.known && spY != null && spY > 0) {
      final step = spY * s;
      for (var k = 0; k < bottomY.count!; k++) {
        final x = edge + step * k;
        if (x > r.right - 2) break;
        alongY.add(x);
        canvas.drawLine(Offset(x, r.top + 2), Offset(x, r.bottom - 2), barInk);
      }
    }

    // b under, l at the left.
    final by = r.bottom + 16;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    canvas.drawLine(Offset(r.left, by - 4), Offset(r.left, by + 4), dim);
    canvas.drawLine(Offset(r.right, by - 4), Offset(r.right, by + 4), dim);
    // The box is the cap in the engine's own axes: the engine's pileX runs
    // along lengthMm (pile_cap_engine.dart:175-178) and its pileY along
    // widthMm, so the long side is drawn across and reads L, and the vertical
    // side reads B. The piles, the column stub and the two labels all take
    // their axis from that one reading - a label that agrees with the numbers
    // while the piles sit outside the box is not a fixed drawing.
    _label(canvas, 'L = ${_n(i.l)}', Offset(r.center.dx, by + 11));

    final lx = r.left - 14;
    canvas.drawLine(Offset(lx, r.top), Offset(lx, r.bottom), dim);
    canvas.drawLine(Offset(lx - 4, r.top), Offset(lx + 4, r.top), dim);
    canvas.drawLine(Offset(lx - 4, r.bottom), Offset(lx + 4, r.bottom), dim);
    _label(
      canvas,
      'B = ${_n(i.b)}',
      Offset(lx - 12, r.center.dy),
      rotate: -math.pi / 2,
    );

    // The steel, in code form, one call per direction. A direction the design
    // did not give reads a dash on a leader that points at nothing.
    // A call that names a spacing the bars cannot be built at is not a design.
    // The clear distance between two bars is what a fixer's hand needs, and it
    // is checked on the drawing rather than left for the site to find. The
    // limit is the larger of 25 mm and 1.5 x the largest aggregate.
    // The aggregate is the project's, and a caller that has not entered one
    // gets the call with no check on it: a null read here crashed the paint
    // rather than saying which number is missing.
    final aggMm = i.maxAggregateMm;
    final limit = aggMm == null ? null : math.max(25.0, 1.5 * aggMm);
    final clearX = (spX != null && bottomX.diaMm != null)
        ? spX - bottomX.diaMm!
        : null;
    final clearY = (spY != null && bottomY.diaMm != null)
        ? spY - bottomY.diaMm!
        : null;
    final failX = limit != null && clearX != null && clearX < limit;
    final failY = limit != null && clearY != null && clearY < limit;
    String withCheck(String call, double? clear, bool bad) =>
        bad ? '$call  FAIL: clear ${_n(clear!)} < ${_n(limit!)}' : call;
    final callX = withCheck(bottomX.callAt(spX), clearX, failX);
    final callY = withCheck(bottomY.callAt(spY), clearY, failY);
    _call(
      canvas,
      callX,
      Offset(r.left, r.top - 44),
      alongX.isEmpty ? null : Offset(r.left + 20, alongX.first),
      color: failX ? fail : null,
    );
    _call(
      canvas,
      callY,
      Offset(r.right, r.top - 22),
      alongY.isEmpty ? null : Offset(alongY.last, r.bottom - 10),
      alignRight: true,
      color: failY ? fail : null,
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
    Color? color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: DrawingInk.tCallout,
          letterSpacing: track(0.8),
          fontWeight: FontWeight.w600,
          color: color ?? inkSet.text,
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
          fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
          fontSize: DrawingInk.tCallout,
          letterSpacing: track(0.8),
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
