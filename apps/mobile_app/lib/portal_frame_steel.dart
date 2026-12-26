// The steel of the rigid frame's joint, drawn: the column's bars running on
// through the joint into the beam, the beam's top bars crossing it, the hoops
// the clause puts inside it, and the cover every one of them is held at.
//
// The elevation above this drawing says what the frame is made of - two member
// sizes, two dimensions, the two loads. It cannot say what holds the two
// members together, because steel is not visible in an elevation of concrete.
// This is the other half: a vertical section through the joint, at one scale,
// with every bar where the engine put it and every length the engine computed
// written on the line it belongs to.
//
// Three rules, the same ones the rest of the screen keeps:
//
//   - Every number is the engine's or an input the reader typed. The bar counts
//     are the engine's required area divided by the area of the bar the reader
//     entered - the schedule's arithmetic, not a second design.
//   - One scale for the whole drawing. A bar is drawn at the thickness it has,
//     the cover at the depth it has, the member depths at theirs, so the
//     picture answers "does it fit" before a number is read.
//   - No label is written on a line. Every number sits in clear space with a
//     leader or a dimension line of its own: a label across a line is a number
//     the reader has to reconstruct, and one such label on this screen was
//     already struck through by the edge it was written on.
//
// What the drawing is for: 6-6 defines the joint as the part of the column
// inside the beam's depth, and the continuous cage is why the frame is one
// element rather than a beam resting on two columns. The anchorage the column
// bar needs (L_d, 4-2-5-4) against what the joint offers is the number that
// decides whether that is true, and it is the number this drawing puts in the
// reader's eye.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'portal_frame_engine.dart';

/// The colours the steel drawing is drawn in, passed in so the screen keeps its
/// palette and this file keeps no colour of its own.
class PortalSteelColors {
  const PortalSteelColors({
    required this.bars,
    required this.ties,
    required this.concrete,
    required this.line,
    required this.text,
    required this.accent,
    required this.background,
  });

  /// The longitudinal bars: the steel the joint is about.
  final Color bars;

  /// The hoops and the stirrups: steel that holds the bars where they are.
  final Color ties;

  /// The concrete, filled so the bars read as inside something.
  final Color concrete;

  /// Dimension lines and the concrete's outline.
  final Color line;

  /// The numbers on the dimensions.
  final Color text;

  /// The anchorage: the one length on the drawing that decides a verdict.
  final Color accent;

  final Color background;
}

/// Everything the joint drawing shows, taken from the design and the inputs.
///
/// It is a view of [PortalFrameDesign], not a second design: the bar diameters
/// are the reader's inputs, the lengths, the hoop spacing, the hoop count and
/// the beam's stirrup spacing are the engine's, and the counts are the engine's
/// required area over one bar's area.
class PortalJointSteel {
  const PortalJointSteel({
    required this.beamWidthMm,
    required this.beamDepthMm,
    required this.columnWidthMm,
    required this.columnDepthMm,
    required this.coverMm,
    required this.topBarMm,
    required this.bottomBarMm,
    required this.stirrupMm,
    required this.columnBarMm,
    required this.columnFaceBars,
    required this.columnSideBars,
    required this.hoopDiaMm,
    required this.hoopSpacingMm,
    required this.hoopCount,
    required this.beamStirrupSpacingMm,
    required this.beamStirrupDiaMm,
    required this.columnBarLdMm,
    required this.columnBarAvailableMm,
    required this.columnBarAnchored,
    required this.beamTopAvailableMm,
    required this.beamTopLdReducedMm,
    required this.beamTopAnchored,
    required this.beamTopBars,
    required this.beamBottomBars,
    required this.beamTopAreaMm2,
    required this.beamBottomAreaMm2,
  });

