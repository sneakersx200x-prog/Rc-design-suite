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
    this.beamCoverMm,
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

  /// The cover the beam design used, from the inputs of the beam lines the set
  /// drew. Null when the set draws no beam line: the cover column then prints
  /// an em dash rather than a number nothing in the set gave.
  final double? beamCoverMm;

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
        beamCoverMm == null ? '\u2014' : _f(beamCoverMm!, 0),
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
          // A 2 pt gap before the rule: the header's descenders - the p of TOP,
          // the g of a column - sat on the line itself at 0, and on a table
          // that prints on every sheet it reads as a smudged row.
          pw.SizedBox(height: 2),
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

  // MARK, SECTION, MAIN/BOTTOM, LINKS/STIRRUPS, COVER, As/TOP. The last column
  // carries the beam's top arrangement - "5 T12 cont + 2 T16 extra, 2 layers" -
  // and at 96 pt it wrapped to two lines, which made every beam row a different
  // height and put its second line against the row below. The two columns that
  // only hold a diameter and a spacing give it the room.
  static const _widths = <double>[52, 78, 92, 112, 40, 136];

  Future<List<int>> build() async {
    final f = await ReportFonts.load();
    final doc = pw.Document(
      title: 'Sections and bars — $projectName',
      author: SetPdfReport.author,
      subject: '$kAppName design report',
      creator: SetPdfReport.creator,
    );
    doc.addPage(pageOne(f, doc, sheetNumber: 1, sheetCount: 2));
    doc.addPage(pageTwo(f, doc, sheetNumber: 2, sheetCount: 2));
    return doc.save();
  }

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
      ReportShell.heading(f, lang, 'BEAMS, ONE ROW PER LINE'),
      pw.SizedBox(height: 2),
      if (beamRows.isEmpty)
        pw.Text(
          'No beam row reached this table. The bar schedule designs each line '
          'from the loads and grades it can read, and a line it cannot design is '
          'left out rather than printed with a section nobody gave. The beam '
          'sheets in this set are drawn from the line designs themselves, so a '
          'sheet can stand where this table has no row.',
          style: f.t(7.4),
        )
      else
        _table(f, _beamHead, beamRows),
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
      if (footingRows.isEmpty)
        pw.Text(
          'No footing is designed in this set, so there is no row to print.',
          style: f.t(7.4),
        )
      else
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
