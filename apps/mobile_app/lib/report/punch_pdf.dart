// The punching sheet: the block his Inputs sheet carries at 270 to 295, on one
// page, with the gate, the verdict and the two quirks printed where the numbers
// are.
//
// English only, the same rule the column and wall sheets follow: the pdf writer
// does not shape or reorder Arabic, so an Arabic word set here prints reversed.
// His M294 verdict is bilingual, so the page prints its English half and says
// that is what it is printing.

import 'dart:math' as math;

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../punching_engine.dart';
import 'drawing_palette.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class PunchPdfReport {
  const PunchPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.design,
    required this.isDemo,
    this.refusal,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;

  /// The design, or null when the project has not given the grade the block
  /// divides by. Null prints a refusal on this page: the sheet is never dropped
  /// from the set, because a missing page reads as «not needed» to the man
  /// holding it, and a printed line reads as what it is.
  final PunchDesign? design;
  final bool isDemo;

  /// What is missing, named, when [design] is null.
  final String? refusal;

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    final d = design;
    if (d == null) {
      return ReportShell.page(
        sheetNumber: sheetNumber,
        sheetCount: sheetCount,
        f: f,
        lang: lang,
        member: 'Punching',
        subtitle:
            'ECP 203-2025 · punching shear · Eqs 4-46, 6-20 to 6-23, 6-25',
        projectName: projectName,
        revision: revision,
        date: date,
        isDemo: isDemo,
        documentTitle: 'Punching check',
        meta: const [('Column', 'not computed'), ('Grade', 'not entered')],
        drawing: (height) => pw.SizedBox(height: height),
        showDrawing: false,
        note:
            'Nothing on this sheet is a capacity: the block divides by '
            'sqrt(fcu / gamma_c), so without the project\'s grade there is no '
            'capacity to print.',
        flow: [
          ReportShell.section(f, lang, 'NOT COMPUTED', [
            ReportShell.row(
              f,
              lang,
              'This sheet',
              'refused',
              '',
              refusal ?? 'the concrete grade f_cu is not entered',
              'REFUSED',
            ),
          ]),
        ],
      );
    }
    final i = d.input;
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Punching',
      subtitle: 'ECP 203-2025 · punching shear · Eqs 4-46, 6-20 to 6-23, 6-25',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Punching check',
      meta: [
        ('Column', _type(i.columnType)),
        ('a / b', '${_f(i.aMm, 0)} / ${_f(i.bMm, 0)} mm'),
        ('d', '${_f(i.dMm, 0)} mm'),
        ('Qup', '${_f(i.qupKn, 0)} kN'),
        (
          'Q / M',
          '${_f(i.qKn, 0)} kN / ${i.momentKnm == null ? "not held" : "${_f(i.momentKnm, 1)} kN·m"}',
        ),
      ],
      flow: [
        ReportShell.section(
          f,
          lang,
          'CRITICAL PERIMETER AND CAPACITY, EQ 4-46',
          [
            ReportShell.row(
              f,
              lang,
              'bo',
              _f(d.boMm, 0),
              'mm',
              'Fig 4-13: 2(a+b+2d) interior, 2a+b+2d edge, a+b+d corner',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'alpha',
              _f(d.alpha, 0),
              '',
              '4 interior, 3 edge, 2 corner',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'lambda_s',
              _f(d.lambdaS, 3),
              '',
              '(1000/d)^0.25, capped at 1',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'qcup a / b / c',
              '${_f(d.qcupA, 3)} / ${_f(d.qcupB, 3)} / ${_f(d.qcupC, 3)}',
              'N/mm²',
              'Eq 4-46-a, -b and -c',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'qcup used',
              _f(d.qcupUsed, 3),
              'N/mm²',
              'the smallest of the three, with the 1.70 N/mm² cap',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'qup = Qup / (bo d)',
              _f(d.qupConcentric, 3),
              'N/mm²',
              'Eq 4-44',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'qup / qcup',
              _f(d.ratioConcentric, 3),
              '',
              '',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'Capacity = qcup bo d',
              _f(d.capacityKn, 1),
              'kN',
              '',
              'ARITHMETIC ONLY',
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'MOMENT TRANSFER, SIMPLIFIED, EQ 6-25', [
          ReportShell.row(
            f,
            lang,
            'beta',
            _f(d.beta, 2),
            '',
            '1.15 interior, 1.30 edge, 1.50 corner',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'q = Q beta / (bo d)',
            _f(d.qSimplified, 3),
            'N/mm²',
            '',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'q / qcup',
            _f(d.ratioSimplified, 3),
            '',
            '',
            'ARITHMETIC ONLY',
          ),
          ReportShell.row(
            f,
            lang,
            'Q max = qcup bo d / beta',
            _f(d.maxQKn, 1),
            'kN',
            '',
            'ARITHMETIC ONLY',
          ),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, lang, 'EXACT METHOD, EQS 6-20 TO 6-23', [
          if (!d.exactActive)
            ReportShell.row(
              f,
              lang,
              'Gate',
              'interior column only',
              '',
              'his sheet computes this block only at C270 = 1, and leaves it blank otherwise',
              'ARITHMETIC ONLY',
            )
          else ...[
            ReportShell.row(
              f,
              lang,
              'b1 = c1 + d',
              _f(d.b1Mm, 0),
              'mm',
              'M288',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'b2 = c2 + d',
              _f(d.b2Mm, 0),
              'mm',
              'M289',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'gamma_f',
              _f(d.gammaF, 4),
              '',
              'Eq 6-20, M290',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'gamma_v',
              _f(d.gammaV, 4),
              '',
              'Eq 6-21, M291',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'Jcy',
              _f(d.jcyMm4, 0),
              'mm⁴',
              'Eq 6-23, M292',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'term 1 of Jcy',
              _f(d.termOneMm4, 0),
              'mm⁴',
              'd((c1+d)/6)^3, built as printed',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'term 1 / Jcy',
              _f(d.termOneShare, 4),
              '',
              'from the two figures beside it on this sheet',
              'ARITHMETIC ONLY',
            ),
            ReportShell.row(
              f,
              lang,
              'q exact',
              _f(d.qExact, 3),
              'N/mm²',
              'Eq 6-23, M293',
              'ARITHMETIC ONLY',
            ),
          ],
          pw.SizedBox(height: 3),
          pw.Text(punchExactNote.replaceAll('  ', ' '), style: f.t(7.2)),
        ]),
        pw.SizedBox(height: 6),
        _verdict(f),
      ],
      drawing: (height) => pw.CustomPaint(
        size: PdfPoint(
          ReportShell.pageWidth - 2 * ReportShell.sideMargin,
          height,
        ),
        painter: (canvas, size) => _perimeter(canvas, size, d, doc),
      ),
      note:
          'The pairing of the Eq 4-46 capacity with the Eq 6-25 stress is a REVIEW on his own page, not a pass. '
          'Nothing on this sheet transfers a moment for an edge or corner column.',
    );
  }

  pw.Widget _verdict(ReportFonts f) {
    // The page returned already when the design is null, so this is only
    // reached with one.
    final v = design!.verdict;
    final failed = v.startsWith('⚠');
    final review = v.startsWith('ℹ');
    final word = failed ? 'OVER' : (review ? 'REVIEW' : 'CLEARS');
    final colour = failed
        ? PdfColor.fromInt(0xFF9B1C1C)
        : (review
              ? PdfColor.fromInt(0xFF8A5A00)
              : PdfColor.fromInt(0xFF1B5E20));
    // The English half of his sentence, named branch by branch rather than
    // scraped out of the string: a regex over it printed "q qcup".
    final english = switch (v) {
      punchInteriorOnly => 'interior only',
      punchMNotHeld => 'M not held',
      punchQOk => 'q ≤ qcup',
      punchQOver => 'q > qcup',
      _ => v,
    };
    final text = failed
        ? 'The exact stress is above the capacity printed above, on the numbers on this sheet.'
        : review
        ? ReportShell.sayf(lang, 'The sheet refuses to pass this row: {0}.', [
            ReportShell.say(
              lang,
              english == 'interior only'
                  ? 'the block is gated on an interior column'
                  : 'M is not held, so there is nothing to compare',
            ),
          ])
        : 'The exact stress clears qcup. The model still disclaims itself: C_CD is defined in neither print, '
              'and the Eq 6-25 pairing is a REVIEW on his own page.';
    return pw.Container(
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: colour, width: 0.8),
        borderRadius: pw.BorderRadius.circular(2),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            ReportShell.say(lang, word),
            style: f.t(9, weight: pw.FontWeight.bold, color: colour),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            ReportShell.sayf(lang, 'His M294 sentence, English half: {0}', [
              english,
            ]),
            style: f.t(7.6),
          ),
          pw.SizedBox(height: 2),
          pw.Text(ReportShell.say(lang, text), style: f.t(7.6)),
        ],
      ),
    );
  }

  /// The column footprint and the critical perimeter, to scale: the rectangle
  /// a by b, and the perimeter the Eq 4-46 formulas measure, offset d/2 from
  /// every face.
  void _perimeter(
    PdfGraphics canvas,
    PdfPoint size,
    PunchDesign d,
    pw.Document doc,
  ) {
    final font = PdfTtfFont(doc.document, ReportFonts.current!.latinBytes);
    final a = d.input.aMm, b = d.input.bMm, dd = d.input.dMm;
    final outerW = a + dd, outerH = b + dd;
    const pad = 22.0;
    final scale = math.min(
      (size.x - 2 * pad) / outerW,
      (size.y - 2 * pad) / outerH,
    );
    final ow = outerW * scale, oh = outerH * scale;
    final cx = size.x / 2, cy = size.y / 2;
    final ol = cx - ow / 2, ob = cy - oh / 2;
    final il = cx - a * scale / 2, ib = cy - b * scale / 2;
    final iw = a * scale, ih = b * scale;

    // drawLine paints with the fill colour in this writer; a stroked figure has
    // to be a path that is stroked, which is what the beam and wall sheets do.
    void seg(double x1, double y1, double x2, double y2) {
      canvas.moveTo(x1, y1);
      canvas.lineTo(x2, y2);
      canvas.strokePath();
    }

    void box(double x, double y, double w, double h) {
      seg(x, y, x + w, y);
      seg(x + w, y, x + w, y + h);
      seg(x + w, y + h, x, y + h);
      seg(x, y + h, x, y);
    }

    // The column itself, solid: what is there. The palette's ink, because a
    // drawing takes its colours from the one file that says what they mean.
    canvas.setStrokeColor(DrawingPalette.ink);
    canvas.setLineWidth(DrawingPalette.strokeOutline);
    box(il, ib, iw, ih);

    // The critical perimeter, dashed: what the clause measures, at d/2 from
    // every face, which is why bo is 2(a+b+2d) on an interior column.
    // Dashed in the notes colour: the perimeter is what the clause measures,
    // not a member, and the legend has no other line for it.
    canvas.setStrokeColor(DrawingPalette.notes);
    canvas.setLineWidth(DrawingPalette.strokeDim);
    const dash = 6.0, gap = 4.0;
    void dashed(double x1, double y1, double x2, double y2) {
      final len = math.sqrt(math.pow(x2 - x1, 2) + math.pow(y2 - y1, 2));
      if (len == 0) return;
      final ux = (x2 - x1) / len, uy = (y2 - y1) / len;
      var t = 0.0;
      while (t < len) {
        final e = math.min(t + dash, len);
        seg(x1 + ux * t, y1 + uy * t, x1 + ux * e, y1 + uy * e);
        t = e + gap;
      }
    }

    dashed(ol, ob, ol + ow, ob);
    dashed(ol + ow, ob, ol + ow, ob + oh);
    dashed(ol + ow, ob + oh, ol, ob + oh);
    dashed(ol, ob + oh, ol, ob);

    // The column's own two sides, dimensioned with a line and ticks so the
    // number is on the side it measures: a bare label beside a figure leaves
    // the reader to work out which of the two rectangles it belongs to.
    canvas
      ..setStrokeColor(DrawingPalette.ink)
      ..setLineWidth(0.5);
    final dimA = ob + oh + 9, dimB = ol - 13;
    seg(il, dimA, il + iw, dimA);
    seg(il, dimA - 3, il, dimA + 3);
    seg(il + iw, dimA - 3, il + iw, dimA + 3);
    seg(il, ib + ih, il, dimA);
    seg(il + iw, ib + ih, il + iw, dimA);
    seg(dimB, ib, dimB, ib + ih);
    seg(dimB - 3, ib, dimB + 3, ib);
    seg(dimB - 3, ib + ih, dimB + 3, ib + ih);
    seg(il, ib, dimB, ib);
    seg(il, ib + ih, dimB, ib + ih);

    _label(canvas, font, 'a = ${_f(a, 0)} mm', il + iw / 2 - 14, dimA + 4);
    _label(canvas, font, 'b = ${_f(b, 0)} mm', ol - 52, ib + ih / 2);
    _label(
      canvas,
      font,
      'bo = ${_f(d.boMm, 0)} mm, ${_type(d.input.columnType)} column',
      ol,
      ob - 22,
    );
    _label(canvas, font, 'd/2 = ${_f(dd / 2, 0)} mm', ol + ow + 10, cy - 2);
    // The ratio the figure is drawn at, computed from the fit: a drawing
    // without it asks the reader to measure the page to know what he is seeing.
    _label(
      canvas,
      font,
      'scale 1:${(1 / (scale * 0.3528)).round()}',
      size.x - 72,
      10,
    );
  }

  void _label(
    PdfGraphics canvas,
    PdfFont font,
    String text,
    double x,
    double y,
  ) {
    canvas
      ..setFillColor(DrawingPalette.ink)
      ..drawString(font, 7, text, x, y);
  }

  static String _type(int t) => switch (t) {
    1 => 'interior',
    2 => 'edge',
    _ => 'corner',
  };

  static String _f(double? v, int digits) =>
      v == null ? '-' : v.toStringAsFixed(digits);
}
