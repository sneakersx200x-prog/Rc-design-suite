import 'dart:math' as math;

// A shop drawing sheet: the frame, the title block, the bar schedule down the
// right-hand side, and the notes at the foot. Every sheet in the set is one of
// these, so the title block, the table and the notes sit in the same place on
// all of them - a man reading twelve sheets should not have to find the same
// table twelve times.
//
// The sheet is drawn at the scale it is printed at: an A3 is 420 x 297 mm on
// paper, so at 1:100 the sheet is 42 000 x 29 700 in the drawing's own
// millimetres, and a 2.5 mm note is 250 units high. Nothing here scales a
// drawing after it is made; the sheet is the size it prints.

import 'column_dxf.dart' show DxfLayers, addElementLayers;
import 'dxf_document.dart';
import '../app_identity.dart';

/// One row of the bar schedule: a mark, a bar, a count, a spacing, a length and
/// the weight that follows from them.
/// The shapes a schedule on this set draws. Straight for a bar that is cut and
/// placed; cranked for a bar that follows a change of level, which is the one
/// shape a stair cannot be built without.
enum BarShape {
  /// A straight cut bar, anchored by bond alone.
  straight,

  /// A straight bar with a 90 degree hook at one end: the anchorage into a
  /// support that bond alone cannot give.
  hooked,

  /// A bar bent to follow a change of level: the stair's crank.
  cranked,

  /// The bar that holds the main steel where it was put.
  distribution,

  /// A closed link with its two 135 degree hooks at one corner.
  stirrup,
}

class BarRow {
  const BarRow({
    required this.mark,
    required this.diaMm,
    required this.count,
    required this.spacingMm,
    required this.lengthMm,
    required this.purpose,
    this.quantity = 1,
    this.shape = BarShape.straight,
  });

  final String mark;
  final double diaMm;
  final int count;
  final double spacingMm;
  final double lengthMm;
  final String purpose;

  /// The bar's own shape, so the schedule can draw it: a cutter bends to a
  /// shape, not to a row of numbers.
  final BarShape shape;

  /// How many identical elements share this mark. Two columns with the same
  /// section, the same bars and the same storey are one mark with a count, not
  /// two marks - the schedule is a cutting list, and a cutter wants one line
  /// per bar, not one line per column.
  final int quantity;

  /// 7850 kg/m3 for steel: the weight of one bar times the number of them, times
  /// the number of identical elements. Merging two rows into one mark with a
  /// count leaves this unchanged.
  double get weightKg {
    final areaM2 = 3.141592653589793 * diaMm * diaMm / 4 / 1e6;
    return areaM2 * (lengthMm / 1000) * 7850 * count * quantity;
  }

  /// The mark as it prints: the mark, and the count when more than one element
  /// carries it.
  String get printedMark => quantity > 1 ? '$mark ($quantity)' : mark;

  /// Two rows are the same bar when everything a cutter needs matches: the
  /// storey the element stands in, what the bar is for, its diameter, its
  /// number in the element, its spacing, and its cut length. The element's own
  /// number is not part of it - that is the whole point of a mark.
  String get _key =>
      '${_storey(mark)}|$purpose|${diaMm.toStringAsFixed(2)}|$count|'
      '${spacingMm.toStringAsFixed(1)}|${lengthMm.toStringAsFixed(1)}';

  /// The storey band an element's mark names, when it names one: C1-G2 MAIN is
  /// in band G2, and a bar in G2 never merges with the same bar in G1.
  static String _storey(String mark) {
    final code = mark.split(' ').first;
    final dash = code.lastIndexOf('-');
    if (dash < 0) return '';
    final tail = code.substring(dash + 1);
    return tail.startsWith('G') ? tail : '';
  }

  /// The same list with identical bars merged into one mark carrying a count.
  /// The total weight is unchanged to the last decimal: each row's weight is
  /// multiplied by the number of elements merged into it, and nothing else
  /// changes.
  static List<BarRow> merged(List<BarRow> rows) {
    final byKey = <String, BarRow>{};
    final order = <String>[];
    for (final r in rows) {
      final held = byKey[r._key];
      if (held == null) {
        byKey[r._key] = r;
        order.add(r._key);
      } else {
        byKey[r._key] = BarRow(
          mark: held.mark,
          diaMm: held.diaMm,
          count: held.count,
          spacingMm: held.spacingMm,
          lengthMm: held.lengthMm,
          purpose: held.purpose,
          quantity: held.quantity + r.quantity,
        );
      }
    }
    return [for (final k in order) byKey[k]!];
  }
}

