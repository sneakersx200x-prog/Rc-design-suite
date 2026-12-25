// A sheet with more rows than one page carries prints all of them, and nothing
// is painted past the page box.
//
// This is the test that would have caught the seismic sheet losing its limits
// section: a fixed page lays its flow out once and whatever runs past the foot
// is painted outside the page, where a reader sees nothing and pdftotext still
// reads the words. So the assertion is not "the text contains it" - it is that
// the words sit inside the page box, and that the last thing on the sheet is
// there at all.
//
// The subject is the bar schedule with eighty members, built here: the demo
// project's Bill of quantities used to overflow and no longer does, because a
// sheet now carries eighteen members per page and the demo BOQ fits one. A test
// whose subject stops overflowing proves nothing, and weakening the assertion
// would stop it proving that the last section survives pagination - so the
// input is built to overflow: eighty ScheduleRows, five sheets of eighteen.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/schedule_pdf.dart';
import 'package:astruct/schedule_engine.dart';

/// Eighty members: four full sheets and a fifth, which is the overflow.
BarSchedule _eighty() => BarSchedule(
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

  test('a member that overflows prints its last section', () async {
    final fonts = await ReportFonts.load();
    final doc = pw.Document();
    final report = SchedulePdfReport(
      lang: 'en',
      projectName: 'overflow',
      revision: 'A',
      date: DateTime(2026, 12, 25),
      schedule: _eighty(),
      isDemo: false,
    );
    final sheets = report.pages(fonts, doc, first: 1, total: report.sheetCount);
    for (final page in sheets) {
      doc.addPage(page);
    }
    final bytes = await doc.save();
    final file = File('/tmp/sheet-overflow.pdf')..writeAsBytesSync(bytes);

    final text = Process.runSync('pdftotext', [
      '-layout',
      file.path,
      '-',
    ]).stdout.toString();

    // The last section of the sheet: the last member, and the note that closes
    // the sheet. A clipped page loses the note first.
    expect(text, contains('B80'));
    expect(text, contains('This sheet carries the beam lines'));

    // Presence in the text layer is not presence on the paper: a page paints
    // the overflow past its boundary and pdftotext still reads the words. So
    // every word has to sit inside the page box.
    final boxed = Process.runSync('pdftotext', [
      '-bbox',
      file.path,
      '-',
    ]).stdout.toString();
    final pages = RegExp(r'<page width="([0-9.]+)" height="([0-9.]+)">')
        .allMatches(boxed)
        .toList();
    expect(pages, isNotEmpty);
    final heights = pages.map((m) => double.parse(m.group(2)!)).toList();
    var worst = 0.0;
    var page = 0;
    for (final line in boxed.split('\n')) {
      if (line.contains('<page ')) {
        page++;
        continue;
      }
      final m = RegExp(r'yMax="([0-9.]+)"').firstMatch(line);
      if (m == null) continue;
      final y = double.parse(m.group(1)!);
      final h = page > 0 && page <= heights.length
          ? heights[page - 1]
          : heights.first;
      if (y - h > worst) worst = y - h;
    }
    expect(
      worst,
      lessThanOrEqualTo(0),
      reason:
          'words printed below the page box are on the text layer and not '
          'on the paper: the sheet is longer than the page it was given',
    );

    // Eighty members at eighteen per sheet: five sheets, and if this is one the
    // input stopped overflowing and the test proves nothing.
    expect(sheets.length, (80 / SchedulePdfReport.rowsPerPage).ceil());
    expect(
      sheets.length,
      greaterThan(1),
      reason:
          'eighty members at ${SchedulePdfReport.rowsPerPage} per sheet must '
          'take more than one sheet; if this is 1 the test proves nothing '
          'about overflow',
    );
  });
}
