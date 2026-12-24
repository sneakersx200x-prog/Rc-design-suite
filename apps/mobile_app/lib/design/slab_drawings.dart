// A slab drawn as a cut: the plate hatched, the main bars on the bottom layer,
// the cover and the thickness dimensioned the way a sheet dimensions them.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class SlabSectionDrawing extends StatelessWidget {
  const SlabSectionDrawing({
    super.key,
    required this.thicknessMm,
    required this.coverMm,
    required this.barDiaMm,
    this.spacingMm,
  });

  final double thicknessMm, coverMm, barDiaMm;

  /// Null when the screen does not compute a spacing; the drawing then shows
  /// the bars without inventing one.
  final double? spacingMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SlabPainter(thicknessMm, coverMm, barDiaMm, spacingMm),
      child: const SizedBox.expand(),
    );
  }
}

class _SlabPainter extends CustomPainter {
  _SlabPainter(this.t, this.cover, this.barDia, this.spacing);
  final double t, cover, barDia;
  final double? spacing;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0, right = 18.0, top = 30.0, bottom = 46.0;
    // The plate is long and thin: fit its depth, then take a width that keeps
    // the section honest without filling the card.
    final depthPx = math.min(size.height - top - bottom, 120.0);
    final s = depthPx / math.max(t, 1);
    final w = math.min(size.width - left - right, (t * 6.5) * s);
    final r = Rect.fromLTWH(
      left + (size.width - left - right - w) / 2,
      top,
      w,
      t * s,
    );

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.85);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.28);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: 0.35);

    canvas.drawRect(r, Paint()..color = Colors.white.withValues(alpha: 0.05));
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += 6) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), soft);
    }
    canvas.restore();
    canvas.drawRect(r, ink);

    // Cover line and the bottom layer of bars.
    final coverY = r.bottom - cover * s;
    canvas.drawLine(
      Offset(r.left, coverY),
      Offset(r.right, coverY),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = MColors.blue500.withValues(alpha: 0.45),
    );
    final barY = coverY - barDia * s / 2;
    final step = spacing == null ? (r.width / 7) : math.max(9.0, spacing! * s);
    for (var x = r.left + 8; x <= r.right - 6; x += step) {
      canvas.drawCircle(
        Offset(x, barY),
        math.max(2.2, barDia * s / 2),
        Paint()..color = MColors.blue500,
      );
    }

    // Thickness at the left, cover at the right.
    final tx = r.left - 14;
    canvas.drawLine(Offset(tx, r.top), Offset(tx, r.bottom), dim);
    canvas.drawLine(Offset(tx - 4, r.top), Offset(tx + 4, r.top), dim);
    canvas.drawLine(Offset(tx - 4, r.bottom), Offset(tx + 4, r.bottom), dim);
    _label(
      canvas,
      't = ${_n(t)}',
      Offset(tx - 11, r.center.dy),
      rotate: -math.pi / 2,
    );

    final cx = r.right + 12;
    canvas.drawLine(Offset(cx, coverY), Offset(cx, r.bottom), dim);
    canvas.drawLine(Offset(cx - 3, coverY), Offset(cx + 3, coverY), dim);
    canvas.drawLine(Offset(cx - 3, r.bottom), Offset(cx + 3, r.bottom), dim);
    _label(
      canvas,
      'cover ${_n(cover)}',
      Offset(cx + 14, (coverY + r.bottom) / 2),
      rotate: -math.pi / 2,
    );

    _label(canvas, 'bars  ${_n(barDia)} mm', Offset(r.center.dx, r.top - 14));
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  void _label(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: Color(0xAAFFFFFF),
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
  bool shouldRepaint(covariant _SlabPainter old) =>
      old.t != t ||
      old.cover != cover ||
      old.barDia != barDia ||
      old.spacing != spacing;
}

/// A column drawn as a cut: the section, its ties and its corner bars, with b
/// and h dimensioned and the bar call-out the engine produced.
class ColumnSectionDrawing extends StatelessWidget {
  const ColumnSectionDrawing({
    super.key,
    required this.bMm,
    required this.hMm,
    required this.bars,
    this.barDiaMm = 16,
    this.stirrupDiaMm = 8,
    this.coverMm = 40,
  });

  final double bMm, hMm, barDiaMm, stirrupDiaMm, coverMm;
  final int bars;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ColumnPainter(bMm, hMm, bars, barDiaMm, stirrupDiaMm, coverMm),
      child: const SizedBox.expand(),
    );
  }
}