/// A sheet: frame, title block, bar schedule, notes, and the drawing area the
/// sheet's own view fills.
/// The paper a sheet prints on. A3 is the set's paper: it is what an office
/// printer takes and what a man can carry up a stair. A2 is for the one sheet
/// that has more on it than an A3 can hold at a readable size, and a sheet says
/// on its own title block which of them it is.
enum SheetPaper {
  a3(420, 297, 'A3'),
  a2(594, 420, 'A2');

  const SheetPaper(this.widthMm, this.heightMm, this.label);

  final double widthMm, heightMm;

  /// The word printed in the title block.
  final String label;
}

/// Every sheet's own bar rows, by sheet number, recorded as the sheet is built.
///
/// The unified schedule is assembled from this and from nothing else, so a row
/// it prints is a row a sheet prints: two tables that disagree about the same
/// bar is the one thing a bar schedule must never be.
final Map<String, List<BarRow>> sheetBarRows = {};

class ShopSheet {
  ShopSheet({
    required this.projectName,
    required this.number,
    required this.title,
    required this.scale,
    this.paper = SheetPaper.a3,
    this.notToScale = false,
    this.scheduleSlot = true,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  });

  final String projectName;

  /// The sheet's number as it is called on site: S-03.
  final String number;

  final String title;

  /// 1:100 is [scale] = 100.
  final int scale;
  final String revision;
  final DateTime? date;
  final bool isDemo;

  /// How many notes the sheet was built with, so the strips below the drawing
  /// are sized for what they hold.
  int _noteCount = 0;

  /// The paper this sheet prints on.
  final SheetPaper paper;

  /// A sheet that carries a table and no drawing is not drawn to a scale, and
  /// `SCALE 1:100` over an empty drawing area is a promise the sheet does not
  /// keep.
  final bool notToScale;

  /// Whether the sheet keeps a strip for a bar schedule.
  ///
  /// Every element sheet does, and an empty one says where its numbers come
  /// from. A cover, a notes page and the bar bending schedule do not: the
  /// placeholder then prints "BAR SCHEDULE / per project inputs" under a sheet
  /// that has no schedule, and on the bending schedule itself it prints a
  /// second, empty one beside the real table.
  final bool scheduleSlot;

  double get w => paper.widthMm * scale;
  double get h => paper.heightMm * scale;

  /// The sheet as it prints: one unit is one millimetre of the drawing.
  double get textMm => 2.5 * scale;

  /// The sheet's small text, 1.8 mm on the printed A3. The schedule's columns
  /// are now pitched as fractions of the block, so raising this no longer
  /// breaks the table; what still has to change with it is every sheet's
  /// drawing area, which must be asked for with the schedule and notes it
  /// actually has (drawingAreaFor) rather than the empty one.
  double get smallMm => 2.5 * scale;

  double get margin => 6.0 * scale;
  double get titleW => 100.0 * scale;
  double get titleH => 40.0 * scale;

  /// The strip at the foot that carries the notes, the level and the title
  /// block, mm. It grows with the notes it has to hold: a note that runs into
  /// the schedule is a note nobody reads.
  double notesStripH(int noteCount) {
    final lines = noteCount + 3;
    final needed = smallMm * 1.2 + lines * smallMm * 1.8 + smallMm * 1.5;
    // At least as tall as the title block it sits beside, or the schedule's
    // own rule crosses the title block's lines.
    final floor = titleH + smallMm * 3;
    final want = needed > floor ? needed : floor;
    final cap = h * 0.30;
    return want > cap ? cap : want;
  }

  /// The bar schedule's strip, from [barCount]. It is as tall as the rows need
  /// and no taller than a third of the sheet: a schedule that fills half the
  /// sheet is a schedule nobody can read the drawing past.
  double tableStripH(int barCount) {
    final blocks = tableBlocks(barCount);
    final perBlock = (barCount / blocks).ceil();
    final rowH = smallMm * 1.5;
    final needed = rowH * (perBlock + 3) + smallMm;
    final cap = h * 0.30;
    return needed > cap ? cap : needed;
  }

