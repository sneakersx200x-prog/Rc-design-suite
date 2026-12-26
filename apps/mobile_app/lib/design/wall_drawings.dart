// A wall drawn as a sheet draws one: its elevation, and a cut through it.
//
// Every number is the design's. The thickness, the length and the height come
// from the wall's own row; the cover comes from the project's wall config, not
// from the wall, because cover is a project setting and a wall that carried its
// own would be a second place to change it. The steel is the design's area per
// face - the engine computes an area, not a bar call, so the drawing prints the
// area and does not invent a bar size and a spacing it was never given.
//
// Nothing is drawn where the design holds nothing: a wall with no length has no
// elevation, and its numbers read a dash.

import 'dart:math' as math;

import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../levels.dart';
import 'drawing_ink.dart';

/// The two views of one wall, side by side: the elevation and the cut.
class WallDrawing extends StatelessWidget {
  const WallDrawing({
    super.key,
    required this.thicknessMm,
    required this.lengthMm,
    required this.heightMm,
    required this.coverMm,
    this.asPerFaceMm2,
    this.barDiaMm,
    this.barSpacingMm,
    this.slendernessCheck,
    this.levels,
    this.storeyLevelM,
  });

  final double? thicknessMm, lengthMm, heightMm;
  final double? coverMm;

  /// The steel the design puts on one face, mm². Null when the design has not
  /// reached the steel: the drawing then prints a dash and draws no bars.
  final double? asPerFaceMm2;

  /// The bar the engine chose for the face and the spacing it put it at. A
  /// wall on site is built from a diameter and a spacing; the area is what the
  /// calculation keeps, not what the fixer reads. Null when the design holds
  /// none: the call then reads a dash rather than an invented bar.
  final double? barDiaMm, barSpacingMm;

  /// The engine's own sentence on slenderness. The screen prints it; the
  /// drawing carries it so a printed sheet says what the section was checked
  /// against.
  final String? slendernessCheck;

  /// The project's levels and the storey's own level: the wall's base is the
  /// floor it stands on. A wall repeats on every floor, so the level names the
  /// floor. The datum line runs across the card above both drawings, because
  /// each half is too narrow to carry it and a line squeezed into one half
  /// reads as belonging to that half.
  final Levels? levels;
  final double? storeyLevelM;

  @override
  Widget build(BuildContext context) {
    final ink = DrawingInk.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final half = (box.maxWidth - 8) / 2;
        final body = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: half,
              child: CustomPaint(
                painter: _WallElevationPainter(
                  ink: ink,
                  lengthMm: lengthMm,
                  heightMm: heightMm,
                  thicknessMm: thicknessMm,
                  asPerFaceMm2: asPerFaceMm2,
                  barDiaMm: barDiaMm,
                  barSpacingMm: barSpacingMm,
                  storeyLevelM: storeyLevelM,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: half,
              child: CustomPaint(
                painter: _WallSectionPainter(
                  ink: ink,
                  lengthMm: lengthMm,
                  thicknessMm: thicknessMm,
                  coverMm: coverMm,
                  asPerFaceMm2: asPerFaceMm2,
                  barDiaMm: barDiaMm,
                  barSpacingMm: barSpacingMm,
                ),
              ),
            ),
          ],
        );
        if (levels == null) return body;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              datumLineText(levels),
              style: TextStyle(
                fontFamily: 'Manrope',
                fontFamilyFallback: const ['NotoSansArabic'],
                fontSize: DrawingInk.tDim,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w600,
                color: ink.text,
              ),
            ),
            const SizedBox(height: 4),
            Expanded(child: body),
          ],
        );
      },
    );
  }
}

class _WallElevationPainter extends CustomPainter {
  _WallElevationPainter({
    required this.ink,
    required this.lengthMm,
    required this.heightMm,
    required this.thicknessMm,
    required this.asPerFaceMm2,
    required this.barDiaMm,
    required this.barSpacingMm,
    this.storeyLevelM,
  });

  final DrawingInk ink;
  final double? lengthMm, heightMm, thicknessMm, asPerFaceMm2;
  final double? barDiaMm, barSpacingMm;
  final double? storeyLevelM;

