// One column as a shop drawing: the elevation and the section, in millimetres,
// from the same group the schedule prints.
//
// The bars, the links, the section and the cover all come from the
// ColumnDrawing the report layer already holds, so the DXF and the PDF cannot
// show different steel for the same column. The height and the link zones come
// from the group, which is the engine's own result, not a second design.
//
// The sheet is drawn at 1:1 in millimetres and plotted at 1:20, which is the
// scale the annotation sizes below are chosen for: a 60 mm dimension text is
// 3 mm on paper.
//
// The elevation is broken. A nine-metre column drawn whole is a hair on an A3
// sheet and a waste of model space; two shown lengths with break lines between
// them is what a column sheet looks like on site. The full height is still
// dimensioned across the break, with the real number printed on it, so the
// break costs no information.
//
// What is drawn, and what is not:
//   * The elevation carries the bars of the face the section shows, the links
//     in their two end zones and in the middle, and the height dimensions.
//   * The bars are drawn through both shown lengths. The lap is not drawn,
//     because the engine holds no splice length for a group; the cut length of
//     every bar is on the bar schedule, which is where a fixer reads it.
//   * Nothing is invented: a value the model does not carry is left off the
//     drawing rather than drawn as a plausible number.

import 'dart:math' as math;

import '../column_engine.dart';
import '../report/column_drawing.dart';
import 'dxf_document.dart';
import '../app_identity.dart';

/// The layer names. A man opening the file in AutoCAD sees these names in the
/// layer manager, so they are the names of the things he thinks in.
/// The layers, named for what the geometry is rather than for which element
/// drew it: a man opening the file turns off everything but REBAR and sees the
/// steel on every sheet.
class DxfLayers {
  /// Concrete: outlines, sections, the solid the steel sits in. Black, with a
  /// thin line: on a printed sheet the steel is the subject and the concrete
  /// is the thing it sits in.
  static const concrete = 'CONCRETE';

  /// The main bars, bottom and top. Red.
  static const bars = 'REBAR';

  /// The links and stirrups: the steel that holds the main bars where the
  /// design put them. Blue, and a step thinner than a main bar.
  static const links = 'LINKS';

  /// The secondary steel: the cross mat of a footing or a slab, the
  /// distribution bar of a stair, a wall's horizontal steel. Green.
  static const mesh = 'MESH';

  /// Edges that are hidden, or above the cut: dashed, because the geometry
  /// says so and not because a reader guesses it.
  static const hidden = 'HIDDEN';

  /// Dimensions and their lines. Black and the thinnest line on the sheet: a
  /// number never competes with the drawing it measures.
  static const dims = 'DIM';

  static const text = 'TEXT';
  static const title = 'TITLE';

  /// The column outline on a footing plan, on its own layer so a setting-out
  /// line is not lost among the bars. Heavy, because it is a setting-out line.
  static const column = 'COLUMN';

  /// Notes, and anything the sheet has to say that is not a drawing. Orange.
  static const notes = 'NOTES';

  /// A warning, and a conflict shown as a filled area: a bar that does not fit,
  /// a rise that does not reach its level, a zone that clashes. One layer and
  /// one shade, so a man who sees olive on a sheet knows the drawing is telling
  /// him something rather than describing something.
  static const warn = 'WARN';

  /// The grid axes. Dash-dot, 0.18 mm: the pattern identifies the line, and
  /// the weight sits between the steel and the dimensions so a greyscale print
  /// still separates an axis from a dimension line.
  static const centre = 'CENTRE';
}

