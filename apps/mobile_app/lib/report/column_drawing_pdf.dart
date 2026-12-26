// The column drawing sheet: the section as a drawn section, with its
// dimensions, its bars, its links and its cover.
//
// Every number on the drawing comes from the ColumnDrawing, which comes from the
// group the section schedule prints. There is no second source, and the test
// beside this file fails if the picture and the row disagree.

import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../drawing_units.dart';
import 'column_drawing.dart';
import 'report_fonts.dart';
import 'drawing_palette.dart';
import 'drawing_scales.dart';
import 'report_shell.dart';

class ColumnDrawingPdfReport {
  const ColumnDrawingPdfReport({
    required this.drawing,
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
  });

  final ColumnDrawing drawing;
  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final d = drawing;
    return ReportShell.page(
      f: f,
      lang: lang,
      member: 'Column ${d.mark}',
      subtitle: 'DRAWN SECTION, WITH ITS DIMENSIONS AND ITS BARS',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      meta: [
        ('SECTION', '${d.sectionLabel} mm'),
        ('MAIN BARS', d.mainBarsLabel),
        ('LINKS', d.linksLabel),
        ('COVER', '${d.coverMm.toStringAsFixed(0)} mm to the links'),
      ],
      flow: [
        pw.Text(
          ReportShell.sayf(
            lang,
            "Bars, links, section and cover are the section schedule's own row "
            'for {0}. The bar mark on this drawing is the mark on that row.',
            [d.mark],
          ),
          style: f.t(7.6, color: ReportShell.muted),
        ),
      ],
      minDrawingHeight: minDrawingHeight,
      drawing: (height) => pw.SizedBox(
        height: height,
        width: ReportShell.pageWidth - 2 * ReportShell.sideMargin,
        child: pw.CustomPaint(
          size: PdfPoint(
            ReportShell.pageWidth - 2 * ReportShell.sideMargin,
            height,
          ),
          painter: (canvas, size) =>
              _paint(canvas, size, d, doc, labelScale: 1.0),
        ),
      ),
      note:
          'Dimension lines print the section in millimetres. The link is the '
          'dashed line, hooked at 135 degrees; the bars are the filled circles, '
          'each at the cover, the link and half a bar from the face, and the '
          'four ringed circles are the corner bars.',
      documentTitle: 'Column drawing ${d.mark}',
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
    );
  }

  /// The height this drawing needs at [kColumnDrawingSmallestScale]: the
  /// section's larger side at that scale plus the pads the drawing keeps for
  /// the dimension lines, top and bottom ([kColumnDrawingPadTop] above,
  /// [kColumnDrawingPadBottom] below, the same constants `_paint` subtracts
  /// before it works out its scale). A 450 mm column is 51.0 pt at 1:25, so
  /// its floor is 139.0 pt; a 300 mm one is 122.0 pt.
  double get minDrawingHeight {
    final longest = drawing.bMm > drawing.hMm ? drawing.bMm : drawing.hMm;
    return longest * kColumnDrawingSmallestScale * kPtPerMm +
        kColumnDrawingPadTop +
        kColumnDrawingPadBottom;
  }

  /// The same section on a phone-width page, so it can be read without zooming:
  /// the page is narrow, so the drawing is smaller and the labels are set at a
  /// size that still reads.
  pw.Page phonePage(ReportFonts f, pw.Document doc) {
    final d = drawing;
    const width = 260.0;
    const height = 360.0;
    return pw.Page(
      pageFormat: const PdfPageFormat(width, height, marginAll: 12),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Column ${d.mark}',
            style: f.t(12, weight: pw.FontWeight.bold, color: ReportShell.ink),
          ),
          pw.Text(
            '${d.sectionLabel} mm, ${d.mainBarsLabel}, ${d.linksLabel}',
            style: f.t(7, color: ReportShell.muted),
          ),
          pw.SizedBox(height: 6),
          pw.Expanded(
            child: pw.CustomPaint(
              size: const PdfPoint(width - 24, height - 70),
              painter: (canvas, size) =>
                  _paint(canvas, size, d, doc, labelScale: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  void _paint(
    PdfGraphics canvas,
    PdfPoint size,
    ColumnDrawing d,
    pw.Document doc, {
    required double labelScale,
  }) {
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    // Room for the dimension lines on the left and under the section.
    const padLeft = kColumnDrawingPadLeft;
    const padRight = kColumnDrawingPadRight;
    const padTop = kColumnDrawingPadTop;
    const padBottom = kColumnDrawingPadBottom;
    final scale = math.min(
      (size.x - padLeft - padRight) / d.bMm,
      (size.y - padTop - padBottom) / d.hMm,
    );
    final w = d.bMm * scale;
    final h = d.hMm * scale;
    final left = padLeft;
    final bottom = padBottom;
    final top = bottom + h;
    final right = left + w;

    PdfPoint at(double xMm, double yMm) =>
        PdfPoint(left + xMm * scale, bottom + yMm * scale);

    // The concrete outline.
    canvas
      ..setStrokeColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeOutline)
      ..drawRect(left, bottom, w, h)
      ..strokePath();

    // The links: the cover in from the face, on their own centreline, drawn as
    // a dashed line so a reader can tell it from the concrete outline.
    final linkInset = d.linkCentreInsetMm * scale;
    canvas
      ..setStrokeColor(DrawingPalette.links)
      ..setLineWidth(DrawingPalette.strokeLinks);
    _dashedRect(
      canvas,
      left + linkInset,
      bottom + linkInset,
      w - 2 * linkInset,
      h - 2 * linkInset,
    );

    // The link's hook, at 135 degrees. A link drawn as a closed rectangle reads
    // as an open link, and the hook is the detail a bar bender works to: the
    // leg runs along the face and then bends back into the core at 135, which is
    // what a column link carries in a seismic frame.
    final hookLen = math.max(7.0, 8 * d.linkDiaMm * scale);
    final hx = left + w - linkInset;
    final hy = top - linkInset;
    canvas
      ..setStrokeColor(DrawingPalette.links)
      ..setLineWidth(DrawingPalette.strokeLinks)
      ..moveTo(hx, hy)
      ..lineTo(hx - hookLen, hy)
      ..moveTo(hx - hookLen, hy)
      ..lineTo(hx - hookLen + hookLen * 0.7071, hy - hookLen * 0.7071)
      ..strokePath();

    // The bars, each at its own diameter. The four corner bars carry a second
    // ring: a 16 mm bar in the corner and a 16 mm bar in the face are the same
    // bar to the schedule and not the same bar to the man fixing them, so the
    // drawing says which is which without inventing a second mark.
    final r = d.barDiaMm / 2 * scale;
    final xs = d.bars.map((b) => b.xMm).toList();
    final ys = d.bars.map((b) => b.yMm).toList();
    final minX = xs.reduce(math.min), maxX = xs.reduce(math.max);
    final minY = ys.reduce(math.min), maxY = ys.reduce(math.max);
    for (final bar in d.bars) {
      final p = at(bar.xMm, bar.yMm);
      final corner =
          (bar.xMm == minX || bar.xMm == maxX) &&
          (bar.yMm == minY || bar.yMm == maxY);
      canvas
        ..setFillColor(DrawingPalette.mainSteel)
        ..drawEllipse(p.x, p.y, r, r)
        ..fillPath();
      if (corner) {
        canvas
          ..setStrokeColor(DrawingPalette.mainSteel)
          ..setLineWidth(0.7)
          ..drawEllipse(p.x, p.y, r * 2.2, r * 2.2)
          ..strokePath();
      }
    }

    final fs = 8.6 * labelScale;
    final small = 6.6 * labelScale;

    // The ratio the section is printed at, beside it: "to scale" in a caption is
    // not a scale, and a reader who wants to measure the drawing has to know
    // what one millimetre of paper is.
    final ratio = (1 / (scale * 0.3528)).round();
    canvas
      ..setFillColor(ReportShell.muted)
      ..drawString(font, small, '1:$ratio', left, bottom - 34);

    // Extension lines: the dimension lines are tied to the section's own
    // corners, so a reader can see what each dimension measures.
    // Extension lines are perpendicular to the dimension they serve: they start
    // a small gap off the corner and stop a small gap past the dimension line.
    // Nothing here runs at an angle, so a dimension reads as measured rather
    // than pointed at.
    canvas
      ..setStrokeColor(ReportShell.muted)
      ..setLineWidth(0.5)
      ..moveTo(left, bottom - 4)
      ..lineTo(left, bottom - 20)
      ..moveTo(right, bottom - 4)
      ..lineTo(right, bottom - 20)
      ..moveTo(left - 4, bottom)
      ..lineTo(left - 30, bottom)
      ..moveTo(left - 4, top)
      ..lineTo(left - 30, top)
      ..strokePath();

    // The width dimension, under the section.
    _dimensionH(canvas, font, left, right, bottom - 16, dimText(d.bMm), fs);

    // The depth dimension, at the left.
    _dimensionV(canvas, font, bottom, top, left - 22, dimText(d.hMm), fs);

    // The bar callout: the text is the schedule's own bar string, and a leader
    // runs from it to the nearest bar so the words and the circles are one
    // statement.
    final barText = d.mainBarsLabel;
    final barWidth = barText.length * fs * 0.55;
    // Above the section, on the same line as the link note at the left: outside
    // the outline, clear of both dimension lines, so the leader crosses nothing
    // but the outline it points through.
    final textX = right - barWidth;
    final textY = top + 10;
    canvas.drawString(font, fs, barText, textX, textY);
    if (d.bars.isNotEmpty) {
      // The bar the callout names is the bottom right one: the leader stays
      // short and does not cross the section.
      // The bar nearest the callout: the top right one. The leader runs inside
      // the section, so it crosses no dimension line and no outline.
      final nearest = d.bars.reduce((a, b) {
        final aKey = (d.bMm - a.xMm) + (d.hMm - a.yMm);
        final bKey = (d.bMm - b.xMm) + (d.hMm - b.yMm);
        return aKey <= bKey ? a : b;
      });
      final p = at(nearest.xMm, nearest.yMm);
      canvas
        ..setStrokeColor(ReportShell.muted)
        ..setLineWidth(0.4)
        ..moveTo(textX - 2, textY + fs * 0.35)
        ..lineTo(p.x + r + 3, p.y + r + 2)
        ..strokePath();
    }

    // The links, with their spacing as the row prints them.
    canvas.drawString(font, small, d.linksLabel, left, top + 8);

    // The cover, at the bottom left corner it is measured from.
    canvas.drawString(
      font,
      small,
      'cover ${d.coverMm.toStringAsFixed(0)} to links',
      left,
      bottom - 34,
    );
  }

  /// A dashed rectangle, drawn segment by segment: the pdf graphics context
  /// here has no dash pattern, and a link drawn solid would read as a second
  /// concrete edge.
  void _dashedRect(
    PdfGraphics canvas,
    double x,
    double y,
    double w,
    double h, {
    double dash = 3.0,
    double gap = 2.2,
  }) {
    void dashedLine(double x1, double y1, double x2, double y2) {
      final dx = x2 - x1;
      final dy = y2 - y1;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len <= 0) return;
      final ux = dx / len;
      final uy = dy / len;
      var t = 0.0;
      while (t < len) {
        final e = math.min(t + dash, len);
        canvas
          ..moveTo(x1 + ux * t, y1 + uy * t)
          ..lineTo(x1 + ux * e, y1 + uy * e)
          ..strokePath();
        t = e + gap;
      }
    }

    dashedLine(x, y, x + w, y);
    dashedLine(x + w, y, x + w, y + h);
    dashedLine(x + w, y + h, x, y + h);
    dashedLine(x, y + h, x, y);
  }

  void _dimensionH(
    PdfGraphics canvas,
    PdfFont font,
    double fromX,
    double toX,
    double y,
    String label,
    double fs,
  ) {
    canvas
      ..setStrokeColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeDim)
      ..moveTo(fromX, y)
      ..lineTo(toX, y)
      ..strokePath();
    // A 45 degree tick at each end, the way a drawn dimension is closed.
    for (final x in [fromX, toX]) {
      canvas
        ..moveTo(x - 3, y - 3)
        ..lineTo(x + 3, y + 3)
        ..strokePath();
    }
    final textWidth = label.length * fs * 0.55;
    // The figure sits above its line, clear of it.
    canvas.drawString(
      font,
      fs,
      label,
      (fromX + toX) / 2 - textWidth / 2,
      y + 6,
    );
  }

  void _dimensionV(
    PdfGraphics canvas,
    PdfFont font,
    double fromY,
    double toY,
    double x,
    String label,
    double fs,
  ) {
    canvas
      ..setStrokeColor(DrawingPalette.ink)
      ..setLineWidth(DrawingPalette.strokeDim)
      ..moveTo(x, fromY)
      ..lineTo(x, toY)
      ..strokePath();
    for (final y in [fromY, toY]) {
      canvas
        ..moveTo(x - 3, y - 3)
        ..lineTo(x + 3, y + 3)
        ..strokePath();
    }
    final w = label.length * fs * 0.55;
    canvas.drawString(font, fs, label, x - w - 4, (fromY + toY) / 2);
  }
}
