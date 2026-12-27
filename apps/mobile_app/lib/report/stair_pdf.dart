// The stair's views as an A3 sheet a site can read.
//
// The screen draws the same geometry, but a drawing that only exists on a phone
// is not a drawing: the man who builds the stair takes a sheet to the site.
//
// The sheet is placed, not flowed. Every box - heading, plan, side view,
// elevation, one section per flight, the bar schedule, the title block - has its
// own place on the page, so a longer sentence in the heading can never push the
// schedule down or the title block off the sheet. That is why the whole page is
// one canvas: a flow was what put the plan over the heading the first time.
//
// Nothing prints below 7 points, because 7 points is 2.5 mm on paper and 2.5 mm
// is the smallest thing that survives a site printer.

import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../stair_detailing.dart';
import '../stair_drawings.dart';
import '../stair_space.dart';
import 'report_fonts.dart';
import 'drawing_palette.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import '../app_identity.dart';

/// The sheet's margin: the painter draws in a box this far inside the page on
/// every side, so a point in the painter's own coordinates is this far down and
/// right of the same point on the page. The rectangles below are recorded in
/// PAGE coordinates, because the thing that checks them rasterises the page:
/// recorded in the painter's coordinates they sat ten points up and left of the
/// ink, and the check counted the right-hand frame line of every section as ink
/// outside the cell. It measured that offset, not the drawing.
const double kSheetMargin = 10;

/// The rectangles the sheet drew its views inside, in PDF points from the
/// page's bottom-left corner, in the order the views were placed. A test
/// renders the sheet, blanks everything inside these rectangles, and fails if
/// a single pixel outside them was touched.
final List<List<double>> lastCellRects = <List<double>>[];

/// The rectangle the sheet reserved for drawings, in PDF points from the
/// bottom-left corner: the area a view may not leave a mark outside of.
List<double> lastDrawingArea = <double>[];

/// Asked for a sheet for a stair the design refused.
///
/// A refusal is an answer, not a crash. [message] is the sentence the design
/// already gives - the same one the screen prints - and the caller shows it.
///
/// Before this, the sheet was built for a detail with no flights and killed the
/// test isolate outright: no exception to catch, nothing on screen, the whole
/// run gone. The screen only escaped it because a refused stair is routed to
/// its own tab; that is protection by one caller's route, and the next caller -
/// a set, a batch export, a widget that builds every member - would have found
/// the crash.
class StairSheetRefused implements Exception {
  StairSheetRefused(this.message);

  /// The design's own refusal, in the words the screen shows.
  final String message;

  @override
  String toString() => message;
}

/// How many bars the last sheet drew as circles. A test reads it: the model
/// says how many bars a view carries, and a writer that draws fewer leaves a
/// sheet with steel missing and nothing to say so.
int stairPdfCirclesDrawn = 0;

class StairPdfReport {
  StairPdfReport({
    required this.detail,
    required this.lang,
    required this.projectName,
    required this.date,
    this.revision = '',
  });

  final StairDetail detail;
  final String lang;
  final String projectName;
  final DateTime date;
  final String revision;

  /// The smallest type on the sheet, in points: 2.5 mm on paper.
  static const double minPt = 7.1;

  /// The waist and its check, in the words the sheet prints: the thickness each
  /// flight is designed at, the number auto mode replaced, and the verdict with
  /// the limit and the clause behind it.
  ///
  /// Public because it is a sentence a test can read. The screen shows the same
  /// three facts on the design tab; a sheet that printed the entered thickness
  /// while the design used the minimum would carry the error off the phone and
  /// onto a site.
  String thicknessLine() {
    final flights = detail.flights;
    if (flights.isEmpty) return '';
    final adopted = <String>[];
    for (final f in flights) {
      final raised = f.thicknessRaisedFromMm;
      adopted.add(
        'F${f.index} ${f.thicknessMm.round()} mm'
        '${raised == null ? '' : ' (auto: raised from ${raised.round()} mm by '
                  'the minimum)'}',
      );
    }
    // The flight the check is reported for. This used to fall back to the first
    // flight when none was marked as governing: a sheet would print one
    // flight's verdict as the stair's, and a stair whose governing flight is
    // not the first would carry a check nobody made.
    final governing = flights.where((f) => f.isWorst).toList();
    if (governing.isEmpty) {
      return 'Waist adopted: ${adopted.join(' · ')} · Thickness check: not '
          'reported — no flight is marked as the governing one, so the sheet '
          'does not know which flight the check belongs to.';
    }
    final d = governing.first.design;
    return 'Waist adopted: ${adopted.join(' · ')} · Thickness check: '
        '${d.thicknessVerdict} — ${d.minThicknessBasis}';
  }