  @override
  void paint(Canvas canvas, Size size) {
    // Room on the left for the wall's base level.
    final left = storeyLevelM == null ? 26.0 : 76.0;
    const right = 18.0, top = 26.0, bottom = 40.0;
    final l = lengthMm, h = heightMm;
    if (l == null || h == null || l <= 0 || h <= 0) {
      _dash(canvas, size, 'L —', 'H —');
      return;
    }
    final s = math.min(
      (size.width - left - right) / l,
      (size.height - top - bottom) / h,
    );
    final r = Rect.fromLTWH(
      left + (size.width - left - right - l * s) / 2,
      top + (size.height - top - bottom - h * s) / 2,
      l * s,
      h * s,
    );

    final face = _stroke(ink.face, DrawingInk.wFace);
    // The wall's base, on the storey's level.
    paintLevelMark(canvas, ink, x: r.left - 6, y: r.bottom, levelM: storeyLevelM);

    final hatch = _stroke(ink.hatch, DrawingInk.wHatch);
    final dim = _stroke(ink.dim, DrawingInk.wDim);

    // The wall's face: a light hatch, not a solid fill, so the elevation reads
    // as a surface and not as a block of ink.
    canvas.save();
    canvas.clipRect(r);
    for (
      var x = r.left - r.height;
      x < r.right + r.height;
      x += DrawingInk.hatchPitch * 2
    ) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
    }
    canvas.restore();
    canvas.drawRect(r, face);

    // L under, H at the left.
    final by = r.bottom + 14;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    for (final x in [r.left, r.right]) {
      canvas.drawLine(Offset(x - 3, by + 3), Offset(x + 3, by - 3), dim);
    }
    _text(canvas, ink.text, 'L = ${_n(l)}', Offset(r.center.dx, by + 9));

    final hx = r.left - 12;
    canvas.drawLine(Offset(hx, r.top), Offset(hx, r.bottom), dim);
    for (final y in [r.top, r.bottom]) {
      canvas.drawLine(Offset(hx - 3, y + 3), Offset(hx + 3, y - 3), dim);
    }
    _text(
      canvas,
      ink.text,
      'H = ${_n(h)}',
      Offset(hx - 8, r.center.dy),
      rotate: -math.pi / 2,
    );

    // The steel per face, on a leader that lands inside the elevation. It is an
    // area, because an area is what the design holds.
    // The bar the engine chose, in the form a fixer reads. The area stays
    // beside it because it is what the calculation checks, but a drawing that
    // prints only the area leaves the site to pick a diameter and a spacing.
    final dia = barDiaMm, sp = barSpacingMm;
    final barCall = dia == null || dia <= 0
        ? null
        : 'T${_n(dia)}${sp != null && sp > 0 ? '@${_n(sp)}' : ''} /face';
    final call =
        barCall ??
        (asPerFaceMm2 == null || asPerFaceMm2! <= 0
            ? 'As/face —'
            : 'As/face ${_n(asPerFaceMm2!)} mm²');
    final tp = _tp(call, DrawingInk.tCallout)..layout();
    tp.paint(canvas, Offset(2, 6));
    // The leader stops on the wall's own face, not in the air beside it.
    canvas.drawLine(
      Offset(2 + tp.width + 3, 11),
      Offset(r.left + 10, r.top + r.height * 0.22),
      dim,
    );

    // The elevation is at the wall's own proportions (4000 x 3000 draws as
    // 4:3), but the cut beside it is drawn larger: the two views of one wall do
    // not share a scale, and a card that says nothing lets a reader take the
    // lengths as comparable. The line says which is which.
    _text(
      canvas,
      ink.text,
      'elevation',
      Offset(r.center.dx, size.height - 17),
      small: true,
    );
    _text(
      canvas,
      ink.text,
      'both ways to scale',
      Offset(r.center.dx, size.height - 7),
      small: true,
    );
  }

  void _dash(Canvas canvas, Size size, String a, String b) {
    _text(canvas, ink.text, a, Offset(size.width / 2, size.height / 2 - 6));
    _text(canvas, ink.text, b, Offset(size.width / 2, size.height / 2 + 8));
  }

  @override
  bool shouldRepaint(covariant _WallElevationPainter old) =>
      old.lengthMm != lengthMm ||
      old.heightMm != heightMm ||
      old.asPerFaceMm2 != asPerFaceMm2;
}

class _WallSectionPainter extends CustomPainter {
  _WallSectionPainter({
    required this.ink,
    required this.lengthMm,
    required this.thicknessMm,
    required this.coverMm,
    required this.asPerFaceMm2,
    required this.barDiaMm,
    required this.barSpacingMm,
  });

  final DrawingInk ink;
  final double? lengthMm, thicknessMm, coverMm, asPerFaceMm2;
  final double? barDiaMm, barSpacingMm;

