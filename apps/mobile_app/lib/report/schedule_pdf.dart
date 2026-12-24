// The bar schedule as a sheet: one page, a row per member, and the total at the
// foot of the table. The note about anchorage and lap is printed on the page, not
// left to the app, because the page is what goes to site.

import 'package:pdf/widgets.dart' as pw;

import '../schedule_engine.dart';
import '../slab_schedule.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class SchedulePdfReport {
  const SchedulePdfReport({
    required this.lang,
    required this.projectName,
    required this.revision,
    required this.date,
    required this.schedule,
    required this.isDemo,
  });

  final String lang;
  final String projectName;
  final String revision;
  final DateTime date;
  final BarSchedule schedule;
  final bool isDemo;

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Bar schedule',
      subtitle: 'Schedules · bars, counts, weights',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Bar schedule',
      meta: [
        ('Lines', '${schedule.rows.length}'),
        ('Beams', '${schedule.steelKg.toStringAsFixed(0)} kg'),
        if (schedule.slabMarks.isNotEmpty)
          ('Slabs', '${schedule.slabSteelKg.toStringAsFixed(0)} kg'),
        ('Tonnes', schedule.steelTonnes.toStringAsFixed(3)),
      ],
      flow: [
        ReportShell.section(f, lang, 'BARS BY MEMBER', [
          _header(f),
          for (final r in schedule.rows) ...[_row(f, r), _ldLine(f, r)],
          pw.SizedBox(height: 3),
          pw.Container(height: 0.5, color: ReportShell.rule),
          pw.SizedBox(height: 3),
          _total(f),
        ]),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.all(6),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: ReportShell.rule, width: 0.6),
            borderRadius: pw.BorderRadius.circular(2),
          ),
          child: pw.Text(schedule.note, style: f.t(7.4)),
        ),
      ],
      // All table, nothing to draw.
      showDrawing: false,
      drawing: (height) => pw.SizedBox(height: height),
      note:
          'The schedule is built from the designs this set carries, so a bar '
          'here is the bar the member was designed with and not a second opinion. '
          'Nothing on this page carries a lap, and the lengths stop at the '
          'support. The line under each row prints the code\'s ld, what cl '
          '4-2-5-3-1 asks at a simple support, what the row\'s own geometry '
          'gives, and his ladder beside it as his own sheet\'s test. This sheet '
          'carries the beam lines; the slab marks are on the next sheet, each '
          'naming the slab sheet it comes from. The column and wall bars are on '
          'their own sheets.',
    );
  }

  pw.Widget _header(ReportFonts f) => pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 2),
    child: pw.Row(
      children: [
        _cell(f, 'Mark', 34, bold: true),
        _cell(f, 'Member', 130, bold: true),
        _cell(f, 'Section', 62, bold: true),
        _cell(f, 'Bottom', 54, bold: true),
        _cell(f, 'Top', 54, bold: true),
        _cell(f, 'Stirrups end / max', 90, bold: true),
        _cell(f, 'kg', 40, bold: true, right: true),
      ],
    ),
  );

  pw.Widget _row(ReportFonts f, ScheduleRow r) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.4),
    child: pw.Row(
      children: [
        _cell(f, r.mark, 34),
        _cell(f, r.member, 130),
        _cell(f, r.section, 62),
        _cell(f, r.bottomBars, 54),
        _cell(f, r.topBars, 54),
        _cell(f, r.stirrups, 90),
        _cell(f, r.steelKg.toStringAsFixed(0), 40, right: true),
      ],
    ),
  );

  /// The anchorage line under a row: the code's ld, what the clause asks at a
  /// simple support, what the row's own geometry gives, and his ladder beside
  /// it as his own sheet's test.
  pw.Widget _ldLine(ReportFonts f, ScheduleRow r) => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 34, bottom: 2),
    child: pw.Text(
      'ld (cl 4-2-5-1) ${r.ldCodeMm.toStringAsFixed(0)} mm'
      ' · needs ld + 0.30d = ${r.ldRequiredMm.toStringAsFixed(0)} mm'
      ' · has 1.00(Mu/Qu) + la = ${r.ldLeftMm.toStringAsFixed(0)} mm'
      ' · ${r.ldRequiredMm <= r.ldLeftMm ? 'met' : 'below'}'
      ' · his ladder ${r.ldBottomMm.toStringAsFixed(0)} / ${r.ldTopMm.toStringAsFixed(0)} mm',
      style: f.t(6.4),
    ),
  );

  /// The slab marks on their own sheet: twenty-four marks and seven beam lines
  /// do not fit on one page without losing the note that says what the sheet
  /// leaves out.
  pw.Page slabPage(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) {
    return ReportShell.page(
      sheetNumber: sheetNumber,
      sheetCount: sheetCount,
      f: f,
      lang: lang,
      member: 'Slab marks',
      subtitle:
          'ECP 203-2025 · bar-bending schedule · the marks of every slab sheet',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Slab marks',
      meta: [
        ('Marks', '${schedule.slabMarks.length}'),
        ('Steel', '${schedule.slabSteelKg.toStringAsFixed(0)} kg'),
        ('Slabs', '${schedule.slabMarks.map((m) => m.panel).toSet().length}'),
      ],
      flow: [
        ReportShell.section(f, lang, 'SLAB MARKS, FROM THEIR OWN SHEETS', [
          _slabHeader(f),
          for (final m in schedule.slabMarks) _slabRow(f, m),
          pw.SizedBox(height: 3),
          pw.Container(height: 0.5, color: ReportShell.rule),
          pw.SizedBox(height: 3),
          _slabTotal(f),
        ]),
      ],
      drawing: (height) => pw.SizedBox(height: height),
      showDrawing: false,
      note:
          'Each mark is the mark its own slab sheet prints, with the same cut length and the same '
          'weight, so the two cannot disagree. The cut lengths carry the anchorage his own rules give '
          'them and no lap: cl 4-2-5-4-1 on printed 4-57 is not transcribed. The weights use his own '
          'd squared over 162.2.',
    );
  }

  pw.Widget _slabHeader(ReportFonts f) => pw.Row(
    children: [
      _cell(f, 'Sheet', 40, bold: true),
      _cell(f, 'Mark', 28, bold: true),
      _cell(f, 'Description', 104, bold: true),
      _cell(f, 'Bar', 44, bold: true),
      _cell(f, 'Shape', 56, bold: true),
      _cell(f, 'No.', 26, bold: true, right: true),
      _cell(f, 'Cut m', 34, bold: true, right: true),
      _cell(f, 'Total m', 38, bold: true, right: true),
      _cell(f, 'kg', 34, bold: true, right: true),
    ],
  );

  pw.Widget _slabRow(ReportFonts f, SlabMark m) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 1.2),
    child: pw.Row(
      children: [
        _cell(f, m.panel, 40),
        _cell(f, m.row.mark, 28),
        _cell(f, m.row.role, 104),
        _cell(f, m.row.bar.call, 44),
        _cell(f, _shape(m.row.shape), 56),
        _cell(f, '${m.row.number}', 26, right: true),
        _cell(f, (m.row.cutMm / 1000).toStringAsFixed(2), 34, right: true),
        _cell(f, m.row.totalM.toStringAsFixed(1), 38, right: true),
        _cell(f, m.row.weightKg.toStringAsFixed(0), 34, right: true),
      ],
    ),
  );

  pw.Widget _slabTotal(ReportFonts f) => pw.Row(
    children: [
      _cell(f, 'Slabs', 40, bold: true),
      _cell(f, '', 46, bold: true),
      _cell(f, '${schedule.slabMarks.length} marks', 88, bold: true),
      _cell(f, '', 44),
      _cell(f, '', 56),
      _cell(f, '', 26),
      _cell(f, '', 34),
      _cell(f, '', 38),
      _cell(
        f,
        schedule.slabSteelKg.toStringAsFixed(0),
        34,
        bold: true,
        right: true,
      ),
    ],
  );

  static String _shape(BarShape s) => switch (s) {
    BarShape.straight => 'straight',
    BarShape.hookedBoth => 'hooked both',
    BarShape.hookedOne => 'hooked one',
  };

  pw.Widget _total(ReportFonts f) => pw.Row(
    children: [
      _cell(f, 'Total', 34, bold: true),
      _cell(f, '${schedule.rows.length} members', 130, bold: true),
      _cell(f, '', 62),
      _cell(f, '', 54),
      _cell(f, '', 54),
      _cell(f, 'main bars only', 90, bold: true),
      _cell(
        f,
        schedule.steelKg.toStringAsFixed(0),
        40,
        bold: true,
        right: true,
      ),
    ],
  );

  pw.Widget _cell(
    ReportFonts f,
    String text,
    double width, {
    bool bold = false,
    bool right = false,
  }) => pw.SizedBox(
    width: width,
    child: pw.Text(
      text,
      textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
      style: f.t(7.4, weight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
    ),
  );
}
