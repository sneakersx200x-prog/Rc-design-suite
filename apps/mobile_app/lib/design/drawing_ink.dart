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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final on = Theme.of(context).colorScheme.onSurface;
    if (dark) {
      return DrawingInk(
        face: on.withValues(alpha: 0.88),
        hatch: on.withValues(alpha: 0.14),
        mainBar: const Color(0xFF6EA8FF),
        link: const Color(0xFF6EA8FF).withValues(alpha: 0.62),
        dim: on.withValues(alpha: 0.42),
        text: on.withValues(alpha: 0.78),
      );
    }
    return DrawingInk(
      face: on.withValues(alpha: 0.90),
      hatch: on.withValues(alpha: 0.10),
      mainBar: const Color(0xFF1E5FD0),
      link: const Color(0xFF1E5FD0).withValues(alpha: 0.62),
      dim: on.withValues(alpha: 0.45),
      text: on.withValues(alpha: 0.80),
    );
  }
}