/// Declares the layers every element drawing uses, with a colour and a printed
/// line width each.
///
/// The palette is the user's: black for the geometry, red for the main bars,
/// blue for the links, green for the secondary steel, orange for the notes, and
/// khaki for a conflict shown as an area. There is no yellow on a sheet. Colour
/// here carries meaning, so a man reading a black-and-white copy still sees the
/// steel as the heavier line and the concrete as the thin one.
void addElementLayers(DxfDocument doc) {
  // The weight hierarchy, in millimetres at plot scale, as he asked for it:
  // the geometry is the heaviest class, the steel one class thinner, and the
  // dimensions and the hatching the thinnest. It has to hold in a greyscale
  // print, where the colour is gone and the weight is all that is left.
  doc.layer(DxfLayers.concrete, kDxfBlack, lineWeightMm: 0.35);
  doc.layer(DxfLayers.bars, kDxfMainBarColor, lineWeightMm: 0.25);
  doc.layer(
    DxfLayers.links,
    kDxfLinkColor,
    lineWeightMm: 0.25,
    trueColor: kDxfLinkRgb,
  );
  doc.layer(DxfLayers.mesh, kDxfMeshColor, lineWeightMm: 0.25);
  doc.layer(
    DxfLayers.hidden,
    kDxfBlack,
    lineType: 'DASHED',
    lineWeightMm: 0.13,
  );
  doc.layer(DxfLayers.dims, kDxfBlack, lineWeightMm: 0.13);
  doc.layer(DxfLayers.text, kDxfBlack, lineWeightMm: 0.13);
  doc.layer(DxfLayers.title, kDxfBlack, lineWeightMm: 0.25);
  doc.layer(DxfLayers.column, kDxfBlack, lineWeightMm: 0.50);
  doc.layer(DxfLayers.notes, kDxfNoteColor, lineWeightMm: 0.13);
  doc.layer(
    DxfLayers.centre,
    kDxfBlack,
    lineType: 'DASHDOT',
    lineWeightMm: 0.18,
  );
  doc.layer(
    DxfLayers.warn,
    kDxfWarnColor,
    lineWeightMm: 0.25,
    trueColor: kDxfWarnRgb,
  );
}

/// The six cells the section schedule prints for a column group.
///
/// The drawing takes its labels from this row, not from numbers it assembles
/// itself, so a mark on the drawing and a row in the schedule cannot disagree.
/// It is the same six cells [SectionsPdfReport.columnRows] prints, and
/// test/column_dxf_test.dart holds the two equal for every group of his
/// building.
List<String> columnScheduleRow(ColumnGroupResult g, ColumnsConfig c) => [
  g.code,
  '${_whole(g.bMm)} x ${_whole(g.hMm)}',
  '${g.barCount} phi ${_whole(g.barDiaMm)}',
  'phi ${_whole(g.stirrupDiaMm)} @ ${_whole(g.stirrupEndMm)} / '
      '${_whole(g.stirrupMidMm)}',
  _whole(c.coverMm),
  _whole(g.asProvidedMm2),
];

String _whole(double v) => v.toStringAsFixed(0);

/// A column sheet: elevation on the left, section on the right, the member's
/// own labels under the section, and a title strip at the foot.
/// Which view of the column a document carries. A sheet that gives the
/// elevation and the section a cell each builds two documents, so each one is
/// fitted, titled and scaled on its own.
enum ColumnPart { both, elevation, section }

class ColumnDxf {
  /// A sheet built straight from the design group, which is what a screen
  /// holds. The drawing's labels come from the schedule's own row.
  factory ColumnDxf.fromGroup({
    required ColumnGroupResult group,
    required ColumnsConfig config,
    required String projectName,
    String revision = 'A',
    DateTime? date,
    bool isDemo = true,
    double textScale = 1.0,
    bool labelBlock = true,
    bool titleStrip = true,
  }) => ColumnDxf(
    drawing: ColumnDrawing.fromRow(
      g: group,
      c: config,
      scheduleRow: columnScheduleRow(group, config),
    ),
    group: group,
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    textScale: textScale,
    labelBlock: labelBlock,
    titleStrip: titleStrip,
  );

  const ColumnDxf({
    required this.drawing,
    required this.group,
    required this.projectName,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
    this.heightMmOverride,
    this.titleStrip = true,
    this.labelBlock = true,
    this.textScale = 1.0,
    this.part = ColumnPart.both,
    this.barCallouts = true,
  });

  final ColumnDrawing drawing;
  final ColumnGroupResult group;
  final String projectName;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  /// The height the elevation is drawn at, when the sheet shows one storey of a
  /// column that runs through several: a column is built storey by storey, so
  /// the detail is one storey, not the whole shaft with a break in it.
  final double? heightMmOverride;

  /// Whether the drawing carries its own title strip. On a sheet that already
  /// has a title block, a second one is a strip of the same words twice - and
  /// the room it takes is room the detail could have been bigger with.
  final bool titleStrip;

  /// The block of words under the section: the mark, the bars, the link zones,
  /// the section checks and where L_conf comes from. A sheet that prints those
  /// in its own schedule turns it off, so the drawing's own extent is its
  /// geometry and the numbers stay at the sheet's text size instead of being
  /// shrunk with the drawing.
  final bool labelBlock;

