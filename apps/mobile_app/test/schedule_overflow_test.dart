// The bar schedule with more members than one sheet holds.
//
// This is the sheet where a lost row is a lost bar, so it is tested with a
// model built to overflow rather than with the demo project, which fits. Two
// things are asserted: the sheet takes more than one page, and the last row -
// the last mark a fixer has to bend - is on the paper.
//
// What a text extraction can and cannot prove, measured on the seismic sheet:
// `pdftotext` reads words drawn outside the page box, and `-bbox` reports their
// coordinates inside it. Presence in the text layer proves content, never
// layout. The page count is the only signal an extraction gives that separates
// a sheet which fits from one that spilled, so that is the assertion here, and
// the picture of a real sheet is what proves the rest.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/schedule_pdf.dart';
import 'package:astruct/schedule_engine.dart';

/// Eighty members: enough that no A4 holds them, which is the point.
BarSchedule _bigSchedule() => BarSchedule(
  rows: [
    for (var i = 1; i <= 80; i++)
      ScheduleRow(
        mark: 'B$i',
        member: 'Beam B$i, 2 spans',
        section: '300 x 600',
        bottomBars: '4T16',
        topBars: '2T16',
        topLayers: 1,
        stirrups: 'T8@200',
        steelKg: 120.0 + i,
        status: 'PASS',
        ldBottomMm: 600,
        ldTopMm: 600,
        availableMm: 700,
        ldCodeMm: 600,
        ldRequiredMm: 620,
        ldLeftMm: 80,
        anchorage: '90 degree hook',
      ),
  ],
  note: scheduleNote,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('eighty members take more than one sheet, and the last one prints', () async {
    final fonts = await ReportFonts.load();
    final doc = pw.Document();
    final report = SchedulePdfReport(
      lang: 'en',
      projectName: 'overflow',
      revision: 'A',
      date: DateTime(2026, 12, 25),
      schedule: _bigSchedule(),
      isDemo: false,
    );
    final tableSheets = report.pages(
      fonts,
      doc,
      first: 1,
      total: report.sheetCount,
    );
    for (final page in tableSheets) {
      doc.addPage(page);
    }
    // Fixed rows per sheet: the same data takes the same number of pages in
    // either language, which is what keeps sheet N on page N in both.
    expect(tableSheets.length, (80 / SchedulePdfReport.rowsPerPage).ceil());
    final bytes = await doc.save();
    final file = File('/tmp/schedule-overflow.pdf')..writeAsBytesSync(bytes);

    final pages = int.parse(
      RegExp(r'Pages:\s+(\d+)')
          .firstMatch(
            Process.runSync('pdfinfo', [file.path]).stdout.toString(),
          )!
          .group(1)!,
    );
    expect(
      pages,
      greaterThan(1),
      reason:
          'eighty members do not fit one A4: if this is 1 the sheet is '
          'dropping rows off the foot of the page',
    );

    final text = Process.runSync('pdftotext', [
      '-layout',
      file.path,
      '-',
    ]).stdout.toString();
    expect(text, contains('BARS BY MEMBER'));
    expect(text, contains('B80'));

    // A bar's ld line belongs to the bar: the sheet must not open a page on a
    // continuation of one member with its mark left on the page before.
    final sheets = text.split('\f');
    for (var i = 0; i < sheets.length; i++) {
      // pdftotext ends every page with a form feed, so the last chunk is empty.
      if (sheets[i].trim().isEmpty) continue;
      final marks = RegExp(
        r'^B\d+\s',
        multiLine: true,
      ).allMatches(sheets[i]).length;
      // Every row in this model carries the same ld, so the sheet prints the
      // line once under the table rather than eighteen identical copies, and
      // every sheet carries it once.
      final lds = RegExp(r'ld \(cl 4-2-5-1').allMatches(sheets[i]).length;
      // The column names travel with the table: a continuation page without
      // them asks the reader to carry Mark, Section, Bottom, Top and kg in his
      // head from the page before.
      expect(
        RegExp(r'Stirrups end').allMatches(sheets[i]).length,
        1,
        reason: 'sheet ${i + 1} does not repeat the column header',
      );
      expect(
        lds,
        1,
        reason:
            'sheet ${i + 1} carries $marks marks and $lds ld lines: a '
            'member is split across the page break',
      );
    }
  });
}