  /// How many blocks the rows are spread over, side by side.
  int tableBlocks(int barCount) {
    if (barCount <= 8) return 1;
    final blocks = (barCount / 8).ceil();
    return blocks > 4 ? 4 : blocks;
  }

  /// The drawing area: the whole width of the sheet above the schedule, so a
  /// detail is as large as the sheet allows. A view drawn outside it prints
  /// over the schedule.
  ({double x0, double y0, double x1, double y1}) drawingAreaFor(
    int barCount, {
    int noteCount = 3,
  }) {
    final tableTop =
        margin + notesStripH(noteCount) + tableStripH(barCount) + smallMm * 2;
    return (x0: margin, y0: tableTop, x1: w - margin, y1: h - margin);
  }

  /// The drawing area for a sheet whose schedule and notes are not known yet:
  /// the largest it can be.
  ({double x0, double y0, double x1, double y1}) get drawingArea =>
      drawingAreaFor(0, noteCount: 0);

  /// The strip the schedule and the notes took on the last [build], so the
  /// drawing area can be asked for the sheet that was actually drawn and not
  /// the empty one. A sheet that sizes its drawing against the empty area puts
  /// its details on top of the schedule as soon as the table grows.
  int _builtBars = 0;
  int _builtNotes = 0;

  /// The drawing area of the sheet as it was built.
  ({double x0, double y0, double x1, double y1}) get drawnArea =>
      drawingAreaFor(_builtBars, noteCount: _builtNotes);

  DxfDocument build({
    List<BarRow> bars = const [],
    List<String> notes = const [],
    String? levelLine,
    String? coverLine,
  }) {
    // The paper and the scale travel into the file: the Layout opens at the
    // sheet's own size and at 1:scale, so Plot prints the sheet without a man
    // setting either.
    final doc = DxfDocument(
      title: 'Sheet $number',
      paperWidthMm: paper.widthMm,
      paperHeightMm: paper.heightMm,
      plotScale: scale.toDouble(),
    );
    addElementLayers(doc);
    doc.layer('SHEET', kDxfBlack, lineWeightMm: 0.25);

    doc.rect(0, 0, w, h, layer: DxfLayers.title);
    doc.rect(margin, margin, w - 2 * margin, h - 2 * margin, layer: 'SHEET');

    _noteCount = notes.length;
    _builtBars = bars.length;
    _builtNotes = notes.length;
    sheetBarRows[number] = bars;
    _titleBlock(doc);
    _schedule(doc, bars);
    _notes(doc, notes, levelLine: levelLine, coverLine: coverLine);
    return doc;
  }

  void _titleBlock(DxfDocument doc) => drawTitleBlock(
    doc,
    x: w - margin - titleW,
    y: margin,
    width: titleW,
    height: titleH,
    projectName: projectName,
    number: number,
    title: title,
    scale: scale,
    paper: paper,
    notToScale: notToScale,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );

