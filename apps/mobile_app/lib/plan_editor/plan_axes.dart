// The set-out axes of a plan: the lines the drawing stands on.
//
// A drawing goes to site with a grid: letters one way, numbers the other, and
// every wall and column named by the two axes it sits between. Without it the
// fixer sets out from dimensions alone, and two dimensions that cross a room
// are two measurements, not a reference.
//
// The axes are not drawn by hand. The snap grid already knows the lines the
// drawing is on, so an axis is a grid line that a wall or a column actually
// lies along: the user draws the wall, and the axis is read off the drawing. A
// second, hand-drawn set of axes would be the same fact entered twice, and the
// first time the two disagreed the drawing would be wrong with nothing to say
// which one to believe.

import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'plan_doc.dart';

/// One axis: a line of constant [at] on one of the two directions, and the name
/// a drawing gives it.
/// The distance an axis has to be from a whole step before it counts as on
/// it, in metres: five millimetres, which is a drawn line's own thickness.
const double kAxisSnapM = 0.005;

/// The step an axis is placed on when the project has not chosen one, in
/// metres: a quarter metre, the grid the drawing starts on.
const double kDefaultGridStepM = 0.25;

class PlanAxis {
  const PlanAxis({
    required this.at,
    required this.label,
    required this.horizontal,
  });

  /// Metres, in the drawing's model space: a constant x for a vertical line, a
  /// constant y for a horizontal one.
  final double at;

  /// What the drawing calls it: A, B, C up one way, 1, 2, 3 up the other.
  final String label;

  /// Whether the line runs across the sheet (a constant y) or up it.
  final bool horizontal;
}

/// The two families of axes, each in drawing order from the low coordinate up.
class PlanAxes {
  const PlanAxes({required this.vertical, required this.horizontal});

  /// Lines of constant x, named with letters.
  final List<PlanAxis> vertical;

  /// Lines of constant y, named with numbers.
  final List<PlanAxis> horizontal;

  static const PlanAxes empty = PlanAxes(vertical: [], horizontal: []);

  bool get isEmpty => vertical.isEmpty && horizontal.isEmpty;

  /// The axes of [doc]: every grid line a wall or a column lies along.
  ///
  /// A wall on the grid is an axis where it runs, not at both its ends: a wall
  /// running east-west says the drawing stands on that horizontal line, and it
  /// says nothing about the vertical lines it stops at. A column stands on both
  /// of its own lines, because a column is a point.
  static PlanAxes of(PlanDoc doc, {double gridStepM = 0.25}) {
    final step = gridStepM > 0 ? gridStepM : kDefaultGridStepM;
    final xs = <double>[];
    final ys = <double>[];

    bool onGrid(double v) {
      final r = v / step;
      return (r - r.roundToDouble()).abs() * step <= kAxisSnapM;
    }

    void add(List<double> into, double v) {
      if (!onGrid(v)) return;
      final q = (v / step).roundToDouble() * step;
      for (final have in into) {
        if ((have - q).abs() < 1e-6) return;
      }
      into.add(q);
    }

    for (final w in doc.walls) {
      final dx = (w.b.dx - w.a.dx).abs();
      final dy = (w.b.dy - w.a.dy).abs();
      // A wall that is square to the sheet says one line. A wall at an angle
      // lies along neither family, and an axis read off it would be a line the
      // drawing does not have.
      if (dy <= 1e-6 && dx > 1e-6) add(ys, w.a.dy);
      if (dx <= 1e-6 && dy > 1e-6) add(xs, w.a.dx);
    }
    for (final c in doc.columns) {
      add(xs, c.at.dx);
      add(ys, c.at.dy);
    }
    for (final b in doc.beams) {
      final dx = (b.b.dx - b.a.dx).abs();
      final dy = (b.b.dy - b.a.dy).abs();
      if (dy <= 1e-6 && dx > 1e-6) add(ys, b.a.dy);
      if (dx <= 1e-6 && dy > 1e-6) add(xs, b.a.dx);
    }

    xs.sort();
    ys.sort();
    return PlanAxes(
      vertical: [
        for (var i = 0; i < xs.length; i++)
          PlanAxis(at: xs[i], label: letterAxis(i), horizontal: false),
      ],
      horizontal: [
        for (var i = 0; i < ys.length; i++)
          PlanAxis(at: ys[i], label: numberAxis(i), horizontal: true),
      ],
    );
  }

  /// A, B, ... Z, then AA, AB: what a drawing uses once it runs past the
  /// alphabet, and never a second A.
  static String letterAxis(int i) {
    var n = i;
    var s = '';
    do {
      s = String.fromCharCode(65 + n % 26) + s;
      n = n ~/ 26 - 1;
    } while (n >= 0);
    return s;
  }

  static String numberAxis(int i) => '${i + 1}';

  /// The two axes a point stands between, which is how a member is named on a
  /// drawing: the letter before it, the number below it.
  String? nameOf(Offset p, {double toleranceM = 1e-3}) {
    String? letter;
    String? number;
    for (final a in vertical) {
      if ((a.at - p.dx).abs() <= toleranceM) letter = a.label;
    }
    for (final a in horizontal) {
      if ((a.at - p.dy).abs() <= toleranceM) number = a.label;
    }
    if (letter == null || number == null) return null;
    return '$letter$number';
  }

  /// How far outside the drawing the axes reach: a line that stops at the last
  /// wall is a line the reader has to find the end of.
  static const double overshootM = 0.9;

  /// The drawing's own extent, with the axes' overshoot added, so a sheet that
  /// carries axes is laid out to hold them.
  static ({double minX, double minY, double maxX, double maxY}) extent(
    PlanAxes axes, {
    required double minX,
    required double minY,
    required double maxX,
    required double maxY,
  }) {
    final pad = overshootM;
    return (
      minX: axes.vertical.isEmpty ? minX : minX - pad,
      maxX: axes.vertical.isEmpty ? maxX : maxX + pad,
      minY: axes.horizontal.isEmpty ? minY : minY - pad,
      maxY: axes.horizontal.isEmpty ? maxY : maxY + pad,
    );
  }

  /// The span of the axes in model metres, for a painter that draws them
  /// across the sheet.
  static double spanOf(Iterable<double> values, {double fallback = 0}) {
    if (values.isEmpty) return fallback;
    return values.reduce(math.max) - values.reduce(math.min);
  }
}