  factory PortalJointSteel.of(PortalFrameDesign d) {
    final topArea = math.pi * d.input.topBarMm * d.input.topBarMm / 4;
    final bottomArea = math.pi * d.input.bottomBarMm * d.input.bottomBarMm / 4;
    // The engine asks for an area; a schedule asks for a count of the bar the
    // reader entered. Two bars is the floor any beam is detailed with, and a
    // count above twelve is a bar size problem, not a count to print.
    int count(double requiredMm2, double oneBarMm2) =>
        (requiredMm2 / math.max(oneBarMm2, 1e-6)).ceil().clamp(2, 12);
    return PortalJointSteel(
      beamWidthMm: d.input.beamWidthMm,
      beamDepthMm: d.input.beamDepthMm,
      columnWidthMm: d.input.columnWidthMm,
      columnDepthMm: d.input.columnDepthMm,
      coverMm: d.input.coverMm,
      topBarMm: d.input.topBarMm,
      bottomBarMm: d.input.bottomBarMm,
      stirrupMm: d.input.stirrupMm,
      columnBarMm: d.input.columnBarMm,
      columnFaceBars: d.input.columnFaceBars,
      columnSideBars: d.input.columnSideBars,
      hoopDiaMm: d.hoops.diaMm,
      hoopSpacingMm: d.hoops.spacingMm,
      hoopCount: d.hoops.count,
      beamStirrupSpacingMm: d.beam.tie.spacingEndMm,
      beamStirrupDiaMm: d.beam.tie.diaMm,
      columnBarLdMm: d.continuity.columnBarLdMm,
      columnBarAvailableMm: d.continuity.columnBarAvailableMm,
      columnBarAnchored: d.continuity.columnBarAnchored,
      beamTopAvailableMm: d.continuity.beamTopAvailableMm,
      beamTopLdReducedMm: d.continuity.beamTopLdReducedMm,
      beamTopAnchored: d.continuity.beamTopAnchored,
      beamTopBars: count(d.beam.asNegLeft, topArea),
      beamBottomBars: count(d.beam.asPos, bottomArea),
      beamTopAreaMm2: d.beam.asNegLeft,
      beamBottomAreaMm2: d.beam.asPos,
    );
  }

  final double beamWidthMm, beamDepthMm, columnWidthMm, columnDepthMm;
  final double coverMm;
  final double topBarMm, bottomBarMm, stirrupMm, columnBarMm;
  final int columnFaceBars, columnSideBars;
  final double hoopDiaMm, hoopSpacingMm;
  final int hoopCount;
  final double beamStirrupSpacingMm, beamStirrupDiaMm;
  final double columnBarLdMm, columnBarAvailableMm;
  final bool columnBarAnchored;
  final double beamTopAvailableMm, beamTopLdReducedMm;
  final bool beamTopAnchored;
  final int beamTopBars, beamBottomBars;
  final double beamTopAreaMm2, beamBottomAreaMm2;

  /// The column bar's centre from the column's face: cover, then the hoop, then
  /// half the bar. Geometry, and the reason the cover dimension on the drawing
  /// is the cover and not the bar's position.
  double get columnBarInsetMm => coverMm + hoopDiaMm + columnBarMm / 2;

  /// The beam bar's centre from the beam's face: cover, then the stirrup, then
  /// half the bar.
  double get beamBarInsetMm => coverMm + stirrupMm + topBarMm / 2;

  /// What the joint offers the column bar, mm: the engine's number, and the
  /// length the drawing dimensions. It is measured to the top cover line,
  /// which is the geometric bound - the bar itself stops under the beam's top
  /// bars, because that is where the concrete's steel ends.
  double get columnBarReachMm =>
      math.min(columnBarAvailableMm, beamDepthMm - coverMm);

  /// How far the column bar is drawn, mm: to the underside of the beam's top
  /// bars. A bar drawn to the cover line would be drawn through them, and a bar
  /// drawn short of them would be a bar with a gap nobody explained.
  double get columnBarDrawnMm =>
      math.min(columnBarReachMm, beamDepthMm - beamBarInsetMm - topBarMm / 2);
}

/// A vertical section through the joint: the column, the beam, and the steel
/// that makes them one element.
class PortalJointSteelPainter extends CustomPainter {
  PortalJointSteelPainter({required this.steel, required this.colors});

