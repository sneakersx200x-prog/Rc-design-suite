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

/// One row of the bar schedule: a mark, a bar, a count, a spacing, a length and
/// the weight that follows from them.
class BarRow {
  const BarRow({
    required this.mark,
    required this.diaMm,
    required this.count,
    required this.spacingMm,
    required this.lengthMm,
    required this.purpose,
    this.quantity = 1,
  });

  final String mark;
  final double diaMm;
  final int count;
  final double spacingMm;
  final double lengthMm;
  final String purpose;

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
class ShopSheet {
  ShopSheet({
    required this.projectName,
    required this.number,
    required this.title,
    required this.scale,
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

  /// Paper, mm.
  static const double paperW = 420, paperH = 297;

  double get w => paperW * scale;
  double get h => paperH * scale;

  /// The sheet as it prints: one unit is one millimetre of the drawing.
  double get textMm => 2.5 * scale;

  /// The sheet's small text, 1.8 mm on the printed A3. The schedule's columns
  /// are now pitched as fractions of the block, so raising this no longer
  /// breaks the table; what still has to change with it is every sheet's
  /// drawing area, which must be asked for with the schedule and notes it
  /// actually has (drawingAreaFor) rather than the empty one.
  double get smallMm => 1.8 * scale;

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
    final doc = DxfDocument(title: 'Sheet $number');
    addElementLayers(doc);
    doc.layer('SHEET', 7);

    doc.rect(0, 0, w, h, layer: DxfLayers.title);
    doc.rect(margin, margin, w - 2 * margin, h - 2 * margin, layer: 'SHEET');

    _noteCount = notes.length;
    _builtBars = bars.length;
    _builtNotes = notes.length;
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
    revision: revision,
    date: date,
    isDemo: isDemo,
  );

  void _schedule(DxfDocument doc, List<BarRow> bars) {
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
    final blockW = width / blocks;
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
      cell('BAR', 0.36, right: true);
      cell('No', 0.47, right: true);
      cell('SPACING', 0.62, right: true);
      cell('LENGTH', 0.78, right: true);
      cell('WEIGHT', 0.99, right: true);
      y -= rowH * 0.9;

      var subtotal = 0.0;
      for (var i = from; i < to; i++) {
        final r = bars[i];
        subtotal += r.weightKg;
        cell(r.printedMark, 0.01, size: smallMm);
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
      doc.text(
        'SUBTOTAL ${subtotal.toStringAsFixed(1)} kg',
        x: bx + blockW * 0.62,
        y: y,
        heightMm: smallMm,
        layer: DxfLayers.title,
      );
    }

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

  void _notes(
    DxfDocument doc,
    List<String> notes, {
    String? levelLine,
    String? coverLine,
  }) {
    var y = margin + smallMm * 1.2;
    final x = margin + textMm;
    // The notes live in the foot strip, left of the title block: a note that
    // runs under the title block is a note nobody prints.

    // The bottom-up order: the notes sit at the foot, and the level and cover
    // above them, so a man reading the sheet's foot reads what it was built
    // from before he reads what to watch for.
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
      y += smallMm * 2.2;
    }
    if (notes.isNotEmpty) {
      doc.text('NOTES', x: x, y: y, heightMm: smallMm, layer: DxfLayers.title);
      y += smallMm * 2.0;
      for (var i = 0; i < notes.length; i++) {
        doc.text(
          '${i + 1}. ${notes[i]}',
          x: x,
          y: y,
          heightMm: smallMm,
          layer: DxfLayers.text,
        );
        y += smallMm * 1.8;
      }
    }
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
  required String title,
  required int scale,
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
  row('SCALE 1:$scale     Rev $revision   $stamp');
  row('ECP 203-2025   ASTRUCT${isDemo ? '   DEFAULT MODEL' : ''}');
}
