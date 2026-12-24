// Module marks drawn in the splash's language: hairline line work with one
// member picked out in blue, the way a sheet draws a section.
//
// Nothing here is decoration for its own sake: each glyph is the thing the
// module designs, drawn to scale inside its box.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class ModuleGlyph extends StatelessWidget {
  const ModuleGlyph(
    this.kind, {
    super.key,
    this.dim = false,
    this.size = 44,
    this.accent,
  });

  final GlyphKind kind;
  final bool dim;
  final double size;

  /// The colour of the element this glyph stands for. Every glyph used to draw
  /// its accent in the same blue, so a slab and a footing looked alike.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(kind, dim, context.palette, accent),
    );
  }
}

enum GlyphKind {
  beam,
  slab,
  column,
  wall,
  footing,
  pileCap,
  schedule,
  punch,
  steel,
  analysis,
  reports,
  // The drawings the home was missing: a tile that shows a generic icon says
  // nothing about the thing it opens, and he asked for every module to carry a
  // drawing of its own.
  loads,
  wind,
  seismic,
  stairs,
  frame,
  model,
  tools,
  inputs,
  plan,
  borehole,
  aggregate,
  building,
  combinedFooting,
  ribbed,
  levels,
  loadChain,
  influence,
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.kind, this.dim, this.pal, this.accent);

  /// The element's colour, or null to keep the brand accent.
  final Color? accent;
  final GlyphKind kind;
  final bool dim;

  /// The palette the glyph is drawn in, handed in by the widget that builds
  /// it: a painter has no context to read one from.
  final SheetPalette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 44.0;
    canvas.scale(s);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round
      // The glyph is ink on the card it sits on, so it comes from the palette:
      // white on navy, dark on paper. A white glyph on a white card was the
      // module icons disappearing in the light theme.
      ..color = pal.ink.withValues(alpha: dim ? 0.30 : 0.78);
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = pal.ink.withValues(alpha: dim ? 0.16 : 0.34);
    final accentColour = this.accent ?? MColors.blue500;
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = dim ? pal.ink.withValues(alpha: 0.24) : accentColour;
    final accentFill = Paint()
      ..color = dim ? pal.ink.withValues(alpha: 0.24) : accentColour;

    void tri(Offset c, double w) {
      final path = Path()
        ..moveTo(c.dx - w, c.dy)
        ..lineTo(c.dx + w, c.dy)
        ..lineTo(c.dx, c.dy + w * 1.2)
        ..close();
      canvas.drawPath(path, ink);
    }

    switch (kind) {
      case GlyphKind.beam:
        canvas.drawRect(const Rect.fromLTRB(5, 15, 39, 26), ink);
        for (var x = 11.0; x <= 33; x += 5.5) {
          canvas.drawLine(Offset(x, 16.5), Offset(x, 24.5), soft);
        }
        canvas.drawLine(const Offset(7, 18), const Offset(37, 18), accent);
        tri(const Offset(8, 26), 4);
        tri(const Offset(36, 26), 4);
        canvas.drawLine(const Offset(5, 31.5), const Offset(39, 31.5), soft);
      case GlyphKind.slab:
        canvas.drawRect(const Rect.fromLTRB(5, 18, 39, 23), ink);
        for (var x = 6.0; x < 39; x += 3.2) {
          canvas.drawLine(Offset(x, 23), Offset(x + 2.4, 18), soft);
        }
        canvas.drawLine(const Offset(6, 19.6), const Offset(38, 19.6), accent);
        tri(const Offset(9, 24), 3.6);
        tri(const Offset(35, 24), 3.6);
      case GlyphKind.column:
        canvas.drawRect(const Rect.fromLTRB(14, 11, 30, 33), ink);
        canvas.drawRect(const Rect.fromLTRB(17, 14, 27, 30), soft);
        for (final o in [
          const Offset(16, 13),
          const Offset(28, 13),
          const Offset(16, 31),
          const Offset(28, 31),
        ]) {
          canvas.drawCircle(o, 1.7, accentFill);
        }
      case GlyphKind.wall:
        // A shear wall in elevation: its two faces, the vertical bars inside,
        // and the beam it carries across the top.
        canvas.drawRect(const Rect.fromLTRB(16, 9, 28, 35), ink);
        for (var y = 12.0; y < 34; y += 3.4) {
          canvas.drawLine(Offset(18, y), Offset(26, y), soft);
        }
        canvas.drawRect(const Rect.fromLTRB(6, 5, 38, 9), ink);
        canvas.drawLine(const Offset(20, 9), const Offset(20, 35), accent);
      case GlyphKind.footing:
        // A pad footing in section: a wide base, the column stub on it, and
        // the reinforcement mat one line above the base.
        canvas.drawRect(const Rect.fromLTRB(5, 26, 39, 34), ink);
        canvas.drawRect(const Rect.fromLTRB(19, 11, 25, 26), ink);
        for (var x = 6.0; x < 38; x += 3.4) {
          canvas.drawLine(Offset(x, 34), Offset(x + 2.2, 29), soft);
        }
        canvas.drawLine(const Offset(7, 30), const Offset(37, 30), accent);
      case GlyphKind.pileCap:
        // A cap on two piles: the cap, its column stub, and the piles driven
        // through the soil line.
        canvas.drawRect(const Rect.fromLTRB(6, 19, 38, 28), ink);
        canvas.drawRect(const Rect.fromLTRB(19, 9, 25, 19), ink);
        canvas.drawRect(const Rect.fromLTRB(11, 28, 16, 39), soft);
        canvas.drawRect(const Rect.fromLTRB(28, 28, 33, 39), soft);
        canvas.drawLine(const Offset(11, 31), const Offset(16, 36), soft);
        canvas.drawLine(const Offset(16, 31), const Offset(11, 36), soft);
        canvas.drawLine(const Offset(28, 31), const Offset(33, 36), soft);
        canvas.drawLine(const Offset(33, 31), const Offset(28, 36), soft);
        canvas.drawLine(const Offset(7, 23.5), const Offset(37, 23.5), accent);
        canvas.drawLine(const Offset(3, 28), const Offset(41, 28), soft);
      case GlyphKind.schedule:
        // A bar schedule: three rows of a table, each with its bar drawn as a
        // short line, because a schedule is a list of bars and not a member.
        for (var i = 0; i < 3; i++) {
          final y = 10.0 + i * 8;
          canvas.drawRect(Rect.fromLTRB(6, y, 38, y + 6), soft);
          canvas.drawLine(Offset(9, y + 3), Offset(20, y + 3), accent);
          canvas.drawLine(Offset(24, y + 3), Offset(35, y + 3), ink);
        }
      case GlyphKind.punch:
        // Punching: the column footprint, the critical perimeter dashed round
        // it at d from the face, and the force coming down through it.
        canvas.drawRect(Rect.fromLTRB(17, 17, 27, 27), ink);
        for (var i = 0; i < 4; i++) {
          final x = 10.0 + i * 6.0;
          canvas.drawLine(Offset(x, 12), Offset(x + 4, 12), soft);
          canvas.drawLine(Offset(x, 32), Offset(x + 4, 32), soft);
        }
        canvas.drawLine(const Offset(10, 12), const Offset(10, 32), soft);
        canvas.drawLine(const Offset(34, 12), const Offset(34, 32), soft);
        canvas.drawLine(const Offset(22, 3), const Offset(22, 12), accent);
        canvas.drawLine(const Offset(18.5, 8.5), const Offset(22, 12), accent);
        canvas.drawLine(const Offset(25.5, 8.5), const Offset(22, 12), accent);
      case GlyphKind.steel:
        canvas.drawLine(const Offset(10, 13), const Offset(34, 13), ink);
        canvas.drawLine(const Offset(10, 31), const Offset(34, 31), ink);
        canvas.drawLine(const Offset(10, 16.5), const Offset(34, 16.5), soft);
        canvas.drawLine(const Offset(10, 27.5), const Offset(34, 27.5), soft);
        canvas.drawLine(const Offset(20, 13), const Offset(20, 31), ink);
        canvas.drawLine(const Offset(24, 13), const Offset(24, 31), ink);
      case GlyphKind.analysis:
        final path = Path()
          ..moveTo(6, 20)
          ..quadraticBezierTo(22, 30, 38, 20);
        canvas.drawPath(path, ink);
        canvas.drawLine(const Offset(6, 20), const Offset(38, 20), soft);
        tri(const Offset(8, 20), 3.4);
        tri(const Offset(36, 20), 3.4);
        canvas.drawLine(const Offset(22, 25), const Offset(22, 33), accent);
        canvas.drawLine(const Offset(19, 30), const Offset(22, 33), accent);
        canvas.drawLine(const Offset(25, 30), const Offset(22, 33), accent);
      case GlyphKind.loads:
        // A slab in section with the load on it: the band is the slab, the
        // arrows are what it carries.
        canvas.drawRect(const Rect.fromLTRB(5, 24, 39, 30), ink);
        // A downward head: three points, drawn here so the shared triangle
        // helper keeps the one meaning it already had.
        for (var x = 8.0; x <= 36; x += 7) {
          canvas.drawLine(Offset(x, 8), Offset(x, 20), soft);
          canvas.drawPath(
            Path()
              ..moveTo(x - 2.4, 19.4)
              ..lineTo(x + 2.4, 19.4)
              ..lineTo(x, 23)
              ..close(),
            ink,
          );
        }
        canvas.drawLine(const Offset(6, 26), const Offset(38, 26), accent);
      case GlyphKind.wind:
        // A face of the building from the side, with the pressure on it.
        canvas.drawRect(const Rect.fromLTRB(20, 8, 34, 36), ink);
        for (var y = 12.0; y < 36; y += 5) {
          canvas.drawLine(Offset(20, y), Offset(34, y), soft);
        }
        // The pressure arrows run into the face, so their heads point right.
        for (var y = 13.0; y <= 33; y += 7) {
          canvas.drawLine(Offset(4, y), Offset(14, y), accent);
          canvas.drawPath(
            Path()
              ..moveTo(13.6, y - 2.4)
              ..lineTo(13.6, y + 2.4)
              ..lineTo(17.4, y)
              ..close(),
            ink,
          );
        }
        canvas.drawLine(const Offset(6, 38), const Offset(38, 38), soft);
      case GlyphKind.seismic:
        // The spectrum, and the base shear it turns into.
        final spec = Path()
          ..moveTo(5, 34)
          ..cubicTo(10, 33, 12, 12, 17, 12)
          ..cubicTo(24, 12, 28, 30, 38, 34);
        canvas.drawPath(spec, accent);
        canvas.drawRect(const Rect.fromLTRB(6, 18, 14, 38), ink);
        for (var y = 21.0; y < 38; y += 4) {
          canvas.drawLine(Offset(6, y), Offset(14, y), soft);
        }
        canvas.drawLine(const Offset(3, 38), const Offset(18, 38), ink);
        canvas.drawPath(
          Path()
            ..moveTo(7.6, 40)
            ..lineTo(13.4, 40)
            ..lineTo(10.5, 43.4)
            ..close(),
          ink,
        );
      case GlyphKind.stairs:
        // A flight in section: the steps, the waist, and the bar inside it.
        final tread = Path()..moveTo(5, 36);
        for (var i = 0; i < 6; i++) {
          final x = 5.0 + i * 5.5;
          tread
            ..lineTo(x, 36 - i * 4.6)
            ..lineTo(x + 5.5, 36 - i * 4.6);
        }
        canvas.drawPath(tread, ink);
        canvas.drawLine(const Offset(5, 38), const Offset(5, 30), ink);
        canvas.drawLine(const Offset(6, 34), const Offset(34, 10), accent);
        canvas.drawLine(const Offset(38, 6), const Offset(38, 40), soft);
      case GlyphKind.frame:
        // Two columns and the beam between them, with the moment at the joint.
        canvas.drawLine(const Offset(9, 6), const Offset(9, 38), ink);
        canvas.drawLine(const Offset(35, 6), const Offset(35, 38), ink);
        canvas.drawLine(const Offset(9, 12), const Offset(35, 12), ink);
        canvas.drawLine(const Offset(6, 38), const Offset(38, 38), soft);
        canvas.drawArc(
          const Rect.fromLTRB(9, 12, 21, 24),
          0,
          1.9,
          false,
          accent,
        );
        canvas.drawArc(
          const Rect.fromLTRB(23, 12, 35, 24),
          1.2,
          1.9,
          false,
          accent,
        );
      case GlyphKind.model:
        // The box the 3D draws, in the 3D's own axes.
        canvas.drawRect(const Rect.fromLTRB(6, 16, 26, 34), ink);
        canvas.drawLine(const Offset(6, 16), const Offset(14, 8), ink);
        canvas.drawLine(const Offset(26, 16), const Offset(34, 8), ink);
        canvas.drawLine(const Offset(26, 34), const Offset(34, 26), ink);
        canvas.drawLine(const Offset(14, 8), const Offset(34, 8), ink);
        canvas.drawLine(const Offset(34, 8), const Offset(34, 26), ink);
        for (var i = 0; i < 3; i++) {
          final y = 20.0 + i * 5;
          canvas.drawLine(Offset(7, y), Offset(25, y), soft);
        }
        canvas.drawLine(const Offset(14, 8), const Offset(14, 16), accent);
      case GlyphKind.tools:
        // A set square and a rule: the two things the tools actually are.
        final square = Path()
          ..moveTo(6, 34)
          ..lineTo(6, 8)
          ..lineTo(30, 34)
          ..close();
        canvas.drawPath(square, ink);
        canvas.drawLine(const Offset(9, 30), const Offset(24, 30), soft);
        canvas.drawLine(const Offset(9, 25), const Offset(19, 25), soft);
        canvas.drawLine(const Offset(26, 12), const Offset(40, 38), accent);
        for (var i = 0; i < 4; i++) {
          final t = 4.0 + i * 4;
          canvas.drawLine(
            Offset(26 + t * 0.42, 12 + t),
            Offset(24 + t * 0.42, 12 + t + 2),
            soft,
          );
        }
      case GlyphKind.inputs:
        // The section with its two dimensions: the thickness and the cover.
        canvas.drawRect(const Rect.fromLTRB(5, 14, 39, 26), ink);
        for (var x = 8.0; x < 38; x += 6) {
          canvas.drawCircle(Offset(x, 20), 1.5, accentFill);
        }
        canvas.drawLine(const Offset(5, 9), const Offset(39, 9), soft);
        canvas.drawLine(const Offset(5, 6), const Offset(5, 12), soft);
        canvas.drawLine(const Offset(39, 6), const Offset(39, 12), soft);
        canvas.drawLine(const Offset(6, 32), const Offset(6, 38), soft);
        canvas.drawLine(const Offset(6, 35), const Offset(11, 35), accent);
        canvas.drawLine(const Offset(38, 32), const Offset(38, 38), soft);
      case GlyphKind.plan:
        // A plan: two axes crossing, the slab between them, a column at the
        // crossing.
        canvas.drawLine(const Offset(5, 8), const Offset(5, 38), soft);
        canvas.drawLine(const Offset(38, 6), const Offset(38, 38), soft);
        canvas.drawRect(const Rect.fromLTRB(5, 8, 38, 38), ink);
        canvas.drawLine(const Offset(21.5, 8), const Offset(21.5, 38), soft);
        canvas.drawLine(const Offset(5, 23), const Offset(38, 23), soft);
        canvas.drawRect(const Rect.fromLTRB(18, 19, 25, 27), accent);
        canvas.drawCircle(const Offset(5, 38), 1.6, accentFill);
      case GlyphKind.borehole:
        // A borehole: the rig line, the ground, and the strata it passed.
        canvas.drawLine(const Offset(14, 4), const Offset(14, 40), ink);
        canvas.drawLine(const Offset(10, 8), const Offset(18, 8), ink);
        canvas.drawLine(const Offset(4, 14), const Offset(40, 14), soft);
        for (var i = 0; i < 4; i++) {
          final y = 18.0 + i * 6;
          canvas.drawLine(Offset(14, y), Offset(14, y + 6), soft);
          canvas.drawLine(
            Offset(15, y + 6),
            Offset(15 + (i.isEven ? 22 : 16), y + 6),
            soft,
          );
        }
        canvas.drawCircle(const Offset(14, 26), 2.4, accentFill);
      case GlyphKind.aggregate:
        // Aggregate: stones of three sizes inside the mix.
        for (final o in const [
          Offset(13, 17),
          Offset(27, 14),
          Offset(20, 27),
          Offset(33, 27),
          Offset(9, 30),
        ]) {
          canvas.drawCircle(o, 3.4, ink);
        }
        canvas.drawCircle(const Offset(22, 20), 2.2, accentFill);
        canvas.drawCircle(const Offset(29, 33), 1.8, accentFill);
        canvas.drawLine(const Offset(5, 38), const Offset(39, 38), soft);
      case GlyphKind.building:
        // A facade with its windows: the thing the model is of.
        canvas.drawRect(const Rect.fromLTRB(10, 6, 34, 38), ink);
        for (var r = 0; r < 3; r++) {
          for (var c = 0; c < 2; c++) {
            canvas.drawRect(
              Rect.fromLTWH(14.0 + c * 9, 11.0 + r * 8, 5, 5),
              soft,
            );
          }
        }
        canvas.drawRect(const Rect.fromLTRB(18, 32, 26, 38), accent);
        canvas.drawLine(const Offset(4, 38), const Offset(40, 38), ink);
      case GlyphKind.combinedFooting:
        // Two footings and the beam that ties them: the element the screen
        // designs.
        canvas.drawRect(const Rect.fromLTRB(4, 26, 17, 36), ink);
        canvas.drawRect(const Rect.fromLTRB(27, 26, 40, 36), ink);
        canvas.drawRect(const Rect.fromLTRB(9, 12, 14, 26), ink);
        canvas.drawRect(const Rect.fromLTRB(30, 12, 35, 26), ink);
        canvas.drawRect(const Rect.fromLTRB(9, 22, 35, 26), accent);
        canvas.drawLine(const Offset(4, 38), const Offset(40, 38), soft);
      case GlyphKind.ribbed:
        // A ribbed slab in section: the topping and the blocks under it.
        canvas.drawRect(const Rect.fromLTRB(4, 12, 40, 17), ink);
        for (var x = 6.0; x < 38; x += 7) {
          canvas.drawRect(Rect.fromLTWH(x, 18, 5, 14), soft);
        }
        canvas.drawLine(const Offset(5, 15), const Offset(39, 15), accent);
        canvas.drawLine(const Offset(4, 34), const Offset(40, 34), ink);
      case GlyphKind.levels:
        // Contours: three lines that say how high the ground is.
        for (var i = 0; i < 3; i++) {
          final y = 12.0 + i * 8;
          canvas.drawLine(Offset(5, y), Offset(21, y), ink);
          canvas.drawLine(Offset(21, y), Offset(27, y - 5), ink);
          canvas.drawLine(Offset(27, y - 5), Offset(39, y - 5), ink);
        }
        canvas.drawCircle(const Offset(27, 21), 1.8, accentFill);
        canvas.drawLine(const Offset(33, 21), const Offset(33, 15), soft);
        canvas.drawLine(const Offset(30, 18), const Offset(33, 15), soft);
        canvas.drawLine(const Offset(36, 18), const Offset(33, 15), soft);
      case GlyphKind.loadChain:
        // The chain itself: slab, beam, column, soil, each hanging off the last.
        canvas.drawRect(const Rect.fromLTRB(4, 8, 20, 13), ink);
        canvas.drawRect(const Rect.fromLTRB(16, 13, 28, 18), ink);
        canvas.drawRect(const Rect.fromLTRB(24, 18, 32, 30), ink);
        canvas.drawLine(const Offset(24, 30), const Offset(32, 30), accent);
        for (var x = 6.0; x < 19; x += 4) {
          canvas.drawLine(Offset(x, 4), Offset(x, 7), soft);
        }
        canvas.drawLine(const Offset(36, 8), const Offset(36, 34), soft);
        canvas.drawLine(const Offset(33, 31), const Offset(36, 34), soft);
        canvas.drawLine(const Offset(39, 31), const Offset(36, 34), soft);
      case GlyphKind.influence:
        // An influence line: the span, and the ordinate that moves along it.
        canvas.drawLine(const Offset(4, 26), const Offset(40, 26), ink);
        canvas.drawLine(const Offset(4, 22), const Offset(4, 30), soft);
        canvas.drawLine(const Offset(40, 22), const Offset(40, 30), soft);
        final ord = Path()
          ..moveTo(4, 26)
          ..lineTo(16, 9)
          ..lineTo(28, 26)
          ..lineTo(40, 18);
        canvas.drawPath(ord, accent);
        canvas.drawLine(const Offset(16, 9), const Offset(16, 26), soft);
        canvas.drawCircle(const Offset(16, 9), 1.8, accentFill);
        canvas.drawLine(const Offset(4, 36), const Offset(40, 36), soft);
      case GlyphKind.reports:
        canvas.drawRect(const Rect.fromLTRB(12, 9, 32, 35), ink);
        canvas.drawLine(const Offset(15, 14), const Offset(29, 14), soft);
        canvas.drawLine(const Offset(15, 18), const Offset(29, 18), soft);
        for (var i = 0; i < 4; i++) {
          final h = 3.0 + i * 2.4;
          canvas.drawRect(
            Rect.fromLTRB(16.0 + i * 3.4, 30 - h, 18.2 + i * 3.4, 30),
            accentFill,
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.dim != dim;
}