  void _schedule(DxfDocument doc, List<BarRow> bars) {
    // No rows, no table: a schedule header over nothing and a total of 0 kg is
    // a sheet telling a man there is no steel in the stair.
    if (bars.isEmpty && !scheduleSlot) return;
    if (bars.isEmpty) {
      // A schedule with nothing in it reads as a sheet with no steel in it. The
      // cell says where the numbers come from instead.
      final top = margin + notesStripH(_noteCount) + tableStripH(1);
      doc.text(
        'BAR SCHEDULE',
        x: margin,
        y: top - smallMm * 1.6,
        heightMm: smallMm,
        layer: DxfLayers.title,
      );
      doc.text(
        'per project inputs',
        x: margin,
        y: top - smallMm * 3.4,
        heightMm: smallMm,
        layer: DxfLayers.text,
      );
      return;
    }
    final top = margin + notesStripH(_noteCount) + tableStripH(bars.length);
    final bottom = margin + notesStripH(_noteCount);
    final x0 = margin;
    final width = w - 2 * margin;

    doc.text(
      'BAR SCHEDULE',
      x: x0,
      y: top - smallMm * 1.6,
      heightMm: textMm,
      layer: DxfLayers.title,
    );
    doc.line(
      x0,
      top - smallMm * 2.2,
      x0 + width,
      top - smallMm * 2.2,
      layer: DxfLayers.title,
    );

    final blocks = tableBlocks(bars.length);
    final perBlock = (bars.length / blocks).ceil();
    // The block is as wide as its columns need and no wider: a five-row table
    // stretched across an A3 puts a hand's width between SPACING and LENGTH,
    // and a table read across a gap is a table read twice.
    final wanted = smallMm * 0.62 * 96; // the columns' own widths, in text
    final blockW = math.min(
      width / blocks,
      math.max(wanted, width / blocks * 0.55),
    );
    final rowH = smallMm * 1.5;

    // The rows read across the sheet in blocks: the first block is the first
    // group of marks, the next beside it, each with its own heading and its own
    // subtotal, and the sheet's total under the last block.
    for (var b = 0; b < blocks; b++) {
      final from = b * perBlock;
      final to = math.min(bars.length, from + perBlock);
      if (from >= to) break;
      final bx = x0 + b * blockW;
      var y = top - smallMm * 3.4;

      // The numbers are right-aligned under their headings and the mark is
      // left, so a column of figures reads as a column and not as a ragged
      // edge. Every sheet uses the same stations, so the eye learns one table.
      // A column's station is a fraction of the block, not a distance in
      // text heights: the mark needs a share of the width whether the text is
      // 1.8 mm or 2.5 mm, and a fixed distance in text heights is what made the
      // mark run into the bar when the text grew.
      void cell(String s, double at, {bool right = false, double? size}) {
        if (s.isEmpty) return;
        doc.text(
          s,
          x: bx + blockW * at,
          y: y,
          heightMm: size ?? smallMm,
          layer: DxfLayers.text,
          align: right ? DxfAlign.right : DxfAlign.left,
        );
      }

      cell('MARK', 0.01);
      cell('SHAPE', 0.245, right: true);
      cell('BAR', 0.36, right: true);
      cell('No', 0.47, right: true);
      cell('SPACING', 0.62, right: true);
      cell('LENGTH', 0.78, right: true);
      cell('WEIGHT', 0.99, right: true);
      // A row and a quarter: the rule under the headings needs a gap of its
      // own, or it crosses the top of the first row's figures - measured at
      // 0.9 of a row, the rule sat 0.36 of a text height under the heading and
      // the first mark's own letters ran through it.
      y -= rowH * 1.15;
      // The rule under the headings: without it the first row of figures is
      // read as another line of the heading.
      doc.line(
        bx,
        y + smallMm * 1.15,
        bx + blockW - smallMm,
        y + smallMm * 1.15,
        layer: DxfLayers.title,
      );

      var subtotal = 0.0;
      for (var i = from; i < to; i++) {
        final r = bars[i];
        subtotal += r.weightKg;
        cell(r.printedMark, 0.01, size: smallMm);
        // The bar's own shape, drawn at the row's height: a straight bar is a
        // line, a cranked one is the two legs and the slope between them.
        drawBarShape(doc, r.shape, x: bx + blockW * 0.20, y: y, h: rowH * 0.55);
        cell('phi ${r.diaMm.toStringAsFixed(0)}', 0.36, right: true);
        cell('${r.count}', 0.47, right: true);
        cell(
          r.spacingMm > 0 ? '@ ${r.spacingMm.toStringAsFixed(0)}' : '-',
          0.62,
          right: true,
        );
        cell(r.lengthMm.toStringAsFixed(0), 0.78, right: true);
        cell(r.weightKg.toStringAsFixed(1), 0.99, right: true);
        y -= rowH;
      }
      y -= rowH * 0.4;
      // One block is the sheet: its subtotal is the total, and printing both
      // put the same number on the sheet twice under two names. Two names for
      // one quantity is how a man starts checking a table that is right.
      doc.text(
        blocks == 1
            ? 'TOTAL ${subtotal.toStringAsFixed(1)} kg'
            : 'SUBTOTAL ${subtotal.toStringAsFixed(1)} kg',
        x: bx + blockW * 0.62,
        y: y,
        heightMm: smallMm,
        layer: DxfLayers.title,
      );
      // The rule between the last row and the block's total: a table of
      // numbers with nothing under it is a list of numbers, and a site copy is
      // read with a straightedge. It sits above the total, not under it - under
      // it the line landed in the notes strip below the schedule.
      // Only when the rule has a line of its own to sit on: on a short table
      // the last row is already at the strip's foot, and the rule then runs
      // through the sheet's total written under it.
      if (y + smallMm * 1.3 > bottom + smallMm * 2.4) {
        doc.line(
          bx,
          y + smallMm * 1.3,
          bx + blockW - smallMm,
          y + smallMm * 1.3,
          layer: DxfLayers.title,
        );
      }
    }

    if (blocks > 1) {
      final total = bars.fold<double>(0, (a, b) => a + b.weightKg);
      // The sheet's own total, at the left of the strip under the heading, where
      // it does not land on the last block's subtotal.
      doc.text(
        'TOTAL ON THIS SHEET ${total.toStringAsFixed(1)} kg',
        x: x0 + textMm,
        y: bottom + smallMm * 0.4,
        heightMm: smallMm,
        layer: DxfLayers.title,
      );
    }
  }

