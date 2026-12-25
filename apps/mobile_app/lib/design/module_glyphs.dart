// Module marks drawn in the splash's language: hairline line work with one
// member picked out in blue, the way a sheet draws a section.
//
// Nothing here is decoration for its own sake: each glyph is the thing the
// module designs, drawn to scale inside its box.

import 'package:material_ui/material_ui.dart';

import 'dashboard_palette.dart';
import 'tokens.dart';

class ModuleGlyph extends StatelessWidget {
  const ModuleGlyph(
    this.kind, {
    super.key,
    this.dim = false,
    this.size = 44,
    this.accent,
    this.weight = 1.1,
  });

  final GlyphKind kind;
  final bool dim;
  final double size;

  /// The colour of the element this glyph stands for. Every glyph used to draw
  /// its accent in the same blue, so a slab and a footing looked alike.
  final Color? accent;

  /// The stroke width every line in the drawing takes, before the size scale.
  ///
  /// The card mark is read at a glance beside a name, so it draws heavier than
  /// the same mark in a drawer row: the card asks for 2, the row keeps 1.1.
  final double weight;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GlyphPainter(kind, dim, context.palette, accent, weight),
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

  // The tools section and the marks its entries draw. A tool row that carried
  // only a Material icon read as a settings list: the home page has drawn its
  // modules since the splash, and the page that gathers the calculation aids
  // draws them too, so an entry says what it works out before it is read.
  tools,
  influence,
  chart,
  loads,
  levels,
  aggregate,
  diagram,
  frame,
  wind,
  seismic,
  chain,
  borehole,
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.kind, this.dim, this.pal, this.accent, this.weight);

  final double weight;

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
    // A glyph handed an element colour is drawn entirely in it: body, bars,
    // ties and arrows are the same element, and a white body with one coloured
    // member read as an uncoloured icon with a stripe. Without an element
    // colour the mark stays the palette's ink, white on navy and dark on paper,
    // because a white glyph on a white card disappeared in the light theme.
    final accentColour = this.accent ?? MColors.blue500;
    final hasElement = this.accent != null;
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = weight
      ..strokeCap = StrokeCap.round
      ..color = hasElement
          ? accentColour.withValues(alpha: dim ? 0.55 : 1)
          : pal.ink.withValues(alpha: dim ? 0.30 : 0.78);
    // The inner work - bars, ties, hatches, dimension marks - stays the page's
    // own ink: white on navy, black on paper. A drawing in one colour alone
    // lost the separation between the body and what is inside it, and the mark
    // read as a silhouette.
    final soft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = weight * 0.72
      ..color = pal.ink.withValues(alpha: dim ? 0.22 : 0.62);
    final accent = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = weight
      ..strokeCap = StrokeCap.round
      ..color = dim ? accentColour.withValues(alpha: 0.55) : accentColour;
    final accentFill = Paint()
      ..color = dim ? accentColour.withValues(alpha: 0.55) : accentColour;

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
      case GlyphKind.tools:
        // The section's own mark: the instrument every calculation starts on.
        // A calculator, with its display and its keys - the thing a person
        // picks up to work a number out, which is what the section gathers.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTRB(11, 5, 33, 39),
            const Radius.circular(3.5),
          ),
          ink,
        );
        canvas.drawLine(const Offset(14.5, 11), const Offset(29.5, 11), accent);
        final keyFill = Paint()
          ..color = pal.ink.withValues(alpha: dim ? 0.20 : 0.42);
        for (var r = 0; r < 3; r++) {
          for (var c = 0; c < 3; c++) {
            canvas.drawCircle(
              Offset(15.5 + c * 6.5, 19.0 + r * 6.5),
              1.5,
              keyFill,
            );
          }
        }
      case GlyphKind.influence:
        // The influence line itself, drawn large: a triangle over the span with
        // the unit load standing at its apex. At 32 px the beam, the supports
        // and the load arrow together read as a smudge, so the triangle is the
        // drawing and the load is the one mark above it.
        canvas.drawLine(const Offset(3, 34), const Offset(41, 34), soft);
        final influence = Path()
          ..moveTo(5, 34)
          ..lineTo(22, 9)
          ..lineTo(39, 34);
        canvas.drawPath(influence, ink);
        canvas.drawLine(const Offset(22, 9), const Offset(22, 34), soft);
        canvas.drawLine(const Offset(22, 3), const Offset(22, 8), accent);
        canvas.drawLine(const Offset(19.4, 5.6), const Offset(22, 8), accent);
        canvas.drawLine(const Offset(24.6, 5.6), const Offset(22, 8), accent);
      case GlyphKind.chart:
        // Two axes and the interaction curve, drawn to the edges of the box so
        // the shape is what is seen first, with the design point read off both.
        canvas.drawLine(const Offset(6, 4), const Offset(6, 38), ink);
        canvas.drawLine(const Offset(6, 38), const Offset(40, 38), ink);
        final curve = Path()
          ..moveTo(8, 6)
          ..quadraticBezierTo(30, 18, 38, 36);
        canvas.drawPath(curve, accent);
        canvas.drawLine(const Offset(6, 24), const Offset(24, 24), soft);
        canvas.drawLine(const Offset(24, 24), const Offset(24, 38), soft);
        canvas.drawCircle(const Offset(24, 24), 2.4, accentFill);
      case GlyphKind.loads:
        // A distributed load on a beam, with its two reactions: what the load
        // screen works out before anything is designed on it.
        canvas.drawLine(const Offset(4, 24), const Offset(40, 24), ink);
        for (var x = 8.0; x <= 36; x += 4.0) {
          canvas.drawLine(Offset(x, 9), Offset(x, 22), soft);
          canvas.drawLine(Offset(x - 1.6, 18.4), Offset(x, 22), soft);
          canvas.drawLine(Offset(x + 1.6, 18.4), Offset(x, 22), soft);
        }
        canvas.drawLine(const Offset(8, 6), const Offset(36, 6), accent);
        tri(const Offset(8, 24), 3.2);
        tri(const Offset(36, 24), 3.2);
      case GlyphKind.levels:
        // The level line, the staff standing on the ground, and the reading
        // across it: the survey every elevation in the project hangs off.
        canvas.drawLine(const Offset(4, 36), const Offset(40, 36), soft);
        canvas.drawLine(const Offset(6, 27), const Offset(18, 27), ink);
        canvas.drawLine(const Offset(11, 27), const Offset(11, 36), soft);
        canvas.drawLine(const Offset(15, 31), const Offset(18, 27), soft);
        canvas.drawRect(const Rect.fromLTRB(29, 9, 34, 36), ink);
        for (var y = 12.0; y < 34; y += 3.4) {
          canvas.drawLine(Offset(29, y), Offset(32, y), soft);
        }
        canvas.drawLine(const Offset(18, 27), const Offset(29, 27), accent);
      case GlyphKind.aggregate:
        // Three particles of different sizes inside the box, with the size
        // measured across the top: at 32 px a scatter of dots reads as noise,
        // and three graded circles read as a grading.
        canvas.drawRect(const Rect.fromLTRB(5, 14, 39, 38), soft);
        canvas.drawCircle(const Offset(14, 24), 5.0, ink);
        canvas.drawCircle(const Offset(27, 21), 3.0, ink);
        canvas.drawCircle(const Offset(30, 32), 4.0, soft);
        canvas.drawLine(const Offset(5, 6), const Offset(39, 6), accent);
        canvas.drawLine(const Offset(5, 3), const Offset(5, 9), accent);
        canvas.drawLine(const Offset(39, 3), const Offset(39, 9), accent);
      case GlyphKind.diagram:
        // A member with its bending moment drawn above it and its shear below:
        // the two diagrams a straining action is read on.
        canvas.drawLine(const Offset(4, 22), const Offset(40, 22), ink);
        tri(const Offset(8, 22), 3.0);
        tri(const Offset(36, 22), 3.0);
        final moment = Path()
          ..moveTo(8, 22)
          ..quadraticBezierTo(22, 4, 36, 22);
        canvas.drawPath(moment, accent);
        final shear = Path()
          ..moveTo(8, 26)
          ..lineTo(22, 26)
          ..lineTo(22, 36)
          ..lineTo(36, 36);
        canvas.drawPath(shear, soft);
      case GlyphKind.frame:
        // A portal frame: two columns fixed at the base, one beam across them,
        // and the joint where the three meet.
        canvas.drawLine(const Offset(10, 38), const Offset(10, 12), ink);
        canvas.drawLine(const Offset(34, 38), const Offset(34, 12), ink);
        canvas.drawLine(const Offset(4, 38), const Offset(16, 38), ink);
        canvas.drawLine(const Offset(28, 38), const Offset(40, 38), ink);
        canvas.drawLine(const Offset(10, 12), const Offset(34, 12), ink);
        canvas.drawCircle(const Offset(10, 12), 1.8, accentFill);
        canvas.drawCircle(const Offset(34, 12), 1.8, accentFill);
        canvas.drawLine(const Offset(10, 18), const Offset(34, 18), soft);
      case GlyphKind.wind:
        // The building in elevation with the pressure on its windward face:
        // three arrows and the face they land on.
        canvas.drawRect(const Rect.fromLTRB(22, 8, 36, 36), ink);
        for (var i = 0; i < 3; i++) {
          final y = 14.0 + i * 8.0;
          canvas.drawLine(Offset(4, y), Offset(19, y), accent);
          canvas.drawLine(Offset(15, y - 2.6), Offset(19, y), accent);
          canvas.drawLine(Offset(15, y + 2.6), Offset(19, y), accent);
        }
        canvas.drawLine(const Offset(22, 8), const Offset(22, 36), soft);
        canvas.drawLine(const Offset(4, 40), const Offset(40, 40), soft);
      case GlyphKind.seismic:
        // A two-storey frame standing on the ground line with the motion under
        // it. The frame is drawn to the edges of the box so the building is the
        // mark, not the arrows.
        canvas.drawLine(const Offset(3, 30), const Offset(41, 30), ink);
        canvas.drawRect(const Rect.fromLTRB(12, 8, 32, 30), ink);
        canvas.drawLine(const Offset(12, 19), const Offset(32, 19), soft);
        canvas.drawLine(const Offset(22, 8), const Offset(22, 30), soft);
        final wave = Path()
          ..moveTo(3, 36)
          ..quadraticBezierTo(9, 32, 15, 36)
          ..quadraticBezierTo(21, 40, 27, 36)
          ..quadraticBezierTo(33, 32, 41, 36);
        canvas.drawPath(wave, accent);
      case GlyphKind.chain:
        // Three links of one path, and the arrows between them: a load going
        // from the slab to the beam to the column to the soil.
        for (var i = 0; i < 3; i++) {
          final y = 7.0 + i * 11.0;
          canvas.drawRect(Rect.fromLTRB(6, y, 22, y + 8), i == 0 ? ink : soft);
          canvas.drawLine(
            Offset(8, y + 4),
            Offset(20, y + 4),
            i == 1 ? accent : soft,
          );
        }
        for (var i = 0; i < 2; i++) {
          final y = 15.0 + i * 11.0;
          canvas.drawLine(Offset(30, y - 4), Offset(30, y + 4), soft);
          canvas.drawLine(Offset(28, y + 1.6), Offset(30, y + 4), soft);
          canvas.drawLine(Offset(32, y + 1.6), Offset(30, y + 4), soft);
        }
        canvas.drawLine(const Offset(26, 11), const Offset(38, 11), soft);
      case GlyphKind.borehole:
        // A borehole: the ground line, the hole through the strata, and the
        // layer boundaries it records.
        canvas.drawLine(const Offset(4, 8), const Offset(40, 8), ink);
        canvas.drawRect(const Rect.fromLTRB(19, 8, 25, 40), soft);
        for (final y in [16.0, 23.0, 30.0]) {
          canvas.drawLine(Offset(4, y), Offset(19, y), soft);
          canvas.drawLine(Offset(25, y), Offset(40, y), soft);
        }
        canvas.drawLine(const Offset(22, 10), const Offset(22, 38), accent);
    }
  }

  @override
  bool shouldRepaint(covariant _GlyphPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.dim != dim;
}

