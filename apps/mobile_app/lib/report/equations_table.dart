import 'package:pdf/widgets.dart' as pw;

import 'report_fonts.dart';
import 'report_shell.dart';

/// One line of the equations table: the symbol, the law, the numbers put into
/// it, the answer, its unit, and where the law came from.
class EquationRow {
  const EquationRow({
    required this.symbol,
    required this.law,
    required this.substitution,
    required this.result,
    required this.unit,
    required this.source,
    this.isCode = true,
  });

  final String symbol;
  final String law;
  final String substitution;
  final String result;
  final String unit;

  /// The clause and page, or the office rule's name.
  final String source;

  /// False when the law is an office rule rather than a printed clause: those
  /// rows are repeated in the NOT VERIFIED block, so the paper never presents a
  /// house rule as code.
  final bool isCode;
}

/// The equations table of a drawing sheet, and the NOT VERIFIED block under it.
///
/// The user's request, in his words: «عايز نفس رسمه ال pdf بالقوانين اللي عليها»
/// - the drawing on paper with the laws behind it. Six columns, because a law
/// with no substitution cannot be checked and a result with no unit cannot be
/// used.
class EquationsTable {
  static const headers = [
    'الرمز',
    'المعادلة',
    'التعويض',
    'الناتج',
    'الوحدة',
    'المصدر',
  ];

  static pw.Widget build(ReportFonts f, String lang, List<EquationRow> rows) {
    if (rows.isEmpty) return pw.SizedBox();
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        ReportShell.section(f, lang, 'THE LAWS BEHIND THIS DRAWING', [
          pw.Table(
            border: const pw.TableBorder(
              // A rule between rows and a heavier one under the header: a grid
              // of boxes reads as a form to fill in, a rule reads as a table.
              horizontalInside: pw.BorderSide(
                color: ReportShell.rule,
                width: 0.4,
              ),
              bottom: pw.BorderSide(color: ReportShell.ink, width: 0.9),
            ),
            columnWidths: const {
              0: pw.FlexColumnWidth(1.1),
              1: pw.FlexColumnWidth(3.0),
              2: pw.FlexColumnWidth(2.6),
              3: pw.FlexColumnWidth(1.1),
              4: pw.FlexColumnWidth(0.8),
              5: pw.FlexColumnWidth(1.6),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: ReportShell.band),
                children: [
                  for (final h in headers)
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        vertical: 3,
                        horizontal: 3,
                      ),
                      child: pw.Text(
                        h,
                        style: f.t(7.2, weight: pw.FontWeight.bold),
                        textDirection: pw.TextDirection.rtl,
                      ),
                    ),
                ],
              ),
              for (final r in rows)
                pw.TableRow(
                  children: [
                    _cell(f, r.symbol),
                    _cell(f, r.law),
                    _cell(f, r.substitution),
                    _cell(f, r.result),
                    _cell(f, r.unit),
                    _cell(f, r.source),
                  ],
                ),
            ],
          ),
        ]),
        pw.SizedBox(height: 6),
        _notVerified(f, lang, rows.where((r) => !r.isCode).toList()),
      ],
    );
  }

  static pw.Widget _cell(ReportFonts f, String text) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2.4, horizontal: 3),
    child: pw.Text(text, style: f.t(7.0)),
  );

  /// Every row whose law is not a printed clause, said out loud on the paper.
  static pw.Widget _notVerified(
    ReportFonts f,
    String lang,
    List<EquationRow> rows,
  ) {
    if (rows.isEmpty) {
      return pw.Text(
        ReportShell.say(
          lang,
          'Every law on this sheet is a printed clause of ECP 203/2025, cited to '
              'its page. Nothing here is an office rule.',
        ),
        style: f.t(6.8, color: ReportShell.muted),
      );
    }
    return pw.Container(
      padding: const pw.EdgeInsets.all(5),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: ReportShell.rule, width: 0.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            ReportShell.say(lang, 'NOT VERIFIED - NOT A CODE CLAUSE'),
            style: f.t(7.2, weight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 2),
          for (final r in rows)
            pw.Text(
              ReportShell.sayf(
                lang,
                '{0}: {1}. The number is computed on a rule of this office, not '
                    'on a printed clause, and it is not to be cited as one.',
                [r.symbol, r.source],
              ),
              style: f.t(6.6, color: ReportShell.muted),
            ),
        ],
      ),
    );
  }
}