  void _notes(
    DxfDocument doc,
    List<String> notes, {
    String? levelLine,
    String? coverLine,
  }) {
    final x = margin + textMm;
    // The notes live in the foot strip, left of the title block: a note that
    // runs under the title block is a note nobody prints.
    //
    // They read downward, 1 at the top. They used to be written from the foot
    // upward, which printed 3, 2, 1 on every sheet of the set: a numbered list
    // read from the bottom is a list a man has to reverse in his head before he
    // can follow it, and the number is the whole reason the list is numbered.
    var y = margin + smallMm * 1.2;
    if (coverLine != null) {
      doc.text(
        'COVER: $coverLine',
        x: x,
        y: y,
        heightMm: smallMm,
        layer: DxfLayers.text,
      );
      y += smallMm * 2.2;
    }
    if (levelLine != null) {
      doc.text(
        'LEVEL: $levelLine',
        x: x,
        y: y,
        heightMm: smallMm,
        layer: DxfLayers.text,
      );
    }
    if (notes.isNotEmpty) {
      // From the top of the strip downward, so the last note ends above the
      // level and the cover and never runs into them.
      var top = margin + notesStripH(_noteCount) - smallMm * 1.6;
      doc.text(
        'NOTES',
        x: x,
        y: top,
        heightMm: smallMm,
        layer: DxfLayers.title,
      );
      top -= smallMm * 2.0;
      for (var i = 0; i < notes.length; i++) {
        doc.text(
          '${i + 1}. ${notes[i]}',
          x: x,
          y: top,
          heightMm: smallMm,
          layer: DxfLayers.text,
        );
        top -= smallMm * 1.8;
      }
    }
  }
}

/// Places an element's own drawing in a cell of a sheet, at one text size.
///
/// The drawing is authored with its words at whatever size its views were made
/// at - the column's notes at 140 units, its dimension numbers at 50 - and a
/// sheet that fits such a drawing on its smallest word prints the notes at 2.8
/// times the sheet's own text: 7 mm on a 2.5 mm sheet. So the words are set to
/// one height first, and then the whole drawing is sized so that height prints
/// at the sheet's own size.
///
/// Returns the scale the drawing lands at, which is the caption's denominator:
/// a drawing placed at 2.2 is drawn at 1:45.
///
/// [pad] is how much of the cell the drawing may take: a view whose dimension
/// lines run outside its outline needs the room.
double fitDrawingOnSheet(
  DxfDocument drawing, {
  required double cellW,
  required double cellH,
  required double textMm,
  double pad = 0.92,
}) {
  drawing.unifyText();
  var fit = 1.0;
  for (var pass = 0; pass < 6; pass++) {
    final e = drawing.extent;
    final w = e.maxX - e.minX, h = e.maxY - e.minY;
    if (w <= 0 || h <= 0) return 1;
    fit = math.min(pad * cellW / w, pad * cellH / h);
    final smallest = drawing.smallestText;
    if (smallest <= 0 || fit <= 0) return fit;
    final printed = smallest * fit;
    // Between the sheet's text and a third over it: a caption 30 per cent
    // larger than its neighbour is emphasis; 180 per cent larger is a defect.
    if (printed >= textMm * 0.99 && printed <= textMm * 1.35) return fit;
    final k = (textMm * 1.12 / printed).clamp(0.05, 20.0);
    if ((k - 1).abs() < 0.004) return fit;
    drawing.scaleText(k);
  }
  return fit;
}