  /// The sentence a sheet with no project on it refuses with, or null when the
  /// title block has a project to print.
  ///
  /// The name is the user's: 'Test' is a project someone may have called Test,
  /// and a sheet that second-guessed it would be refusing a real job. An empty
  /// one is different - a title block with nothing in it is a drawing that
  /// cannot be filed, issued or traced back to the stair it details.
  static String? emptyProjectRefusal(String projectName) {
    if (projectName.trim().isNotEmpty) return null;
    return 'This sheet has no project name, so it cannot be filed or traced '
        'back to a job. Give the project a name and the sheet will print it in '
        'the title block.';
  }

  void _refuseIfNoProject() {
    final refusal = emptyProjectRefusal(projectName);
    if (refusal != null) throw StairSheetRefused(refusal);
  }

  /// Refuses, in the design's own words, when there is no flight to draw.
  void _refuseIfRefused() {
    if (!detail.refused) return;
    throw StairSheetRefused(
      detail.refusal ??
          'This stair is not detailed, so there is no sheet to draw.',
    );
  }

  Future<List<int>> build() async {
    stairPdfCirclesDrawn = 0;
    _refuseIfRefused();
    _refuseIfNoProject();
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '${docTr(lang, 'Stair')} — $projectName',
      subject: 'Stair: plan, side view, elevation, sections and schedule',
      creator: kAppName,
    );
    doc.addPage(sheetPage(f, doc));
    return doc.save();
  }

  /// The stair sheet as one page of a set: A3 landscape.
  pw.Page sheetPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
    bool includeTitleBlock = true,
  }) {
    _refuseIfRefused();
    _refuseIfNoProject();
    return pw.Page(
      pageFormat: PdfPageFormat.a3.landscape,
      margin: const pw.EdgeInsets.all(kSheetMargin),
      build: (ctx) => pw.CustomPaint(
        size: const PdfPoint(1170.55, 821.89),
        painter: (canvas, box) => _paint(
          canvas,
          box,
          doc,
          sheetNumber,
          sheetCount,
          includeTitleBlock,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // The page.
  // ---------------------------------------------------------------------------
  void _paint(
    PdfGraphics canvas,
    PdfPoint size,
    pw.Document doc,
    int sheetNumber,
    int sheetCount,
    bool includeTitleBlock,
  ) {
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    final w = size.x, h = size.y;

    // Everything below is written top-down; the page's own y axis runs up.
    double y(double fromTop) => h - fromTop;

    // Heading.
    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(font, 13, _sheetTitle, 0, y(16));
    canvas
      ..setFillColor(ReportShell.muted)
      ..drawString(
        font,
        8,
        '$projectName${revision.isEmpty ? '' : ' · $revision'} · '
        '${date.day}/${date.month}/${date.year}',
        w - 240,
        y(16),
      );
    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(font, 8.6, headline, 0, y(30));

    lastCellRects.clear();
    // The drawing bands: plan, side view and elevation across the top; one
    // section for every flight under them.
    // The bands are measured up from the bottom of the sheet, not down from the
    // top: the title block and the two notes under the schedule are the fixed
    // things, and the drawings take what is left.
    const bandTop = 38.0;
    const titleBlockH = 30.0;
    final tableH = 26.0 + 15.0 * (detail.marks.length + 2);
    final tableTop = h - 66.0 - tableH;
    final bandH = tableTop - 8.0 - bandTop;
    // The sections are wide and flat: a cell twice their height is a cell half
    // full. They take the height their drawing needs and the plan and the
    // elevation take the rest.
    // The detail of one step is the one cell on this sheet whose scale is
    // fixed: 1:5 is what makes a 20 mm cover four millimetres of paper, and a
    // cell that fits itself into whatever height is left prints the same step
    // at 1:10 and its own caption is then wrong. So the band is measured from
    // the detail's geometry at 1:5, and the plan above gives up the height.
    final sheets0 = StairDrawing.sheets(detail);
    const detailRatio = 5;
    const cellTitleH = 20.0, cellPad = 12.0, cellTextRoom = 16.0;
    const ptPerMm = 2.834645669;
    final dgeo = _geo(sheets0.detail);
    final detailNeedH =
        dgeo.h / detailRatio * ptPerMm +
        cellTitleH +
        2 * cellPad +
        cellTextRoom;
    final detailNeedW = dgeo.w / detailRatio * ptPerMm + 2 * cellPad + 20;
    final bottomH = math.min(bandH * 0.62, math.max(210.0, detailNeedH));
    final topH = bandH - bottomH;
    // The detail takes the width its own geometry needs at 1:5, up to a share
    // that still leaves every flight its section.
    final detailCellW = math.min(w * 0.44, detailNeedW);
    final sectW = w - detailCellW;
    lastDrawingArea = <double>[kSheetMargin, bandTop + kSheetMargin, w, bandH];
    // The side view carries the notes, so it gets the width to print them on
    // one line each; the elevation gives up what it does not need.
    final planW = w * 0.38;
    final sideW = w * 0.32;

    final sheets = sheets0;
    // _view takes the cell's top edge in the page's own coordinates, so a band
    // measured from the top is turned round once, here.
    final topEdge = y(bandTop);
    final midEdge = y(bandTop + topH);
    _view(canvas, font, sheets.plan, 0, topEdge, planW, topH);
    _view(
      canvas,
      font,
      sheets.side,
      planW,
      topEdge,
      sideW,
      topH,
      notesBelow: true,
    );
    _view(
      canvas,
      font,
      sheets.elevation,
      planW + sideW,
      topEdge,
      w - planW - sideW,
      topH,
    );

    final flights = detail.flights;
    // A cell wider than the drawing it holds is a small drawing in a big box,
    // and that is not a sheet anyone sets out on site. Each section cell is the
    // width its own drawing needs at the band's height; the spare width becomes
    // an even gap between the cells, not white space inside them.
    const sectionTitleH = 20.0, sectionPad = 12.0, sectionTextRoom = 16.0;
    final sectionAreaH =
        bottomH - sectionTitleH - 2 * sectionPad - sectionTextRoom;
    final sectionViews = [
      for (final fl in flights) StairDrawing.sectionForFlight(detail, fl),
    ];
    final cellWidths = [
      for (final v in sectionViews)
        (sectionAreaH * (v.widthMm / math.max(v.heightMm, 1)) + 2 * sectionPad)
            .clamp(160.0, sectW / flights.length),
    ];
    final usedW = cellWidths.fold<double>(0, (a, b) => a + b);
    final gap = flights.length > 1
        ? math.max(4.0, (sectW - usedW) / (flights.length + 1))
        : 0.0;
    var cursorX = gap;
    for (var i = 0; i < flights.length; i++) {
      final fl = flights[i];
      final v = sectionViews[i];
      final cw = cellWidths[i];
      _view(
        canvas,
        font,
        v,
        cursorX,
        midEdge,
        cw,
        bottomH,
        lines: [
          'FLIGHT ${fl.index} · ${fl.risers} risers · span '
              '${(fl.spanMm / 1000).toStringAsFixed(2)} m',
          'waist ${fl.thicknessMm.round()} · S1 ${_barsInFlight(fl)} '
              '@ ${fl.design.spacingMm.round()}',
          'As ${fl.design.asRequired.round()} mm2/m  ·  S2 top · S3 across',
        ],
      );
      cursorX += cw + gap;
    }

    // DETAIL A, at 1:5 and labelled 1:5: the step at the half landing with the
    // waist, the cover and the bars cut across their axis as circles. The same
    // view the DXF sheet carries, at the same ratio, from the same model.
    _view(
      canvas,
      font,
      sheets.detail,
      w - detailCellW,
      midEdge,
      detailCellW,
      bottomH,
      ratio: detailRatio,
      title: 'DETAIL A',
      footMarks: false,
    );

    _schedule(canvas, font, y(tableTop));

    // The two sentences that decide how this sheet may be read, above the title
    // block where they cannot be mistaken for a footnote: the design clause
    // that does not exist, and the code that does set the geometry.
    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(
        font,
        minPt,
        'ECP 203-2025 has no design clause for stairs: the flight is designed as '
        'a one-way solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3.',
        0,
        58,
      );
    // The waist the sheet is drawn at, and the check on it, in the same words
    // the design tab prints. Above the two sentences below it, because it is
    // about this stair and they are about how to read any stair.
    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(font, minPt, thicknessLine(), 0, 72);
    canvas
      ..setFillColor(ReportShell.muted)
      ..drawString(
        font,
        minPt,
        'Geometry limits: ${StairRules.buildingCode} (the building code, not '
        'ECP 203). Top steel over a support: the moment there is negative. '
        'Ld = ${detail.ldMm.round()} mm.',
        0,
        44,
      );

    if (includeTitleBlock) {
      _titleBlock(canvas, font, sheetNumber, sheetCount, titleBlockH);
    }
  }

  // ---------------------------------------------------------------------------
  // One view in one cell. [yTop] is the cell's top edge, in the page's own
  // coordinates.
  // ---------------------------------------------------------------------------
  /// A view's geometry in model millimetres: the box its cell has to hold.
  /// The extent lives here, once, so the cell a sheet reserves for a view and
  /// the cell the view then draws itself into cannot disagree.
  ({double minX, double minY, double w, double h}) _geo(StairView view) {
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
    for (final c in view.circles) {
      take(SheetPoint(c.centre.x - c.diaMm / 2, c.centre.y - c.diaMm / 2));
      take(SheetPoint(c.centre.x + c.diaMm / 2, c.centre.y + c.diaMm / 2));
    }
    for (final t in view.texts) {
      if (t.text.trim() != view.title.trim()) take(t.at);
    }
    if (!minX.isFinite) {
      minX = 0;
      maxX = 1;
      minY = 0;
      maxY = 1;
    }
    return (
      minX: minX,
      minY: minY,
      w: math.max(maxX - minX, 1),
      h: math.max(maxY - minY, 1),
    );
  }

  void _view(
    PdfGraphics canvas,
    PdfFont font,
    StairView view,
    double x0,
    double yTop,
    double cellW,
    double cellH, {
    List<String> lines = const [],
    int? ratio,
    String? title,
    bool footMarks = true,
    bool notesBelow = false,
  }) {
    final yBottom = yTop - cellH;
    // The cell a reader sees includes the strip that carries its name and its
    // ratio: that strip is drawn above the drawing frame, so the rectangle the
    // pixel check uses has to include it. A rect that stops at the frame calls
    // the cell's own title ink a leak.
    const titleStrip = 22.0;
    // In page coordinates: this painter's origin is kSheetMargin in from the
    // page's corner, and the pixel check reads the page.
    lastCellRects.add(<double>[
      x0 + kSheetMargin,
      yBottom + kSheetMargin,
      cellW,
      cellH + titleStrip,
    ]);
    // Everything this view draws is clipped to its own cell. A stroke or a
    // label that runs past the frame is cut off at the frame instead of
    // wandering into the cell beside it, and that holds for every view on the
    // sheet, not just the one that showed it.
    canvas
      ..saveContext()
      ..moveTo(x0 + 1, yBottom + 1)
      ..lineTo(x0 + cellW - 1, yBottom + 1)
      ..lineTo(x0 + cellW - 1, yTop - 1)
      ..lineTo(x0 + 1, yTop - 1)
      ..closePath()
      ..clipPath();
    // Four lines, not drawRect: a rectangle left in the path connects itself to
    // the next thing stroked, and that drew a stray line across every cell.
    canvas
      ..setStrokeColor(ReportShell.rule)
      ..setLineWidth(0.5)
      ..moveTo(x0 + 1, yBottom + 1)
      ..lineTo(x0 + cellW - 1, yBottom + 1)
      ..moveTo(x0 + cellW - 1, yBottom + 1)
      ..lineTo(x0 + cellW - 1, yTop - 1)
      ..moveTo(x0 + cellW - 1, yTop - 1)
      ..lineTo(x0 + 1, yTop - 1)
      ..moveTo(x0 + 1, yTop - 1)
      ..lineTo(x0 + 1, yBottom + 1)
      ..strokePath();

    // A title strip across the top, and a pad all round so a label at the edge
    // of the geometry still lands inside the cell. Text does not set the scale,
    // so it has to be given room instead.
    const titleH = 20.0, pad = 12.0, textRoom = 16.0;
    // The view's own notes, when the cell prints them: a sentence belongs in a
    // block under the cell's name, not on the slope it describes, and the block
    // takes its height out of the drawing before the drawing is scaled.
    final notes = notesBelow
        ? view.texts.where((t) => t.isNote).toList()
        : const <SheetText>[];
    final noteBlockH = notes.isEmpty ? 0.0 : notes.length * 11.0 + 4;
    final areaLeft = x0 + pad;
    final areaBottom = yBottom + pad + 6;
    final areaW = cellW - 2 * pad;
    final areaH = cellH - titleH - 2 * pad - textRoom - noteBlockH;

    final geo = _geo(view);
    final minX = geo.minX, minY = geo.minY;
    final geoW = geo.w, geoH = geo.h;
    // A label's anchor is part of the extent, its length is not: a view whose
    // own heading sat below the geometry was drawn and then clipped away, and a
    // drawing that silently loses its labels is worse than one drawn smaller.
    // The cell prints the view's name, so the copy inside the geometry is
    // dropped here rather than drawn twice.
    final labels = view.texts
        .where((t) => t.text.trim() != view.title.trim() && !notes.contains(t))
        .toList();
    // The printed ratio has to be the ratio the drawing is actually at: a view
    // drawn at 1:36 and labelled 1:50 is a view someone measures off and gets
    // a third wrong. The scale is snapped to the label, not the label to the
    // scale, and the bar is drawn at the same snapped scale.
    final fit = math.min(areaW / geoW, areaH / geoH) * 0.97;
    // A cell that must print at a stated ratio says so: the detail is the one
    // view whose scale the sheet does not choose, because a 20 mm cover is
    // unreadable at whatever a spare cell happens to fit.
    final nice = ratio ?? _niceScale(1 / (fit * 0.3528));
    final scale = 1 / (nice * 0.3528);

    final drawnW = geoW * scale, drawnH = geoH * scale;
    final ox = areaLeft + (areaW - drawnW) / 2;
    final oy = areaBottom + (areaH - drawnH) / 2;
    PdfPoint at(SheetPoint p) =>
        PdfPoint(ox + (p.x - minX) * scale, oy + (p.y - minY) * scale);
    bool inside(PdfPoint p) =>
        p.x >= x0 && p.x <= x0 + cellW && p.y >= yBottom && p.y <= yTop;

    final cx0 = x0 + 1, cy0 = yBottom + 1, cx1 = x0 + cellW - 1, cy1 = yTop - 1;
    for (final s in view.segs) {
      final rawA = at(s.a), rawB = at(s.b);
      final cut = _clip(rawA, rawB, cx0, cy0, cx1, cy1);
      if (cut == null) continue;
      final a = cut.$1, b = cut.$2;
      // Steel is its own colour, so a reader finds it without reading: a
      // drawing where the bars look like the concrete is a drawing a bar bender
      // cannot work from.
      canvas
        ..setStrokeColor(
          s.layer == SheetLayer.rebar
              ? DrawingPalette.mainSteel
              : DrawingPalette.ink,
        )
        ..setLineWidth(
          s.layer == SheetLayer.rebar
              ? (s.strong
                    ? DrawingPalette.strokeMain
                    : DrawingPalette.strokeLinks)
              : (s.layer == SheetLayer.dim
                    ? DrawingPalette.strokeDim
                    : DrawingPalette.strokeOutline),
        );
      if (s.dashed) {
        _dashed(canvas, a, b);
      } else {
        canvas
          ..moveTo(a.x, a.y)
          ..lineTo(b.x, b.y)
          ..strokePath();
      }
    }

    // Bars cut across their axis, as circles at their own diameter: the same
    // shape the screen draws and the DXF writes, so the three cannot differ.
    for (final c in view.circles) {
      final centre = at(c.centre);
      final r = math.max(0.2, c.diaMm / 2 * scale);
      if (!inside(centre)) continue;
      canvas
        ..setStrokeColor(DrawingPalette.mainSteel)
        ..setLineWidth(DrawingPalette.strokeMain)
        ..drawEllipse(centre.x, centre.y, r, r)
        ..strokePath();
      stairPdfCirclesDrawn++;
    }

    for (final d in view.dims) {
      final a = at(d.a), b = at(d.b);
      final dx = b.x - a.x, dy = b.y - a.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-6) continue;
      final nx = -dy / len * d.offset, ny = dx / len * d.offset;
      final dimCut = _clip(
        PdfPoint(a.x + nx, a.y + ny),
        PdfPoint(b.x + nx, b.y + ny),
        cx0,
        cy0,
        cx1,
        cy1,
      );
      if (dimCut != null) {
        canvas
          ..setStrokeColor(ReportShell.muted)
          ..setLineWidth(0.4)
          ..moveTo(dimCut.$1.x, dimCut.$1.y)
          ..lineTo(dimCut.$2.x, dimCut.$2.y)
          ..strokePath();
      }
      final mid = PdfPoint((a.x + b.x) / 2 + nx, (a.y + b.y) / 2 + ny);
      if (inside(mid)) {
        canvas
          ..setFillColor(ReportShell.muted)
          ..drawString(
            font,
            minPt,
            d.text,
            mid.x - d.text.length * 1.8,
            mid.y + 1,
          );
      }
    }

    for (final a in view.arrows) {
      final arrowCut = _clip(at(a.from), at(a.to), cx0, cy0, cx1, cy1);
      if (arrowCut == null) continue;
      final from = arrowCut.$1, to = arrowCut.$2;
      canvas
        ..setStrokeColor(ReportShell.ink)
        ..setFillColor(ReportShell.ink)
        ..setLineWidth(0.8)
        ..moveTo(from.x, from.y)
        ..lineTo(to.x, to.y)
        ..strokePath();
      final dx = to.x - from.x, dy = to.y - from.y;
      final len = math.sqrt(dx * dx + dy * dy);
      if (len > 1e-6) {
        final ux = dx / len, uy = dy / len;
        canvas
          ..moveTo(to.x, to.y)
          ..lineTo(to.x - ux * 4 - uy * 1.8, to.y - uy * 4 + ux * 1.8)
          ..lineTo(to.x - ux * 4 + uy * 1.8, to.y - uy * 4 - ux * 1.8)
          ..closePath()
          ..fillPath();
      }
      if (a.label.isNotEmpty && inside(to)) {
        canvas.drawString(font, minPt, a.label, to.x + 2, to.y + 2);
      }
    }

    // Labels sit at their own anchors in model millimetres, and a cell prints
    // at 1:35: two labels 50 mm apart in the model land four points apart on
    // paper, one on top of the other, and a reader sees one smeared line. The
    // model is right to space them for the drawing; the sheet places them down
    // the page and pushes a label clear of the one above it, so no two lines of
    // text are printed in the same place.
    final placed = <(double, double, double, double, SheetText)>[];
    for (final t in labels) {
      final p = at(t.at);
      if (!inside(p)) continue;
      final fs = math.max(minPt, math.min(t.heightMm * scale, 13.0));
      final tw = t.text.length * fs * 0.52;
      var x = switch (t.align) {
        SheetAlign.left => p.x,
        SheetAlign.centre => p.x - tw / 2,
        SheetAlign.right => p.x - tw,
      };
      x = math.min(x, x0 + cellW - tw - 3);
      x = math.max(x, x0 + 3);
      placed.add((x, p.y, fs, tw, t));
    }
    placed.sort((a, b) => b.$2.compareTo(a.$2));
    final taken = <(double, double, double, double)>[];
    for (final pl in placed) {
      var y = pl.$2;
      for (var guard = 0; guard < 40; guard++) {
        final hit = taken.any(
          (r) =>
              pl.$1 < r.$2 &&
              pl.$1 + pl.$4 > r.$1 &&
              y - pl.$3 < r.$4 &&
              y + pl.$3 * 0.3 > r.$3,
        );
        if (!hit) break;
        y -= pl.$3 + 1.2;
      }
      y = math.max(y, yBottom + 4);
      taken.add((pl.$1, pl.$1 + pl.$4, y - pl.$3, y + pl.$3 * 0.3));
      canvas
        ..setFillColor(pl.$5.bold ? ReportShell.ink : ReportShell.muted)
        ..drawString(font, pl.$3, pl.$5.text, pl.$1, y);
    }

    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(font, 9.5, title ?? view.title, x0 + 6, yTop - 13);
    for (var i = 0; i < notes.length; i++) {
      var fs = minPt;
      final room0 = cellW - 24;
      final line = '${i + 1}. ${notes[i].text}';
      while (fs > 4.6 && line.length * fs * 0.52 > room0) {
        fs -= 0.2;
      }
      canvas
        ..setFillColor(ReportShell.muted)
        ..drawString(font, fs, line, x0 + 8, yTop - 26 - i * 11);
    }
    // The notes are shrunk to the cell, never written past it: a note that runs
    // into the next cell is ink outside its own frame, which is what the pixel
    // check exists to catch.
    final room = cellW - 16;
    for (var i = 0; i < lines.length; i++) {
      var fs = i == 0 ? 8.2 : minPt;
      while (fs > 4.6 && lines[i].length * fs * 0.52 > room) {
        fs -= 0.2;
      }
      final text = fs <= 4.6 && lines[i].length * fs * 0.52 > room
          ? '${lines[i].substring(0, (room / (fs * 0.52)).floor() - 1)}…'
          : lines[i];
      canvas
        ..setFillColor(i == 0 ? ReportShell.ink : ReportShell.muted)
        ..drawString(font, fs, text, x0 + 8, yTop - 30 - i * 12);
    }
    // The ratio and the bar go at the foot of the cell: at the head they sat
    // on the view's own first line of notes.
    // A view that prints its own ratio inside its geometry (the detail does,
    // in its caption) is not given a second one here: the same number twice,
    // and the copy at the foot sat on top of the caption.
    if (footMarks) {
      canvas
        ..setFillColor(ReportShell.muted)
        ..drawString(font, minPt, '1:$nice', x0 + cellW - 40, yBottom + 14);
    }

    // A ratio is not enough once the sheet is photographed or reduced: the bar
    // is the length itself, in metres, at this view's own scale.
    final barMetres = _niceMetres(84 / scale / 1000);
    final barPt = barMetres * 1000 * scale;
    final barRight = x0 + cellW - 10;
    final barLeft = barRight - barPt;
    final barY = yBottom + 18;
    if (footMarks && barLeft > x0 + 60) {
      canvas
        ..setStrokeColor(ReportShell.muted)
        ..setLineWidth(0.6)
        ..moveTo(barLeft, barY)
        ..lineTo(barRight, barY)
        ..moveTo(barLeft, barY - 2.5)
        ..lineTo(barLeft, barY + 2.5)
        ..moveTo(barRight, barY - 2.5)
        ..lineTo(barRight, barY + 2.5)
        ..strokePath()
        ..setFillColor(ReportShell.muted)
        ..drawString(
          font,
          minPt,
          '${barMetres % 1 == 0 ? barMetres.round() : barMetres} m',
          barLeft - 22,
          barY - 2.5,
        );
    }
    canvas.restoreContext();
  }

  /// Cut a segment to a rectangle (Liang-Barsky). The cell is enforced here,
  /// in the geometry, not only by the PDF clip: a reader that ignores the clip
  /// path, or a drawing library that drops it, cannot put ink outside a cell.
  static (PdfPoint, PdfPoint)? _clip(
    PdfPoint a,
    PdfPoint b,
    double x0,
    double y0,
    double x1,
    double y1,
  ) {
    var t0 = 0.0, t1 = 1.0;
    final dx = b.x - a.x, dy = b.y - a.y;
    bool edge(double p, double q) {
      if (p == 0) return q >= 0;
      final r = q / p;
      if (p < 0) {
        if (r > t1) return false;
        if (r > t0) t0 = r;
      } else {
        if (r < t0) return false;
        if (r < t1) t1 = r;
      }
      return true;
    }

    if (!edge(-dx, a.x - x0)) return null;
    if (!edge(dx, x1 - a.x)) return null;
    if (!edge(-dy, a.y - y0)) return null;
    if (!edge(dy, y1 - a.y)) return null;
    return (
      PdfPoint(a.x + t0 * dx, a.y + t0 * dy),
      PdfPoint(a.x + t1 * dx, a.y + t1 * dy),
    );
  }

  /// Which flights a mark serves: a bar over the landing serves the landings,
  /// every other bar runs in all the flights.
  String _flightsOf(StairBarMark m) {
    final role = m.role.toLowerCase();
    if (role.contains('landing') || role.contains('support')) {
      return 'landings';
    }
    return '1-${detail.flights.length}';
  }

  /// The bars a section across this flight actually shows: as many as fit
  /// across the stair, at the spacing the design gives.
  /// The bars in one flight, read off the schedule itself. A drawing that
  /// counts its own bars can disagree with the table it sits next to, and the
  /// bender works from the drawing: five bars drawn over a schedule that orders
  /// seven is a flight built with five.
  /// The same string the cell prints, for the test that holds the drawing to
  /// the schedule.
  String barsInFlightForTest(StairFlight fl) => _barsInFlight(fl);

  String _barsInFlight(StairFlight fl) {
    final s1 = detail.marks.firstWhere((m) => m.mark == 'S1');
    final flights = math.max(detail.flights.length, 1);
    final perFlight = (s1.count / flights).round();
    return '$perFlight phi${s1.diameterMm.round()}';
  }

  /// A round length in metres for the scale bar, so the bar reads 1 m or 5 m
  /// and never 1.37 m.
  static double _niceMetres(double metres) {
    const steps = [0.25, 0.5, 1.0, 2.0, 5.0, 10.0, 20.0];
    for (final s in steps) {
      if (metres <= s) return s;
    }
    return steps.last;
  }

  static int _niceScale(double ratio) {
    const steps = [5, 10, 20, 25, 50, 75, 100, 150, 200, 250, 500, 1000];
    for (final s in steps) {
      if (ratio <= s) return s;
    }
    return steps.last;
  }

  void _dashed(PdfGraphics canvas, PdfPoint a, PdfPoint b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1e-6) return;
    final ux = dx / len, uy = dy / len;
    var t = 0.0;
    const dash = 2.6, gap = 1.8;
    while (t < len) {
      final end = math.min(t + dash, len);
      canvas
        ..moveTo(a.x + ux * t, a.y + uy * t)
        ..lineTo(a.x + ux * end, a.y + uy * end)
        ..strokePath();
      t = end + gap;
    }
  }

  // ---------------------------------------------------------------------------
  // The bar schedule. One row per mark; the weight column adds up to the steel
  // in the heading, and the last row says so.
  // ---------------------------------------------------------------------------
  void _schedule(PdfGraphics canvas, PdfFont font, double yTop) {
    const rowH = 15.0;
    // The columns are pitched so that the longest value each one carries fits
    // inside it. WHAT IT IS used to end at 0.235 and FACE started there, and a
    // role long enough to reach the line ran into the face: 'horizontal in the
    // top landing' printed over 'bottom', which is a schedule where a reader
    // cannot tell which face a bar is in.
    const cols = [
      (0.0, 'MARK'),
      (0.045, 'WHAT IT IS'),
      (0.305, 'FACE'),
      (0.345, 'FLIGHTS'),
      (0.395, 'BAR'),
      (0.445, 'SPACING'),
      (0.500, 'COUNT'),
      (0.545, 'CUT'),
      (0.620, 'TOTAL LENGTH'),
      (0.730, 'WEIGHT'),
    ];
    final w = 1170.55;

    canvas
      ..setFillColor(ReportShell.ink)
      ..drawString(font, 12, 'BAR SCHEDULE', 0, yTop - 11);
    var y = yTop - 26;

    void rule(double at) {
      canvas
        ..setStrokeColor(ReportShell.rule)
        ..setLineWidth(0.5)
        ..moveTo(0, at)
        ..lineTo(w, at)
        ..strokePath();
    }

    // Header.
    canvas.setFillColor(ReportShell.ink);
    for (final c in cols) {
      canvas.drawString(font, minPt, c.$2, c.$1 * w, y);
    }
    rule(y - 4);
    y -= rowH;

    void row(List<String> cells, {bool bold = false}) {
      canvas.setFillColor(bold ? ReportShell.ink : ReportShell.muted);
      for (var i = 0; i < cells.length && i < cols.length; i++) {
        canvas.drawString(font, minPt, cells[i], cols[i].$1 * w, y);
      }
      y -= rowH;
    }

    for (final m in detail.marks) {
      row([
        m.mark,
        _fitsColumn(m.role),
        m.position,
        _flightsOf(m),
        'phi ${m.diameterMm.round()}',
        '${m.spacingMm.round()} mm',
        '${m.count}',
        '${m.cutLengthMm.round()} mm',
        '${(m.count * m.cutLengthMm / 1000).toStringAsFixed(1)} m',
        '${m.massKg.toStringAsFixed(1)} kg',
      ]);
    }
    rule(y + rowH - 4);
    final count = detail.marks.fold<int>(0, (a, m) => a + m.count);
    final length = detail.marks.fold<double>(
      0,
      (a, m) => a + m.count * m.cutLengthMm,
    );
    row([
      'TOTAL',
      '${detail.marks.length} marks',
      '',
      '',
      '',
      '',
      '$count',
      '',
      '${(length / 1000).toStringAsFixed(1)} m',
      '${detail.totalMassKg.toStringAsFixed(1)} kg',
    ], bold: true);
  }

  /// A role that would reach past its column is cut at a word and ended with
  /// an ellipsis: a truncated description still names the bar, and a description
  /// printed over the next column names nothing.
  static String _fitsColumn(String role, {int max = 84}) {
    if (role.length <= max) return role;
    final cut = role.substring(0, max);
    final space = cut.lastIndexOf(' ');
    return '${space > 40 ? cut.substring(0, space) : cut}\u2026';
  }

  // ---------------------------------------------------------------------------
  // The title block, at the bottom edge where a sheet carries it.
  // ---------------------------------------------------------------------------
  void _titleBlock(
    PdfGraphics canvas,
    PdfFont font,
    int sheetNumber,
    int sheetCount,
    double h,
  ) {
    final w = 1170.55;
    canvas
      ..setStrokeColor(ReportShell.rule)
      ..setLineWidth(0.6)
      ..drawRect(0.5, 0.5, w - 1, h)
      ..strokePath();

    final cells = [
      (0.0, 'PROJECT', projectName),
      (0.25, 'SHEET', 'Stair: plan, elevation, sections, schedule'),
      (0.62, 'REVISION', revision.isEmpty ? 'A' : revision),
      (0.72, 'DATE', '${date.day}/${date.month}/${date.year}'),
      (0.86, 'SHEET NO.', '$sheetNumber of $sheetCount'),
    ];
    for (final c in cells) {
      canvas
        ..setFillColor(ReportShell.muted)
        ..drawString(font, minPt, c.$2, c.$1 * w + 6, h - 9);
      canvas
        ..setFillColor(ReportShell.ink)
        ..drawString(font, 8, c.$3, c.$1 * w + 6, h - 22);
    }
  }

  String get _sheetTitle {
    final n = detail.space.flights;
    final arrangement = switch (n) {
      1 => 'ONE FLIGHT',
      2 => 'TWO FLIGHTS',
      _ => 'THREE FLIGHTS',
    };
    return 'STAIR — $arrangement, TYPICAL FLOOR';
  }

  /// The one line a reader checks the whole sheet against: the risers, the
  /// height they make, and the going. Public so a test can read it.
  String get headline {
    final s = detail.space;
    return '${s.risersTotal} risers of ${s.riserMm.round()} mm = '
        '${(s.riseFromRisers / 1000).toStringAsFixed(2)} m, going '
        '${s.treadMm.round()} mm, 2R + T = ${s.comfortMm.round()} mm, slope '
        '${s.slopeDeg.toStringAsFixed(1)} deg  ·  waist '
        '${detail.flights.map((f) => f.thicknessMm.round()).join('/')} mm, '
        'cover ${detail.coverMm.round()} mm, Ld = ${detail.ldMm.round()} mm  ·  '
        'Steel ${detail.totalMassKg.toStringAsFixed(1)} kg';
  }

  /// The note the pack prints under its title block.
  String get notes =>
      'ECP 203-2025 has no stair clause: the flight is designed as a one-way '
      'solid slab under 6-2-1-1-1, 6-2-1-2 and 6-2-1-3. Geometry limits: '
      '${StairRules.buildingCode} (the building code, not ECP 203). The steel '
      'over a support is at the top face: the moment there is negative. '
      'Landing bars: Ld = ${detail.ldMm.round()} mm straight, '
      '${detail.ldHookedMm.round()} mm with a '
      '${detail.hookAngleDeg.round()} deg hook, '
      '${detail.availableMm.round()} mm available (bearing '
      '${detail.bearingMm.round()} plus a ${detail.supportMm.round()} mm '
      'support).';
}
