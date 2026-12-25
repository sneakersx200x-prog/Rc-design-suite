// The ink a drawing is drawn in, taken from the theme it is drawn on.
//
// A section drawing used to paint itself in white and blue, which was invisible
// on a light card and wrong on a dark one. The drawing does not choose a
// colour: it asks the theme for one, so the same painter reads on paper and on
// black.
//
// The widths carry the order of the drawing when a reader cannot tell the
// colours apart: the concrete face is the heaviest line, a main bar is heavier
// than a link, a link is heavier than a dimension, and the hatch is lightest.
// That order is the one a printed sheet uses, and it survives a monochrome
// screen.

import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

class DrawingInk {
  const DrawingInk({
    required this.face,
    required this.hatch,
    required this.mainBar,
    required this.link,
    required this.cover,
    required this.dim,
    required this.text,
  });

  /// The concrete outline: the heaviest line on the drawing.
  final Color face;

  /// The concrete hatch: the lightest.
  final Color hatch;

  /// The main steel.
  final Color mainBar;

  /// The links and stirrups.
  final Color link;

  /// The face the cover ends on: the line between the concrete's outer skin and
  /// the steel it protects. It is the drawing's own token, not a tint of the
  /// ink, because it says the same thing on every section.
  final Color cover;

  /// Dimension and extension lines.
  final Color dim;

  /// Every number and letter.
  final Color text;

  // Widths, in logical pixels. A 360-wide phone draws at these; the same
  // drawing at 3x for a page keeps the ratios because they scale with the
  // canvas, not with the section.
  //
  // The four weights are the drawing's order of importance, written once:
  // the concrete face is heaviest, the main bar next, the link below that, the
  // cover face under the link, and the dimension and the hatch lightest. A
  // section that drew its hatch as heavy as its face was a grey block with no
  // readable outline.
  // The pen weights, and the only place they are decided. The hierarchy is by
  // weight, not by colour, and the ratio is the shop sheets': 1.00 : 0.70 : 0.375
  // on screen against 1.00 : 0.71 : 0.37 at plot scale (0.35 / 0.25 / 0.13 mm).
  // A drawing that reads only in colour is a colour scheme.
  //
  // There used to be a second table (line_weights.dart) with its own numbers,
  // and the two disagreed: a bar was as thick as an outline in one and thinner
  // than a link in the other. Two places deciding one weight is how a set of
  // drawings stops reading as one hand.
  static const double wFace = 2.0; // outline, and a section cut
  static const double wBar = 1.4; // reinforcement, 0.70 of the outline
  static const double wLink = 1.2; // a link, one class under the main bar
  // The cover face is its own class, between the link and the dimension: the
  // comment above orders it above the dimension and the hatch, and at 0.75 it
  // was the dimension's own weight, so the line that separates the concrete's
  // skin from its steel could not be told from a dimension line on a
  // monochrome page. 0.9 keeps it under the link (1.2) and over the dim (0.75).
  static const double wCover = 0.9; // cover face, 0.45 of the outline
  static const double wDim = 0.75; // dimensions, leaders
  static const double wHatch = 0.75; // hatching

  /// The 45 degree hatch pitch, in logical pixels. One number for every
  /// section: concrete is the same material on a slab and on a footing, and a
  /// hatch that changes pitch between two drawings of the same material reads
  /// as two materials.
  static const double hatchPitch = 6.0;

  // Type sizes: the bar call-out is the number a fixer reads first, the
  // dimensions next, the section's own name last.
  static const double tCallout = 9.5;
  static const double tDim = 9.0;

  static DrawingInk of(BuildContext context) {
    // The sheet the drawing sits on decides the ink, not the Material theme.
    // The two can disagree - the sheet palette is the app's own, and a widget
    // built outside the app's tree has no Material theme above it at all - and
    // when they did, a plan came out in the light theme's dark ink on the dark
    // sheet: every line and every column invisible, and a selection frame that
    // was there and could not be seen.
    final sheet = SheetPalette.of(context);
    final dark = sheet.brightness == Brightness.dark;
    final on = sheet.ink;
    if (dark) {
      return DrawingInk(
        // The concrete face is the heaviest line and is nearly full ink: a
        // section whose face is a shade off the page reads as a suggestion of a
        // rectangle. Everything below it steps down in weight, not into
        // invisibility - the hatch is concrete, and one shade above the ground
        // is not concrete, it is a hint of one.
        face: on.withValues(alpha: 0.96),
        hatch: on.withValues(alpha: 0.20),
        mainBar: sheet.rebar,
        // A link is grey: the bar owns the colour, the link owns the shape.
        link: on.withValues(alpha: 0.72),
        cover: MColors.coverFace,
        dim: on.withValues(alpha: 0.60),
        text: on.withValues(alpha: 0.92),
      );
    }
    return DrawingInk(
      face: on.withValues(alpha: 0.95),
      hatch: on.withValues(alpha: 0.16),
      mainBar: sheet.rebar,
      link: on.withValues(alpha: 0.70),
      cover: MColors.coverFace,
      dim: on.withValues(alpha: 0.58),
      text: on.withValues(alpha: 0.92),
    );
  }
}