  /// How much bigger the words are drawn than the geometry: a sheet that places
  /// this drawing at a scale of its own multiplies the text by 1/that scale, so
  /// the words print at the sheet's size and not at the drawing's.
  final double textScale;

  /// The view this document draws: both side by side, or one of them alone.
  final ColumnPart part;

  /// The bar notes that sit at the column's left face. A sheet that prints them
  /// itself, under the drawing, sets this false: a note inside the drawing is
  /// fitted with it, and a long note at the drawing's own size shrinks the
  /// drawing to make room for the words.
  final bool barCallouts;

  /// The length shown at the foot of the elevation and at its head, mm. The
  /// middle is cut out and the break lines say so.
  static const double shownBottomMm = 1700;
  static const double shownTopMm = 1700;

  /// The height of the gap the break occupies, mm.
  static const double breakGapMm = 600;

  /// The drawing, in millimetres, with its own origin at the bottom-left of the
  /// elevation.
  DxfDocument build() {
    final doc = DxfDocument(title: 'Column ${drawing.mark}');
    addElementLayers(doc);

    final b = drawing.bMm;
    final height =
        heightMmOverride ?? (group.groupHeightM * 1000).roundToDouble();
    final view = _BrokenElevation(height);

    final sectionX = b + math.max(900, b * 1.6);
    switch (part) {
      case ColumnPart.elevation:
        _elevation(doc, x: 0, y: 0, width: b, view: view);
      case ColumnPart.section:
        _section(doc, x: 0, y: 0);
      case ColumnPart.both:
        _elevation(doc, x: 0, y: 0, width: b, view: view);
        _section(doc, x: sectionX, y: 0);
        final labelsEnd = labelBlock ? _labels(doc, x: sectionX, y: 0) : -1200.0;
        if (titleStrip) {
          _title(doc, width: sectionX + b + 700, footY: -labelsEnd + 700);
        }
    }
    // Once, at the end, over every word the drawing has: a scale applied
    // halfway leaves the words drawn after it at one size and the rest at
    // another, and no single factor can then print them all at 2.5 mm.
    doc.scaleText(textScale);
    return doc;
  }