  final PortalJointSteel steel;
  final PortalSteelColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final s = steel;
    // Margins: the left carries the anchorage dimension and its number, the
    // right the beam's depth, the top the beam bars' callout, the bottom the
    // column's depth and the break.
    const left = 46.0, right = 34.0, top = 26.0, bottom = 32.0;
    final availW = size.width - left - right;
    final availH = size.height - top - bottom;
    if (availW <= 40 || availH <= 60) return;

    // The column is drawn as a stub under the joint, cut with a break line: the
    // drawing is about the joint, and the column's height is on the elevation.
    final stubMm = math.max(180.0, s.beamDepthMm * 0.45);
    final scale = math.min(
      availH / (s.beamDepthMm + stubMm),
      availW / s.columnDepthMm,
    );

    final colW = s.columnDepthMm * scale;
    final beamH = s.beamDepthMm * scale;
    final stubH = stubMm * scale;

    final cx = left + availW / 2;
    final yBeamTop = top + (availH - (beamH + stubH)) / 2;
    final ySoffit = yBeamTop + beamH;
    final yBottom = ySoffit + stubH;

    // The beam runs the full width of the drawing: it is a member crossing a
    // column, and a beam drawn only a little wider than the column reads as a
    // box on a box. What is cut is the bay, not the joint.
    final beamRect = Rect.fromLTRB(
      left - 12,
      yBeamTop,
      size.width - right + 4,
      ySoffit,
    );
    final colRect = Rect.fromLTRB(
      cx - colW / 2,
      ySoffit,
      cx + colW / 2,
      yBottom,
    );

    final concreteBeam = Paint()
      ..color = colors.concrete.withValues(alpha: 0.14);
    final concreteColumn = Paint()
      ..color = colors.concrete.withValues(alpha: 0.28);
    final outline = Paint()
      ..color = colors.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    canvas.drawRect(beamRect, concreteBeam);
    canvas.drawRect(colRect, concreteColumn);
    canvas.drawRect(beamRect, outline);
    canvas.drawRect(colRect, outline);

