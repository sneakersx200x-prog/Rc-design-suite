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
