import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../ownership.dart';
import 'arabic_shape.dart';
import 'report_fonts.dart';

/// The parts every report sheet shares: the page box, the title block, the
/// table rows and the footer.
///
/// The footer lives here because it is the one thing on a sheet that must never
/// be lost: it is his name and his code. It is positioned in the page box, not
/// carried by the flow, and [page] keeps its height clear at the end of the
/// flow so nothing can run under it.
class ReportShell {
  /// The tag legend, written once. It lived in two sheets as the same sentence
  /// and in two more as near-copies; a legend that drifts between sheets is a
  /// sheet that explains its tags differently from the sheet beside it.
  static const String tagLegend =
      'Checks marked CODE-VERIFIED were made against the clause named beside them. '
      'ARITHMETIC ONLY means the arithmetic was checked and the clause behind it was not. '
      'REVIEW means a value could not be established and nothing was assumed to fill it.';

  static const ink = PdfColor.fromInt(0xFF11161C);
  static const muted = PdfColor.fromInt(0xFF5C6672);
  static const rule = PdfColor.fromInt(0xFFB9C0C7);
  static const band = PdfColor.fromInt(0xFFF2F4F6);

  /// The page's bottom margin, in points from the page edge.
  static const bottomMargin = 26.0;

  /// Height the pinned footer occupies, kept clear at the end of the flow.
  static const footerReserve = 46.0;

  /// Where the pinned footer's bottom edge sits, in points from the page bottom.
  static const footerBottomY = bottomMargin;

  static const pageWidth = 595.276;
  static const pageHeight = 841.89;
  static const topMargin = 32.0;
  static const sideMargin = 38.0;

