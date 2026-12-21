import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../family_verdict.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

/// One sheet of a set: a name for the contents list and the page itself.
class ReportMember {
  const ReportMember({
    required this.title,
    required this.count,
    required this.page,
    this.verdicts = const [],
  });

  /// What the contents list calls this group of sheets.
  final String title;

  /// How many sheets it contributes.
  final int count;

  /// One status sentence per sheet, for the family verdict on the cover. A
  /// sheet that passes its checks but disclaims its model is OPEN, and the
  /// cover must say so rather than let a count of clean sheets imply it.
  final List<String> verdicts;

  /// The pages, numbered by the set so the footer says "Sheet 3 of 9".
  final List<pw.Page> Function(ReportFonts f, pw.Document doc, int firstSheet, int sheetCount) page;
}

/// A whole floor as one document: a cover, then every sheet, numbered.
///
/// The cover says what is inside and what is not, and carries his line at the
/// foot like every other sheet, because a set with a page that lacks it is a
/// set that lost it once.
class SetPdfReport {
  SetPdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.members,
    this.title = 'Design report',
  });

  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final List<ReportMember> members;
  final String title;

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '$title — $projectName',
      author: 'Abdelrahman Mamdouh Khalaf',
      subject: 'ASTRUCT design report',
      creator: 'ASTRUCT',
    );
    final total = 1 + members.fold<int>(0, (s, m) => s + m.count);
    doc.addPage(_cover(f, total));
    var next = 2;
    for (final m in members) {
      for (final page in m.page(f, doc, next, total)) {
        doc.addPage(page);
        next++;
      }
    }
    return doc.save();
  }

  pw.Page _cover(ReportFonts f, int total) => pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(
            ReportShell.sideMargin, ReportShell.topMargin, ReportShell.sideMargin, ReportShell.bottomMargin),
        build: (ctx) => pw.Stack(
          children: [
            pw.Positioned.fill(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  ReportShell.titleBlock(
                    f,
                    member: title,
                    subtitle: 'ECP 203-2025 · one floor, every member designed',
                    projectName: projectName,
                    revision: revision,
                    date: date,
                    isDemo: isDemo,
                    sheetNumber: 1,
                    sheetCount: total,
                  ),
                  pw.SizedBox(height: 18),
                  ReportShell.heading(f, 'WHAT IS IN THIS SET'),
                  pw.SizedBox(height: 6),
                  ...members.map((m) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2.4),
                        child: pw.Row(children: [
                          pw.SizedBox(
                              width: 300,
                              child: pw.Text(m.title, style: f.t(9))),
                          pw.Text('${m.count} ${m.count == 1 ? 'sheet' : 'sheets'}',
                              style: f.t(8, color: ReportShell.muted)),
                          if (m.verdicts.isNotEmpty) ...[
                            pw.SizedBox(width: 10),
                            pw.Text(
                                '${FamilyVerdict.of(m.verdicts).word}  ${FamilyVerdict.of(m.verdicts).counts}',
                                style: f.t(7.4, color: ReportShell.muted)),
                          ],
                        ]),
                      )),
                  pw.SizedBox(height: 10),
                  pw.Text('$total sheets including this cover.', style: f.t(8)),
                  pw.SizedBox(height: 18),
                  ReportShell.heading(f, 'HOW TO READ A SHEET'),
                  pw.SizedBox(height: 6),
                  pw.Text(
                      'Every quantity on every sheet carries a tag. HIS SHEET means the workbook\'s own '
                      'cell or line, reproduced. CODE-VERIFIED means the check was made against the clause '
                      'named beside it. ARITHMETIC ONLY means the arithmetic was checked and the clause '
                      'behind it was not. REVIEW means a value could not be established and nothing was '
                      'assumed to fill it.',
                      style: f.t(7.8)),
                  pw.SizedBox(height: 8),
                  pw.Text(
                      'Each sheet also checks itself: a cover, a bar diameter or a section that appears in '
                      'two places has to agree in both, and the arithmetic printed beside a number has to '
                      'reproduce that number.',
                      style: f.t(7.8)),
                  pw.SizedBox(height: 18),
                  ReportShell.heading(f, 'WHAT THIS SET IS NOT'),
                  pw.SizedBox(height: 6),
                  pw.Text(
                      'It is not a checked drawing set: there is no bar schedule, no foundation sheet and no '
                      'frame analysis in it. It is the design of each member as the app computes it, written '
                      'so a man can read it and check it by hand.',
                      style: f.t(7.8)),
                  pw.Spacer(),
                  pw.SizedBox(height: ReportShell.footerReserve),
                ],
              ),
            ),
            pw.Positioned(left: 0, right: 0, bottom: 0, child: ReportShell.footer(f)),
          ],
        ),
      );
}
