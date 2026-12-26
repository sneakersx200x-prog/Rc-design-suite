// The cap in section: the block in elevation, the piles it sits on, the column
// it carries, the bottom steel on its cover, and the thickness dimensioned.
//
// A plan alone is not a cap you can build: the plan says where the piles are and
// how the steel runs, and it says nothing about how deep the block is, where the
// bottom bars sit in that depth, or how far the piles enter it. This is the other
// half of the drawing the app shows for the same design, and every number on it
// comes from the engine that designed the cap.

import 'dart:math' as math;

import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../pile_cap_engine.dart';
import 'bar_layer.dart';
import '../levels.dart';
import 'drawing_ink.dart';

class PileCapSectionDrawing extends StatelessWidget {
  const PileCapSectionDrawing({
    super.key,
    required this.input,
    required this.bottomBar,
    required this.spacingMm,
    this.levels,
  });

  final PileCapInput input;

  /// The steel this cut passes through, and the spacing the design put it at.
  /// A layer the design did not give is a layer with no count or no diameter:
  /// the section then draws no bar and its call reads a dash.
  final BarLayer bottomBar;
  final double? spacingMm;

  /// The project's levels. The cap is founded at the same depth as the
  /// footings, so its underside is the survey's bottom of footing and its top
  /// is that plus the thickness drawn here.
  final Levels? levels;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SectionPainter(
        i: input,
        ink: DrawingInk.of(context),
        bottomBar: bottomBar,
        spacing: spacingMm,
        fail: context.palette.fail,
        levels: levels,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _SectionPainter extends CustomPainter {
  _SectionPainter({
    required this.i,
    required this.ink,
    required this.bottomBar,
    required this.spacing,
    required this.fail,
    this.levels,
  });

  final PileCapInput i;
  final DrawingInk ink;
  final BarLayer bottomBar;
  final double? spacing;
  final Color fail;
  final Levels? levels;

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  void paint(Canvas canvas, Size size) {
    final bottomLevelM = levels?.bottomOfFootingM;
    final topLevelM = bottomLevelM == null
        ? null
        : bottomLevelM + i.thicknessMm / 1000.0;
    final hasLevels = bottomLevelM != null;
    // The level marks sit outside the cover dimension: the two shared a line
    // once, and a level printed through the «c» text is a number nobody reads.
    final left = hasLevels ? 128.0 : 26.0;
    final top = levels == null ? 46.0 : 58.0;
    const right = 58.0, bottom = 44.0;
    // The cut runs along the cap's length, which is where the engine puts its
    // pileX (pile_cap_engine.dart:175-178: pileX spans lengthMm, pileY spans
    // widthMm). Taking `i.b` here drew the width as the length and put the
    // piles at length-axis positions across a width-sized box, outside it.
    final l = i.l;
    final t = i.thicknessMm;
    final pileDia = i.pileDiameterMm;
    final stubH = math.min(i.columnYMm, t * 0.6);
    final totalH = t + pileDia / 2 + stubH;
    if (l <= 0 || t <= 0 || totalH <= 0) return;
    final s = math.min(
      (size.width - left - right) / l,
      (size.height - top - bottom) / totalH,
    );
    if (!s.isFinite || s <= 0) return;

    final w = l * s, th = t * s;
    final ox = left + (size.width - left - right - w) / 2;
    final padTop = top + stubH * s;
    final pad = Rect.fromLTWH(ox, padTop, w, th);

    final face = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wFace
      ..color = ink.face;
    final hatch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wHatch
      ..color = ink.hatch;
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = ink.dim;
    // The datum and the cap's two levels, before anything is drawn over them.
    // Top right: the top left is the bar call-out's, and a datum line printed
    // over it is a line nobody can read.
    if (levels != null) {
      paintDatumLine(canvas, ink, levels, alignRightTo: size.width - 4);
    }
    paintLevelMark(
      canvas,
      ink,
      x: pad.left - 26,
      y: pad.top,
      levelM: topLevelM,
      gap: 30,
    );
    paintLevelMark(
      canvas,
      ink,
      x: pad.left - 26,
      y: pad.bottom,
      levelM: bottomLevelM,
      gap: 30,
    );

    final barInk = Paint()..color = ink.mainBar;
    final coverInk = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wCover
      ..color = ink.cover;

    // Concrete, cut: hatched and outlined heavier than anything else.
    canvas.drawRect(pad, Paint()..color = ink.hatch.withValues(alpha: 0.10));
    canvas.save();
    canvas.clipRect(pad);
    for (
      var x = pad.left - pad.height;
      x < pad.right + pad.height;
      x += DrawingInk.hatchPitch
    ) {
      canvas.drawLine(
        Offset(x, pad.bottom),
        Offset(x + pad.height, pad.top),
        hatch,
      );
    }
    canvas.restore();
    canvas.drawRect(pad, face);

    // The piles under the cap, at the positions the engine placed them, each cut
    // at its own diameter. Only the row this cut passes through is drawn, and
    // that is the row the engine's own pileY says is nearest the centre line.
    final xs = i.pileX;
    final ys = i.pileY;
    if (xs.isNotEmpty && ys.isNotEmpty) {
      final midY = ys.reduce((a, b) => a + b) / ys.length;
      final rowY = ys.reduce(
        (a, b) => (a - midY).abs() < (b - midY).abs() ? a : b,
      );
      final rad = math.max(4.0, pileDia / 2 * s);
      for (var k = 0; k < xs.length; k++) {
        if ((ys[k] - rowY).abs() > 1) continue;
        final cx = pad.left + xs[k] * s;
        canvas.drawCircle(
          Offset(cx, pad.bottom + pileDia / 2 * s),
          rad,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = DrawingInk.wFace
            ..color = ink.face,
        );
      }
    }

    // The column above, at the width and position the engine designed for.
    final stubW = math.min(i.columnXMm, l) * s;
    final stub = Rect.fromLTWH(
      pad.left + i.columnCentreXMm * s - stubW / 2,
      pad.top - stubH * s,
      stubW,
      stubH * s,
    );
    canvas.drawRect(stub, Paint()..color = ink.hatch.withValues(alpha: 0.10));
    canvas.drawRect(stub, face);

    // The cover face along the bottom, and the steel that sits on it.
    final c = i.coverMm;
    final coverY = pad.bottom - c * s;
    canvas.drawLine(
      Offset(pad.left, coverY),
      Offset(pad.right, coverY),
      coverInk,
    );
    final barY = pad.bottom - (c + i.bottomBarMm / 2) * s;
    final rad = math.max(2.4, i.bottomBarMm / 2 * s);
    final sp = spacing;
    final drawn = <double>[];
    if (bottomBar.known && sp != null && sp > 0) {
      final step = sp * s;
      for (var k = 0; k < bottomBar.count!; k++) {
        final x = pad.left + (c + i.bottomBarMm / 2) * s + step * k;
        if (x > pad.right - 2) break;
        drawn.add(x);
        canvas.drawCircle(Offset(x, barY), rad, barInk);
      }
    }

    // t at the right, L under, the cover at the left.
    final tx = pad.right + 12;
    canvas.drawLine(Offset(tx, pad.top), Offset(tx, pad.bottom), dim);
    for (final y in [pad.top, pad.bottom]) {
      canvas.drawLine(Offset(tx - 4, y), Offset(tx + 4, y), dim);
    }
    _text(
      canvas,
      't = ${_n(t)}',
      Offset(tx + 16, pad.center.dy),
      rotate: -math.pi / 2,
    );

    final by = pad.bottom + pileDia * s + 12;
    canvas.drawLine(Offset(pad.left, by), Offset(pad.right, by), dim);
    for (final x in [pad.left, pad.right]) {
      canvas.drawLine(Offset(x - 4, by + 4), Offset(x + 4, by - 4), dim);
      canvas.drawLine(Offset(x, pad.bottom + 2), Offset(x, by + 4), dim);
    }
    _text(canvas, 'L = ${_n(l)}', Offset(pad.center.dx, by + 12));

    final cx = pad.left - 10;
    canvas.drawLine(Offset(cx, coverY), Offset(cx, pad.bottom), dim);
    for (final y in [coverY, pad.bottom]) {
      canvas.drawLine(Offset(cx - 4, y), Offset(cx + 4, y), dim);
    }
    _text(
      canvas,
      'c = ${_n(c)}',
      Offset(cx - 10, coverY + 2),
      rotate: -math.pi / 2,
    );

    // The pile, named with its diameter: the number the pile driver works to.
    if (xs.isNotEmpty && ys.isNotEmpty) {
      _text(
        canvas,
        'pile \u00d8${_n(pileDia)}',
        Offset(pad.left + xs.first * s, pad.bottom + pileDia * s + 4),
        small: true,
      );
    }

    // The call, with the same clear-distance check the plan carries: a spacing
    // the bars cannot be built at is printed in the fail colour with the reason.
    // The aggregate is the project's: without one the call carries no check
    // rather than crashing the paint on a null.
    final aggMm = i.maxAggregateMm;
    final limit = aggMm == null ? null : math.max(25.0, 1.5 * aggMm);
    final clear = (sp != null && bottomBar.diaMm != null)
        ? sp - bottomBar.diaMm!
        : null;
    final bad = limit != null && clear != null && clear < limit;
    final call = bottomBar.callAt(sp);
    _text(
      canvas,
      bad ? '$call  FAIL: clear ${_n(clear)} < ${_n(limit)}' : call,
      const Offset(4, 12),
      alignLeft: true,
      color: bad ? fail : null,
    );
    if (drawn.isNotEmpty) {
      canvas.drawLine(
        Offset(pad.left + 34, 24),
        Offset(drawn.first, barY - rad - 2),
        dim,
      );
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    bool small = false,
    bool alignLeft = false,
    Color? color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: small ? DrawingInk.tDim : DrawingInk.tCallout,
          letterSpacing: track(0.6),
          fontWeight: FontWeight.w600,
          color: color ?? ink.text,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(alignLeft ? 0 : -tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SectionPainter old) =>
      old.i != i ||
      old.bottomBar.count != bottomBar.count ||
      old.bottomBar.diaMm != bottomBar.diaMm ||
      old.spacing != spacing ||
      old.ink.face != ink.face;
}
