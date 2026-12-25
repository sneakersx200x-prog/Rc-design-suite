import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../family_verdict.dart';
import 'report_fonts.dart';
import 'report_shell.dart';
import '../app_identity.dart';

/// One sheet of a set: a name for the contents list and the page itself.
class ReportMember {
  const ReportMember({
    required this.title,
    required this.count,
    this.page,
    this.verdicts = const [],
    this.absentReason,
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
  final List<pw.Page> Function(
    ReportFonts f,
    pw.Document doc,
    int firstSheet,
    int sheetCount,
  )?
  page;

  /// Set when the building has no such member: the set carries no sheet for it,
  /// and the contents list says why. A set that silently has fewer pages cannot
  /// be told from a set that lost one, and a page of nothing is a page of
  /// nothing - so the absence is printed on the index and nowhere else.
  final String? absentReason;

  bool get absent => absentReason != null;
}

/// A whole floor as one document: a cover, then every sheet, numbered.
///
/// The cover says what is inside and what is not, and carries his line at the
/// foot like every other sheet, because a set with a page that lacks it is a
/// set that lost it once.
class SetPdfReport {
  SetPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.members,
    this.title = 'Design report',
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final List<ReportMember> members;
  final String title;

  /// The document information the file is stamped with. Named here once, so the
  /// export test can assert the identity the file carries rather than guess it.
  static const String author = 'Abdelrahman Mamdouh Khalaf';
  static const String creator = kAppName;

  /// What each member printed, once [build] has laid it out. Null before that.
  ///
  /// A member declares how many sheets it means to take, and a table cannot
  /// know until it is laid out: a flowing page splits a member over as many
  /// pages as its rows need, so the Bill of quantities takes two sheets on a
  /// project whose rows do not fit one. Counting the addPage calls counts the
  /// members, not the pages, which is how a cover said nine over a file of ten.
  List<int>? _printed;

  /// The number of sheets the set will have, cover included. The footers, the
  /// cover's counts and its closing line all read this one number.
  int get sheetCount {
    final printed = _printed;
    if (printed != null) return 1 + printed.fold<int>(0, (a, b) => a + b);
    return 1 + members.fold<int>(0, (s, m) => s + m.count);
  }

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '$title — $projectName',
      author: author,
      subject: '$kAppName design report',
      creator: creator,
    );
    // Laid out once into a throwaway document to find out how many pages each
    // member really takes. The same builder runs again for the real document,
    // so this is a measurement of the same code, not an estimate of it.
    final printed = <int>[];
    for (final m in members) {
      final build = m.page;
      if (m.absent || build == null) {
        printed.add(m.count);
        continue;
      }
      final probe = pw.Document();
      for (final page in build(f, probe, 1, 1)) {
        probe.addPage(page);
      }
      final bytes = await probe.save();
      printed.add(
        RegExp(r'/Type\s*/Page[^s]')
            .allMatches(String.fromCharCodes(bytes))
            .length,
      );
    }
    _printed = printed;
    final total = sheetCount;
    // Where each member starts, so the cover is an index and not a list of
    // names: a man looking for the wall sheet should not have to page through
    // thirty-nine sheets to find it.
    final firstPage = <int>[];
    var p = 2;
    for (var i = 0; i < members.length; i++) {
      firstPage.add(p);
      p += printed[i];
    }
    doc.addPage(_cover(f, total, firstPage));
    var next = 2;
    for (final m in members) {
      if (m.absent) continue;
      for (final page in (m.page ?? (_, __, ___, ____) => const [])(
        f,
        doc,
        next,
        total,
      )) {
        doc.addPage(page);
        next++;
      }
    }
    // The footers and the cover both print [total]. If what was emitted does not
    // match it, the set is wrong and it says so here rather than on a sheet a man
    // reads: forty-five pages under footers that say forty-four is exactly the
    // defect this guard exists for.
    // The guard counts what the document carries, not the addPage calls: a
    // member that paginates itself is one addPage per sheet it decides to take,
    // and a member built by a flowing page was one addPage and three pages.
    // Counting the calls was the other half of the same mistake as counting the
    // members.
    final produced = doc.document.pdfPageList.pages.length;
    if (produced != total) {
      throw StateError(
        'the set emitted $produced sheets but its footers and cover say $total',
      );
    }
    return doc.save();
  }