    // The joint itself, 6-6: the part of the column inside the beam's depth,
    // shaded and outlined so the reader sees the definition and not a guess.
    final jointRect = Rect.fromLTRB(
      colRect.left,
      yBeamTop,
      colRect.right,
      ySoffit,
    );
    canvas.drawRect(
      jointRect,
      Paint()..color = colors.accent.withValues(alpha: 0.13),
    );
    canvas.drawRect(
      jointRect,
      Paint()
        ..color = colors.accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    // The column is cut, and says so: two ticks at the break.
    final breakPaint = Paint()
      ..color = colors.line
      ..strokeWidth = 1.1;
    for (final x in [colRect.left, colRect.right]) {
      canvas.drawLine(
        Offset(x - 5, yBottom - 4),
        Offset(x + 5, yBottom + 4),
        breakPaint,
      );
    }

    // ---- The steel ----
    final barPaint = Paint()
      ..color = colors.bars
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;
    final tiePaint = Paint()
      ..color = colors.ties
      ..style = PaintingStyle.stroke;
    double barWidth(double diaMm) => math.max(2.2, diaMm * scale);

    final insetCol = s.columnBarInsetMm * scale;
    final barXs = [colRect.left + insetCol, colRect.right - insetCol];
    final insetBeam = s.beamBarInsetMm * scale;
    final yTopBar = yBeamTop + insetBeam;
    final yBotBar = ySoffit - insetBeam;
    final yBarTop = ySoffit - s.columnBarDrawnMm * scale;
    // The top cover line: where the offered length is measured to, drawn so the
    // dimension ends on something the reader can see.
    final yCoverLine = yBeamTop + s.coverMm * scale;
    final coverLine = Paint()
      ..color = colors.line.withValues(alpha: 0.55)
      ..strokeWidth = 0.8;
    for (var x = colRect.left; x < colRect.right; x += 6) {
      canvas.drawLine(
        Offset(x, yCoverLine),
        Offset(math.min(x + 3, colRect.right), yCoverLine),
        coverLine,
      );
    }

    // The beam's top bars: continuous through the joint, at their cover.
    barPaint.strokeWidth = barWidth(s.topBarMm);
    canvas.drawLine(
      Offset(beamRect.left + 2, yTopBar),
      Offset(beamRect.right - 2, yTopBar),
      barPaint,
    );

    // The beam's bottom bars: they stop at the column's face, which is where
    // the beam's own steel ends and the column's carries on.
    barPaint.strokeWidth = barWidth(s.bottomBarMm);
    canvas.drawLine(
      Offset(beamRect.left + 2, yBotBar),
      Offset(colRect.left - 1, yBotBar),
      barPaint,
    );
    canvas.drawLine(
      Offset(colRect.right + 1, yBotBar),
      Offset(beamRect.right - 2, yBotBar),
      barPaint,
    );

    // The beam's stirrups beside the joint, at the spacing the engine gave the
    // support zone. They are drawn over the bars, as a tie is outside them.
    final stirrupStep = math.max(4.0, s.beamStirrupSpacingMm * scale);
    tiePaint.strokeWidth = math.max(1.2, s.beamStirrupDiaMm * scale);
    // The first tie sits beside the column's face, not one whole spacing away
    // from the drawing's edge: measured from the edge, the first tie landed on
    // the concrete's own outline and could not be seen at all.
    for (var x = colRect.left - 10; x > beamRect.left + 8; x -= stirrupStep) {
      canvas.drawLine(Offset(x, yTopBar), Offset(x, yBotBar), tiePaint);
    }
    for (var x = colRect.right + 10; x < beamRect.right - 8; x += stirrupStep) {
      canvas.drawLine(Offset(x, yTopBar), Offset(x, yBotBar), tiePaint);
    }

    // The column's bars: two lines, the near and the far face of the column,
    // each at its cover. They run from the stub up through the joint into the
    // beam, which is the whole point of the drawing.
    barPaint.strokeWidth = barWidth(s.columnBarMm);
    for (final x in barXs) {
      // The bar stops under the beam's top bars. Whether that is enough is the
      // engine's question, answered in numbers under this drawing - L_d against
      // what the joint offers - so the bar is not drawn with a hook whose
      // length would be a second claim about the same thing.
      canvas.drawLine(Offset(x, yBottom - 5), Offset(x, yBarTop), barPaint);
    }

    // The joint's hoops: the engine's count across the joint's depth at the
    // engine's spacing, from the soffit up. Then the column's own hoops below
    // the joint: the cage is continuous downwards too.
    final hoopInset = s.coverMm * scale;
    final hoopLeft = colRect.left + hoopInset;
    final hoopRight = colRect.right - hoopInset;
    final hoopThick = math.max(1.3, s.hoopDiaMm * scale);
    final hoopStep = math.max(4.0, s.hoopSpacingMm * scale);
    tiePaint.strokeWidth = hoopThick;
    // The engine's count, spread across the joint's depth: the drawing shows
    // the number the row under it prints, so a reader who counts the lines and
    // reads the row gets the same answer. Stepping up from the soffit instead
    // put the last hoop on the beam's top face, where it was skipped and the
    // drawing showed six against the row's seven.
    final hoopCount = math.max(1, s.hoopCount);
    // The joint's ties live between the beam's top bars and the soffit, not in
    // the cover zone above them: the topmost one was drawn there and read as a
    // line nobody put on the drawing.
    final hoopSpan = ySoffit - yTopBar;
    final hoopGap = hoopCount > 1 ? hoopSpan / (hoopCount - 1) : 0.0;
    for (var k = 0; k < hoopCount; k++) {
      // Half a gap in from each face: the first hoop sat on the beam's top
      // face, in the cover zone above the top bars, where it read as a line
      // nobody put there.
      final y = yTopBar + hoopGap / 2 + k * hoopGap;
      canvas.drawLine(Offset(hoopLeft, y), Offset(hoopRight, y), tiePaint);
    }
    for (var y = ySoffit + hoopStep; y < yBottom - 5; y += hoopStep) {
      canvas.drawLine(Offset(hoopLeft, y), Offset(hoopRight, y), tiePaint);
    }

    // ---- The dimensions ----
    final dim = Paint()
      ..color = colors.line
      ..strokeWidth = 0.9;
    final dimAccent = Paint()
      ..color = colors.accent
      ..strokeWidth = 0.9;

    // The beam's depth, just inside the beam's right end. It was in the right
    // margin, and the margin was narrower than the number: the dimension was
    // drawn and its value fell off the canvas, which is a dimension a reader
    // cannot read.
    final depthX = size.width - 20;
    _dimV(canvas, depthX, yBeamTop, ySoffit, dim);
    _labelRight(
      canvas,
      s.beamDepthMm.round().toString(),
      Offset(depthX - 4, (yBeamTop + ySoffit) / 2 - 5),
      colors.text,
      8.5,
    );

    // The column's depth, under the break.
    final colDimY = yBottom + 13;
    _dimH(canvas, colRect.left, colRect.right, colDimY, dim);
    _label(
      canvas,
      s.columnDepthMm.round().toString(),
      Offset(cx - 8, colDimY + 2),
      colors.text,
      8.5,
    );

    // The cover, on the beam's top face: the one dimension every bar on the
    // drawing is held at, in the beam's own left end where nothing else is.
    final coverX = beamRect.left + 10;
    _dimV(canvas, coverX, yBeamTop, yCoverLine, dim);
    _label(
      canvas,
      'c = ${s.coverMm.round()}',
      Offset(coverX + 3, yBeamTop + 1),
      colors.text,
      8,
    );

    // The cover, on the column's face, with its number outside the concrete.
    final colCoverY = ySoffit + 16;
    _dimH(
      canvas,
      colRect.left,
      colRect.left + s.coverMm * scale,
      colCoverY,
      dim,
    );
    _labelRight(
      canvas,
      'c = ${s.coverMm.round()}',
      Offset(colRect.left - 4, colCoverY - 10),
      colors.text,
      8,
    );

    // The anchorage: what the joint offers the column bar, in the accent.
    final ldX = colRect.left - 24;
    _dimV(canvas, ldX, ySoffit, yCoverLine, dimAccent);
    _labelRight(
      canvas,
      'L = ${s.columnBarReachMm.round()}',
      Offset(ldX - 4, (ySoffit + yCoverLine) / 2 - 5),
      colors.accent,
      8.5,
      bold: true,
    );

    // No callout is written on the drawing: the notation that would go on it -
    // the counts, the diameters, the hoop's spacing - is in the legend under
    // it, where there is room for it in words, and every label that was tried
    // on the drawing itself landed on a bar or a tie.
  }

