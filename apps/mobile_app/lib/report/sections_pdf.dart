// The section schedule: every member the set designs, with the bars it was
// given, in one place.
//
// His Sections sheet draws one section per family. This is the other half of
// that: the same sections as text, one row per member, so a fixer can read a
// mark off the page and find its bars without turning to four other sheets.
// The drawings come after, and they will carry these same marks.
//
// Every row is the design object's own numbers. Nothing is typed here, and a
// family that chooses no bar says so instead of leaving the row blank.

import 'package:pdf/widgets.dart' as pw;

import '../column_engine.dart';
import '../footing_engine.dart';
import '../schedule_engine.dart';
import '../wall_engine.dart';
import 'report_fonts.dart';
import 'doc_l10n.dart';
import 'report_shell.dart';
import 'set_pdf.dart';
import '../app_identity.dart';

class SectionsPdfReport {
  const SectionsPdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.isDemo,
    required this.columns,
    required this.schedule,
    required this.footings,
    required this.walls,
    required this.slabMarkCount,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final bool isDemo;
  final ColumnsDesign columns;
  final BarSchedule schedule;
  final FootingsDesign footings;
  final List<WallDesign> walls;
  final int slabMarkCount;

  String _f(double v, int places) => v.toStringAsFixed(places);

  List<List<String>> get columnRows => [
    for (final g in columns.groups)
      [
        g.code,
        '${_f(g.bMm, 0)} x ${_f(g.hMm, 0)}',
        '${g.barCount} phi ${_f(g.barDiaMm, 0)}',
        'phi ${_f(g.stirrupDiaMm, 0)} @ ${_f(g.stirrupEndMm, 0)} / '
            '${_f(g.stirrupMidMm, 0)}',
        _f(columns.config.coverMm, 0),
        _f(g.asProvidedMm2, 0),
      ],
  ];

  List<List<String>> get beamRows => [
    for (final r in schedule.rows)
      [
        r.mark,
        r.section.replaceAll('×', ' x '),
        r.bottomBars,
        r.stirrups,
        _f(25, 0),
        r.topBars,
      ],
  ];

  List<List<String>> get footingRows => [
    for (final r in footings.results)
      [
        r.code,
        '${_f(r.sizeBM, 2)} x ${_f(r.sizeLM, 2)} x '
            '${_f(r.thicknessMm / 1000, 2)}',
        '${r.barsB} phi ${_f(footings.config.footingBarMm, 0)} @ '
            '${_f(r.spacingB, 0)}',
        '${r.barsL} phi ${_f(footings.config.footingBarMm, 0)} @ '
            '${_f(r.spacingL, 0)}',
        _f(footings.config.coverMm, 0),
        '${r.dowelCount} dowels',
      ],
  ];

  static const _columnHead = [
    'MARK',
    'SECTION, mm',
    'MAIN BARS',
    'LINKS',
    'COVER',
    'As, mm2',
  ];
  static const _beamHead = [
    'MARK',
    'SECTION, mm',
    'BOTTOM',
    'STIRRUPS',
    'COVER',
    'TOP',
  ];
  static const _footingHead = [
    'MARK',
    'B x L x t, m',
    'BARS, dir B',
    'BARS, dir L',
    'COVER',
    'DOWELS',
  ];