/// Where a column's bars sit inside its tie rectangle: one at each corner, then
/// the rest spread along the two long faces.
///
/// The drawn count equals [bars] for every value, odd or even. It used to be
/// `((bars - 4) / 2).round()` bars per face, which rounds half away from zero:
/// a 5-bar column drew six and a 7-bar column drew eight, so the picture showed
/// more steel than the design. A reader counts the bars in a section and
/// believes the count, which makes a wrong count worse than a missing one.
List<Offset> columnBarOffsets(Rect tie, int bars) {
  final corners = <Offset>[
    Offset(tie.left, tie.top),
    Offset(tie.right, tie.top),
    Offset(tie.left, tie.bottom),
    Offset(tie.right, tie.bottom),
  ];
  final extra = (bars - 4).clamp(0, 12);
  final onTop = (extra + 1) ~/ 2;
  final onBottom = extra ~/ 2;
  for (var i = 1; i <= onTop; i++) {
    corners.add(Offset(tie.left + tie.width * i / (onTop + 1), tie.top));
  }
  for (var i = 1; i <= onBottom; i++) {
    corners.add(Offset(tie.left + tie.width * i / (onBottom + 1), tie.bottom));
  }
  return corners;
}

/// The bar callout, generated from the same list the painter draws.
///
/// A callout typed beside a drawing is a second source of truth: change the
/// count and the picture and the text disagree, and the picture is the one a
/// reader trusts. Here the count is the number of bars actually drawn, so the
/// text cannot claim a bar the section does not show.
String columnBarCallout(int drawn, double barDiaMm) =>
    '${drawn}T${barDiaMm == barDiaMm.roundToDouble() ? barDiaMm.toStringAsFixed(0) : barDiaMm.toStringAsFixed(1)}';

class _ColumnPainter extends CustomPainter {
  _ColumnPainter(
    this.b,
    this.h,
    this.bars,
    this.barDia,
    this.stirrupDia,
    this.cover,
  );
  final double b, h, barDia, stirrupDia, cover;
  final int bars;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0, right = 26.0, top = 22.0, bottom = 46.0;
    final s = math.min(
      (size.width - left - right) / b,
      (size.height - top - bottom) / h,
    );
    final r = Rect.fromLTWH(
      left + (size.width - left - right - b * s) / 2,
      top + (size.height - top - bottom - h * s) / 2,
      b * s,
      h * s,
    );

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.85);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.white.withValues(alpha: 0.28);
    final dim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..color = Colors.white.withValues(alpha: 0.35);
    final bar = Paint()..color = MColors.blue500;

    canvas.drawRect(r, Paint()..color = Colors.white.withValues(alpha: 0.04));
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += 7) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), soft);
    }
    canvas.restore();
    canvas.drawRect(r, ink);

    // Ties.
    final t = Rect.fromLTRB(
      r.left + cover * s,
      r.top + cover * s,
      r.right - cover * s,
      r.bottom - cover * s,
    );
    canvas.drawRect(
      t,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = MColors.blue500.withValues(alpha: 0.5),
    );

    // Corner bars, plus a bar per intermediate position on the long faces.
    //
    // The bar's CENTRE sits at cover + tie + half a bar, not on the tie line:
    // the tie is the outermost steel, the cover is measured to it, and the main
    // bar is inside it. Drawing the bars on the tie line put them where there is
    // no room for them and understated the real inset by a tie diameter plus
    // half a bar - about 12 mm on a 40 mm cover, small enough to look right and
    // large enough to matter to anyone setting steel out from the drawing.
    final rad = math.max(2.2, barDia / 2 * s);
    final barLine = t.deflate(stirrupDia * s + rad);
    final offsets = columnBarOffsets(barLine, bars);
    for (final p in offsets) {
      canvas.drawCircle(p, rad, bar);
    }

    // b under, h at the left.
    final by = r.bottom + 16;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    canvas.drawLine(Offset(r.left, by - 4), Offset(r.left, by + 4), dim);
    canvas.drawLine(Offset(r.right, by - 4), Offset(r.right, by + 4), dim);
    _label(canvas, 'b = ${_n(b)}', Offset(r.center.dx, by + 11));

    final hx = r.left - 16;
    canvas.drawLine(Offset(hx, r.top), Offset(hx, r.bottom), dim);
    canvas.drawLine(Offset(hx - 4, r.top), Offset(hx + 4, r.top), dim);
    canvas.drawLine(Offset(hx - 4, r.bottom), Offset(hx + 4, r.bottom), dim);
    _label(
      canvas,
      'h = ${_n(h)}',
      Offset(hx - 11, r.center.dy),
      rotate: -math.pi / 2,
    );

    // The bar call, from the list that was drawn, and the cover from the face
    // to the tie. Both are text a site reads, and both come from the numbers
    // the picture was built from rather than from a string beside it.
    _label(
      canvas,
      columnBarCallout(offsets.length, barDia),
      Offset(r.center.dx, by + 24),
    );
    final cx = r.left + (t.left - r.left) / 2;
    canvas.drawLine(Offset(cx, r.top), Offset(cx, t.top), dim);
    _label(canvas, 'c = ${_n(cover)}', Offset(cx + 16, r.top - 6));
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(0);

  void _label(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontFamilyFallback: ['NotoSansArabic'],
          fontSize: 9.5,
          letterSpacing: 0.8,
          fontWeight: FontWeight.w600,
          color: Color(0xAAFFFFFF),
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
  bool shouldRepaint(covariant _ColumnPainter old) =>
      old.b != b || old.h != h || old.bars != bars;
}