  void _dimH(Canvas canvas, double x1, double x2, double y, Paint p) {
    canvas.drawLine(Offset(x1, y), Offset(x2, y), p);
    canvas.drawLine(Offset(x1, y - 3), Offset(x1, y + 3), p);
    canvas.drawLine(Offset(x2, y - 3), Offset(x2, y + 3), p);
  }

  void _dimV(Canvas canvas, double x, double y1, double y2, Paint p) {
    canvas.drawLine(Offset(x, y1), Offset(x, y2), p);
    canvas.drawLine(Offset(x - 3, y1), Offset(x + 3, y1), p);
    canvas.drawLine(Offset(x - 3, y2), Offset(x + 3, y2), p);
  }

  TextPainter _tp(
    String text,
    Color colour,
    double size, {
    bool bold = false,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: colour,
        fontSize: size,
        fontFamily: 'Manrope',
        fontFamilyFallback: const ['IBMPlexSansArabic', 'NotoSansMath', 'NotoSansArabic'],
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  void _label(
    Canvas canvas,
    String text,
    Offset at,
    Color colour,
    double size, {
    bool bold = false,
  }) => _tp(text, colour, size, bold: bold).paint(canvas, at);

  /// A label whose right edge is at [at], for the numbers written to the left
  /// of the line they belong to.
  void _labelRight(
    Canvas canvas,
    String text,
    Offset at,
    Color colour,
    double size, {
    bool bold = false,
  }) {
    final tp = _tp(text, colour, size, bold: bold);
    tp.paint(canvas, Offset(at.dx - tp.width, at.dy));
  }

  @override
  bool shouldRepaint(covariant PortalJointSteelPainter old) =>
      old.steel != steel || old.colors != colors;
}
