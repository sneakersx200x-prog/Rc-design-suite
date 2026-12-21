import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../beam_design.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

/// One beam as a sheet: the loads it carries, the section that came out, the
/// steel, the shear route and the fire line, with a section drawn to scale.
///
/// Every note is either arithmetic a man can repeat from numbers printed on
/// this page, or it is named as a source.
class BeamPdfReport {
  BeamPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.inputs,
    required this.design,
    this.member = 'Beam',
    this.isDemo = true,
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final BeamDesignInputs inputs;
  final BeamDesign design;
  final String member;
  final bool isDemo;

  Future<List<int>> build() async {
    final f = ReportFonts.load();
    final d = design;
    final doc = pw.Document(
      title: '$member — $projectName',
      author: 'Abdelrahman Mamdouh Khalaf',
      subject: 'ASTRUCT design report',
      creator: 'ASTRUCT',
    );

    doc.addPage(ReportShell.page(
      f: f,
      member: member,
      subtitle: 'ECP 203-2025 · reinforced concrete beam · one line',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: member,
      meta: [
        ('Section', '${d.widthMm.toStringAsFixed(0)} × ${d.depthMm.toStringAsFixed(0)} mm'),
        ('f_cu', '${inputs.fcu.toStringAsFixed(0)} N/mm²'),
        ('f_y', '${inputs.fy.toStringAsFixed(0)} N/mm²'),
        ('Cover', '${inputs.coverMm.toStringAsFixed(0)} mm'),
        ('Bars', 'T${inputs.bottomBarMm.toStringAsFixed(0)} / T${inputs.topBarMm.toStringAsFixed(0)}'),
        ('Stirrups', '${d.stirrupLegs.toStringAsFixed(0)} legs T${d.stirrupBarMm.toStringAsFixed(0)}'),
      ],
      flow: [
        ReportShell.section(f, 'LOADS AND SECTION', [
          ReportShell.row(f, 'Design moment  M+', d.muKNm.toStringAsFixed(2), 'kN·m',
              'the beam line\'s own solve', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Hogging moment  M-', d.hoggingKNm.toStringAsFixed(2), 'kN·m',
              'the beam line\'s own solve', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Design shear  V', d.shearKN.toStringAsFixed(2), 'kN',
              'taken at the face of the {0} m column'
                  .replaceAll('{0}', d.columnWidthM.toStringAsFixed(2)),
              'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Depth', d.depthMm.toStringAsFixed(0), 'mm',
              'the shallowest section that works, in 50 mm steps', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Effective depth  d', d.dBottomMm.toStringAsFixed(0), 'mm',
              '${d.depthMm.toStringAsFixed(0)} − ${inputs.coverMm.toStringAsFixed(0)} cover − '
                  '${inputs.stirrupMm.toStringAsFixed(0)} stirrup − half a ${inputs.bottomBarMm.toStringAsFixed(0)} bar',
              ''),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'STEEL', [
          ReportShell.row(f, 'Sagging  As', d.asPosMm2.toStringAsFixed(0), 'mm²',
              'the flexure route on M+', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Hogging  As', d.asNegMm2.toStringAsFixed(0), 'mm²',
              'the flexure route on M-', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Minimum  As,min', d.asMinMm2.toStringAsFixed(0), 'mm²',
              'his own minimum rule', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Moment capacity  Mu,lim', d.muLimKNm.toStringAsFixed(2), 'kN·m',
              'his own Mu,lim expression', 'ARITHMETIC ONLY'),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'SHEAR AND STIRRUPS', [
          ReportShell.row(f, 'Shear stress  q', d.qMPa.toStringAsFixed(3), 'N/mm²',
              'V × 1000 over b × d = ${d.shearKN.toStringAsFixed(1)} × 1000 over '
                  '${d.widthMm.toStringAsFixed(0)} × ${d.dBottomMm.toStringAsFixed(0)}',
              ''),
          ReportShell.row(f, 'Concrete shear  q_cu', d.qcuMPa.toStringAsFixed(3), 'N/mm²',
              '0.16 × √(f_cu / 1.5) = 0.16 × √(${inputs.fcu.toStringAsFixed(0)} / 1.5), '
                  '0.12 when q exceeds it',
              ''),
          ReportShell.row(f, 'Stirrup spacing', d.stirrupSpacingMm.toStringAsFixed(0), 'mm',
              'from the shear the concrete does not carry', 'ARITHMETIC ONLY'),
          ReportShell.row(f, 'Maximum spacing', d.stirrupMaxSpacingMm.toStringAsFixed(0), 'mm',
              'his own cap on the spacing', 'ARITHMETIC ONLY'),
        ]),
        pw.SizedBox(height: 8),
        ReportShell.section(f, 'FIRE, AND WHAT GOVERNED THE SECTION', [
          _quote(f, 'HIS SHEET · the sheet\'s own fire line, quoted', d.fireLine),
          _quote(f, 'ARITHMETIC ONLY · what governed the section', d.governing),
        ]),
        pw.SizedBox(height: 6),
        _verdict(f),
      ],
      drawing: (height) => pw.CustomPaint(
        size: PdfPoint(ReportShell.pageWidth - 2 * ReportShell.sideMargin, height),
        painter: (canvas, size) => _section(canvas, size, doc),
      ),
      note: 'The section to scale, the stirrup inside the cover and a bar at each corner of it. '
          'The steel areas are the ones in the table; this drawing is not a bar schedule.',
    ));
    return doc.save();
  }

  /// His line carries an Arabic table name inside an English sentence. The PDF
  /// has no bidi, so the Latin part is set left to right and the Arabic part is
  /// set on its own line, right to left, in the Arabic face. Nothing is dropped
  /// and nothing is reordered by guesswork.
  static List<pw.Widget> _runs(ReportFonts f, String text) {
    final clean = text
        .replaceAll('\u2068', '')
        .replaceAll('\u2069', '')
        .replaceAll('\u200f', '')
        .replaceAll('\u200e', '');
    final m = RegExp(r'[\u0600-\u06FF][\u0600-\u06FF\u0660-\u06690-9\-.,()\s]*').firstMatch(clean);
    if (m == null) return [pw.Text(clean, style: f.t(8))];
    final prefix = clean.substring(0, m.start).trimRight();
    final arabic = m.group(0)!.trim();
    final suffix = clean.substring(m.end).trim();
    return [
      if (prefix.isNotEmpty) pw.Text(prefix, style: f.t(8)),
      pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Text(arabic, style: f.ar(8)),
      ),
      if (suffix.isNotEmpty) pw.Text(suffix, style: f.t(8)),
    ];
  }

  /// A sentence, not a value: full width, with the tag above it.
  pw.Widget _quote(ReportFonts f, String tag, String text) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(tag, style: f.t(6.2, weight: pw.FontWeight.bold, color: ReportShell.muted)),
            pw.SizedBox(height: 1),
            ..._runs(f, text),
          ],
        ),
      );

  pw.Widget _verdict(ReportFonts f) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: ReportShell.ink, width: 0.8)),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('VERDICT', style: f.t(7, weight: pw.FontWeight.bold, color: ReportShell.muted)),
            pw.SizedBox(width: 8),
            pw.Text('ARITHMETIC ONLY', style: f.t(10.5)),
          ]),
          pw.SizedBox(height: 3),
          pw.Text(
              'The section, the steel and the stirrups are the beam engine\'s own route, and their '
              'arithmetic was checked. Nothing on this sheet is claimed as verified against a code '
              'clause. The fire line is his sheet\'s own words, printed as they are.',
              style: f.t(7.6)),
          pw.SizedBox(height: 3),
          pw.Text(
              'ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. '
              'HIS SHEET means the line is the workbook\'s own, reproduced. REVIEW would mean a value '
              'could not be established and nothing was assumed to fill it.',
              style: f.t(6.6, color: ReportShell.muted)),
        ],
      ),
    );
  }

  void _section(PdfGraphics canvas, PdfPoint size, pw.Document doc) {
    final d = design;
    final b = d.widthMm, h = d.depthMm;
    const pad = 40.0;
    final scale = ((size.y - 2 * pad) / h).clamp(0.0, (size.x - 2 * pad) / b);
    final w = b * scale, ht = h * scale;
    final ox = (size.x - w) / 2, oy = (size.y - ht) / 2;
    final ink = ReportShell.ink;
    final muted = ReportShell.muted;

    canvas
      ..setColor(ink)
      ..setLineWidth(1.1)
      ..drawRect(ox, oy, w, ht)
      ..strokePath();

    final cover = inputs.coverMm * scale;
    final sInset = cover + inputs.stirrupMm * scale / 2;
    canvas
      ..setColor(muted)
      ..setLineWidth(0.7)
      ..drawRect(ox + sInset, oy + sInset, w - 2 * sInset, ht - 2 * sInset)
      ..strokePath();

    // Two bars in the bottom, two in the top: the layout the sheet states.
    final r = (inputs.bottomBarMm * scale / 2).clamp(1.4, 3.2);
    final inset = cover + inputs.stirrupMm * scale + inputs.bottomBarMm * scale / 2;
    canvas.setColor(ink);
    for (final x in [ox + inset, ox + w - inset]) {
      canvas.drawEllipse(x, oy + inset, r, r);
      canvas.drawEllipse(x, oy + ht - inset, r, r);
    }
    canvas.fillPath();

    final font = PdfTtfFont(
        doc.document, ByteData.sublistView(File('assets/fonts/Manrope.ttf').readAsBytesSync()));
    canvas
      ..setColor(ink)
      ..setLineWidth(0.5)
      ..moveTo(ox, oy + ht + 16)
      ..lineTo(ox + w, oy + ht + 16)
      ..moveTo(ox, oy + ht + 13)
      ..lineTo(ox, oy + ht + 19)
      ..moveTo(ox + w, oy + ht + 13)
      ..lineTo(ox + w, oy + ht + 19)
      ..moveTo(ox - 16, oy)
      ..lineTo(ox - 16, oy + ht)
      ..moveTo(ox - 19, oy)
      ..lineTo(ox - 13, oy)
      ..moveTo(ox - 19, oy + ht)
      ..lineTo(ox - 13, oy + ht)
      ..strokePath()
      ..drawString(font, 7, '${b.toStringAsFixed(0)} mm', ox + w / 2 - 13, oy + ht + 24)
      ..drawString(font, 7, '${h.toStringAsFixed(0)} mm', ox - 34, oy + ht / 2 - 2)
      ..drawString(font, 8, 'As ${d.asPosMm2.toStringAsFixed(0)} / ${d.asNegMm2.toStringAsFixed(0)} mm²',
          ox + w + 10, oy + ht / 2)
      ..drawString(font, 7,
          'T${inputs.stirrupMm.toStringAsFixed(0)} stirrups at ${d.stirrupSpacingMm.toStringAsFixed(0)} mm',
          ox + w + 10, oy + ht / 2 - 11);
  }
}
