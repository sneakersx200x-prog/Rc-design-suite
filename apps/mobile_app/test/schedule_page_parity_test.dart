import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/schedule_pdf.dart';
import 'package:astruct/schedule_engine.dart';

BarSchedule _big() => BarSchedule(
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

/// The same rows, laid out in each language, take the same number of sheets.
///
/// This is the rule the set's numbering rests on: a site instruction says
/// «sheet 10», and sheet 10 has to be page 10 in the Arabic set and in the
/// English one. A sheet that paginates itself by a fixed number of rows per
/// page keeps that true; a flowing page does not, and the Arabic set came out
/// one page short of the English when it did.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'eighty members take the same number of sheets in both languages',
    () async {
      final f = await ReportFonts.load();
      final counts = <String, int>{};
      for (final lang in ['en', 'ar']) {
        final doc = pw.Document();
        final r = SchedulePdfReport(
          lang: lang,
          projectName: 'overflow',
          revision: 'A',
          date: DateTime(2026, 12, 25),
          schedule: _big(),
          isDemo: false,
        );
        final sheets = r.pages(f, doc, first: 1, total: r.sheetCount);
        for (final p in sheets) {
          doc.addPage(p);
        }
        File('/tmp/schedule-$lang.pdf').writeAsBytesSync(await doc.save());
        counts[lang] = sheets.length;
      }
      expect(counts['ar'], counts['en'], reason: '$counts');
      expect(counts['en'], (80 / SchedulePdfReport.rowsPerPage).ceil());
    },
  );

  test('arabic sheet', () async {
    final f = await ReportFonts.load();
    final doc = pw.Document();
    final r = SchedulePdfReport(
      lang: 'ar',
      projectName: 'overflow',
      revision: 'A',
      date: DateTime(2026, 12, 25),
      schedule: _big(),
      isDemo: false,
    );
    final sheets = r.pages(f, doc, first: 1, total: r.sheetCount);
    for (final p in sheets) {
      doc.addPage(p);
    }
    File('/tmp/schedule-ar.pdf').writeAsBytesSync(await doc.save());
    // ignore: avoid_print
    print('arabic sheets: ${sheets.length}');
  });
}