  /// The sheet: flow at the top, the drawing taking what is left, the footer
  /// pinned to the bottom margin whatever the flow does.
  static pw.Page page({
    required ReportFonts f,
    required String member,
    required String subtitle,
    required String projectName,
    required String revision,
    required DateTime date,
    required bool isDemo,
    required List<(String, String)> meta,
    required List<pw.Widget> flow,
    required pw.Widget Function(double height) drawing,
    required String note,
    required String documentTitle,

    /// A sheet that is all table, like the bar schedule, has nothing to draw.
    /// It says so here rather than printing an empty DRAWING heading with a
    /// blank box under it, which reads as a drawing that failed to appear.
    bool showDrawing = true,
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(
        sideMargin,
        topMargin,
        sideMargin,
        bottomMargin,
      ),
      build: (ctx) => pw.Stack(
        children: [
          pw.Positioned.fill(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                titleBlock(
                  f,
                  member: member,
                  subtitle: subtitle,
                  projectName: projectName,
                  revision: revision,
                  date: date,
                  isDemo: isDemo,
                  sheetNumber: sheetNumber,
                  sheetCount: sheetCount,
                ),
                pw.SizedBox(height: 8),
                metaStrip(f, meta),
                pw.SizedBox(height: 10),
                ...flow,
                pw.SizedBox(height: 8),
                if (showDrawing) ...[
                  heading(f, 'DRAWING'),
                  pw.SizedBox(height: 2),
                  pw.Expanded(
                    child: pw.LayoutBuilder(
                      builder: (ctx, box) {
                        final left = (box?.maxHeight ?? 0) - 22;
                        // If the tables ever grow until nothing is left for the
                        // drawing, the sheet fails loudly instead of pushing words
                        // off the page the way the footer once was pushed.
                        if (left < 90) {
                          throw StateError(
                            'page content does not fit: '
                            '${left.toStringAsFixed(0)} pt left for the drawing',
                          );
                        }
                        return drawing(left);
                      },
                    ),
                  ),
                ] else
                  pw.Spacer(),
                pw.Text(note, style: f.t(6.8, color: muted)),
                pw.SizedBox(height: footerReserve),
              ],
            ),
          ),
          pw.Positioned(left: 0, right: 0, bottom: 0, child: footer(f)),
        ],
      ),
    );
  }

  static pw.Widget titleBlock(
    ReportFonts f, {
    required String member,
    required String subtitle,
    required String projectName,
    required String revision,
    required DateTime date,
    required bool isDemo,
    int sheetNumber = 1,
    int sheetCount = 1,
  }) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('ASTRUCT', style: f.t(17, weight: pw.FontWeight.bold)),
              pw.Text(
                'Integrated RC Design & Quantity Takeoff',
                style: f.t(7.4, color: muted),
              ),
            ],
          ),
          pw.Spacer(),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(member, style: f.t(11.5, weight: pw.FontWeight.bold)),
              pw.Text(subtitle, style: f.t(7.6, color: muted)),
            ],
          ),
        ],
      ),
      pw.SizedBox(height: 5),
      pw.Text('Project', style: f.t(6.6, color: muted)),
      pw.SizedBox(height: 1),
      // A project name in Arabic is shaped and set in the Arabic face: the
      // writer does not join letters, so an unshaped name prints as loose
      // letters in the wrong order.
      pw.Text(
        shapeArabic(projectName),
        style: projectName.runes.any((c) => c >= 0x0600 && c <= 0x06FF)
            ? f.ar(10)
            : f.t(10, weight: pw.FontWeight.bold),
      ),
      if (isDemo)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 1),
          child: pw.Text(
            'demo model, not a project of his',
            style: f.t(7.2, color: muted),
          ),
        ),
      pw.SizedBox(height: 5),
      pw.Container(height: 0.8, color: ink),
      pw.SizedBox(height: 3),
      pw.Row(
        children: [
          pw.Text(
            'Date  ${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
            style: f.t(7.8),
          ),
          pw.SizedBox(width: 16),
          pw.Text('Revision  $revision', style: f.t(7.8)),
          pw.Spacer(),
          pw.Text(
            'Sheet $sheetNumber of $sheetCount',
            style: f.t(7.8, color: muted),
          ),
        ],
      ),
    ],
  );

  static pw.Widget metaStrip(ReportFonts f, List<(String, String)> entries) =>
      pw.Container(
        width: double.infinity,
        color: band,
        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 7),
        child: pw.Wrap(
          spacing: 16,
          children: [
            for (final e in entries)
              pw.Text('${e.$1}: ${e.$2}', style: f.t(7.6)),
          ],
        ),
      );

  static pw.Widget heading(ReportFonts f, String text) => pw.Row(
    children: [
      pw.Text(
        text,
        style: f.t(8, weight: pw.FontWeight.bold, color: muted),
      ),
      pw.SizedBox(width: 6),
      pw.Expanded(child: pw.Container(height: 0.6, color: rule)),
    ],
  );

  static pw.Widget section(
    ReportFonts f,
    String headingText,
    List<pw.Widget> rows,
  ) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [heading(f, headingText), pw.SizedBox(height: 2), ...rows],
  );

  static pw.Widget row(
    ReportFonts f,
    String label,
    String value,
    String unit,
    String source,
    String tag, {

    /// A second figure on the same line, printed in its own column to the right
    /// of [value]. The bill of quantities prints the net quantity and the same
    /// quantity with the waste allowance, the way the sheet prints its two
    /// columns, and a line that carries an allowance but shows one figure reads
    /// as the buying number when it is not.
    String? value2,
  }) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.6),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: value2 == null ? 176 : 150,
          child: pw.Text(label, style: f.t(8)),
        ),
        pw.SizedBox(
          width: 62,
          child: pw.Text(
            value,
            textAlign: pw.TextAlign.right,
            style: f.t(8, weight: pw.FontWeight.bold),
          ),
        ),
        if (value2 != null)
          pw.SizedBox(
            width: 62,
            child: pw.Text(
              value2,
              textAlign: pw.TextAlign.right,
              style: f.t(8, weight: pw.FontWeight.bold),
            ),
          ),
        pw.SizedBox(width: 5),
        pw.SizedBox(
          width: 32,
          child: pw.Text(unit, style: f.t(7.2, color: muted)),
        ),
        pw.Expanded(
          child: pw.Text(source, style: f.t(7.2, color: muted)),
        ),
        if (tag.isNotEmpty)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(
              horizontal: 3,
              vertical: 0.6,
            ),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: rule, width: 0.5),
              borderRadius: pw.BorderRadius.circular(1.5),
            ),
            child: pw.Text(
              tag,
              style: f.t(6.2, weight: pw.FontWeight.bold, color: muted),
            ),
          ),
      ],
    ),
  );

  /// His name and code. Pinned, so it prints on every sheet of every kind.
  static pw.Widget footer(ReportFonts f) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Container(height: 0.5, color: rule),
      pw.SizedBox(height: 4),
      pw.Directionality(
        textDirection: pw.TextDirection.rtl,
        child: pw.Text(Ownership.copyrightAr, style: f.ar(7.2)),
      ),
      pw.Text(Ownership.developedByEn, style: f.t(6.8, color: muted)),
      pw.Text(Ownership.productLine, style: f.t(6.8, color: muted)),
    ],
  );
}