  void _elevation(
    DxfDocument doc, {
    required double x,
    required double y,
    required double width,
    required _BrokenElevation view,
  }) {
    final drawnH = view.drawnHeightMm;

    // The concrete: two faces, the foot, the head, and the break lines where
    // the middle was cut out.
    doc.line(x, y, x, y + drawnH, layer: DxfLayers.concrete);
    doc.line(x + width, y, x + width, y + drawnH, layer: DxfLayers.concrete);
    doc.line(x, y, x + width, y, layer: DxfLayers.concrete);
    doc.line(x, y + drawnH, x + width, y + drawnH, layer: DxfLayers.concrete);
    if (view.broken) {
      _breakLines(doc, x: x, width: width, at: view.breakStartDrawnMm);
      _breakLines(doc, x: x, width: width, at: view.breakEndDrawnMm);
    }

    // The bars of the face the section shows: the bottom row of the section,
    // carried up both shown lengths at the same positions.
    final faceBars =
        drawing.bars
            .where((bar) => (bar.yMm - drawing.barCentreInsetMm).abs() < 0.001)
            .toList()
          ..sort((p, q) => p.xMm.compareTo(q.xMm));
    for (final bar in faceBars) {
      final bx = x + bar.xMm;
      doc.line(bx, y, bx, y + view.breakStartDrawnMm, layer: DxfLayers.bars);
      doc.line(
        bx,
        y + view.breakEndDrawnMm,
        bx,
        y + drawnH,
        layer: DxfLayers.bars,
      );
    }

    // The links, at the levels the engine's spacing puts them, each drawn only
    // if it falls in a shown length.
    final endZone = group.confineLengthMm;
    for (final level in _linkLevels(view.heightMm, endZone)) {
      final drawn = view.toDrawn(level);
      if (drawn == null) continue;
      doc.line(x, y + drawn, x + width, y + drawn, layer: DxfLayers.links);
    }

    doc.text(
      'ELEVATION',
      x: x,
      y: y + drawnH + 260,
      heightMm: 120,
      layer: DxfLayers.text,
    );

    // The break says what it is: a label beside the cut, so the two lengths are
    // read as one member and the total is on the sheet twice - once on the
    // dimension, once in words.
    if (view.broken) {
      doc.text(
        'BREAK',
        x: x + width + 120,
        y: y + view.breakStartDrawnMm - 40,
        heightMm: 140,
        layer: DxfLayers.text,
      );
      doc.text(
        'TOTAL ${view.heightMm.toStringAsFixed(0)}',
        x: x + width + 120,
        y: y + view.breakEndDrawnMm + 20,
        heightMm: 140,
        layer: DxfLayers.text,
      );
    }

    // The link spacings, written on the lengths they apply to: a note that says
    // 100/200 over the whole elevation leaves the reader to guess where the 100
    // is, and the zones are the whole point of the two spacings.
    if (endZone > 0) {
      // A leader out to clear space, then the words: written on top of the
      // links the note is read through a grid of lines.
      // Left of the elevation, below the height dimension: the right side is
      // where the section's own dimensions print.
      final noteX = x - 680;
      final endSpacing = drawing.linkSpacingEndMm;
      final midSpacing = drawing.linkSpacingMidMm;
      // Each note says which zone it belongs to, in words. "100/200" on its own
      // leaves the reader to guess where the 100 is, and the zone is the whole
      // point of two spacings: a link at 100 is confinement, at 200 it is not.
      // Right-aligned at the column's left face, so the words grow away from the
      // drawing instead of across it: a note that runs into the bars is a note
      // read through a grid.
      void note(double atY, String spacing, String where) {
        const th = 140.0;
        doc.line(x, atY, noteX + 300 * textScale, atY, layer: DxfLayers.dims);
        doc.text(
          spacing,
          x: noteX + 150 * textScale,
          y: atY - th * 0.15,
          heightMm: th,
          layer: DxfLayers.text,
          align: DxfAlign.right,
        );
        doc.text(
          where,
          x: noteX + 150 * textScale,
          y: atY - th * 1.6,
          heightMm: th,
          layer: DxfLayers.text,
          align: DxfAlign.right,
        );
      }

      if (barCallouts) {
      note(
        y + endZone / 2,
        'phi ${_whole(drawing.linkDiaMm)} @ ${_whole(endSpacing)}',
        'top & bottom, L_conf = ${_whole(group.confineLengthMm)}',
      );
      note(
        y + view.breakStartDrawnMm / 2,
        'phi ${_whole(drawing.linkDiaMm)} @ ${_whole(midSpacing)}',
        'between (middle)',
      );
      }
    }

    // The height, on the left, measured across the break and printing the real
    // height rather than the length that was drawn.
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + drawnH),
      axis: DxfDimAxis.y,
      lineAtMm: x - 300,
      layer: DxfLayers.dims,
      textHeightMm: 140,
      arrowMm: 70,
      textOverride: view.heightMm.toStringAsFixed(0),
    );
    // The width, at the foot. The line is dropped far enough that the number
    // clears the outline: the writer sets the number 167 mm above its own line,
    // and at 140 mm high a number on a line 300 mm down pokes 7 mm into the
    // column. Measured on the sheet, not guessed.
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + width, y),
      axis: DxfDimAxis.x,
      // Low enough that the number it prints clears the caption a set writes
      // under the drawing: the two were 27 units apart, which is a collision
      // however it is measured.
      lineAtMm: y - 600,
      layer: DxfLayers.dims,
      textHeightMm: 140,
      arrowMm: 70,
    );
    // The two confined end zones, on the right of the elevation, when the
    // engine gives a length for them. A zone of zero would be a dimension
    // measuring nothing, so it is left off.
    if (endZone > 0 && endZone * 2 < view.heightMm) {
      doc.dimension(
        a: DxfPoint(x + width, y),
        b: DxfPoint(x + width, y + endZone),
        axis: DxfDimAxis.y,
        // The line is right of the column, so the number goes to its far side:
        // inside, a 140 mm-high "500" reached back across the outline and sat
        // across its own extension line.
        lineAtMm: x + width + 220,
        textOutside: true,
        layer: DxfLayers.dims,
        textHeightMm: 140,
        arrowMm: 70,
      );
      doc.dimension(
        a: DxfPoint(x + width, y + drawnH - endZone),
        b: DxfPoint(x + width, y + drawnH),
        axis: DxfDimAxis.y,
        lineAtMm: x + width + 220,
        textOutside: true,
        layer: DxfLayers.dims,
        textHeightMm: 140,
        arrowMm: 70,
      );
    }
  }

  /// The two lines that say the middle is cut away: a shallow zigzag across the
  /// column at each end of the gap.
  void _breakLines(
    DxfDocument doc, {
    required double x,
    required double width,
    required double at,
  }) {
    final amp = math.min(width * 0.22, 110.0);
    final step = width / 6;
    doc.polyline(
      [
        DxfPoint(x - 60, at),
        DxfPoint(x + step, at + amp),
        DxfPoint(x + step * 2, at - amp),
        DxfPoint(x + step * 3, at + amp),
        DxfPoint(x + step * 4, at - amp),
        DxfPoint(x + step * 5, at + amp),
        DxfPoint(x + width + 60, at),
      ],
      layer: DxfLayers.concrete,
      closed: false,
    );
  }

  /// The levels a link is drawn at, in true millimetres from the base: the end
  /// spacing through each confined zone, the mid spacing between them, and a
  /// link at the head.
  List<double> _linkLevels(double height, double endZone) {
    final levels = <double>[];
    final endSpacing = drawing.linkSpacingEndMm;
    final midSpacing = drawing.linkSpacingMidMm;
    if (endSpacing <= 0 || midSpacing <= 0 || height <= 0) return levels;

    for (var at = endSpacing; at <= endZone + 0.001; at += endSpacing) {
      levels.add(at);
    }
    final from = endZone > 0 ? endZone : 0.0;
    final to = height - (endZone > 0 ? endZone : 0);
    for (var at = from + midSpacing; at < to - 0.001; at += midSpacing) {
      levels.add(at);
    }
    if (endZone > 0) {
      for (
        var at = height - endSpacing;
        at > height - endZone - 0.001;
        at -= endSpacing
      ) {
        levels.add(at);
      }
    } else {
      levels.add(height - endSpacing);
    }
    levels.sort();
    return levels;
  }

  /// The section: the outline, the link, the bars, and the two dimensions.
  void _section(DxfDocument doc, {required double x, required double y}) {
    final b = drawing.bMm;
    final h = drawing.hMm;
    doc.text(
      'SECTION',
      x: x,
      y: y + h + 260 * textScale,
      heightMm: 140,
      layer: DxfLayers.text,
    );
    doc.rect(x, y, b, h, layer: DxfLayers.concrete);

    // The link, its centreline inset from the face by the cover plus half a
    // link, drawn as four lines with rounded corners and its 135 degree hook at
    // the top right.
    final inset = drawing.linkCentreInsetMm;
    final r = (drawing.linkDiaMm * 2.5).clamp(20.0, 60.0);
    final left = x + inset, right = x + b - inset;
    final bottom = y + inset, top = y + h - inset;
    doc.line(left + r, bottom, right - r, bottom, layer: DxfLayers.links);
    doc.line(right, bottom + r, right, top - r, layer: DxfLayers.links);
    doc.line(left + r, top, right - r, top, layer: DxfLayers.links);
    doc.line(left, bottom + r, left, top - r, layer: DxfLayers.links);
    doc.arc(
      left + r,
      bottom + r,
      r,
      startDeg: 180,
      endDeg: 270,
      layer: DxfLayers.links,
    );
    doc.arc(
      right - r,
      bottom + r,
      r,
      startDeg: 270,
      endDeg: 360,
      layer: DxfLayers.links,
    );
    doc.arc(
      right - r,
      top - r,
      r,
      startDeg: 0,
      endDeg: 90,
      layer: DxfLayers.links,
    );
    doc.arc(
      left + r,
      top - r,
      r,
      startDeg: 90,
      endDeg: 180,
      layer: DxfLayers.links,
    );
    final hook = drawing.linkDiaMm * 6;
    doc.line(
      right - r * 0.3,
      top - r * 0.3,
      right - r * 0.3 - hook * 0.7,
      top - r * 0.3 - hook * 0.7,
      layer: DxfLayers.links,
    );

    // The bars, at the centres the drawing holds.
    for (final bar in drawing.bars) {
      doc.circle(
        x + bar.xMm,
        y + bar.yMm,
        bar.diaMm / 2,
        layer: DxfLayers.bars,
      );
    }

    // The two section dimensions, and their numbers outside the outline: the
    // writer puts a number above its own line, and above a bottom dimension is
    // inside the section. The line is dropped far enough that the number lands
    // under the outline, where a 450 mm section has room for it.
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x + b, y),
      axis: DxfDimAxis.x,
      lineAtMm: y - 300,
      layer: DxfLayers.dims,
    );
    doc.dimension(
      a: DxfPoint(x, y),
      b: DxfPoint(x, y + h),
      axis: DxfDimAxis.y,
      lineAtMm: x - 180,
      layer: DxfLayers.dims,
    );

    // The cover is a note with a leader, not a dimension: a 25 mm dimension with
    // an arrowhead in it is a smudge at any plot scale. The leader starts on the
    // gap it points at - the cover between the face and the link, at the top
    // right corner - runs out clear of the section, and turns along its own
    // shoulder to the words.
    final coverAt = DxfPoint(x + b - drawing.coverMm / 2, y + h);
    final shoulder = DxfPoint(x + b + 220, y + h + 240);
    doc.line(
      coverAt.x,
      coverAt.y,
      shoulder.x,
      shoulder.y,
      layer: DxfLayers.dims,
    );
    doc.line(
      shoulder.x,
      shoulder.y,
      shoulder.x + 140,
      shoulder.y,
      layer: DxfLayers.dims,
    );
    doc.solid(
      DxfPoint(coverAt.x, coverAt.y),
      DxfPoint(coverAt.x + 22, coverAt.y + 6),
      DxfPoint(coverAt.x + 6, coverAt.y + 22),
      layer: DxfLayers.dims,
    );
    if (barCallouts)
    doc.text(
      'COVER ${drawing.coverPrinted}',
      x: shoulder.x + 160,
      y: shoulder.y - 20,
      heightMm: 140,
      layer: DxfLayers.text,
    );
  }

  /// The member's own labels, under the section: the mark, the section, the
  /// bars, the links, each the schedule's own string.
  /// The labels under the section. Returns how far down they reach, so the
  /// title strip is placed under them and not at a fixed height the labels
  /// outgrow.
  double _labels(DxfDocument doc, {required double x, required double y}) {
    var at = y - 800;
    void line(String s, {double size = 80}) {
      doc.text(s, x: x, y: at, heightMm: size, layer: DxfLayers.text);
      at -= size * 1.8;
    }

    line('${drawing.mark}   ${drawing.sectionLabel}', size: 200);
    line('MAIN: ${drawing.mainBarsPrinted}');
    line('LINKS: ${drawing.linksPrinted}');
    // The row's two spacings, each said in the zone it applies to. The row
    // itself stays the schedule's own cell, so the sheet and the schedule
    // cannot disagree; this is the sheet explaining what the cell means.
    if (drawing.linkSpacingEndMm != drawing.linkSpacingMidMm) {
      line(
        '   @ ${_whole(drawing.linkSpacingEndMm)} at top & bottom over '
        'L_conf = ${_whole(group.confineLengthMm)}',
        size: 140,
      );
      line('   @ ${_whole(drawing.linkSpacingMidMm)} between', size: 65);
    }
    line('As = ${drawing.asPrinted} mm2   BARS: ${drawing.barCount}');
    final minSide = math.min(drawing.bMm, drawing.hMm);
    final maxSide = math.max(drawing.bMm, drawing.hMm);
    final ratio = maxSide <= 0 ? 0.0 : minSide / maxSide;
    line(
      'SECTION: least side ${_whole(minSide)} >= 300 (6-8-2-2-3-a) '
      '${minSide >= 300 ? 'OK' : 'REVIEW'}   '
      'ratio ${ratio.toStringAsFixed(2)} >= 0.40 '
      '${ratio >= 0.40 ? 'OK' : 'REVIEW'}',
      size: 140,
    );
    // Two short lines, because one long one runs off the detail and over the
    // schedule: the number, then where the number comes from.
    line(
      'L_conf = ${_whole(group.confineLengthMm)} = max(b, h, clear/6, 450)',
      size: 140,
    );
    line('450 is the app default; Fig 6-35 leaves it as l', size: 140);
    return at;
  }

  /// The strip at the foot: what the sheet is, whose project, and the revision.
  void _title(DxfDocument doc, {required double width, required double footY}) {
    final y = -footY;
    doc.line(0, y, width, y, layer: DxfLayers.title);
    doc.text(
      'COLUMN ${drawing.mark}   SECTION AND ELEVATION   (mm)',
      x: 0,
      y: y - 300,
      heightMm: 150,
      layer: DxfLayers.title,
    );
    doc.text(
      'Project: $projectName',
      x: 0,
      y: y - 480,
      heightMm: 90,
      layer: DxfLayers.title,
    );
    final d = date;
    final stamp = d == null
        ? ''
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
              '${d.day.toString().padLeft(2, '0')}';
    doc.text(
      'Rev $revision   $stamp',
      x: 0,
      y: y - 620,
      heightMm: 75,
      layer: DxfLayers.title,
    );
    doc.text(
      'ECP 203-2025   $kAppName',
      x: 0,
      y: y - 740,
      heightMm: 75,
      layer: DxfLayers.title,
    );
  }
}

