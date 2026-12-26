// A footing drawn as a sheet draws one: the plan with its bottom mesh in both
// directions, and the section through it with the pad, the column stub, the
// mesh and the cover.
//
// Every number is the design's. The bar diameter and the two spacings come from
// the footing result, the cover from the config the design was made with, and
// the sizes from the result too. A number the design does not hold is printed
// as a dash: a drawing that fills a gap with a plausible 16 mm bar is a drawing
// of another footing.

import 'dart:math' as math;

import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../levels.dart';
import 'drawing_ink.dart';

/// One bar of a footing's bottom mesh, where the section cuts it: its distance
/// along the pad and its height above the soffit, both in millimetres.
class FootingMeshBar {
  const FootingMeshBar(this.xMm, this.yMm);
  final double xMm, yMm;
}

/// The bars a footing section draws, worked out away from the canvas so a test
/// can count them.
///
/// No diameter or no spacing means no bars: the list is empty and the drawing
/// leaves the pad empty rather than drawing a layer at a spacing nobody chose.
List<FootingMeshBar> footingMeshBars({
  required double sizeBM,
  required double? coverMm,
  required double? barDiaMm,
  required double? spacingMm,
}) {
  final dia = barDiaMm, spacing = spacingMm, cover = coverMm;
  if (dia == null || dia <= 0) return const [];
  if (spacing == null || spacing <= 0) return const [];
  final widthMm = sizeBM * 1000;
  if (widthMm <= 0) return const [];
  final c = cover ?? 0;
  final y = c + dia / 2;
  final bars = <FootingMeshBar>[];
  for (var x = c + dia / 2; x <= widthMm - c; x += spacing) {
    bars.add(FootingMeshBar(x, y));
  }
  return bars;
}

/// The plan and the section, one under the other, from one set of numbers.
class FootingDrawing extends StatelessWidget {
  const FootingDrawing({
    super.key,
    required this.sizeBM,
    required this.sizeLM,
    required this.thicknessMm,
    required this.columnBMm,
    required this.columnHMm,
    required this.barDiaMm,
    required this.spacingBMm,
    required this.spacingLMm,
    required this.coverMm,
    this.levels,
  });

  final double sizeBM, sizeLM, thicknessMm, columnBMm, columnHMm;
  final double? barDiaMm, spacingBMm, spacingLMm, coverMm;

  /// The project's levels. The section takes its top and bottom from this and
  /// from the thickness it draws, so the two numbers on the drawing cannot
  /// disagree with the t dimension beside them.
  final Levels? levels;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          flex: 5,
          child: FootingPlanDrawing(
            sizeBM: sizeBM,
            sizeLM: sizeLM,
            columnBMm: columnBMm,
            columnHMm: columnHMm,
            barDiaMm: barDiaMm,
            spacingBMm: spacingBMm,
            spacingLMm: spacingLMm,
            coverMm: coverMm,
          ),
        ),
        Expanded(
          flex: 4,
          child: FootingSectionDrawing(
            sizeBM: sizeBM,
            sizeLM: sizeLM,
            thicknessMm: thicknessMm,
            columnBMm: columnBMm,
            columnHMm: columnHMm,
            barDiaMm: barDiaMm,
            spacingBMm: spacingBMm,
            coverMm: coverMm,
            levels: levels,
          ),
        ),
      ],
    );
  }
}

/// The pad seen from above: its outline, the column on it, and the bottom mesh
/// running both ways at the design's spacing.
class FootingPlanDrawing extends StatelessWidget {
  const FootingPlanDrawing({
    super.key,
    required this.sizeBM,
    required this.sizeLM,
    required this.columnBMm,
    required this.columnHMm,
    required this.barDiaMm,
    required this.spacingBMm,
    required this.spacingLMm,
    required this.coverMm,
  });

