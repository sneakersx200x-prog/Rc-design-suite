import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/schedule_pdf.dart';
import 'package:astruct/schedule_engine.dart';

BarSchedule _big() => BarSchedule(
  rows: [
    for (var i = 1; i <= 12; i++)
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
  test('arabic note per sentence', () async {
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
    for (final p in r.pages(f, doc, first: 1, total: r.sheetCount)) {
      doc.addPage(p);
    }
    File('/tmp/schedule-final3.pdf').writeAsBytesSync(await doc.save());
  });
}