/// The colour each element draws in on the home cards: the deck's own inks.
///
/// One hue per element, taken from the sheet's deep 600 values so the same hex
/// reads on the dark ground and on the light one - there is no second, lighter
/// copy for either theme. The three the sheet reserves for a verdict (green,
/// amber, rose) are never used here: a mark in the colour of "pass" would make
/// the status dot beside it say nothing. Wall and stair take the two hues the
/// sheet leaves unnamed, so the eight element cards never repeat a colour.
/// The variants borrow their parent element's hue: colour reads as a family,
/// the drawing and the name carry the identity.
Color deckInkOf(String id) => switch (id) {
  'slabs' => DeckLight.cyan,
  'beams' => DeckLight.blue,
  'columns' => DeckLight.violet,
  'footings' => DeckLight.teal,
  'combined-footing' => DeckLight.pink,
  'pile-cap' => DeckLight.orange,
  'walls' => DeckLight.indigo,
  'stairs' => DeckLight.fuchsia,
  'punching' => DeckLight.violet,
  'ribbed' => DeckLight.cyan,
  'panelled' => DeckLight.cyan,
  'rigid-frame' => DeckLight.blue,
  _ => DeckLight.blue,
};

/// The mark a module draws, by id.
///
/// A table, not a fallback: the glyph is the module's subject, so a module with
/// no mark would be a card with a stranger's picture on it. The default is the
/// generic diagram, which is what an unlisted module is.
GlyphKind glyphOf(String id) => switch (id) {
  'beams' => GlyphKind.beam,
  'slabs' => GlyphKind.slab,
  'punching' => GlyphKind.punch,
  'columns' => GlyphKind.column,
  'walls' => GlyphKind.wall,
  'footings' => GlyphKind.footing,
  'pile-cap' => GlyphKind.pileCap,
  'combined-footing' => GlyphKind.footing,
  'stairs' => GlyphKind.slab,
  'ribbed' => GlyphKind.slab,
  'rigid-frame' => GlyphKind.frame,
  'inputs' => GlyphKind.diagram,
  'loads' => GlyphKind.loads,
  'wind' => GlyphKind.wind,
  'seismic' => GlyphKind.seismic,
  'building' => GlyphKind.frame,
  'plan' => GlyphKind.diagram,
  'layout' => GlyphKind.diagram,
  'levels' => GlyphKind.levels,
  'load-chain' => GlyphKind.chain,
  'analysis' => GlyphKind.analysis,
  'frame-loads' => GlyphKind.loads,
  'straining-actions' => GlyphKind.analysis,
  'influence' => GlyphKind.influence,
  'charts' => GlyphKind.chart,
  'geotech' => GlyphKind.borehole,
  'aggregate' => GlyphKind.aggregate,
  'schedules' => GlyphKind.schedule,
  'bar-schedules' => GlyphKind.schedule,
  'reports' => GlyphKind.reports,
  'tools' => GlyphKind.tools,
  'projects' => GlyphKind.tools,
  'settings' => GlyphKind.tools,
  'about' => GlyphKind.tools,
  _ => GlyphKind.diagram,
};
