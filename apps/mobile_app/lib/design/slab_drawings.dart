// A slab drawn as a cut: the plate hatched, the main bars on the bottom layer,
// the cover and the thickness dimensioned the way a sheet dimensions them.

import 'dart:math' as math;

import '../design/tokens.dart';

import 'package:material_ui/material_ui.dart';

import '../levels.dart';
import 'drawing_ink.dart';

/// Which slab the section is of. The four types do not look the same in a cut,
/// and a section that draws a solid plate for a ribbed floor is a section of
/// another slab.
enum SlabSectionType {
  /// A solid plate: one bar layer bottom, one over the supports.
  solid,

  /// Ribbed or hollow-block: a flange over blocks, carried by ribs.
  ribbed,

  /// Paneled: in a cut it is the ribbed floor, so the sheet draws its plan and
  /// this painter draws the ribbed section rather than a second, invented one.
  paneled,

  /// Flat slab: a solid plate with a drop panel round the column.
  flat,
}

/// A slab drawn as a cut: the plate hatched, its bars at their own cover, the
/// thickness dimensioned, the beams it bears on at its two ends, and - where the
/// type has them - the ribs, the blocks or the drop panel.
///
/// The section is thin: a 200 mm plate over a 6 m span drawn to one scale is a
/// line. So the vertical scale is multiplied and the drawing says so, under the
/// section, in the same ink as the dimensions. An unlabelled exaggeration is the
/// reader measuring a depth off a drawing that does not have it.
class SlabSectionDrawing extends StatelessWidget {
  const SlabSectionDrawing({
    super.key,
    required this.thicknessMm,
    required this.coverMm,
    required this.barDiaMm,
    this.spacingMm,
    this.spanMm,
    this.beamWidthMm,
    this.beamDepthMm,
    this.topDiaMm,
    this.topSpacingMm,
    this.type = SlabSectionType.solid,
    this.ribWidthMm,
    this.ribSpacingMm,
    this.flangeThicknessMm,
    this.dropPanelWidthMm,
    this.columnWidthMm,
    this.verticalScale = 3.3,
    this.levels,
    this.storeyLevelM,
  });

  final double thicknessMm;

  /// The cover the bars sit on. Null when the design holds no cover: the cover
  /// dimension then reads a dash and no cover line is drawn.
  final double? coverMm;

  final double barDiaMm;

  /// Null when the screen does not compute a spacing; the drawing then shows
  /// the bars without inventing one.
  final double? spacingMm;

  /// The span, drawn as the letter L. The number is not printed on the drawing:
  /// a span is a plan dimension, and a section that prints it invites the reader
  /// to scale the drawing along its length.
  final double? spanMm;

  final double? beamWidthMm, beamDepthMm;

  /// The steel over the support: the top layer at each end.
  final double? topDiaMm, topSpacingMm;

  final SlabSectionType type;

  final double? ribWidthMm, ribSpacingMm, flangeThicknessMm;
  final double? dropPanelWidthMm, columnWidthMm;

  /// How much taller the section is drawn than its true depth. 1 draws it true,
  /// which on a slab is a line.
  final double verticalScale;

  /// The project's levels and the soffit of the storey this slab is on. A slab
  /// repeats on every floor, so the level names the floor it belongs to.
  final Levels? levels;