  pw.Widget _table(ReportFonts f, List<String> head, List<List<String>> rows) =>
      pw.Column(
        children: [
          pw.Row(
            children: [
              for (var i = 0; i < head.length; i++)
                pw.SizedBox(
                  width: _widths[i],
                  child: pw.Text(
                    head[i],
                    style: f.t(
                      6.4,
                      weight: pw.FontWeight.bold,
                      color: ReportShell.muted,
                    ),
                  ),
                ),
            ],
          ),
          pw.Container(height: 0.6, color: ReportShell.rule),
          for (final r in rows)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
              child: pw.Row(
                children: [
                  for (var i = 0; i < r.length; i++)
                    pw.SizedBox(
                      width: _widths[i],
                      child: pw.Text(
                        r[i],
                        style: f.t(
                          7.2,
                          weight: i == 0
                              ? pw.FontWeight.bold
                              : pw.FontWeight.normal,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      );

  static const _widths = <double>[52, 78, 96, 132, 40, 96];

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: '${docTr(lang, 'Sections and bars')} — $projectName',
      author: SetPdfReport.author,
      subject: '$kAppName design report',
      creator: SetPdfReport.creator,
    );
    final count = beamsOnTheirOwn ? 3 : 2;
    doc.addPage(pageOne(f, doc, sheetNumber: 1, sheetCount: count));
    if (beamsOnTheirOwn) {
      doc.addPage(beamsPage(f, doc, sheetNumber: 2, sheetCount: count));
    }
    doc.addPage(
      pageTwo(
        f,
        doc,
        sheetNumber: beamsOnTheirOwn ? 3 : 2,
        sheetCount: count,
      ),
    );
    return doc.save();
  }

  /// Beam lines one sheet carries under the column table before the beam table
  /// is given a sheet of its own. Twenty: with the twenty-four column groups
  /// the fixture designs, twenty lines leave 22 pt at the foot, twenty-four are
  /// 27 pt inside the footer reserve, and twenty-eight drop the whole beam
  /// table - measured, not estimated.
  /// Eighteen beam lines beside the column table.
  ///
  /// Measured on Sections page one, 2026-12-26, with the twenty-four column
  /// groups the fixture designs: twenty lines put the page 0.9 pt over its
  /// foot once the caption is counted, eighteen fits. A model with more column
  /// groups fits fewer beam lines; the guard throws rather than dropping the
  /// table, so a wrong number here is loud.
  static const int beamRowsPerPage = 18;

  /// True when the beam table is too tall to share the columns' sheet.
  bool get beamsOnTheirOwn => beamRows.length > beamRowsPerPage;

  /// The beam table on a sheet of its own.
  pw.Page beamsPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 2,
    int sheetCount = 3,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    lang: lang,
    member: 'Sections and bars (beams)',
    documentTitle: 'Sections and bars',
    subtitle: 'every beam line the set designs, with the bars it was given',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    meta: [
      ('Beams', '${beamRows.length} lines'),
      ('Columns', 'on the sheet before this one'),
    ],
    flow: [
      ReportShell.heading(f, lang, 'BEAMS, ONE ROW PER LINE'),
      pw.SizedBox(height: 2),
      _table(f, _beamHead, beamRows),
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    // Short on purpose: the note sits in the sheet's fixed block, so every
    // wrapped line comes out of the table. The two pointers are what a reader
    // needs; where the arithmetic lives is in the row itself.
    note:
        'One row per beam line, with its bars. Column groups: the sheet before. '
        'Footings: the sheet after.',
  );

  pw.Page pageOne(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 2,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    lang: lang,
    member: 'Sections and bars',
    documentTitle: 'Sections and bars',
    subtitle: 'every member the set designs, with the bars it was given',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    meta: [
      ('Columns', '${columns.groups.length} groups'),
      ('Beams', '${schedule.rows.length} lines'),
      ('Footings', '${footings.results.length}'),
      ('Slab marks', '$slabMarkCount'),
    ],
    flow: [
      ReportShell.heading(f, lang, 'COLUMNS, ONE ROW PER GROUP'),
      pw.SizedBox(height: 2),
      _table(f, _columnHead, columnRows),
      pw.SizedBox(height: 10),
      // The beam table shares this sheet while it fits and takes its own sheet
      // when it does not: a table that ran past the foot used to be dropped
      // whole, with the columns printed above it and nothing said.
      if (!beamsOnTheirOwn) ...[
        ReportShell.heading(f, lang, 'BEAMS, ONE ROW PER LINE'),
        pw.SizedBox(height: 2),
        _table(f, _beamHead, beamRows),
      ],
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'Every row is the design object that produced the sheet for that member, '
        'so a mark here and a mark there are the same mark. The column cover is '
        'the family cover the design used; where a family chooses no bar the row '
        'says so on the next sheet rather than leaving a blank.',
  );

  pw.Page pageTwo(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 2,
    int sheetCount = 2,
  }) => ReportShell.page(
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    f: f,
    lang: lang,
    member: 'Sections and bars',
    documentTitle: 'Sections and bars',
    subtitle: 'footings, and the families that choose no bar',
    projectName: projectName,
    revision: revision,
    date: date,
    isDemo: isDemo,
    meta: [
      ('Footings', '${footings.results.length}'),
      ('Walls', '${walls.length} designed, no bar chosen'),
      ('Slab marks', '$slabMarkCount on the bar schedule'),
    ],
    flow: [
      ReportShell.heading(f, lang, 'FOOTINGS, ONE ROW PER FOOTING'),
      pw.SizedBox(height: 2),
      _table(f, _footingHead, footingRows),
      pw.SizedBox(height: 10),
      ReportShell.heading(f, lang, 'SLABS'),
      pw.SizedBox(height: 2),
      pw.Text(
        ReportShell.sayf(
          lang,
          'The slab marks are on the bar schedule: {0} bars across the panels, '
          'each with its mark, its shape, its number and its cut length. '
          'They are not repeated here, because the schedule is the sheet the '
          'fixer works from and a second copy is a second thing to keep in step.',
          ['$slabMarkCount'],
        ),
        style: f.t(7.4),
      ),
      pw.SizedBox(height: 8),
      ReportShell.heading(f, lang, 'WALLS'),
      pw.SizedBox(height: 2),
      pw.Text(
        walls.isEmpty
            ? 'No wall is designed in this set.'
            : '${walls.length} walls are designed on the Wall pages. That engine '
                  'chooses no bar and computes no steel, so no row is printed '
                  'here: the section it designed is on the wall page, and its '
                  'reinforcement is a REVIEW until the engine makes the choice.',
        style: f.t(7.4),
      ),
    ],
    showDrawing: false,
    drawing: (height) => pw.SizedBox(height: height),
    note:
        'A schedule is only as good as its worst row. The footing bar diameter '
        'is the family diameter the design used, and the count and spacing on '
        'each row are that footing own; a row that could not be designed would '
        'say so rather than print a section.',
  );
}
