// The bar schedule as a sheet: one page, a row per member, and the total at the
// foot of the table. The note about anchorage and lap is printed on the page, not
// left to the app, because the page is what goes to site.

import 'package:pdf/widgets.dart' as pw;

import '../schedule_engine.dart';
import 'report_fonts.dart';
import 'report_shell.dart';

class SchedulePdfReport {
  const SchedulePdfReport({
    required this.projectName,
    required this.revision,
    required this.date,
    required this.schedule,
    required this.isDemo,
  });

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
      member: 'Bar schedule',
      subtitle: 'Schedules · bars, counts, weights',
      projectName: projectName,
      revision: revision,
      date: date,
      isDemo: isDemo,
      documentTitle: 'Bar schedule',
      meta: [
        ('Lines', '${schedule.rows.length}'),
        ('Main bars', '${schedule.steelKg.toStringAsFixed(0)} kg'),
        ('Tonnes', schedule.steelTonnes.toStringAsFixed(3)),
      ],
      flow: [
        ReportShell.section(f, 'BARS BY MEMBER', [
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
          'support. The Ld line under each row prints what the ladder asks for, '
          'what the length gives and the ratio, with no verdict: whether a '
          'simple support needs the full Ld or a fraction of it beyond the face '
          'is pending the clause. This sheet carries the beam lines: the slab '
          'marks are on each slab sheet, and the column and wall bars on theirs.',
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

  /// The Ld line under a row: his ladder's value for the two bar sizes, and
  /// what the row's own length gives against it, in English because the sheet
  /// cannot set his Arabic.
  pw.Widget _ldLine(ReportFonts f, ScheduleRow r) => pw.Padding(
    padding: const pw.EdgeInsets.only(left: 34, bottom: 2),
    child: pw.Text(
      'Ld ${r.ldBottomMm.toStringAsFixed(0)} / ${r.ldTopMm.toStringAsFixed(0)} mm'
      ' · the length stops at the support, so no anchorage past its face'
      ' · verdict pending the clause',
      style: f.t(6.4),
    ),
  );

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
