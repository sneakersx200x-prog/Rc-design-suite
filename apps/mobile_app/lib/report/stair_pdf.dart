// The stair's four views as an A3 sheet a site can read.
//
// The screen draws the same geometry, but a drawing that only exists on a phone
// is not a drawing: the man who builds the stair takes a sheet to the site. So
// the four views, the numbers behind them and the limits they were judged
// against go on one A3 landscape page, at a scale that fits the four views side
// by side.
//
// The geometry is the same StairView the screen paints: stair_drawings.dart
// owns it, this file only puts it on paper.

import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../stair_detailing.dart';
import '../stair_drawings.dart';
import '../stair_space.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class StairPdfReport {
  StairPdfReport({
    required this.detail,
    required this.projectName,
    required this.date,
    this.revision = '',
  });

  final StairDetail detail;
  final String projectName;
  final DateTime date;
  final String revision;

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: 'Stair — $projectName',
      subject: 'Stair: plan, side view, elevation and section',
      creator: 'ASTRUCT',
    );

    doc.addPage(sheetPage(f, doc));

    return doc.save();
  }

  /// The stair sheet, as one page of a set.
  ///
  /// This is the interface the shop-drawing pack calls: the same A3 landscape
  /// page, the same title block, numbered like every other sheet in the set. A
  /// sheet that only builds its own document cannot be put in a pack without
  /// being copied, and two copies drift.
  pw.Page sheetPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
    // False when the sheet joins a pack that prints its own title block: one
    // title block per sheet, and the pack's is the one that counts.
    bool includeTitleBlock = true,
  }) {
    final sheets = StairDrawing.sheets(detail);
    return pw.Page(
      pageFormat: PdfPageFormat.a3.landscape,
      margin: const pw.EdgeInsets.all(10),
      build: (ctx) {
        // The page is A3 landscape: 1190 x 842 points. The drawing takes the
        // width it has, less the margins, the heading and the title block.
        const size = PdfPoint(1170, 700);
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  _sheetTitle,
                  style: f.t(
                    11,
                    weight: pw.FontWeight.bold,
                    color: ReportShell.ink,
                  ),
                ),
                pw.Text(
                  '$projectName${revision.isEmpty ? '' : ' · $revision'} · '
                  '${date.day}/${date.month}/${date.year}',
                  style: f.t(8, color: ReportShell.muted),
                ),
              ],
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              _headline,
              style: f.t(
                8.5,
                weight: pw.FontWeight.bold,
                color: ReportShell.ink,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.CustomPaint(
              size: size,
              painter: (canvas, box) => _paint(canvas, box, sheets, doc),
            ),
            if (includeTitleBlock) ...[
              pw.SizedBox(height: 4),
              _titleBlock(f, sheetNumber, sheetCount),
            ],
          ],
        );
      },
    );
  }

  /// One title block shape, the same one the pack will print: project, sheet,
  /// revision, date and the sheet number, with the bar marks and the limits
  /// under it.
  pw.Widget _titleBlock(ReportFonts f, int sheetNumber, int sheetCount) {
    pw.Widget cell(String label, String value) => pw.Expanded(
      child: pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: f.t(5.4, color: ReportShell.muted)),
            pw.Text(value, style: f.t(7.2, color: ReportShell.ink)),
          ],
        ),
      ),
    );
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: ReportShell.rule, width: 0.6),
      ),
      child: pw.Column(
        children: [
          pw.Row(
            children: [
              cell('PROJECT', projectName),
              cell('SHEET', 'Stair: plan, side view, elevation, section'),
              cell('REVISION', revision.isEmpty ? 'A' : revision),
              cell('DATE', '${date.day}/${date.month}/${date.year}'),
              cell('SHEET NO.', '$sheetNumber of $sheetCount'),
            ],
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 3),
            alignment: pw.Alignment.centerLeft,
            child: pw.Text(_footer, style: f.t(5.2, color: ReportShell.muted)),
          ),
        ],
      ),
    );
  }

  /// The sheet's title says what the sheet is: the element, the arrangement
  /// and the storey. The numbers go on the line under it.
  String get _sheetTitle {
    final f = detail.space.flights;
    final arrangement = switch (f) {
      1 => 'ONE FLIGHT',
      2 => 'TWO FLIGHTS',
      _ => 'THREE FLIGHTS',
    };
    return 'STAIR — $arrangement, TYPICAL FLOOR';
  }

  String get _headline {
    final s = detail.space;
    return '${s.totalRisers} risers of ${s.riserMm.round()} mm, going '
        '${s.treadMm.round()} mm, 2R + T = ${s.comfortMm.round()} mm, slope '
        '${s.slopeDeg.toStringAsFixed(1)} deg. Waist ${detail.waistMm.round()} mm, '
        'cover ${detail.coverMm.round()} mm, L_d = ${detail.ldMm.round()} mm. '
        'Steel ${detail.totalMassKg.round()} kg.';
  }

  String get _footer {
    final marks = detail.marks
        .map(
          (m) =>
              '${m.mark} ${m.count}x phi${m.diameterMm.round()}@'
              '${m.spacingMm.round()} (${m.position}, ${m.cutLengthMm.round()} mm)',
        )
        .join('   ');
    return '$marks\n'
        'Limits: riser ${StairRules.riserMax.value.round()} max, going '
        '${StairRules.treadMin.value.round()} min, '
        '${StairRules.risersPerFlightMax.value.round()} risers in a row, landing '
        '${StairRules.landingTreadsMin.value.round()} goings, clear height '
        '${StairRules.headroomMin.value.round()} — ${StairRules.buildingCode} '
        '(the building code, not ECP 203). Comfort 2R + T 600-640: practice.\n'
        'ECP 203-2025 has no stair clause: the flight is designed as a one-way '
        'solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3. The steel over a '
        'support is at the top face: the moment there is negative. '
        'Slope rises with the plan arrow, which is the direction the flights in '
        'the elevation rise.';
  }

  void _paint(
    PdfGraphics canvas,
    PdfPoint size,
    StairSheets sheets,
    pw.Document doc,
  ) {
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    // A 2 by 2 grid: plan and side view on top, elevation and section below.
    // The plan and the side view are wide; the elevation is a tall, narrow
    // shape and the section is a long, thin one. Each cell is given the shape
    // its view needs, so no view sits in a box half its size with white around
    // it: that is the same fault as a wrong scale, only harder to see.
    final half = size.x / 2;
    // The bottom row is shorter than the top: the section is a long, thin
    // shape, and a half-height cell left half of it white.
    final cellH = size.y * 0.52;
    final bottomH = size.y - cellH;
    final narrow = size.x * 0.22;
    final cells = [
      (sheets.plan, 0.0, cellH, half, cellH),
      (sheets.side, half, cellH, half, cellH),
      (sheets.elevation, 0.0, 0.0, narrow, bottomH),
      (sheets.section, narrow, 0.0, size.x - narrow, bottomH),
    ];
    for (final (view, x, y, w, h) in cells) {
      _view(canvas, font, view, PdfPoint(x, y), w, h);
    }
  }

  void _view(
    PdfGraphics canvas,
    PdfFont font,
    StairView view,
    PdfPoint origin,
    double cellW,
    double cellH,
  ) {
    // A reserved strip for the title and one for the note, and the drawing gets
    // what is left. Nothing is drawn outside its own cell, so a label cannot
    // land on the drawing next door.
    const titleH = 13.0, noteH = 9.0, pad = 6.0;
    final areaLeft = origin.x + pad;
    final areaBottom = origin.y + noteH;
    final areaW = cellW - 2 * pad;
    final areaH = cellH - titleH - noteH;

    canvas
      ..setStrokeColor(ReportShell.rule)
      ..setLineWidth(0.4)
      ..drawRect(origin.x + 1, origin.y + 1, cellW - 2, cellH - 2)
      ..strokePath();

    // The scale comes from the geometry alone. Text is measured in its own
    // units and does not decide how big the drawing is: letting a long note set
    // the extent is how the four views came out at half the size of the cell.
    var minX = double.infinity, maxX = -double.infinity;
    var minY = double.infinity, maxY = -double.infinity;
    void take(SheetPoint p) {
      minX = math.min(minX, p.x);
      maxX = math.max(maxX, p.x);
      minY = math.min(minY, p.y);
      maxY = math.max(maxY, p.y);
    }

    for (final s in view.segs) {
      take(s.a);
      take(s.b);
    }
    for (final d in view.dims) {
      take(d.a);
      take(d.b);
    }
    for (final a in view.arrows) {
      take(a.from);
      take(a.to);
    }
    if (!minX.isFinite) {
      minX = 0;
      maxX = 1;
      minY = 0;
      maxY = 1;
    }
    final geoW = math.max(maxX - minX, 1);
    final geoH = math.max(maxY - minY, 1);
    final scale = math.min(areaW / geoW, areaH / geoH);

    // The paper scale, stated: 1 point is 0.3528 mm, and the geometry is in
    // millimetres, so the drawing is 1 : 1 / (scale x 0.3528).
    final ratio = 1 / (scale * 0.3528);
    final nice = _niceScale(ratio);

    PdfPoint at(SheetPoint p) => PdfPoint(
      areaLeft + (p.x - minX) * scale,
      areaBottom + (p.y - minY) * scale,
    );
    bool inside(PdfPoint p) =>
        p.x >= origin.x &&
        p.x <= origin.x + cellW &&
        p.y >= origin.y &&
        p.y <= origin.y + cellH;

    for (final s in view.segs) {
      final a = at(s.a), b = at(s.b);
      canvas
        ..setStrokeColor(s.strong ? ReportShell.ink : ReportShell.muted)
        ..setLineWidth(s.strong ? 1.2 : 0.5);
      if (s.dashed) {
        _dashed(canvas, a, b);
      } else {
        canvas
          ..moveTo(a.x, a.y)
          ..lineTo(b.x, b.y)
          ..strokePath();
      }
    }

    for (final d in view.dims) {
      final a = at(d.a), b = at(d.b);
      final dx = b.x - a.x, dy = b.y - a.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-6) continue;
      // The sign of the offset is which side of the measured line the dimension
      // sits on: a run measured below a flight has a negative offset, and
      // dropping the sign put it above the drawing with a cell of white between.
      final nx = -dy / len * d.offset, ny = dx / len * d.offset;
      canvas
        ..setStrokeColor(ReportShell.muted)
        ..setLineWidth(0.35)
        ..moveTo(a.x + nx, a.y + ny)
        ..lineTo(b.x + nx, b.y + ny)
        ..strokePath();
      final mid = PdfPoint((a.x + b.x) / 2 + nx, (a.y + b.y) / 2 + ny);
      if (inside(mid)) {
        canvas.drawString(
          font,
          5.6,
          d.text,
          mid.x - d.text.length * 1.4,
          mid.y + 1,
        );
      }
    }

    for (final a in view.arrows) {
      final from = at(a.from), to = at(a.to);
      canvas
        ..setStrokeColor(ReportShell.ink)
        ..setLineWidth(0.7)
        ..moveTo(from.x, from.y)
        ..lineTo(to.x, to.y)
        ..strokePath();
      final dx = to.x - from.x, dy = to.y - from.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len > 1e-6) {
        final ux = dx / len, uy = dy / len;
        canvas
          ..moveTo(to.x, to.y)
          ..lineTo(to.x - ux * 3 - uy * 1.4, to.y - uy * 3 + ux * 1.4)
          ..lineTo(to.x - ux * 3 + uy * 1.4, to.y - uy * 3 - ux * 1.4)
          ..closePath()
          ..fillPath();
      }
      if (a.label.isNotEmpty && inside(to)) {
        canvas.drawString(font, 5.6, a.label, to.x + 1.5, to.y + 1.5);
      }
    }

    // Labels last, and only where they land inside the cell: a label that would
    // sit on another drawing is dropped rather than printed over it.
    for (final t in view.texts) {
      final p = at(t.at);
      if (!inside(p)) continue;
      // Nothing smaller than 5.5 points: a label that cannot be read on the
      // printed sheet is not a label.
      final fs = math.max(5.5, math.min(t.heightMm * scale, 11.0));
      final w = t.text.length * fs * 0.5;
      final x = switch (t.align) {
        SheetAlign.left => p.x,
        SheetAlign.centre => p.x - w / 2,
        SheetAlign.right => p.x - w,
      };
      canvas
        ..setFillColor(t.bold ? ReportShell.ink : ReportShell.muted)
        ..drawString(font, fs, t.text, x, p.y);
    }

    // The view's name, its paper scale, and its note, in their own strips.
    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(font, 9.0, view.title, origin.x + 4, origin.y + cellH - 11);
    canvas
      ..setFillColor(ReportShell.muted)
      ..drawString(
        font,
        5.4,
        '1:$nice',
        origin.x + cellW - 22,
        origin.y + cellH - 9,
      );
    canvas
      ..setFillColor(ReportShell.muted)
      ..drawString(
        font,
        6.0,
        _clip(view.note, ((cellW - 8) / 3.0).floor()),
        origin.x + 4,
        origin.y + 3,
      );
  }

  /// The nearest scale a reader recognises: 1:10, 1:20, 1:25, 1:50, 1:100.
  static int _niceScale(double ratio) {
    const steps = [5, 10, 20, 25, 50, 75, 100, 150, 200, 250, 500, 1000];
    for (final s in steps) {
      if (ratio <= s) return s;
    }
    return steps.last;
  }

  static String _clip(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max - 1)}…';

  void _dashed(PdfGraphics canvas, PdfPoint a, PdfPoint b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-6) return;
    final ux = dx / len, uy = dy / len;
    var t = 0.0;
    const dash = 2.2, gap = 1.4;
    while (t < len) {
      final end = math.min(t + dash, len);
      canvas
        ..moveTo(a.x + ux * t, a.y + uy * t)
        ..lineTo(a.x + ux * end, a.y + uy * end)
        ..strokePath();
      t = end + gap;
    }
  }
}
