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

import '../l10n.dart';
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
    int? drawingScale,
    this.notesWmm = 88.0,
    this.paper = SheetPaper.a3,
    this.notToScale = false,
    this.revision = 'A',
    this.date,
    this.isDemo = true,
  }) : drawingScale = drawingScale ?? scale;

  final String projectName;

  /// The sheet's number as it is called on site: S-03.
  final String number;

  final String title;

  /// 1:100 is [scale] = 100.
  final int scale;

  /// The scale the drawing on this sheet is actually drawn at, printed in the
  /// title block: 50 means 1:50. [scale] is units per printed millimetre and
  /// says nothing about the drawing; a sheet whose plan fits at 1:50 must not
  /// print 1:100 because its units happen to be hundredths of a millimetre.
  final int drawingScale;

  /// Units per drawing millimetre that a 1:[drawingScale] drawing needs.
  double get fitUnits => scale / drawingScale;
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

  double get w => paper.widthMm * scale;
  double get h => paper.heightMm * scale;

  /// The sheet as it prints: one unit is one millimetre of the drawing.
  ///
  /// 2.5 mm is a DXF text height, which is the height of its capitals: the
  /// glyphs print 2.5 mm tall, not the em box. The dimension numbers get 3.0 mm
  /// on top of that, because they are read at arm's length.
  double get textMm => 2.5 * scale;

  /// The dimension numbers, 3.0 mm of capital height.
  double get dimTextMm => 3.0 * scale;

  /// The width of the notes column. A sheet whose notes are printed in two
  /// languages needs the wider column, or the lines are packed until they
  /// touch.
  final double notesWmm;

  /// The sheet's small text, 1.8 mm on the printed A3. The schedule's columns
  /// are now pitched as fractions of the block, so raising this no longer
  /// breaks the table; what still has to change with it is every sheet's
  /// drawing area, which must be asked for with the schedule and notes it
  /// actually has (drawingAreaFor) rather than the empty one.
  double get smallMm => 2.5 * scale;

  double get margin => 5.0 * scale;
  double get marginLeft => 20.0 * scale;

  /// The notes column down the right-hand edge: a defined zone, not a strip at
  /// the foot. The notes are numbered downward from its top.
  double get notesW => notesWmm * scale;
  double get titleW => 180.0 * scale;
  // 50 mm, not 40: five bands of two lines each, and a band that holds a label
  // over its value needs 10 mm for two 2.5 mm capitals and the air between them.
  double get titleH => 50.0 * scale;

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
  /// The width the schedule panel has: from the binding margin to the title
  /// block's left edge.
  double get schedulePanelWidth => (w - margin - titleW) - marginLeft;

  /// How many blocks the rows are spread over at this width. The panel and the
  /// table must agree, or the table runs out of its own panel.
  int blocksFor(int barCount) {
    final neededBlockW = smallMm * (notToScale ? 70 : 96);
    final maxBlocks = (schedulePanelWidth / neededBlockW).floor().clamp(1, 4);
    return math.min(tableBlocks(barCount), maxBlocks);
  }

  double tableStripH(int barCount) {
    final blocks = blocksFor(barCount);
    final perBlock = (barCount / blocks).ceil();
    // 1.85 and 2.1: a row must hold a 2.5 mm capital with air above and below
    // it, not merely the em box the old renderer drew.
    final rowH = smallMm * (notToScale ? 1.85 : 2.1);
    // The panel is its content: the header block above the first row, one row
    // per mark, the rule and the subtotal under them. Anything positioned by a
    // multiple of the text size breaks the next time a row height changes.
    // +1 row: the total sits under the last mark, and a strip measured without
    // it leaves the total line below the sheet's bottom margin.
    final needed = smallMm * 10.6 + (perBlock + 1) * rowH;
    final cap = h * (notToScale ? 0.78 : 0.30);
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
    final gap = smallMm * 1;
    final notesX0 = w - margin - notesW;
    final tableTop = margin + tableStripH(barCount) + gap;
    return (x0: marginLeft, y0: tableTop, x1: notesX0 - gap, y1: h - margin);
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
    List<String>? sheetNumbers,
    List<String> notes = const [],
    // The Arabic of each note, in the same order. A note is printed in both
    // languages: the sheet is read on site in Arabic, and a note with a number
    // in it cannot be found in a dictionary after the number is filled in, so
    // the two strings travel together.
    List<String> notesAr = const [],
    String? levelLine,
    String? coverLine,
  }) {
    final doc = DxfDocument(title: 'Sheet $number');
    addElementLayers(doc);
    doc.layer('SHEET', kDxfBlack, lineWeightMm: 0.25);

    doc.rect(0, 0, w, h, layer: DxfLayers.title);
    doc.rect(
      marginLeft,
      margin,
      w - marginLeft - margin,
      h - 2 * margin,
      layer: 'SHEET',
    );

    _noteCount = notes.length;
    _builtBars = bars.length;
    _builtNotes = notes.length;
    sheetBarRows[number] = bars;
    _titleBlock(doc);
    _schedule(doc, bars, sheetNumbers: sheetNumbers);
    _notes(doc, notes, notesAr: notesAr, levelLine: levelLine, coverLine: coverLine);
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
    drawingScale: drawingScale,
    paper: paper,
    notToScale: notToScale,
    revision: revision,
    date: date,
    isDemo: isDemo,
  );

  void _schedule(
    DxfDocument doc,
    List<BarRow> bars, {
    List<String>? sheetNumbers,
  }) {
    // No rows, no table: a schedule header over nothing and a total of 0 kg is
    // a sheet telling a man there is no steel in the stair.
    // A sheet with no bars carries no schedule and no placeholder for one: a
    // heading over an empty panel is a sheet saying the steel is missing.
    if (bars.isEmpty) return;
    final panelH = tableStripH(bars.length);
    final top = margin + panelH;
    final bottom = margin;
    final x0 = marginLeft;
    final width = (w - margin - titleW) - marginLeft;
    doc.rect(x0, margin, width, panelH, layer: 'SHEET');
    doc.text(
      'BAR SCHEDULE',
      x: x0 + smallMm * 1.2,
      y: top - smallMm * 1.8,
      heightMm: textMm,
      layer: DxfLayers.title,
    );
    doc.text(
      translations['BAR SCHEDULE']!,
      x: x0 + width - smallMm * 1.2,
      y: top - smallMm * 1.8,
      heightMm: textMm,
      layer: DxfLayers.title,
      align: DxfAlign.right,
    );
    doc.line(
      x0,
      top - smallMm * 4.6,
      x0 + width,
      top - smallMm * 4.6,
      layer: DxfLayers.concrete,
    );

    // As many blocks as the width can hold at the columns' own width, never
    // more: a second block drawn over the first is a table nobody can read.
    final blocks = blocksFor(bars.length);
    final perBlock = (bars.length / blocks).ceil();
    // The block is as wide as its columns need and no wider: a five-row table
    // stretched across an A3 puts a hand's width between SPACING and LENGTH,
    // and a table read across a gap is a table read twice.
    final blockW = width / blocks;
    // 1.85 and 2.1: a row must hold a 2.5 mm capital with air above and below
    // it, not merely the em box the old renderer drew.
    final rowH = smallMm * (notToScale ? 1.85 : 2.1);

    // The rows read across the sheet in blocks: the first block is the first
    // group of marks, the next beside it, each with its own heading and its own
    // subtotal, and the sheet's total under the last block.
    for (var b = 0; b < blocks; b++) {
      final from = b * perBlock;
      final to = math.min(bars.length, from + perBlock);
      if (from >= to) break;
      final bx = x0 + b * blockW;
      var y = top - smallMm * 7.2;

      // The numbers are right-aligned under their headings and the mark is
      // left, so a column of figures reads as a column and not as a ragged
      // edge. Every sheet uses the same stations, so the eye learns one table.
      // A column's station is a fraction of the block, not a distance in
      // text heights: the mark needs a share of the width whether the text is
      // 1.8 mm or 2.5 mm, and a fixed distance in text heights is what made the
      // mark run into the bar when the text grew.
      final withSheet = sheetNumbers != null;
      void cell(String s, double at, {bool right = false, double? size}) {
        if (s.isEmpty) return;
        doc.text(
          s,
          x: bx + blockW * at,
          // A third of a row above its rule: a value written on the rule is a
          // value read through the line.
          y: y + rowH * 0.35,
          heightMm: size ?? smallMm,
          layer: DxfLayers.text,
          align: right ? DxfAlign.right : DxfAlign.left,
        );
      }

      void head(String s, double at, {bool right = false}) {
        final ar = translations[s];
        if (ar != null) {
          doc.text(
            ar,
            x: bx + blockW * at,
            // High enough that the header's rule passes under the Arabic
            // descenders: at 2.15 the rule cut through the word and the sheet
            // read "الباعد" for "التباعد".
            y: y + smallMm * 3.3,
            heightMm: smallMm,
            layer: DxfLayers.text,
            align: right ? DxfAlign.right : DxfAlign.left,
          );
        }
        cell(s, at, right: right);
      }

      head('MARK', 0.01);
      if (withSheet) head('SHEET', 0.155, right: true);
      head('SHAPE', withSheet ? 0.30 : 0.245, right: true);
      head('BAR', withSheet ? 0.40 : 0.36, right: true);
      head('No', withSheet ? 0.49 : 0.47, right: true);
      head('SPACING', 0.62, right: true);
      head('LENGTH', withSheet ? 0.77 : 0.78, right: true);
      head('WEIGHT', 0.99, right: true);
      doc.line(
        bx,
        y - smallMm * 0.9,
        bx + blockW * 0.995,
        y - smallMm * 0.9,
        layer: DxfLayers.concrete,
      );
      // A whole row below the header, not nine tenths of one: at 0.9 the first
      // row's capitals came up through the header's rule and the row read as
      // part of the heading.
      y -= rowH * 1.75;

      var subtotal = 0.0;
      for (var i = from; i < to; i++) {
        final r = bars[i];
        subtotal += r.weightKg;
        cell(r.printedMark, 0.01, size: smallMm);
        if (withSheet) {
          cell(
            from + (i - from) < sheetNumbers.length
                ? sheetNumbers[from + (i - from)]
                : '',
            0.155,
            right: true,
          );
        }
        // The bar's own shape, drawn at the row's height: a straight bar is a
        // line, a cranked one is the two legs and the slope between them.
        drawBarShape(
          doc,
          r.shape,
          x: bx + blockW * (withSheet ? 0.255 : 0.20),
          y: y,
          h: rowH * 0.55,
        );
        cell(
          'phi ${r.diaMm.toStringAsFixed(0)}',
          withSheet ? 0.40 : 0.36,
          right: true,
        );
        cell('${r.count}', withSheet ? 0.49 : 0.47, right: true);
        cell(
          r.spacingMm > 0 ? '@ ${r.spacingMm.toStringAsFixed(0)}' : '-',
          0.62,
          right: true,
        );
        cell(
          r.lengthMm.toStringAsFixed(0),
          withSheet ? 0.77 : 0.78,
          right: true,
        );
        cell(r.weightKg.toStringAsFixed(1), 0.99, right: true);
        y -= rowH;
        doc.line(
          bx,
          y + rowH * 0.06,
          bx + blockW * 0.995,
          y + rowH * 0.06,
          layer: DxfLayers.dims,
        );
      }
      y -= rowH * 0.4;
      doc.line(
        bx,
        y + rowH * 0.40,
        bx + blockW * 0.995,
        y + rowH * 0.40,
        layer: DxfLayers.concrete,
      );
      // No per-block subtotal: a set of numbers that adds up twice on one
      // sheet is a sheet a reader has to check. The strip prints one total.
    }

    final total = bars.fold<double>(0, (a, b) => a + b.weightKg);
    // One total. A single block's subtotal IS the sheet total, and printing the
    // same number twice in two places is how a reader comes to doubt both.
    doc.text(
      'TOTAL ON THIS SHEET ${total.toStringAsFixed(1)} kg',
      x: x0 + width - smallMm * 1.2,
      y: bottom + smallMm * 1.0,
      heightMm: smallMm,
      layer: DxfLayers.title,
      align: DxfAlign.right,
    );
  }

  void _notes(
    DxfDocument doc,
    List<String> notes, {
    List<String> notesAr = const [],
    String? levelLine,
    String? coverLine,
  }) {
    final x0 = w - margin - notesW;
    final yTop = h - margin;
    final y0 = margin + titleH + smallMm * 2;
    // The panel is drawn last, round the lines it actually holds: a box that
    // runs to the title block over a hand's width of empty paper is a box that
    // says the notes are missing.
    var y = yTop - smallMm * 2.2;
    final x = x0 + smallMm * 1.2;
    doc.text('NOTES', x: x, y: y, heightMm: textMm, layer: DxfLayers.title);
    doc.text(
      translations['NOTES']!,
      x: x + notesW - smallMm * 2.4,
      y: y,
      heightMm: textMm,
      layer: DxfLayers.title,
      align: DxfAlign.right,
    );
    doc.line(
      x0,
      y - smallMm * 1.0,
      x0 + notesW,
      y - smallMm * 1.0,
      layer: DxfLayers.concrete,
    );
    y -= smallMm * 2.4;
    final charsPerLine = ((notesW - smallMm * 9) / (smallMm * 0.64))
        .floor()
        .clamp(14, 200);
    List<String> wrap(String s) {
      final words = s.split(' ');
      final lines = <String>[];
      var line = '';
      for (final w in words) {
        final next = line.isEmpty ? w : '$line $w';
        if (next.length > charsPerLine) {
          if (line.isNotEmpty) lines.add(line);
          line = w;
        } else {
          line = next;
        }
      }
      if (line.isNotEmpty) lines.add(line);
      return lines;
    }

    // Every line the column will hold, built before anything is drawn: a note
    // column whose lines run past the bottom of its own panel is text drawn over
    // the title block, and the only thing that can give is the leading between
    // the lines - the words themselves stay at the sheet's size.
    // One Arabic note per English note, in the same order. A list one entry
    // short shifts every note after the gap, so note 4 explains note 5 down the
    // whole column and the sheet reads as if the design changed. Refuse it here
    // rather than print it.
    if (notesAr.isNotEmpty && notesAr.length != notes.length) {
      throw ArgumentError(
        'Sheet $number: ${notes.length} notes but ${notesAr.length} in Arabic',
      );
    }
    final body = <({String text, double indent, bool arabic, double lead})>[];
    for (var i = 0; i < notes.length; i++) {
      final lines = wrap(notes[i]);
      body.add((
        text: '${i + 1}. ${lines.first}',
        indent: 0,
        arabic: false,
        lead: i == 0 ? 0 : 3.2,
      ));
      for (final extra in lines.skip(1)) {
        body.add((text: extra, indent: 1.6, arabic: false, lead: 1.8));
      }
      final ar = i < notesAr.length && notesAr[i].isNotEmpty
          ? notesAr[i]
          : translations[notes[i]];
      if (ar != null) {
        // The Arabic is wrapped to the column as well, and conservatively: a
        // right-aligned string wider than the column runs out of the notes box,
        // and the DXF stores a text's insert point, not its width.
        final arChars = (charsPerLine * 1.05).floor();
        final arWords = ar.split(' ');
        final arLines = <String>[];
        var aline = '';
        for (final wd in arWords) {
          final next = aline.isEmpty ? wd : '$aline $wd';
          if (next.length > arChars) {
            if (aline.isNotEmpty) arLines.add(aline);
            aline = wd;
          } else {
            aline = next;
          }
        }
        if (aline.isNotEmpty) arLines.add(aline);
        // Under its English, not beside it: the two lines are one note, and a
        // reader who has to look across the sheet to pair them has to read the
        // column twice. Same number, same left margin, never separated.
        for (var k = 0; k < arLines.length; k++) {
          body.add((
            text: k == 0 ? '${i + 1}. ${arLines[k]}' : arLines[k],
            indent: k == 0 ? 0 : 1.6,
            arabic: true,
            lead: 2.2,
          ));
        }
      }
    }
    // The level and the cover are lines of the column too: unwrapped they ran
    // off the sheet, which is the one thing a note may never do.
    void addWrapped(String text, double lead) {
      final parts = wrap(text);
      for (var k = 0; k < parts.length; k++) {
        body.add((
          text: parts[k],
          indent: k == 0 ? 0 : 1.6,
          arabic: false,
          lead: k == 0 ? lead : 1.8,
        ));
      }
    }

    if (levelLine != null) addWrapped('LEVEL: $levelLine', 2.4);
    if (coverLine != null) addWrapped('COVER: $coverLine', 1.6);
    var needed = 0.0;
    for (final b in body) {
      needed += smallMm * b.lead;
    }
    final room = y - y0 - smallMm * 2;
    // Never below 1.35: a leading tighter than that prints one line on another.
    // On a sheet that is notes and nothing else, the notes are the sheet: the
    // leading opens up until they use the panel instead of huddling at its top
    // over a hand's width of blank paper. Never below 1: the leading the sheet
    // was designed with is the floor, not a target.
    final k = needed <= 0
        ? 1.0
        : (_builtBars == 0 && notesW > w * 0.6
            ? (room / needed).clamp(1.0, 2.6)
            : (needed <= room ? 1.0 : (room / needed).clamp(0.6, 1.0)));
    for (final b in body) {
      y -= smallMm * b.lead * k;
      doc.text(
        b.text,
        // Arabic sits on the column's right edge, where a reader looks for it.
        x: b.arabic ? x + notesW - smallMm * 2.4 - smallMm * b.indent : x + smallMm * b.indent,
        y: y,
        heightMm: smallMm,
        layer: DxfLayers.text,
        align: b.arabic ? DxfAlign.right : DxfAlign.left,
      );
    }
    // The box is the notes and a margin round them: paper under a box that
    // holds nothing reads as notes that went missing.
    final boxBottom = y - smallMm * 1.6;
    doc.rect(x0, boxBottom, notesW, yTop - boxBottom, layer: 'SHEET');
  }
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
  int? drawingScale,
  required String title,
  required int scale,
  SheetPaper paper = SheetPaper.a3,
  bool notToScale = false,
  String revision = 'A',
  DateTime? date,
  bool isDemo = true,
}) {
  final t = 2.5 * scale;
  final d = date;
  final stamp = d == null
      ? ''
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-'
            '${d.day.toString().padLeft(2, '0')}';
  doc.rect(x, y, width, height, layer: DxfLayers.title);

  const bands = 5;
  final bandH = height / bands;
  for (var i = 1; i < bands; i++) {
    doc.line(
      x,
      y + bandH * i,
      x + width,
      y + bandH * i,
      layer: DxfLayers.title,
    );
  }
  final logoW = height * 0.9;
  final logoX = x + width - logoW;
  doc.line(
    logoX,
    y + height - bandH,
    logoX,
    y + height,
    layer: DxfLayers.title,
  );
  doc.text(
    'منشأ',
    x: logoX + logoW / 2,
    y: y + height - bandH * 0.5,
    heightMm: t * 1.1,
    layer: DxfLayers.title,
    align: DxfAlign.centre,
  );
  doc.text(
    kAppName,
    x: logoX + logoW / 2,
    y: y + height - bandH * 0.9,
    heightMm: t,
    layer: DxfLayers.title,
    align: DxfAlign.centre,
  );

  void cell(
    int band,
    double from,
    double to,
    String label,
    String value, {
    double? size,
  }) {
    final cx = x + width * from;
    final cw = width * (to - from);
    final top = y + height - bandH * (band - 1);
    // The label sits under the band's top line and the value on the band's
    // floor. A DXF height is a capital height, so a 2.5 mm word needs about
    // 3.3 mm of line: at the old offsets the value hung into the band below.
    //
    // A DXF text is one string in one font, so "المشروع / PROJECT" cannot be
    // one entity: a CAD viewer draws it in a single font and the Arabic comes
    // out as boxes, while a renderer that splits the string places the two
    // halves on top of each other. The two halves are two texts, one at each
    // end of the cell, and each is correct on its own.
    final parts = label.split(' / ');
    if (parts.length == 2) {
      doc.text(
        parts[0],
        x: cx + cw - t * 0.5,
        y: top - t * 1.4,
        heightMm: t,
        layer: DxfLayers.title,
        align: DxfAlign.right,
      );
      doc.text(
        parts[1],
        x: cx + t * 0.5,
        y: top - t * 1.4,
        heightMm: t,
        layer: DxfLayers.title,
      );
    } else {
      doc.text(
        label,
        x: cx + t * 0.6,
        y: top - t * 0.35,
        heightMm: t,
        layer: DxfLayers.title,
      );
    }
    doc.text(
      value,
      x: cx + t * 0.6,
      y: top - bandH + t * 1.15,
      heightMm: size ?? t,
      layer: DxfLayers.title,
    );
    doc.line(cx, top, cx, top - bandH, layer: DxfLayers.title);
    doc.line(cx + cw, top, cx + cw, top - bandH, layer: DxfLayers.title);
  }

  // The logo column is in the top band only. Every band under it runs to the
  // sheet edge: stopping at the logo's edge left the DATE and REV cells 14 mm
  // wide, and a 14 mm cell cannot hold its label and its value.
  final right = 1.0 - logoW / width;
  cell(1, 0, 0.55, 'المشروع / PROJECT', projectName);
  cell(1, 0.55, right, 'المالك / OWNER', isDemo ? '—' : projectName);
  cell(2, 0, 1.0, 'اسم اللوحة / SHEET', '$number   $title');
  cell(3, 0, 0.34, 'الراسم / DRAWN', kAppName);
  cell(3, 0.34, 0.67, 'المراجع / CHECKED', '—');
  cell(3, 0.67, 1.0, 'التاريخ / DATE', stamp);
  cell(4, 0, 0.34, 'مقياس الرسم / SCALE',
      notToScale ? 'N.T.S.' : '1:${drawingScale ?? scale}');
  cell(4, 0.34, 0.67, 'رقم اللوحة / SHEET No.', number);
  cell(4, 0.67, 1.0, 'الإصدار / REV', revision);
  cell(5, 0, 0.5, 'الكود / CODE', 'ECP 203-2025');
  cell(5, 0.5, 1.0, 'المقاس / SIZE', paper.label);
}

/// A scale bar: the printed scale drawn, not only written.
void drawScaleBar(
  DxfDocument doc, {
  required double x,
  required double y,
  required int scaleDenominator,
  double paperMm = 20,
}) {
  const unit = 1000.0;
  final steps = (paperMm * scaleDenominator / unit).floor().clamp(1, 10);
  final t = 250.0;
  for (var i = 0; i < steps; i++) {
    final x0 = x + i * unit / scaleDenominator;
    final x1 = x0 + unit / scaleDenominator;
    doc.rect(x0, y, x1 - x0, t * 0.9, layer: DxfLayers.dims);
    if (i.isEven) {
      doc.line(x0, y, x1, y + t * 0.9, layer: DxfLayers.dims);
    } else {
      doc.line(x0, y + t * 0.9, x1, y, layer: DxfLayers.dims);
    }
    doc.text(
      '${i + 1}',
      x: x0,
      y: y + t * 1.9,
      heightMm: t,
      layer: DxfLayers.dims,
      align: DxfAlign.centre,
    );
  }
  doc.text(
    'SCALE 1:$scaleDenominator',
    x: x + steps * unit / scaleDenominator + t,
    y: y + t * 0.3,
    heightMm: t,
    layer: DxfLayers.dims,
  );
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