/// The one title block in the set: the same box, the same four lines, in the
/// same place on every sheet. Any sheet that wants to look like the rest calls
/// this - the stair's sheet included - so a set reads as one document rather
/// than as twelve drawings that happen to be stapled together.
///
/// It draws in the drawing's own millimetres: at 1:100 the box is 10 000 x
/// 4 000 units, because that is 100 x 40 mm on the paper it prints on.
void drawTitleBlock(
  DxfDocument doc, {
  required double x,
  required double y,
  required double width,
  required double height,
  required String projectName,
  required String number,
  required String title,
  required int scale,
  SheetPaper paper = SheetPaper.a3,
  bool notToScale = false,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final textMm = 2.5 * scale;
  doc.rect(x, y, width, height, layer: DxfLayers.title);
  var at = y + height - textMm * 1.9;
  void row(String s, {double? size}) {
    doc.text(
      s,
      x: x + textMm,
      y: at,
      heightMm: size ?? textMm,
      layer: DxfLayers.title,
    );
    at -= (size ?? textMm) * 1.7;
  }

  row(projectName, size: textMm * 1.3);
  row('$number   $title');
  final d = date;
  final stamp = d == null
      ? ''
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')}';
  // The paper is part of the drawing's identity: a sheet printed on the wrong
  // size is a drawing at the wrong scale, and the block has to say which it is.
  row(
    '${notToScale ? 'N.T.S.' : 'SCALE 1:$scale'}   ${paper.label}   '
    'Rev $revision   $stamp',
  );
  row('ECP 203-2025   $kAppName');
}

/// The shape a scheduled bar is bent to, drawn beside its row: a line for a
/// straight bar, and the two legs with the slope between them for a cranked
/// one. Small, but it is the difference between a list and a cutting list.
void drawBarShape(
  DxfDocument doc,
  BarShape shape, {
  required double x,
  required double y,
  required double h,
  String layer = DxfLayers.bars,
}) {
  // Wide enough to read the bend at the sheet's smallest printed size: a shape
  // cell is a pictogram, and a pictogram the size of a dash says nothing.
  final w = h * 2.8;
  final mid = y + h * 0.5;
  final hook = h * 0.62;
  switch (shape) {
    case BarShape.straight:
      // The bar, and its two cut ends: a bare rule across the cell reads as a
      // table line, not as a bar that is cut to a length.
      doc.line(x, mid, x + w, mid, layer: layer);
      doc.line(x, mid - h * 0.22, x, mid + h * 0.22, layer: layer);
      doc.line(x + w, mid - h * 0.22, x + w, mid + h * 0.22, layer: layer);
    case BarShape.hooked:
      doc.line(x + hook * 0.55, mid + hook, x + hook * 0.55, mid, layer: layer);
      doc.line(x + hook * 0.55, mid, x + w, mid, layer: layer);
    case BarShape.cranked:
      // The bottom leg, the bend up the slope, and the top leg: the bar as it
      // is bent, not as it would be cut.
      doc.line(x, y + h * 0.18, x + w * 0.30, y + h * 0.18, layer: layer);
      doc.line(
        x + w * 0.30,
        y + h * 0.18,
        x + w * 0.66,
        y + h * 0.82,
        layer: layer,
      );
      doc.line(x + w * 0.66, y + h * 0.82, x + w, y + h * 0.82, layer: layer);
    case BarShape.distribution:
      doc.line(x, mid, x + w, mid, layer: layer);
      for (var i = 0; i < 3; i++) {
        doc.circle(x + w * (0.2 + i * 0.3), mid, h * 0.20, layer: layer);
      }
    case BarShape.stirrup:
      // A closed link: the four sides, and the two hooks that tie it at one
      // corner, each turned 135 degrees past the corner.
      final lw = w * 0.55, lh = h * 0.72;
      final bx = x + w * 0.06, by = y + h * 0.12;
      doc.rect(bx, by, lw, lh, layer: layer);
      doc.line(
        bx + lw * 0.55,
        by + lh,
        bx + lw * 0.72,
        by + lh * 0.55,
        layer: layer,
      );
      doc.line(
        bx + lw * 0.72,
        by + lh,
        bx + lw * 0.89,
        by + lh * 0.55,
        layer: layer,
      );
  }
}