  pw.Page _cover(ReportFonts f, int total, List<int> firstPage) => pw.Page(
    pageFormat: PdfPageFormat.a4,
    margin: const pw.EdgeInsets.fromLTRB(
      ReportShell.sideMargin,
      ReportShell.topMargin,
      ReportShell.sideMargin,
      ReportShell.bottomMargin,
    ),
    build: (ctx) => pw.Stack(
      children: [
        pw.Positioned.fill(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              ReportShell.titleBlock(
                f,
                lang: lang,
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
              ReportShell.heading(f, lang, 'WHAT IS IN THIS SET'),
              pw.SizedBox(height: 6),
              for (var i = 0; i < members.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2.4),
                  child: pw.Row(
                    children: [
                      pw.SizedBox(
                        width: 240,
                        // The contents table is the first thing a man reads on
                        // an Arabic set, and it printed sixteen English member
                        // names. The name is a key like every other word on the
                        // page.
                        child: pw.Text(
                          ReportShell.say(lang, members[i].title),
                          style: f.t(9),
                        ),
                      ),
                      pw.SizedBox(
                        width: 46,
                        child: pw.Text(
                          // A group with no sheets has no pages, and a range
                          // printed for it read "p 4 to 3": a number that is
                          // right about where the next group starts and wrong
                          // about this one. It says nothing instead.
                          members[i].absent || members[i].count == 0
                              ? '—'
                              : members[i].count == 1
                              ? ReportShell.sayf(lang, 'p {0}', [
                                  '${firstPage[i]}',
                                ])
                              : ReportShell.sayf(lang, 'p {0} to {1}', [
                                  '${firstPage[i]}',
                                  '${firstPage[i] + members[i].count - 1}',
                                ]),
                          style: f.t(8, color: ReportShell.muted),
                        ),
                      ),
                      pw.SizedBox(
                        width: 58,
                        child: pw.Text(
                          members[i].absent
                              ? ReportShell.say(lang, 'not in set')
                              : ReportShell.sayf(
                                  lang,
                                  members[i].count == 1
                                      ? '{0} sheet'
                                      : '{0} sheets',
                                  ['${members[i].count}'],
                                ),
                          style: f.t(8, color: ReportShell.muted),
                        ),
                      ),
                      if (members[i].absent)
                        pw.Expanded(
                          child: pw.Text(
                            ReportShell.say(lang, members[i].absentReason!),
                            style: f.t(7.2, color: ReportShell.muted),
                          ),
                        )
                      else if (members[i].verdicts.isNotEmpty)
                        // The counts run long, and a count clipped at the
                        // margin is a count nobody can read: it wraps.
                        pw.Expanded(
                          child: pw.Text(
                            _familyLine(lang, members[i].verdicts),
                            style: f.t(7.2, color: ReportShell.muted),
                          ),
                        ),
                    ],
                  ),
                ),
              pw.SizedBox(height: 10),
              pw.Text(
                ReportShell.sayf(lang, '{0} sheets including this cover.', [
                  '$total',
                ]),
                style: f.t(8),
              ),
              pw.SizedBox(height: 18),
              ReportShell.heading(f, lang, 'HOW TO READ A SHEET'),
              pw.SizedBox(height: 6),
              pw.Text(
                ReportShell.say(
                  lang,
                  'Every quantity on every sheet carries a tag. HIS SHEET means the workbook\'s own '
                  'cell or line, reproduced. CODE-VERIFIED means the check was made against the clause '
                  'named beside it. ARITHMETIC ONLY means the arithmetic was checked and the clause '
                  'behind it was not. REVIEW means a value could not be established and nothing was '
                  'assumed to fill it.',
                ),
                style: f.t(7.8),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                ReportShell.say(
                  lang,
                  'Each sheet also checks itself: a cover, a bar diameter or a '
                  'section that appears in two places has to agree in both, '
                  'and the arithmetic printed beside a number has to '
                  'reproduce that number.',
                ),
                style: f.t(7.8),
              ),
              pw.SizedBox(height: 18),
              ReportShell.heading(f, lang, 'WHAT THIS SET IS NOT'),
              pw.SizedBox(height: 6),
              pw.Text(
                ReportShell.say(
                  lang,
                  'It is not a checked drawing set. What is in it is listed above and nothing else: the '
                  'members this set carries, the bar schedule built from their own designs, the punching '
                  'check when the project holds one, and the foundation sheet. The foundation sheet prints '
                  'the twelve footings of his workbook through the app engine, which reproduces his own '
                  'summary block; it is not a footing designed from this model yet, and it says so on the '
                  'page. The set carries no frame analysis, and the bar schedule carries no lap lengths. '
                  'The anchorage verdict on the bar schedule is pending the clause that says what a simple '
                  'support needs, so it is printed as pending and not as a verdict. Every number is the '
                  'app\'s own computation, written so a man can read it and check it by hand.',
                ),
                style: f.t(7.8),
              ),
              pw.Spacer(),
              pw.SizedBox(height: ReportShell.footerReserve),
            ],
          ),
        ),
        pw.Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ReportShell.footer(f, lang),
        ),
      ],
    ),
  );

  /// The cover's family line, in the sheet's language. The verdict word and the
  /// counts were the screen's own `tr` text, which is the interface's language:
  /// on an Arabic sheet the line came out English with the counts beside it.
  String _familyLine(String lang, List<String> verdicts) {
    final fv = FamilyVerdict.of(verdicts);
    final parts = [
      '${ReportShell.say(lang, 'FAIL')} ${fv.fail}',
      '${ReportShell.say(lang, 'REVIEW')} ${fv.review}',
      '${ReportShell.say(lang, 'OPEN')} ${fv.open}',
      '${ReportShell.say(lang, 'CLEAN')} ${fv.clean}',
      if (fv.empty > 0) '${ReportShell.say(lang, 'EMPTY')} ${fv.empty}',
    ];
    return '${ReportShell.say(lang, fv.word)}  ${parts.join(' · ')}';
  }
}
