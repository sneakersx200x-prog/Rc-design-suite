import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ownership.dart';
import '../slab_engine.dart';
import '../slab_two_way.dart';
import 'report_fonts.dart';

/// The slab's page as a PDF: vector text, a vector drawing, selectable words.
///
/// Nothing on this page is a picture of the app. The text is set in the two faces
/// the app bundles, so a man can search the file and a printer can set it at any
/// size, and the drawing is drawn with the page's own lines rather than captured.
class SlabPdfReport {
  SlabPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.inputs,
    required this.design,
    this.member = 'Two-way solid slab',
    this.isDemo = true,
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final SlabInputs inputs;
  final TwoWayDesign design;
  final String member;

  /// True when the numbers are the app's own default model and not a project he
  /// opened. The page says so, because a page that looks like his building when
  /// it is not is worse than no page.
  final bool isDemo;

  static const _ink = PdfColor.fromInt(0xFF11161C);
  static const _muted = PdfColor.fromInt(0xFF5C6672);
  static const _rule = PdfColor.fromInt(0xFFB9C0C7);
  static const _band = PdfColor.fromInt(0xFFF2F4F6);

  /// Height the pinned footer occupies, kept clear at the end of the flow.
  static const _footerReserve = 46.0;

  /// The page's bottom margin, in points from the page edge.
  static const bottomMargin = 26.0;

  /// Where the pinned footer's bottom edge sits, in points from the page bottom.
  static const footerBottomY = bottomMargin;

