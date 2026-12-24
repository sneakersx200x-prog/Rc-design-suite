// What the drawing gives the model.
//
// A drawing can hold anything: walls at an angle, a balcony, a stair that sits
// where he put it. The engines behind the Model screen compute from a grid of
// spans, so the drawing hands them a grid only when the columns he placed are
// one: the same X positions crossed with the same Y positions, every
// intersection filled. Anything else is reported as what it is, with the count,
// and nothing is rounded onto a grid it does not have.

import 'plan_doc.dart';

class DrawnGrid {
  const DrawnGrid({
    required this.xs,
    required this.ys,
    required this.present,
    required this.expected,
  });

  /// The distinct column coordinates, ascending, in metres.
  final List<double> xs;
  final List<double> ys;

  /// How many of the intersections actually carry a column.
  final int present;
  final int expected;

  bool get isComplete =>
      present == expected && xs.length >= 2 && ys.length >= 2;

  List<double> get xSpans => [
    for (var i = 1; i < xs.length; i++) xs[i] - xs[i - 1],
  ];
  List<double> get ySpans => [
    for (var i = 1; i < ys.length; i++) ys[i] - ys[i - 1],
  ];

  double get widthM => xs.isEmpty ? 0 : xs.last - xs.first;
  double get depthM => ys.isEmpty ? 0 : ys.last - ys.first;

  /// Read the drawn columns as a grid, or null when fewer than two columns sit
  /// on either axis. Coordinates within [tolM] are the same grid line: a finger
  /// on a snapped point is exact, and a drawing that came from anywhere else
  /// should not lose a column to a millimetre.
  static DrawnGrid? of(PlanDoc doc, {double tolM = 0.03}) {
    if (doc.columns.length < 2) return null;
    final xs = <double>[];
    final ys = <double>[];
    void add(List<double> list, double v) {
      for (final e in list) {
        if ((e - v).abs() <= tolM) return;
      }
      list.add(v);
    }

    for (final c in doc.columns) {
      add(xs, c.at.dx);
      add(ys, c.at.dy);
    }
    xs.sort();
    ys.sort();
    if (xs.length < 2 || ys.length < 2) return null;

    var present = 0;
    for (final x in xs) {
      for (final y in ys) {
        final has = doc.columns.any(
          (c) => (c.at.dx - x).abs() <= tolM && (c.at.dy - y).abs() <= tolM,
        );
        if (has) present++;
      }
    }
    return DrawnGrid(
      xs: xs,
      ys: ys,
      present: present,
      expected: xs.length * ys.length,
    );
  }
}
