// A slab drawn as a cut: the plate hatched, the main bars on the bottom layer,
// the cover and the thickness dimensioned the way a sheet dimensions them.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'drawing_ink.dart';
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

/// A column drawn as a cut: the section, its links and its main bars at their
/// own diameter, sitting on the design's cover, dimensioned to the concrete
/// face, with the bar and link call-outs a sheet carries.
///
/// The painter derives nothing. [barsPerFaceB] and [barsPerFaceH] say where the
/// bars go, [barDiaMm] says how thick they draw, [coverMm] says how far the link
/// sits from the face, and the two spacings say what the link call-out reads.
/// It used to spread a total count of its own invention over two faces and drew
/// a six-bar column as four, which is a wrong number on an execution drawing.
class ColumnSectionDrawing extends StatelessWidget {
  const ColumnSectionDrawing({
    super.key,
    required this.bMm,
    required this.hMm,
    required this.bars,
    required this.barsPerFaceB,
    required this.barsPerFaceH,
    required this.coverMm,
    this.barDiaMm = 16,
    this.stirrupDiaMm = 8,
    this.linkSpacingMm,
    this.linkSpacingMidMm,
  });

  final double bMm, hMm, coverMm;
  final double barDiaMm, stirrupDiaMm;

  /// Bars along each face parallel to b: the top row and the bottom row, corners
  /// counted in both.
  final int barsPerFaceB;

  /// Bars along each face parallel to h: the two side rows, corners counted in
  /// both.
  final int barsPerFaceH;

  /// The total the design prints. Kept so a test reads the count off the widget;
  /// the painter places bars from the two per-face counts, not from this.
  final int bars;

  /// Link spacing at the ends, mm. Null when the screen holds no number: the
  /// call-out then prints the diameter alone rather than inventing a spacing.
  final double? linkSpacingMm;

  /// Link spacing in the middle of a storey, mm. Printed after the end spacing
  /// when it differs, the way a sheet writes 8 @ 150 / 200.
  final double? linkSpacingMidMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ColumnPainter(
        ink: DrawingInk.of(context),
        b: bMm,
        h: hMm,
        barsPerFaceB: barsPerFaceB,
        barsPerFaceH: barsPerFaceH,
        barDia: barDiaMm,
        linkDia: stirrupDiaMm,
        cover: coverMm,
        linkSpacing: linkSpacingMm,
        linkSpacingMid: linkSpacingMidMm,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _ColumnPainter extends CustomPainter {
  _ColumnPainter({
    required this.ink,
    required this.b,
    required this.h,
    required this.barsPerFaceB,
    required this.barsPerFaceH,
    required this.barDia,
    required this.linkDia,
    required this.cover,
    required this.linkSpacing,
    required this.linkSpacingMid,
  });

  final DrawingInk ink;
  final double b, h, barDia, linkDia, cover;
  final int barsPerFaceB, barsPerFaceH;
  final double? linkSpacing, linkSpacingMid;

  String get _barCallout =>
      '${barsPerFaceB * 2 + (barsPerFaceH - 2) * 2}T'
      '${barDia.toStringAsFixed(0)}';

  String get _linkCallout {
    final d = 'T${linkDia.toStringAsFixed(0)}';
    final end = linkSpacing;
    if (end == null || end <= 0) return d;
    final mid = linkSpacingMid;
    final tail = (mid == null || mid <= 0 || (mid - end).abs() < 1)
        ? '@${end.toStringAsFixed(0)}'
        : '@${end.toStringAsFixed(0)}/${mid.toStringAsFixed(0)}';
    return '$d$tail';
  }

  static String _n(double v) => v.toStringAsFixed(0);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 46.0, right = 62.0, top = 44.0, bottom = 66.0;
    final s = math.min(
      (size.width - left - right) / b,
      (size.height - top - bottom) / h,
    );
    if (!s.isFinite || s <= 0) return;
    final r = Rect.fromLTWH(
      left + (size.width - left - right - b * s) / 2,
      top + (size.height - top - bottom - h * s) / 2,
      b * s,
      h * s,
    );

    final face = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wFace
      ..color = ink.face;
    final hatch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wHatch
      ..color = ink.hatch;
    final dimP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = ink.dim;
    final linkP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wLink
      ..color = ink.link;
    final barP = Paint()..color = ink.mainBar;

    // Concrete: cut, hatched, and outlined heavier than anything else on the
    // drawing.
    canvas.drawRect(r, Paint()..color = ink.hatch);
    canvas.save();
    canvas.clipRect(r);
    for (var x = r.left - r.height; x < r.right + r.height; x += 7) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
    }
    canvas.restore();
    canvas.drawRect(r, face);

    // The link, on the cover, and the main bars inside it at their own
    // diameter.
    final t = Rect.fromLTRB(
      r.left + cover * s,
      r.top + cover * s,
      r.right - cover * s,
      r.bottom - cover * s,
    );
    canvas.drawRect(t, linkP);

    final inset = (cover + linkDia + barDia / 2) * s;
    final rad = math.max(2.4, barDia / 2 * s);
    double spread(double from, double to, int n, int i) =>
        n <= 1 ? (from + to) / 2 : from + (to - from) * i / (n - 1);

    final xs = [
      for (var i = 0; i < barsPerFaceB; i++)
        spread(r.left + inset, r.right - inset, barsPerFaceB, i),
    ];
    for (final x in xs) {
      canvas.drawCircle(Offset(x, r.top + inset), rad, barP);
      canvas.drawCircle(Offset(x, r.bottom - inset), rad, barP);
    }
    for (var i = 1; i < barsPerFaceH - 1; i++) {
      final y = spread(r.top + inset, r.bottom - inset, barsPerFaceH, i);
      canvas.drawCircle(Offset(r.left + inset, y), rad, barP);
      canvas.drawCircle(Offset(r.right - inset, y), rad, barP);
    }

    // b under the section, h at its left, both ticked at the ends.
    final by = r.bottom + 16;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dimP);
    for (final x in [r.left, r.right]) {
      canvas.drawLine(Offset(x - 3, by + 3), Offset(x + 3, by - 3), dimP);
      canvas.drawLine(Offset(x, r.bottom + 2), Offset(x, by + 3), dimP);
    }
    _text(
      canvas,
      'b = ${_n(b)}',
      Offset(r.center.dx, by + 10),
      size: DrawingInk.tDim,
    );