  @override
  void paint(Canvas canvas, Size size) {
    // The t label stands outside the dimension line, rotated: the right-hand
    // reserve has to hold the line and the label, or the number is cut by the
    // card's edge.
    const left = 18.0, right = 38.0, top = 26.0, bottom = 40.0;
    final l = lengthMm, t = thicknessMm;
    if (l == null || t == null || l <= 0 || t <= 0) {
      _text(canvas, ink.text, 't —', Offset(size.width / 2, size.height / 2));
      return;
    }
    // The cut is long and thin: the thickness is drawn thicker than it is, and
    // the drawing says so, because a 200 mm wall in a 3 m length is a line.
    final sX = (size.width - left - right) / l;
    final tPx = math.max(
      10.0,
      math.min(size.height - top - bottom, t * sX * 4),
    );
    final r = Rect.fromLTWH(
      left + (size.width - left - right - l * sX) / 2,
      top + (size.height - top - bottom - tPx) / 2,
      l * sX,
      tPx,
    );

    final face = _stroke(ink.face, DrawingInk.wFace);
    final hatch = _stroke(ink.hatch, DrawingInk.wHatch);
    final dim = _stroke(ink.dim, DrawingInk.wDim);
    final coverInk = _stroke(ink.cover, DrawingInk.wCover);

    canvas.save();
    canvas.clipRect(r);
    for (
      var x = r.left - r.height;
      x < r.right + r.height;
      x += DrawingInk.hatchPitch
    ) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
    }
    canvas.restore();
    canvas.drawRect(r, face);

    // The cover on both faces, and the steel inside it: a line on each face at
    // the cover, because the design holds an area and not a bar.
    final c = coverMm;
    if (c != null && c > 0) {
      final cpx = math.max(2.0, tPx * (c / t));
      for (final y in [r.top + cpx, r.bottom - cpx]) {
        canvas.drawLine(Offset(r.left, y), Offset(r.right, y), coverInk);
      }
      if (asPerFaceMm2 != null && asPerFaceMm2! > 0) {
        for (final y in [r.top + cpx, r.bottom - cpx]) {
          canvas.drawLine(
            Offset(r.left + 4, y),
            Offset(r.right - 4, y),
            _stroke(ink.mainBar, DrawingInk.wBar),
          );
        }
      }
    }

    // t at the right, L under.
    final tx = r.right + 10;
    canvas.drawLine(Offset(tx, r.top), Offset(tx, r.bottom), dim);
    for (final y in [r.top, r.bottom]) {
      canvas.drawLine(Offset(tx - 3, y), Offset(tx + 3, y), dim);
    }
    _text(
      canvas,
      ink.text,
      't = ${_n(t)}',
      Offset(tx + 10, r.center.dy),
      rotate: -math.pi / 2,
    );

    final by = r.bottom + 14;
    canvas.drawLine(Offset(r.left, by), Offset(r.right, by), dim);
    for (final x in [r.left, r.right]) {
      canvas.drawLine(Offset(x - 3, by + 3), Offset(x + 3, by - 3), dim);
    }
    _text(canvas, ink.text, 'L = ${_n(l)}', Offset(r.center.dx, by + 9));
    _text(
      canvas,
      ink.text,
      'cut \u2014 length \u00d72',
      Offset(r.center.dx, size.height - 17),
      small: true,
    );
    _text(
      canvas,
      ink.text,
      'thickness not to scale',
      Offset(r.center.dx, size.height - 7),
      small: true,
    );
  }

  @override
  bool shouldRepaint(covariant _WallSectionPainter old) =>
      old.lengthMm != lengthMm ||
      old.thicknessMm != thicknessMm ||
      old.coverMm != coverMm ||
      old.asPerFaceMm2 != asPerFaceMm2;
}

String _n(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

Paint _stroke(Color c, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..color = c;

TextPainter _tp(String text, double size, {Color? color}) => TextPainter(
  text: TextSpan(
    text: text,
    style: TextStyle(
      fontSize: size,
      letterSpacing: track(0.4),
      fontWeight: FontWeight.w600,
      color: color ?? const Color(0xFFF2F2EE),
    ),
  ),
  textDirection: TextDirection.ltr,
);

void _text(
  Canvas canvas,
  Color color,
  String text,
  Offset at, {
  double rotate = 0,
  bool small = false,
}) {
  final tp = _tp(
    text,
    small ? DrawingInk.tDim : DrawingInk.tCallout,
    color: color,
  )..layout();
  canvas.save();
  canvas.translate(at.dx, at.dy);
  if (rotate != 0) canvas.rotate(rotate);
  tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
  canvas.restore();
}