  /// The storey's own level: the slab's top is poured there, and its soffit is
  /// that level less the thickness drawn here.
  final double? storeyLevelM;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _SlabPainter(
        ink: DrawingInk.of(context),
        t: thicknessMm,
        cover: coverMm,
        barDia: barDiaMm,
        spacing: spacingMm,
        span: spanMm,
        beamW: beamWidthMm,
        beamD: beamDepthMm,
        topDia: topDiaMm,
        topSpacing: topSpacingMm,
        type: type,
        ribW: ribWidthMm,
        ribS: ribSpacingMm,
        flange: flangeThicknessMm,
        dropW: dropPanelWidthMm,
        columnW: columnWidthMm,
        vScale: verticalScale,
        levels: levels,
        storeyLevelM: storeyLevelM,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _SlabPainter extends CustomPainter {
  _SlabPainter({
    required this.ink,
    required this.t,
    required this.cover,
    required this.barDia,
    required this.spacing,
    required this.span,
    required this.beamW,
    required this.beamD,
    required this.topDia,
    required this.topSpacing,
    required this.type,
    required this.ribW,
    required this.ribS,
    required this.flange,
    required this.dropW,
    required this.columnW,
    this.levels,
    this.storeyLevelM,
    required this.vScale,
  });

  final DrawingInk ink;
  final double t;
  final double? cover;
  final double barDia;
  final double? spacing;
  final double? span, beamW, beamD, topDia, topSpacing;
  final SlabSectionType type;
  final double? ribW, ribS, flange, dropW, columnW;
  final double vScale;
  final Levels? levels;
  final double? storeyLevelM;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final topLevel = storeyLevelM;
    final soffit = topLevel == null ? null : topLevel - t / 1000.0;
    const left = 42.0;
    // The level marks go beyond the right-hand dimension chain.
    final right = topLevel == null ? 30.0 : 120.0;
    const top = 34.0, bottom = 62.0;
    final k = vScale <= 0 ? 1.0 : vScale;

    // The horizontal scale comes from the span when the design has one, so the
    // beams sit at their own width and the plate is as long as the span is.
    final beamsKnown = beamW != null && beamD != null;
    final spanMm = span;
    final availW = math.max(40.0, size.width - left - right);
    final beamWpx = beamsKnown
        ? math.max(10.0, beamW! * (availW / (spanMm ?? 6000)) * 0.5)
        : 0.0;
    final plateW = math.max(40.0, availW - 2 * beamWpx);

    // Vertical: the plate's true depth times the exaggeration, fitted.
    final availH = math.max(20.0, size.height - top - bottom);
    final plateH = math.min(t * k * 0.30, availH * 0.55);
    final sV = plateH / t; // px per mm, vertically
    final sH = spanMm == null ? 1.0 : plateW / spanMm;

    final plateTop = top + (availH - plateH) / 2 - 8;
    final plate = Rect.fromLTWH(left + beamWpx, plateTop, plateW, plateH);

    final face = _stroke(ink.face, DrawingInk.wFace);
    final hatch = _stroke(ink.hatch, DrawingInk.wHatch);
    final dim = _stroke(ink.dim, DrawingInk.wDim);
    final coverInk = _stroke(ink.cover, DrawingInk.wCover);
    final barP = Paint()..color = ink.mainBar;

    // The beams the plate bears on: drawn at the span's own horizontal scale,
    // their top face level with the plate's top face.
    if (beamsKnown) {
      final dPx = math.min(beamD! * sH, availH - plateH - 6);
      for (final x in [plate.left - beamWpx, plate.right]) {
        final br = Rect.fromLTWH(x, plate.top, beamWpx, math.max(8.0, dPx));
        _hatchRect(canvas, br, hatch);
        canvas.drawRect(br, face);
      }
    }

    _hatchRect(canvas, plate, hatch);
    canvas.drawRect(plate, face);

    // The slab's own levels, at the two faces the design pours.
    if (levels != null) {
      paintDatumLine(canvas, ink, levels, y: size.height - 14);
      paintLevelMark(
        canvas,
        ink,
        x: plate.right + 46,
        y: plate.top,
        levelM: topLevel,
        textOnRight: true,
      );
      paintLevelMark(
        canvas,
        ink,
        x: plate.right + 46,
        y: plate.bottom,
        levelM: soffit,
        textOnRight: true,
      );
    }

    // The type's own shape, inside the plate's own outline.
    switch (type) {
      case SlabSectionType.ribbed:
      case SlabSectionType.paneled:
        _ribbed(canvas, plate, face, hatch);
      case SlabSectionType.flat:
        _flatSlab(canvas, plate, face);
      case SlabSectionType.solid:
        break;
    }

    // The cover, top and bottom, where the design states one.
    final cv = cover;
    if (cv != null) {
      canvas.drawLine(
        Offset(plate.left, plate.top + cv * sV),
        Offset(plate.right, plate.top + cv * sV),
        coverInk,
      );
      canvas.drawLine(
        Offset(plate.left, plate.bottom - cv * sV),
        Offset(plate.right, plate.bottom - cv * sV),
        coverInk,
      );
    }

    // The bottom layer along the span, on the cover, at the design's spacing.
    final bottomY = plate.bottom - ((cv ?? 0) + barDia / 2) * sV;
    final rad = math.max(2.0, barDia / 2 * sV);
    final sMm = spacing;
    if (sMm != null && sMm > 0 && sH > 0) {
      for (var x = plate.left + 6; x <= plate.right - 4; x += sMm * sH) {
        canvas.drawCircle(Offset(x, bottomY), rad, barP);
      }
    } else {
      // No spacing: the bars are drawn at the layer's level, evenly, and the
      // call-out prints the diameter alone rather than an invented spacing.
      const n = 9;
      for (var i = 1; i < n; i++) {
        canvas.drawCircle(
          Offset(plate.left + plate.width * i / n, bottomY),
          rad,
          barP,
        );
      }
    }

    // The steel over the support: the top layer at each end, as long as the
    // negative moment needs it - a quarter of the span each side, which is the
    // length a sheet draws when the design does not state one, and it says so.
    final td = topDia;
    if (td != null && td > 0) {
      final topY = plate.top + ((cv ?? 0) + td / 2) * sV;
      final overhang = math.min(plate.width * 0.25, plate.width / 2);
      final step = (topSpacing ?? spacing ?? 0) > 0
          ? (topSpacing ?? spacing)! * sH
          : plate.width / 6;
      for (final end in [plate.left, plate.right - overhang]) {
        for (var x = end + 4; x <= end + overhang; x += math.max(8.0, step)) {
          canvas.drawCircle(Offset(x, topY), math.max(2.0, td / 2 * sV), barP);
        }
      }
    }

    // t at the left, c at the right, the span as the letter L below.
    final tx = plate.left - 16;
    canvas.drawLine(Offset(tx, plate.top), Offset(tx, plate.bottom), dim);
    for (final y in [plate.top, plate.bottom]) {
      canvas.drawLine(Offset(tx - 4, y), Offset(tx + 4, y), dim);
    }
    _label(
      canvas,
      't = ${_n(t)}',
      Offset(tx - 12, plate.center.dy),
      rotate: -math.pi / 2,
    );

    if (cv != null) {
      final cx = plate.right + 12;
      canvas.drawLine(
        Offset(cx, plate.bottom - cv * sV),
        Offset(cx, plate.bottom),
        dim,
      );
      for (final y in [plate.bottom - cv * sV, plate.bottom]) {
        canvas.drawLine(Offset(cx - 4, y), Offset(cx + 4, y), dim);
      }
      _label(
        canvas,
        'c = ${_n(cv)}',
        Offset(cx + 12, plate.bottom - cv * sV / 2),
        rotate: -math.pi / 2,
      );
    } else {
      _label(canvas, 'c = —', Offset(plate.right + 18, plate.bottom));
    }

    final ly = plate.bottom + 18;
    canvas.drawLine(Offset(plate.left, ly), Offset(plate.right, ly), dim);
    for (final x in [plate.left, plate.right]) {
      canvas.drawLine(Offset(x - 4, ly - 4), Offset(x + 4, ly + 4), dim);
      canvas.drawLine(Offset(x, plate.bottom + 2), Offset(x, ly + 4), dim);
    }
    _label(canvas, 'L', Offset(plate.center.dx, ly + 10));

    // The call-outs: the bottom layer, the top layer when there is one.
    final bottomCall = sMm != null && sMm > 0
        ? 'T${_n(barDia)}@${_n(sMm)}'
        : 'T${_n(barDia)}';
    _callout(
      canvas,
      bottomCall,
      Offset(plate.left, plate.bottom + 34),
      Offset(plate.left + 24, plate.bottom + 30),
      Offset(plate.left + 24, bottomY + rad),
    );
    if (td != null && td > 0) {
      final topCall = (topSpacing ?? 0) > 0
          ? 'T${_n(td)}@${_n(topSpacing!)}'
          : 'T${_n(td)}';
      _callout(
        canvas,
        topCall,
        Offset(plate.right - 52, plate.top - 14),
        Offset(plate.right - 30, plate.top - 8),
        Offset(plate.right - 24, plate.top + ((cv ?? 0) + td / 2) * sV),
      );
    }

    // The exaggeration, written under the section. Without it the depth on the
    // drawing is a depth the section does not have.
    if (k > 1.001) {
      _label(
        canvas,
        'vertical scale x${k.toStringAsFixed(1)}',
        Offset(plate.center.dx, plate.bottom + 52),
        small: true,
      );
    }
  }

  /// Ribbed and paneled: a flange over blocks, carried by ribs at the design's
  /// spacing and width. A value the design does not hold is not drawn at a
  /// guess: the ribs then take a share of the width and the note says the
  /// spacing is a dash.
  void _ribbed(Canvas canvas, Rect plate, Paint face, Paint hatch) {
    // The flange is the plate's own top; its thickness is the design's when it
    // states one, and a share of the drawn depth when it does not, because a
    // ribbed floor drawn as a plain plate is a different floor.
    final f = flange;
    final fPx = (f != null && f > 0 && t > 0)
        ? math.max(3.0, plate.height * (f / t))
        : plate.height * 0.35;
    final flangeRect = Rect.fromLTWH(plate.left, plate.top, plate.width, fPx);
    final ribWidthPx = (ribW != null && ribW! > 0 && ribS != null && ribS! > 0)
        ? math.max(3.0, plate.width * (ribW! / ribS!))
        : math.max(4.0, plate.width / 14);
    // The clear gap between two ribs, at the span's own horizontal scale. With
    // no span in the design the ribs are spread evenly instead.
    final gap = (ribS != null && ribS! > 0 && span != null && span! > 0)
        ? math.max(
            ribWidthPx * 2,
            (ribS! - (ribW ?? 0)) * (plate.width / span!),
          )
        : 0.0;
    // Blocks between the ribs: drawn as empty boxes, which is what a block is.
    final body = Rect.fromLTRB(
      plate.left,
      plate.top + fPx,
      plate.right,
      plate.bottom,
    );
    final step = gap > 0 ? gap + ribWidthPx : plate.width / 5;
    for (var x = plate.left; x + ribWidthPx <= plate.right + 0.1; x += step) {
      final rib = Rect.fromLTWH(x, body.top, ribWidthPx, body.height);
      _hatchRect(canvas, rib, hatch);
      canvas.drawRect(rib, face);
    }
    canvas.drawRect(flangeRect, face);
    if (ribS == null || ribS! <= 0) {
      // No rib spacing in the design: the ribs are drawn as a share of the
      // width and the call-out says the spacing is a dash, so the drawing does
      // not pass a share off as a spacing.
      _callout(
        canvas,
        'ribs —',
        Offset(plate.right + 6, body.top + 4),
        Offset(plate.right + 4, body.top + 8),
        Offset(plate.right - 6, body.center.dy),
      );
    }
  }

  /// Flat slab: the drop panel round the column, its outline dashed because it
  /// is above the cut, and the column under it.
  void _flatSlab(Canvas canvas, Rect plate, Paint face) {
    final w = dropW;
    final cw = columnW;
    final dash = _stroke(ink.dim, DrawingInk.wDim);
    if (cw != null && cw > 0 && span != null && span! > 0) {
      final colPx = math.max(6.0, plate.width * (cw / span!));
      final col = Rect.fromCenter(
        center: Offset(plate.center.dx, plate.bottom),
        width: colPx,
        height: 22,
      );
      _hatchRect(canvas, col, _stroke(ink.hatch, DrawingInk.wHatch));
      canvas.drawRect(col, face);
      if (w != null && w > 0) {
        final dpPx = math.max(colPx + 8, plate.width * (w / span!));
        final dp = Rect.fromCenter(
          center: Offset(plate.center.dx, plate.top),
          width: dpPx,
          height: math.max(6.0, plate.height * 0.5),
        );
        _dashedRect(canvas, dp, dash);
        _callout(
          canvas,
          'drop panel',
          Offset(dp.right + 6, dp.top - 10),
          Offset(dp.right + 4, dp.top - 6),
          Offset(dp.right - 2, dp.center.dy),
        );
      } else {
        _callout(
          canvas,
          'drop panel —',
          Offset(plate.center.dx + colPx, plate.top - 16),
          Offset(plate.center.dx + colPx / 2, plate.top - 12),
          Offset(plate.center.dx + colPx / 2, plate.top),
        );
      }
    }
  }

  void _hatchRect(Canvas canvas, Rect r, Paint hatch) {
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
  }

  void _dashedRect(Canvas canvas, Rect r, Paint p) {
    const dash = 5.0, gap = 4.0;
    void run(Offset a, Offset b) {
      final total = (b - a).distance;
      if (total <= 0) return;
      final dir = (b - a) / total;
      for (var d = 0.0; d < total; d += dash + gap) {
        canvas.drawLine(a + dir * d, a + dir * math.min(d + dash, total), p);
      }
    }

    run(r.topLeft, r.topRight);
    run(r.topRight, r.bottomRight);
    run(r.bottomRight, r.bottomLeft);
    run(r.bottomLeft, r.topLeft);
  }

  String _n(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  Paint _stroke(Color c, double w) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..color = c;

  TextPainter _tp(String text, double size) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        letterSpacing: track(0.8),
        fontWeight: FontWeight.w600,
        color: ink.text,
      ),
    ),
    textDirection: TextDirection.ltr,
  );

  void _label(
    Canvas canvas,
    String text,
    Offset at, {
    double rotate = 0,
    bool small = false,
  }) {
    final tp = _tp(text, small ? DrawingInk.tDim : DrawingInk.tCallout)
      ..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    if (rotate != 0) canvas.rotate(rotate);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _callout(Canvas canvas, String text, Offset at, Offset from, Offset to) {
    final tp = _tp(text, DrawingInk.tCallout)..layout();
    tp.paint(canvas, at);
    canvas.drawLine(from, to, _stroke(ink.dim, DrawingInk.wDim));
  }

  @override
  bool shouldRepaint(covariant _SlabPainter old) =>
      old.t != t ||
      old.cover != cover ||
      old.barDia != barDia ||
      old.spacing != spacing ||
      old.span != span ||
      old.beamD != beamD ||
      old.type != type ||
      old.vScale != vScale ||
      old.ink.face != ink.face;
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

  final double bMm, hMm;

  /// The cover the cage sits on. Null when the screen holds no cover: the
  /// drawing then prints `c = —` and draws no cover or link line, because a line
  /// drawn at an invented distance is a distance the design never stated.
  final double? coverMm;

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
  final double b, h, barDia, linkDia;
  final double? cover;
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
    for (
      var x = r.left - r.height;
      x < r.right + r.height;
      x += DrawingInk.hatchPitch
    ) {
      canvas.drawLine(Offset(x, r.bottom), Offset(x + r.height, r.top), hatch);
    }
    canvas.restore();
    canvas.drawRect(r, face);

    // The cover face, then the link half a link inside it, then the bars at
    // their own diameter. With no cover in the design there is no cover line
    // and no link line: the two distances that place them are unknown, and the
    // drawing says so instead of placing them at a guess.
    final cv = cover;
    final coverP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DrawingInk.wCover
      ..color = ink.cover;
    Rect? t;
    if (cv != null) {
      canvas.drawRect(r.deflate(cv * s), coverP);
      t = Rect.fromLTRB(
        r.left + (cv + linkDia / 2) * s,
        r.top + (cv + linkDia / 2) * s,
        r.right - (cv + linkDia / 2) * s,
        r.bottom - (cv + linkDia / 2) * s,
      );
      canvas.drawRect(t, linkP);
    }

    final inset = ((cv ?? 0) + linkDia + barDia / 2) * s;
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
    // where its number has room. No cover in the design means no dimension
    // line and a dash: the bracket would otherwise measure a distance nobody
    // stated.
    final cy = r.bottom + 40;
    final cvNow = cover;
    if (cvNow != null) {
      final cx0 = r.right - cvNow * s, cx1 = r.right;
      // The extension lines start below the b dimension so the two never cross.
      canvas.drawLine(Offset(cx0, by + 6), Offset(cx0, cy + 3), dimP);
      canvas.drawLine(Offset(cx1, by + 6), Offset(cx1, cy + 3), dimP);
      canvas.drawLine(Offset(cx0, cy), Offset(cx1, cy), dimP);
      canvas.drawLine(Offset(cx0 - 3, cy + 3), Offset(cx0 + 3, cy - 3), dimP);
      canvas.drawLine(Offset(cx1 - 3, cy + 3), Offset(cx1 + 3, cy - 3), dimP);
    }
    _text(
      canvas,
      cvNow == null ? 'c = —' : 'c = ${_n(cvNow)}',
      Offset(r.right + 8, cy - 10),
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
    final linkTarget = t;
    _callout(canvas, _linkCallout, Offset(r.right + 10, 12), [
      Offset(r.right + 6, 16),
      linkTarget == null
          ? Offset(r.right - 2, r.top + 4)
          : Offset(linkTarget.right, linkTarget.top + 2),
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
        fontSize: size,
        letterSpacing: track(0.4),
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