/// Where a true height lands on the broken elevation, and where the break is.
class _BrokenElevation {
  _BrokenElevation(this.heightMm);

  final double heightMm;

  /// The bottom length shown, and the top length shown. A column shorter than
  /// both plus the gap is drawn whole: breaking a 2 m column would be a lie
  /// about its proportions for no gain.
  double get _bottom => math.min(ColumnDxf.shownBottomMm, heightMm);
  double get _top => math.min(ColumnDxf.shownTopMm, heightMm);
  double get _gap => heightMm > _bottom + _top ? ColumnDxf.breakGapMm : 0.0;

  bool get broken => _gap > 0;

  /// The drawn height: what the elevation occupies on the sheet.
  double get drawnHeightMm => _bottom + _gap + _top;

  /// Where the cut starts, in drawn millimetres.
  double get breakStartDrawnMm => _bottom;

  /// Where the drawing resumes after the cut.
  double get breakEndDrawnMm => _bottom + _gap;

  /// A true height, as drawn. Null when the height falls inside the cut, which
  /// is what keeps a link from being drawn across the break.
  double? toDrawn(double trueMm) {
    if (!broken) return trueMm <= heightMm ? trueMm : null;
    if (trueMm <= _bottom) return trueMm;
    if (trueMm >= heightMm - _top) {
      return _bottom + _gap + (trueMm - (heightMm - _top));
    }
    return null;
  }
}