  Future<List<int>> build() async {
    final f = ReportFonts.load();
    final doc = pw.Document(
      title: '$member — $projectName',
      author: 'Abdelrahman Mamdouh Khalaf',
      subject: 'ASTRUCT design report',
      creator: 'ASTRUCT',
    );

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(38, 32, 38, 26),
      build: (ctx) => pw.Stack(
        children: [
          pw.Positioned.fill(
            child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _titleBlock(f),
          pw.SizedBox(height: 8),
          _metaStrip(f),
          pw.SizedBox(height: 12),
          _section(f, 'GEOMETRY AND LOAD', [
            _row(f, 'Thickness required', design.thicknessRequired.toStringAsFixed(1), 'mm',
                'his own solid-slab expression', design.thicknessOk ? 'CODE-VERIFIED' : 'FAIL'),
            _row(f, 'Thickness adopted', design.thickness.toStringAsFixed(0), 'mm', 'the model', ''),
            _row(f, 'Design load q_u', design.qu.toStringAsFixed(2), 'kN/m²',
                'Loads screen, 1.4 D + 1.6 L', ''),
            _row(f, 'Concrete shear q_cu', design.qcu.toStringAsFixed(3), 'N/mm²', 'Eq 4-46', ''),
          ]),
          pw.SizedBox(height: 10),
          _section(f, 'MOMENTS, kN·m', [
            _row(f, 'M+ short, code route', design.mPosShortCode.toStringAsFixed(2), 'kN·m',
                'Eq 4-82 / Eq 6-8', 'CODE-VERIFIED'),
            _row(f, 'M+ short, table route', design.mPosShortTable.toStringAsFixed(2), 'kN·m',
                'the plate table his workbook designs from', 'ARITHMETIC ONLY'),
            _row(f, 'M+ short, design', design.mPosShort.toStringAsFixed(2), 'kN·m',
                'the larger of the two routes', ''),
            _row(f, 'M+ long, design', design.mPosLong.toStringAsFixed(2), 'kN·m',
                'the larger of the two routes', ''),
            _row(f, 'M− short / long',
                '${design.mNegShort.toStringAsFixed(2)} / ${design.mNegLong.toStringAsFixed(2)}',
                'kN·m', 'the table route alone', ''),
          ]),
          pw.SizedBox(height: 10),
          _section(f, 'STEEL, mm²/m', [
            _row(f, 'Sagging, short', design.asPosShort.toStringAsFixed(0), '', '', ''),
            _row(f, 'Hogging, short', design.asNegShort.toStringAsFixed(0), '', '', ''),
            _row(f, 'Sagging, long', design.asPosLong.toStringAsFixed(0), '', '', ''),
            _row(f, 'Hogging, long', design.asNegLong.toStringAsFixed(0), '', '', ''),
            _row(f, 'Minimum', design.asMin.toStringAsFixed(0), '', "the sheet's minimum-steel MAX", ''),
          ]),
          pw.SizedBox(height: 8),
          _verdict(f),
          pw.SizedBox(height: 8),
          _heading(f, 'PLAN OF THE PANEL'),
          pw.SizedBox(height: 2),
          // The drawing takes whatever height is left in the page box, so it is
          // never shrunk to fit a fixed band and never pushes anything off.
          pw.Expanded(
            child: pw.LayoutBuilder(
              builder: (ctx, box) {
                final left = (box?.maxHeight ?? 0) - 22;
                // If the tables ever grow until nothing is left for the
                // drawing, the page fails loudly instead of pushing words off
                // the sheet the way the footer once was pushed.
                if (left < 120) {
                  throw StateError('page content does not fit: ${left.toStringAsFixed(0)} pt left for the plan');
                }
                return pw.CustomPaint(
                size: PdfPoint(519, left),
                painter: (canvas, size) => _plan(canvas, size, doc),
              );
              },
            ),
          ),
          pw.Text(
            'Both bar directions at the bar diameter above, drawn schematically; this design '
            'does not state a spacing, so none is printed. Hatched sides are the two continuous '
            '(supported) edges; the other two are free.',
            style: f.t(6.8, color: _muted),
          ),
          // Room kept for the pinned footer so the flow never runs under it.
          pw.SizedBox(height: _footerReserve),
        ],
      ),
          ),
          pw.Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _foot(f),
          ),
        ],
      ),
    ));
    return doc.save();
  }

  pw.Widget _titleBlock(ReportFonts f) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('ASTRUCT', style: f.t(17, weight: pw.FontWeight.bold)),
                pw.Text('Integrated RC Design & Quantity Takeoff', style: f.t(7.4, color: _muted)),
              ]),
              pw.Spacer(),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text(member, style: f.t(11.5, weight: pw.FontWeight.bold)),
                pw.Text('ECP 203-2025 · two-way solid slab · one panel',
                    style: f.t(7.6, color: _muted)),
              ]),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Text('Project', style: f.t(6.6, color: _muted)),
          pw.SizedBox(height: 1),
          pw.Text(projectName, style: f.t(10, weight: pw.FontWeight.bold)),
          if (isDemo)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 1),
              child: pw.Text('demo model, not a project of his',
                  style: f.t(7.2, color: _muted)),
            ),
          pw.SizedBox(height: 5),
          pw.Container(height: 0.8, color: _ink),
          pw.SizedBox(height: 3),
          pw.Row(children: [
            pw.Text('Date  ${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
                style: f.t(7.8)),
            pw.SizedBox(width: 16),
            pw.Text('Revision  $revision', style: f.t(7.8)),
            pw.Spacer(),
            pw.Text('Sheet 1 of 1', style: f.t(7.8, color: _muted)),
          ]),
        ],
      );

  pw.Widget _metaStrip(ReportFonts f) => pw.Container(
        width: double.infinity,
        color: _band,
        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 7),
        child: pw.Wrap(spacing: 16, children: [
          _meta(f, 'Panel', '${design.shortSpan.toStringAsFixed(2)} × ${design.longSpan.toStringAsFixed(2)} m'),
          _meta(f, 'L/S', design.ratio.toStringAsFixed(3)),
          _meta(f, 'Case', '${design.caseNumber}'),
          _meta(f, 'f_cu', '${inputs.fcu.toStringAsFixed(0)} N/mm²'),
          _meta(f, 'f_y', '${inputs.fy.toStringAsFixed(0)} N/mm²'),
          _meta(f, 'Cover', '${inputs.cover.toStringAsFixed(0)} mm'),
          _meta(f, 'Bar', '${inputs.barDiameter.toStringAsFixed(0)} mm'),
        ]),
      );

  pw.Widget _meta(ReportFonts f, String k, String v) => pw.Text('$k: $v', style: f.t(7.6));

  pw.Widget _heading(ReportFonts f, String text) => pw.Row(children: [
        pw.Text(text, style: f.t(8, weight: pw.FontWeight.bold, color: _muted)),
        pw.SizedBox(width: 6),
        pw.Expanded(child: pw.Container(height: 0.6, color: _rule)),
      ]);

  pw.Widget _section(ReportFonts f, String heading, List<pw.Widget> rows) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [_heading(f, heading), pw.SizedBox(height: 2), ...rows],
      );

  pw.Widget _row(ReportFonts f, String label, String value, String unit, String source, String tag) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.6),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(width: 176, child: pw.Text(label, style: f.t(8))),
            pw.SizedBox(
              width: 62,
              child: pw.Text(value,
                  textAlign: pw.TextAlign.right, style: f.t(8, weight: pw.FontWeight.bold)),
            ),
            pw.SizedBox(width: 34, child: pw.Text(unit, style: f.t(7.2, color: _muted))),
            pw.Expanded(child: pw.Text(source, style: f.t(7.2, color: _muted))),
            if (tag.isNotEmpty)
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 3, vertical: 0.6),
                decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: _rule, width: 0.5),
                    borderRadius: pw.BorderRadius.circular(1.5)),
                child: pw.Text(tag, style: f.t(6.2, weight: pw.FontWeight.bold, color: _muted)),
              ),
          ],
        ),
      );

  /// The panel in plan, drawn with the page's own lines.
  void _plan(PdfGraphics canvas, PdfPoint size, pw.Document doc) {
    const pad = 26.0;
    final w = design.shortSpan, d = design.longSpan;
    final scale = ((size.x - 2 * pad) / w).clamp(0.0, (size.y - 2 * pad) / d);
    final ox = (size.x - w * scale) / 2, oy = (size.y - d * scale) / 2;

    PdfPoint p(double x, double y) => PdfPoint(ox + x * scale, size.y - oy - y * scale);

    canvas
      ..setColor(_ink)
      ..setLineWidth(0.9)
      ..drawRect(ox, oy, w * scale, d * scale)
      ..strokePath();

    // The two continuous edges: the supports, hatched outside the outline so
    // the supported and the free sides cannot be read as the same edge.
    canvas
      ..setColor(_ink)
      ..setLineWidth(0.7);
    for (var y = 0.0; y <= d * scale; y += 4) {
      canvas
        ..moveTo(ox - 4, oy + y)
        ..lineTo(ox, oy + y)
        ..moveTo(ox + w * scale, oy + y)
        ..lineTo(ox + w * scale + 4, oy + y);
    }
    canvas.strokePath();

    // Bars: short direction bottom, long direction top, at their real spacing.
    final barStep = (scale * 0.25).clamp(4.0, 9.0);
    canvas
      ..setColor(_ink)
      ..setLineWidth(0.45);
    for (var x = barStep / 2; x < w * scale; x += barStep) {
      canvas
        ..moveTo(ox + x, oy + 2)
        ..lineTo(ox + x, oy + d * scale - 2);
    }
    for (var y = barStep / 2; y < d * scale; y += barStep) {
      canvas
        ..moveTo(ox + 2, oy + y)
        ..lineTo(ox + w * scale - 2, oy + y);
    }
    canvas.strokePath();

    // Dimensions, outside the outline.
    canvas
      ..setColor(_ink)
      ..setLineWidth(0.5)
      ..moveTo(p(0, 0).x, p(0, 0).y + 14)
      ..lineTo(p(w, 0).x, p(w, 0).y + 14)
      ..moveTo(p(0, 0).x, p(0, 0).y + 11)
      ..lineTo(p(0, 0).x, p(0, 0).y + 17)
      ..moveTo(p(w, 0).x, p(w, 0).y + 11)
      ..lineTo(p(w, 0).x, p(w, 0).y + 17)
      ..strokePath();

    // The numbers a site reads first.
    // A canvas font for the drawing's own numbers, built against this page's
    // document so the text in the drawing is text and not a shape.
    final font = PdfTtfFont(
        doc.document,
        ByteData.sublistView(File('assets/fonts/Manrope.ttf').readAsBytesSync()));
    canvas
      ..setColor(_ink)
      ..drawString(font, 7, '${w.toStringAsFixed(2)} m', p(0, 0).x + w * scale / 2 - 11, p(0, 0).y + 27)
      ..drawString(font, 7, '${d.toStringAsFixed(2)} m', ox - 30, oy + d * scale / 2 - 2);
  }

  pw.Widget _verdict(ReportFonts f) {
    final rows = inputs.results;
    final word = rows.any((r) => r.state == Verification.invalid)
        ? Verification.invalid
        : rows.any((r) => r.state == Verification.review)
            ? Verification.review
            : rows.any((r) => r.state == Verification.arithmeticOnly)
                ? Verification.arithmeticOnly
                : Verification.codeVerified;
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: _ink, width: 0.9)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Row(children: [
          pw.Text('VERDICT', style: f.t(7.4, weight: pw.FontWeight.bold, color: _muted)),
          pw.SizedBox(width: 8),
          pw.Text(word.label, style: f.t(10.5, weight: pw.FontWeight.bold)),
        ]),
        pw.SizedBox(height: 3),
        pw.Text(
          'Thickness ${design.thicknessOk ? 'meets' : 'does not meet'} the required '
          '${design.thicknessRequired.toStringAsFixed(1)} mm; flexure ${design.flexureOk ? 'passes' : 'fails'}, '
          'shear ${design.shearOk ? 'passes' : 'fails'}, deflection '
          '${design.deflectionOk ? 'passes' : 'fails'} on the span/depth rule that set the thickness.'
          '${design.reviews.isEmpty ? '' : ' Stated, not assumed: ${design.reviews.join('; ')}.'}',
          style: f.t(7.4),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Checks marked CODE-VERIFIED were made against the clause named beside them. '
          'ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. '
          'REVIEW means a value could not be established and nothing was assumed to fill it.',
          style: f.t(6.6, color: _muted),
        ),
      ]),
    );
  }

  pw.Widget _foot(ReportFonts f) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(height: 0.5, color: _rule),
          pw.SizedBox(height: 4),
          pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Text(Ownership.copyrightAr, style: f.ar(7.2)),
          ),
          pw.Text(Ownership.developedByEn, style: f.t(6.8, color: _muted)),
          pw.Text(Ownership.productLine, style: f.t(6.8, color: _muted)),
        ],
      );
}
