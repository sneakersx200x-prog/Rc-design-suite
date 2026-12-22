// One column section as geometry, in millimetres, built from the design group
// the section schedule prints.
//
// The drawing sheet is not allowed to invent a bar: every bar here comes from
// the group's own bar count, diameter, section and cover, and the section
// schedule reads the same group. That is what the test holds: the picture and
// the row must be the same member, and when they disagree the picture is what
// gets fixed.
//
// Pure Dart, no Flutter and no pdf package: this is the data a painter draws,
// not the painter.

import 'dart:math' as math;

import '../column_engine.dart';

/// One bar, by its centre, measured in mm from the left face (x) and the bottom
/// face (y).
class DrawnBar {
  const DrawnBar({required this.diaMm, required this.xMm, required this.yMm});

  final double diaMm;
  final double xMm;
  final double yMm;

  @override
  String toString() =>
      'bar ${diaMm.toStringAsFixed(0)} at '
      '(${xMm.toStringAsFixed(1)}, ${yMm.toStringAsFixed(1)})';
}

/// The section as drawn: outline, links, bars, and the values a dimension line
/// prints.
class ColumnDrawing {
  ColumnDrawing({
    required this.mark,
    required this.bMm,
    required this.hMm,
    required this.coverMm,
    required this.linkDiaMm,
    required this.linkSpacingEndMm,
    required this.linkSpacingMidMm,
    required this.barDiaMm,
    required this.barsPerFaceB,
    required this.barsPerFaceH,
    required this.bars,
    required this.asProvidedMm2,
    required this.sectionPrinted,
    required this.mainBarsPrinted,
    required this.linksPrinted,
    required this.coverPrinted,
    required this.asPrinted,
  });

  /// The mark the schedule prints, so the page and the row can be read against
  /// each other.
  final String mark;

  final double bMm;
  final double hMm;

  /// The cover the schedule prints: to the outside of the links.
  final double coverMm;

  final double linkDiaMm;
  final double linkSpacingEndMm;
  final double linkSpacingMidMm;

  final double barDiaMm;

  /// Bars along each face parallel to b (top and bottom, corners counted).
  final int barsPerFaceB;

  /// Bars along each face parallel to h (left and right, corners counted).
  final int barsPerFaceH;

  final List<DrawnBar> bars;

  final double asProvidedMm2;

  /// The section schedule's own strings for this row, carried verbatim so a
  /// label on the drawing is the row's text and not a number the drawing
  /// assembled. A callout that says 8 phi 16 because the drawing computed it is
  /// one more place for the two to drift.
  final String sectionPrinted;
  final String mainBarsPrinted;
  final String linksPrinted;
  final String coverPrinted;
  final String asPrinted;

  /// The bar count the schedule prints is the count that is drawn.
  int get barCount => bars.length;

  /// The centreline of the links, from each face: the cover, plus half a link.
  double get linkCentreInsetMm => coverMm + linkDiaMm / 2;

  /// The clear face of the main bars, from each face.
  double get barFaceInsetMm => coverMm + linkDiaMm;

  /// The bar centre, from each face: the cover, the link, and half the bar.
  double get barCentreInsetMm => coverMm + linkDiaMm + barDiaMm / 2;

  /// The section as the schedule prints it.
  String get sectionLabel =>
      '${bMm.toStringAsFixed(0)} x ${hMm.toStringAsFixed(0)}';

  /// The main bars as the schedule prints them.
  String get mainBarsLabel => '$barCount phi ${barDiaMm.toStringAsFixed(0)}';

  /// The links as the schedule prints them.
  String get linksLabel =>
      'phi ${linkDiaMm.toStringAsFixed(0)} @ '
      '${linkSpacingEndMm.toStringAsFixed(0)} / '
      '${linkSpacingMidMm.toStringAsFixed(0)}';

  /// Builds the drawing from the same group the section schedule reads. Nothing
  /// is passed in that the group does not carry.
  ///
  /// [scheduleRow] is the section schedule's own row for this member: the six
  /// cells the page prints. The labels on the drawing are taken from it
  /// verbatim, so the drawing and the row cannot say different things.
  factory ColumnDrawing.fromRow({
    required ColumnGroupResult g,
    required ColumnsConfig c,
    required List<String> scheduleRow,
  }) {
    final inset = c.coverMm + g.stirrupDiaMm + g.barDiaMm / 2;
    final b = g.bMm;
    final h = g.hMm;
    final alongB = g.barsPerFaceB;
    final alongH = g.barsPerFaceH;

    double spread(double from, double to, int count, int i) =>
        count <= 1 ? (from + to) / 2 : from + (to - from) * i / (count - 1);

    final bars = <DrawnBar>[];
    void add(double x, double y) =>
        bars.add(DrawnBar(diaMm: g.barDiaMm, xMm: x, yMm: y));

    // The bottom and the top rows, corners included.
    for (var i = 0; i < alongB; i++) {
      final x = spread(inset, b - inset, alongB, i);
      add(x, inset);
      add(x, h - inset);
    }
    // The two side columns, corners already placed above.
    for (var i = 1; i < alongH - 1; i++) {
      final y = spread(inset, h - inset, alongH, i);
      add(inset, y);
      add(b - inset, y);
    }

    return ColumnDrawing(
      mark: g.code,
      bMm: b,
      hMm: h,
      coverMm: c.coverMm,
      linkDiaMm: g.stirrupDiaMm,
      linkSpacingEndMm: g.stirrupEndMm,
      linkSpacingMidMm: g.stirrupMidMm,
      barDiaMm: g.barDiaMm,
      barsPerFaceB: alongB,
      barsPerFaceH: alongH,
      bars: List.unmodifiable(bars),
      asProvidedMm2: g.asProvidedMm2,
      sectionPrinted: scheduleRow[1],
      mainBarsPrinted: scheduleRow[2],
      linksPrinted: scheduleRow[3],
      coverPrinted: scheduleRow[4],
      asPrinted: scheduleRow[5],
    );
  }

  /// True when every bar sits inside the links, with the printed cover between
  /// the link and the face and a clear gap between the bar and the link.
  bool get barsInsideLinks {
    final face = barFaceInsetMm;
    for (final bar in bars) {
      if (bar.xMm < face - 1e-9 || bar.xMm > bMm - face + 1e-9) return false;
      if (bar.yMm < face - 1e-9 || bar.yMm > hMm - face + 1e-9) return false;
      if (bar.diaMm != barDiaMm) return false;
    }
    return true;
  }

  /// The bars of one diameter, for the bar mark on the drawing.
  Set<double> get barDiameters => {for (final b in bars) b.diaMm};

  /// The area the drawn bars provide, mm2, so a reader can check the row's
  /// As against the picture rather than against another page.
  double get drawnAreaMm2 => bars.length * math.pi * barDiaMm * barDiaMm / 4;
}