    final hx = r.left - 18;
    canvas.drawLine(Offset(hx, r.top), Offset(hx, r.bottom), dimP);
    for (final y in [r.top, r.bottom]) {
      canvas.drawLine(Offset(hx - 3, y + 3), Offset(hx + 3, y - 3), dimP);
      canvas.drawLine(Offset(r.left - 2, y), Offset(hx - 3, y), dimP);
    }
    _text(
      canvas,
      'h = ${_n(h)}',
      Offset(hx - 8, r.center.dy),
      rotate: -math.pi / 2,
      size: DrawingInk.tDim,
    );

    // The cover, from the face to the link on the right, below the section
    // where its number has room.
    final cy = r.bottom + 40;
    final cx0 = r.right - cover * s, cx1 = r.right;
    // The extension lines start below the b dimension so the two never cross.
    canvas.drawLine(Offset(cx0, by + 6), Offset(cx0, cy + 3), dimP);
    canvas.drawLine(Offset(cx1, by + 6), Offset(cx1, cy + 3), dimP);
    canvas.drawLine(Offset(cx0, cy), Offset(cx1, cy), dimP);
    canvas.drawLine(Offset(cx0 - 3, cy + 3), Offset(cx0 + 3, cy - 3), dimP);
    canvas.drawLine(Offset(cx1 - 3, cy + 3), Offset(cx1 + 3, cy - 3), dimP);
    _text(
      canvas,
      'c = ${_n(cover)}',
      Offset(cx1 + 8, cy - 10),
      align: _Align.left,
      size: DrawingInk.tDim,
    );

    // The two call-outs, each on a leader that lands on what it names.
    final barTop = Offset(xs.isEmpty ? r.center.dx : xs.first, r.top + inset);
    final barW = _width(_barCallout, DrawingInk.tCallout);
    _callout(canvas, _barCallout, Offset(4, 10), [
      Offset(4 + barW + 4, 15),
      Offset(barTop.dx, barTop.dy - rad - 2),
    ]);
    _callout(canvas, _linkCallout, Offset(r.right + 10, 12), [
      Offset(r.right + 6, 16),
      Offset(t.right, t.top + 2),
    ]);
  }

  double _width(String text, double size) {
    final tp = _painter(text, size)..layout();
    return tp.width;
  }

  TextPainter _painter(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['NotoSansArabic'],
        fontSize: size,
        letterSpacing: 0.4,
        fontWeight: FontWeight.w600,
        color: ink.text,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  void _callout(Canvas canvas, String text, Offset at, List<Offset> leader) {
    final tp = _painter(text, DrawingInk.tCallout)..layout();
    tp.paint(canvas, Offset(at.dx, at.dy));
    final dimP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wDim
      ..color = ink.dim;
    for (var i = 0; i < leader.length - 1; i++) {
      canvas.drawLine(leader[i], leader[i + 1], dimP);
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    _Align align = _Align.center,
    double rotate = 0,
    required double size,
  }) {
    final tp = _painter(text, size)..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(
      canvas,
      Offset(align == _Align.center ? -tp.width / 2 : 0, -tp.height / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ColumnPainter old) =>
      old.b != b ||
      old.h != h ||
      old.barsPerFaceB != barsPerFaceB ||
      old.barsPerFaceH != barsPerFaceH ||
      old.barDia != barDia ||
      old.cover != cover ||
      old.linkSpacing != linkSpacing ||
      old.ink.face != ink.face;
}

enum _Align { left, center }
