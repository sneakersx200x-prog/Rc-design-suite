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

  /// Dimension and extension lines.
  final Color dim;

  /// Every number and letter.
  final Color text;

  // Widths, in logical pixels. A 360-wide phone draws at these; the same
  // drawing at 3x for a page keeps the ratios because they scale with the
  // canvas, not with the section.
  static const double wFace = 1.6;
  static const double wBar = 1.2;
  static const double wLink = 1.0;
  static const double wDim = 0.7;
  static const double wHatch = 0.6;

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
        dim: on.withValues(alpha: 0.60),
        text: on.withValues(alpha: 0.92),
      );
    }
    return DrawingInk(
      face: on.withValues(alpha: 0.95),
      hatch: on.withValues(alpha: 0.16),
      mainBar: sheet.rebar,
      link: on.withValues(alpha: 0.70),
      dim: on.withValues(alpha: 0.58),
      text: on.withValues(alpha: 0.92),
    );
  }
}