  final double sizeBM, sizeLM, columnBMm, columnHMm;
  final double? barDiaMm, spacingBMm, spacingLMm, coverMm;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PlanPainter(
        ink: DrawingInk.of(context),
        sizeB: sizeBM,
        sizeL: sizeLM,
        columnB: columnBMm,
        columnH: columnHMm,
        barDia: barDiaMm,
        spacingB: spacingBMm,
        spacingL: spacingLMm,
        cover: coverMm,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _PlanPainter extends CustomPainter {
  _PlanPainter({
    required this.ink,
    required this.sizeB,
    required this.sizeL,
    required this.columnB,
    required this.columnH,
    required this.barDia,
    required this.spacingB,
    required this.spacingL,
    required this.cover,
  });

  final DrawingInk ink;
  final double sizeB, sizeL, columnB, columnH;
  final double? barDia, spacingB, spacingL, cover;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 40.0, right = 54.0, top = 26.0, bottom = 34.0;
    final bMm = sizeB * 1000, lMm = sizeL * 1000;
    if (bMm <= 0 || lMm <= 0) return;
    final s = math.min(
      (size.width - left - right) / bMm,
      (size.height - top - bottom) / lMm,
    );
    final r = Rect.fromLTWH(
      left + (size.width - left - right - bMm * s) / 2,
      top + (size.height - top - bottom - lMm * s) / 2,
      bMm * s,
      lMm * s,
    );

    final face = _stroke(ink.face, DrawingInk.wFace);
    final thin = _stroke(ink.hatch, DrawingInk.wHatch);
    final mesh = _stroke(ink.mainBar, DrawingInk.wBar);
    final dim = _stroke(ink.dim, DrawingInk.wDim);

    canvas.drawRect(r, Paint()..color = ink.hatch.withValues(alpha: 0.10));
    canvas.drawRect(r, face);

    // The column on the pad, its own outline heavier than the mesh.
    final cw = math.min(columnB, bMm) * s, ch = math.min(columnH, lMm) * s;
    final stub = Rect.fromCenter(center: r.center, width: cw, height: ch);
    canvas.drawRect(stub, Paint()..color = ink.hatch.withValues(alpha: 0.30));
    canvas.drawRect(stub, face);

    // The bottom mesh, both directions, at the design's spacing and on the
    // design's cover. Nothing is drawn when the design holds no spacing: the
    // call-out says so instead.
    final c = (cover ?? 0) * s;
    final field = r.deflate(c);
    final sb = spacingB, sl = spacingL;
    if (sb != null && sb > 0) {
      // Bars running parallel to B, spaced along L.
      for (var y = field.top + sb * s; y < field.bottom; y += sb * s) {
        canvas.drawLine(Offset(field.left, y), Offset(field.right, y), mesh);
      }
    }
    if (sl != null && sl > 0) {
      // Bars running parallel to L, spaced along B.
      for (var x = field.left + sl * s; x < field.right; x += sl * s) {
        canvas.drawLine(Offset(x, field.top), Offset(x, field.bottom), mesh);
      }
    }
    // No spacing in the design means no mesh on the pad: nothing is drawn in
    // its place. A cross or a single line standing in for the steel would be a
    // shape the design never asked for, and the call-outs already read T—. The
    // outline is still the pad's, so an empty pad reads as an empty pad.
    thin.strokeWidth = 0;

    // B under, L at the left.
    final by = r.bottom + 14;
    _dimLine(canvas, Offset(r.left, by), Offset(r.right, by), dim);
    _text(canvas, 'B = ${_m(sizeB)}', Offset(r.center.dx, by + 10));
    final lx = r.left - 14;
    _dimLine(canvas, Offset(lx, r.top), Offset(lx, r.bottom), dim);
    _text(
      canvas,
      'L = ${_m(sizeL)}',
      Offset(lx - 8, r.center.dy),
      rotate: -math.pi / 2,
    );

    // One call-out per direction, each landing on a bar of its own layer: the
    // leader stops on the nearest line of that layer rather than crossing the
    // pad to the first one.
    final y1 = r.top + r.height * 0.22;
    final y1Bar = (sb != null && sb > 0)
        ? field.top + (sb * s) * ((y1 - field.top) / (sb * s)).roundToDouble()
        : y1;
    _callout(
      canvas,
      '${_meshCallout(spacingB)} (B)',
      Offset(r.right + 8, y1),
      Offset(r.right + 4, y1 + 5),
      Offset(field.right, y1Bar),
    );
    final y2 = r.top + r.height * 0.66;
    final x2 = field.right - 16;
    final x2Bar = (sl != null && sl > 0)
        ? field.left + (sl * s) * ((x2 - field.left) / (sl * s)).roundToDouble()
        : x2;
    _callout(
      canvas,
      '${_meshCallout(spacingL)} (L)',
      Offset(r.right + 8, y2),
      Offset(r.right + 4, y2 + 5),
      Offset(x2Bar, y2 + 5),
    );
  }

  String _meshCallout(double? spacing) {
    final d = barDia;
    if (d == null || d <= 0) return 'T—';
    if (spacing == null || spacing <= 0) return 'T${_n(d)}';
    return 'T${_n(d)}@${_n(spacing)}';
  }

  void _callout(
    Canvas canvas,
    String text,
    Offset at,
    Offset leaderFrom,
    Offset leaderTo,
  ) {
    final tp = _tp(text, DrawingInk.tCallout)..layout();
    tp.paint(canvas, at);
    canvas.drawLine(leaderFrom, leaderTo, _stroke(ink.dim, DrawingInk.wDim));
  }

  void _dimLine(Canvas canvas, Offset a, Offset b, Paint p) {
    canvas.drawLine(a, b, p);
    final horizontal = (a.dy - b.dy).abs() < 0.01;
    for (final o in [a, b]) {
      canvas.drawLine(
        horizontal ? Offset(o.dx - 3, o.dy + 3) : Offset(o.dx - 3, o.dy + 3),
        horizontal ? Offset(o.dx + 3, o.dy - 3) : Offset(o.dx + 3, o.dy - 3),
        p,
      );
    }
  }

  Paint _stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = c;

  TextPainter _tp(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        letterSpacing: track(0.4),
        fontWeight: FontWeight.w600,
        color: ink.text,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  void _text(Canvas canvas, String text, Offset at, {double rotate = 0}) {
    final tp = _tp(text, DrawingInk.tDim)..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  static String _n(double v) => v.toStringAsFixed(0);

  static String _m(double v) => v.toStringAsFixed(2);

  @override
  bool shouldRepaint(covariant _PlanPainter old) =>
      old.sizeB != sizeB ||
      old.sizeL != sizeL ||
      old.spacingB != spacingB ||
      old.spacingL != spacingL ||
      old.barDia != barDia ||
      old.cover != cover;
}

/// The pad in section: the thickness on the ground, the column stub above it,
/// the mesh in the bottom of the pad and the cover dimensioned.
class FootingSectionDrawing extends StatelessWidget {
  const FootingSectionDrawing({
    super.key,
    required this.sizeBM,
    required this.sizeLM,
    required this.thicknessMm,
    required this.columnBMm,
    required this.columnHMm,
    required this.barDiaMm,
    required this.spacingBMm,
    required this.coverMm,
    this.levels,
  });

  final double sizeBM, sizeLM, thicknessMm, columnBMm, columnHMm;
  final double? barDiaMm, spacingBMm, coverMm;

  /// The project's levels: the pad's bottom comes from the survey, its top is
  /// that bottom plus the thickness drawn here, so the levels on the section
  /// and the t dimension are the same number.
  final Levels? levels;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SectionPainter(
        ink: DrawingInk.of(context),
        sizeB: sizeBM,
        sizeL: sizeLM,
        thickness: thicknessMm,
        columnB: columnBMm,
        columnH: columnHMm,
        barDia: barDiaMm,
        spacingB: spacingBMm,
        cover: coverMm,
        levels: levels,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _SectionPainter extends CustomPainter {
  _SectionPainter({
    required this.ink,
    required this.sizeB,
    required this.sizeL,
    required this.thickness,
    required this.columnB,
    required this.columnH,
    required this.barDia,
    required this.spacingB,
    required this.cover,
    this.levels,
  });

  final DrawingInk ink;
  final double sizeB, sizeL, thickness, columnB, columnH;
  final double? barDia, spacingB, cover;
  final Levels? levels;

  @override
  void paint(Canvas canvas, Size size) {
    final bM = sizeB <= 0 ? 2.0 : sizeB;
    final tM = thickness / 1000.0;
    if (tM <= 0) return;
    // The two levels, from the survey and from the thickness this section
    // draws: the bottom is the survey's, the top is that bottom plus t. Reading
    // them off one another is what stops a drawing carrying a 600 pad and two
    // levels 300 apart - a pair of numbers a reviewer finds in ten seconds.
    final bottomLevelM = levels?.bottomOfFootingM;
    final topLevelM = bottomLevelM == null ? null : bottomLevelM + tM;
    // A section that carries its levels needs a margin for them: the number is
    // read on the left, at the height it belongs to.
    final hasLevels = bottomLevelM != null;
    final showsMark = hasLevels || levels != null;
    final left = hasLevels ? 96.0 : 40.0;
    // Room for the datum line above the stub's own dimension, so the two
    // never print over one another.
    final top = showsMark ? 48.0 : 20.0;
    const right = 54.0, bottom = 44.0;
    final stubH = math.min(columnH / 1000.0, bM * 0.45);
    final totalH = stubH + tM + 0.25;
    final s = math.min(
      (size.width - left - right) / bM,
      (size.height - top - bottom) / totalH,
    );
    final w = bM * s;
    final ox = left + (size.width - left - right - w) / 2;
    final baseY = size.height - bottom - 0.25 * s * 0.35;

    final pad = Rect.fromLTWH(ox, baseY - tM * s, w, tM * s);
    final stub = Rect.fromLTWH(
      ox + (w - columnB / 1000.0 * s) / 2,
      pad.top - stubH * s,
      columnB / 1000.0 * s,
      stubH * s,
    );

    final face = _stroke(ink.face, DrawingInk.wFace);
    final hatch = _stroke(ink.hatch, DrawingInk.wHatch);
    final barP = Paint()..color = ink.mainBar;
    final dim = _stroke(ink.dim, DrawingInk.wDim);

    // The levels, and the mark they are measured from.
    //
    // The section used to carry dimensions only, so the site had to work out
    // where the pad sat from somewhere else on the job. Each edge now reads
    // its own level against the bench mark the survey was taken from, and a
    // project with no survey says the level is not set instead of printing a
    // zero that reads as a level.
    if (showsMark) {
      paintDatumLine(canvas, ink, levels);
    }
    paintLevelMark(canvas, ink, x: pad.left, y: pad.top, levelM: topLevelM);
    paintLevelMark(
      canvas,
      ink,
      x: pad.left,
      y: pad.bottom,
      levelM: bottomLevelM,
    );

    // The ground, and the pad on it cut and hatched.
    canvas.drawLine(
      Offset(pad.left - 12, pad.bottom),
      Offset(pad.right + 12, pad.bottom),
      hatch,
    );
    for (final r in [pad, stub]) {
      canvas.drawRect(r, Paint()..color = ink.hatch.withValues(alpha: 0.35));
      canvas.save();
      canvas.clipRect(r);
      for (var x = r.left - r.height; x < r.right + r.height; x += 6) {
        canvas.drawLine(
          Offset(x, r.bottom),
          Offset(x + r.height, r.top),
          hatch,
        );
      }
      canvas.restore();
      canvas.drawRect(r, face);
    }

    // The cover face: the line the steel is protected by, on the bottom and up
    // both sides. A footing's cover is on three faces in this cut, and drawing
    // only the bottom one lets a bar read as touching the side of the pad.
    final coverFace = _stroke(ink.cover, DrawingInk.wCover);
    final c = (cover ?? 0) / 1000.0;
    if (cover != null) {
      final inner = Rect.fromLTRB(
        pad.left + c * s,
        pad.top + c * s,
        pad.right - c * s,
        pad.bottom - c * s,
      );
      canvas.drawLine(
        Offset(pad.left, inner.top),
        Offset(pad.left, pad.bottom),
        coverFace,
      );
      canvas.drawLine(
        Offset(pad.right, inner.top),
        Offset(pad.right, pad.bottom),
        coverFace,
      );
      canvas.drawLine(
        Offset(pad.left, inner.bottom),
        Offset(pad.right, inner.bottom),
        coverFace,
      );
    }

    // The mesh in the bottom of the pad: the bars running across the cut as
    // circles on the cover. No spacing in the design means no bars at all - the
    // call-out reads T— and the pad stays empty. A single line drawn across the
    // pad at the bar level was a layer the design never placed.
    final rad = math.max(1.8, (barDia ?? 0) / 2 / 1000.0 * s);
    final yBar = pad.bottom - (c + (barDia ?? 0) / 1000.0 / 2) * s;
    final bars = footingMeshBars(
      sizeBM: sizeB,
      coverMm: cover,
      barDiaMm: barDia,
      spacingMm: spacingB,
    );
    final hasMesh = bars.isNotEmpty;
    for (final b in bars) {
      canvas.drawCircle(
        Offset(pad.left + b.xMm / 1000.0 * s, pad.bottom - b.yMm / 1000.0 * s),
        rad,
        barP,
      );
    }

    // B under the pad, t at its right, the cover from the face to the bar.
    final by = pad.bottom + 14;
    canvas.drawLine(Offset(pad.left, by), Offset(pad.right, by), dim);
    for (final x in [pad.left, pad.right]) {
      canvas.drawLine(Offset(x - 3, by + 3), Offset(x + 3, by - 3), dim);
    }
    _text(
      canvas,
      'B = ${sizeB.toStringAsFixed(2)} m',
      Offset(pad.center.dx, by + 10),
    );

    final tx = pad.right + 12;
    canvas.drawLine(Offset(tx, pad.top), Offset(tx, pad.bottom), dim);
    for (final y in [pad.top, pad.bottom]) {
      canvas.drawLine(Offset(tx - 3, y + 3), Offset(tx + 3, y - 3), dim);
    }
    _text(
      canvas,
      't = ${thickness.toStringAsFixed(0)}',
      Offset(tx + 12, pad.center.dy),
      rotate: -math.pi / 2,
    );

    // The cover, from the concrete face to the bar, under the B dimension and
    // sharing its left-hand extension line. Its lines start at the pad's own
    // face: a dimension whose extension lines begin below another dimension
    // reads as a bracket lying next to the drawing, not a distance on it.
    final cy = pad.bottom + 32;
    final cx0 = pad.left + c * s, cx1 = pad.left;
    canvas.drawLine(Offset(cx0, pad.bottom + 2), Offset(cx0, cy + 3), dim);
    canvas.drawLine(Offset(cx1, pad.bottom + 2), Offset(cx1, cy + 3), dim);
    canvas.drawLine(Offset(cx0, cy), Offset(cx1, cy), dim);
    for (final x in [cx0, cx1]) {
      canvas.drawLine(Offset(x - 3, cy + 3), Offset(x + 3, cy - 3), dim);
    }
    _text(
      canvas,
      cover == null ? 'c = —' : 'c = ${cover!.toStringAsFixed(0)}',
      Offset(cx1 - 6, cy),
      alignRight: true,
    );

    // The column's own width, over the stub: c1, the dimension a fixer checks
    // the starter bars against. It is the column the pad was designed for, and
    // it is drawn where the column is, not beside the pad.
    final c1y = stub.top - 12;
    canvas.drawLine(Offset(stub.left, c1y), Offset(stub.right, c1y), dim);
    for (final x in [stub.left, stub.right]) {
      canvas.drawLine(Offset(x - 3, c1y + 3), Offset(x + 3, c1y - 3), dim);
    }
    _text(
      canvas,
      'c1 = ${columnB.toStringAsFixed(0)}',
      Offset(stub.center.dx, c1y - 9),
    );

    // The mesh call-out, on a leader that lands on the bar row it names. With
    // no steel in the design it prints T— and points at nothing.
    final meshCall = _meshCallout(barDia, spacingB);
    // Above the pad, on the right: the t dimension and its label hold the
    // right-hand side, and a call-out placed there lands on them.
    final callAt = Offset(pad.right + 4, pad.top - 16);
    final tp = _tp(meshCall, DrawingInk.tCallout)..layout();
    tp.paint(canvas, callAt);
    if (hasMesh) {
      canvas.drawLine(
        Offset(callAt.dx, callAt.dy + tp.height),
        Offset(pad.right - c * s - 2, yBar),
        dim,
      );
    }
  }

  /// T16@150, or T— when the design holds no steel for this pad.
  static String _meshCallout(double? dia, double? spacing) {
    if (dia == null || dia <= 0) return 'T—';
    if (spacing == null || spacing <= 0) return 'T${dia.toStringAsFixed(0)}';
    return 'T${dia.toStringAsFixed(0)}@${spacing.toStringAsFixed(0)}';
  }

  Paint _stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = c;

  TextPainter _tp(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        letterSpacing: track(0.4),
        fontWeight: FontWeight.w600,
        color: ink.text,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    bool alignRight = false,
  }) {
    final tp = _tp(text, DrawingInk.tDim)..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(
      canvas,
      Offset(alignRight ? -tp.width : -tp.width / 2, -tp.height / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SectionPainter old) =>
      old.sizeB != sizeB ||
      old.columnB != columnB ||
      old.thickness != thickness ||
      old.spacingB != spacingB ||
      old.barDia != barDia ||
      old.cover != cover;
}
