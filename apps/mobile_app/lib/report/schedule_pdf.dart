// The bar schedule as a sheet: one page, a row per member, and the total at the
// foot of the table. The note about anchorage and lap is printed on the page, not
// left to the app, because the page is what goes to site.

import 'dart:math' as math;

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

  /// How many members one sheet carries.
  ///
  /// Fixed, not measured: the sheet paginates itself so that a set of eighty
  /// bars takes the same number of pages in Arabic and in English. A flowing
  /// page lets a sheet run onto a second page, and then sheet
  /// N is page N in one language and page N+1 in the other - which is the one
  /// thing the set's numbering cannot lose. 18 is the count that fits the
  /// taller of the two languages with the note at the foot, measured on the
  /// eighty-member sheet in both languages and looked at.
  /// Sixteen, not eighteen.
  ///
  /// Measured on the eighty-member sheet, English and Arabic, 2026-12-26: with
  /// the ld lines under the table, eighteen rows needed 607.2 pt of flow
  /// against 578.6 and the Arabic page was 28.5 pt over its foot; sixteen fits
  /// with the note at the foot. Changing a row height or the note's size
  /// invalidates this number - re-measure, do not round it.
  static const int rowsPerPage = 16;

  /// The sheets this member takes: one per [rowsPerPage] members.
  int get sheetCount =>
      (schedule.rows.length / rowsPerPage).ceil().clamp(1, 999);

  /// Every sheet of the table, numbered from [first] out of [total].
  List<pw.Page> pages(
    ReportFonts f,
    pw.Document doc, {
    required int first,
    required int total,
  }) {
    final out = <pw.Page>[];
    final rows = schedule.rows;
    for (var start = 0; start < sheetCount; start++) {
      final from = start * rowsPerPage;
      final to = math.min(from + rowsPerPage, rows.length);
      out.add(
        _sheet(
          f,
          doc,
          rows.sublist(from, to),
          sheetNumber: first + start,
          sheetCount: total,
          withTotal: start == sheetCount - 1,
        ),
      );
    }
    return out;
  }

  pw.Page page(
    ReportFonts f,
    pw.Document doc, {
    int sheetNumber = 1,
    int sheetCount = 1,
  }) => _sheet(
    f,
    doc,
    schedule.rows,
    sheetNumber: sheetNumber,
    sheetCount: sheetCount,
    withTotal: true,
  );

  /// True when every row prints the same ld line, so the table carries it once.
  bool get uniformLd {
    final seen = <String>{};
    for (final r in schedule.rows) {
      seen.add(
        '${r.ldCodeMm}|${r.ldRequiredMm}|${r.ldLeftMm}|'
        '${r.ldBottomMm}|${r.ldTopMm}',
      );
      if (seen.length > 1) return false;
    }
    return true;
  }

  pw.Page _sheet(
    ReportFonts f,
    pw.Document doc,
    List<ScheduleRow> rows, {
    required int sheetNumber,
    required int sheetCount,
    required bool withTotal,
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
          // The members, one line each.
          for (final r in rows) _row(f, r),
          // And the ld lines under the table, one per member, each carrying its
          // mark. They used to sit inside the row they belong to, which is a
          // second line in every row: at eighteen rows a page that is what put
          // the Arabic sheet's note inside the footer band, with the sheet at
          // zero margin and nothing saying so. Under the table the same
          // eighteen lines are half the height, and a man reading a bar still
          // finds its ld by its mark.
          if (rows.isNotEmpty) ...[
            pw.SizedBox(height: 2),
            for (final r in uniformLd ? [rows.first] : rows)
              _ldLine(f, r, withMark: !uniformLd),
          ],
          if (withTotal) ...[
            pw.SizedBox(height: 3),
            pw.Container(height: 0.5, color: ReportShell.rule),
            pw.SizedBox(height: 3),
            _total(f),
          ],
        ]),
        pw.SizedBox(height: 8),
        pw.Container(
          padding: const pw.EdgeInsets.all(6),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: ReportShell.rule, width: 0.6),
            borderRadius: pw.BorderRadius.circular(2),
          ),
          // Never an empty Text: an empty string makes the pdf library's bidi
          // normaliser throw inside layout, the throw is swallowed, and the
          // whole block silently disappears from a page that looks finished.
          child: pw.Text(
            ReportShell.say(lang, schedule.note).isEmpty
                ? ' '
                : ReportShell.say(lang, schedule.note),
            style: f.t(7.4),
          ),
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
    child: ReportShell.cells(
      f,
      lang,
      [
        ('Mark', 34),
        ('Member', 130),
        ('Section', 62),
        ('Bottom', 54),
        ('Top', 54),
        ('Stirrups end / max', 90),
        ('kg', 40),
      ],
      bold: true,
      vertical: 0,
    ),
  );

  /// The row itself: mark, member, section, bars, stirrups, steel. The cells
  /// come from the shell so the row reads right to left on an Arabic sheet and
  /// its headings and marks are translated with the rest of the sheet.
  pw.Widget _row(ReportFonts f, ScheduleRow r) => ReportShell.cells(f, lang, [
    (r.mark, 34),
    (r.member, 130),
    (r.section, 62),
    (r.bottomBars, 54),
    (r.topBars, 54),
    (r.stirrups, 90),
    (r.steelKg.toStringAsFixed(0), 40),
  ]);

  /// The anchorage line under a row: the code's ld, what the clause asks at a
  /// simple support, what the row's own geometry gives, and his ladder beside
  /// it as his own sheet's test.
  /// The ld line, printed once under the table when every row shares it.
  ///
  /// A formula, not a sentence. Set as a sentence with formulas inside it, bidi
  /// had no good answer and the Arabic sheet printed its parentheses mirrored
  /// and its numbers out of order; `textDirection: rtl` did not help, because
  /// the problem is not the paragraph's direction but that the line mixes a
  /// sentence with equations. Symbols and numbers only, all Latin, in a box that
  /// is left to right: a line with no Arabic in it cannot be reversed, and a
  /// reader takes the comparison faster than he reads it. What the line means is
  /// said once in the note, in the sheet's language.
  pw.Widget _ldLine(ReportFonts f, ScheduleRow r, {bool withMark = false}) {
    final verdict = r.ldRequiredMm <= r.ldLeftMm ? 'met' : 'below';
    return pw.Padding(
      padding: pw.EdgeInsets.only(left: withMark ? 0 : 34, bottom: 2),
      child: pw.Directionality(
        textDirection: pw.TextDirection.ltr,
        child: pw.Text(
          ReportShell.say(
            lang,
            '${withMark ? '${r.mark}  ' : ''}'
            'ld (cl 4-2-5-1) = ${r.ldCodeMm.toStringAsFixed(0)} mm  ·  '
            '0.30d + la = ${r.ldRequiredMm.toStringAsFixed(0)} mm  ·  '
            '(Mu/Qu) = 1.00  ·  la = ${r.ldLeftMm.toStringAsFixed(0)} mm  ·  '
            'his ladder ${r.ldBottomMm.toStringAsFixed(0)} / '
            '${r.ldTopMm.toStringAsFixed(0)} mm  ·  $verdict',
          ),
          style: f.t(6.4),
        ),
      ),
    );
  }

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

  pw.Widget _slabHeader(ReportFonts f) => ReportShell.cells(
    f,
    lang,
    [
      ('Sheet', 40),
      ('Mark', 28),
      ('Description', 104),
      ('Bar', 44),
      ('Shape', 56),
      ('No.', 26),
      ('Cut m', 34),
      ('Total m', 38),
      ('kg', 34),
    ],
    bold: true,
    vertical: 0,
  );

  pw.Widget _slabRow(ReportFonts f, SlabMark m) => ReportShell.cells(f, lang, [
    (m.panel, 40),
    (m.row.mark, 28),
    (m.row.role, 104),
    (m.row.bar.call, 44),
    (_shape(m.row.shape), 56),
    ('${m.row.number}', 26),
    ((m.row.cutMm / 1000).toStringAsFixed(2), 34),
    (m.row.totalM.toStringAsFixed(1), 38),
    (m.row.weightKg.toStringAsFixed(0), 34),
  ], vertical: 1.2);

  /// One cell of a row the shell does not lay out, set the way the shell sets
  /// its own: translated, and in the sheet's direction.
  pw.Widget _cell(
    ReportFonts f,
    String text,
    double width, {
    bool bold = false,
    // Kept so the call sites that asked for a right-aligned number still read
    // the same; the shell aligns every cell by the sheet's direction.
    bool right = false,
  }) => ReportShell.cell(f, lang, text, width, bold: bold);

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
}