/// The lap factor from ECP 203-2025 Table 4-9, in multiples of the bar's
/// diameter. Tension and compression are different columns of that table and a
/// lap is one or the other, never both.
///
/// The table as it was read for this app:
///
///   fcu   fy 500 tension   fy 400/420/350 tension   fy 240/280 tension
///   20    not permitted    60                       38
///   25    67               55                       36
///   30    65               50                       35
///   35    57               45                       35
///   40    53               42                       35
///   45+   50               40                       35
///
///   compression: 40 for fy 400 and above, 35 below, at every grade.
///
/// Null means the table does not permit the combination - a cell that is a dash
/// is not a zero, and it does not go on a sheet as a number.
double? lapFactor(double fcu, double fy, {bool tension = true}) {
  if (fy >= 450) {
    if (!tension) return 40;
    if (fcu < 25) return null; // fy 500 is not permitted at fcu 20
    if (fcu < 30) return 67;
    if (fcu < 35) return 65;
    if (fcu < 40) return 57;
    if (fcu < 45) return 53;
    return 50;
  }
  if (fy >= 350) {
    if (!tension) return 40;
    if (fcu < 25) return 60;
    if (fcu < 30) return 55;
    if (fcu < 35) return 50;
    if (fcu < 40) return 45;
    if (fcu < 45) return 42;
    return 40;
  }
  // fy 240 and 280
  if (!tension) return 35;
  if (fcu < 25) return 38;
  if (fcu < 30) return 36;
  return 35;
}

/// A ribbed bar with a bent hook laps 0.75 of the table's length.
const double bentHookFactor = 0.75;

/// The lap length in millimetres, or null when the table does not permit the
/// combination. [bentHooks] applies the table's 0.75 for hooked bars; when it is
/// null the sheet prints both lengths rather than choosing.
double? lapLengthMm({
  required double fcu,
  required double fy,
  required double diaMm,
  bool tension = true,
  bool? bentHooks,
}) {
  final factor = lapFactor(fcu, fy, tension: tension);
  if (factor == null) return null;
  final straight = factor * diaMm;
  if (bentHooks == null) return straight;
  return bentHooks ? straight * bentHookFactor : straight;
}
