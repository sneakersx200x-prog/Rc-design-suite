// A sheet with more rows than one page carries prints all of them.
//
// This is the test that would have caught the seismic sheet losing its limits
// section, and it is written to fail on the old shell: `pw.Page` laid the flow
// out once and painted whatever ran past the page boundary outside the page,
// where neither a reader nor a test could see it. `pw.MultiPage` splits the
// same widgets over as many pages as they need.
//
// It uses the Bill of quantities because that member really does overflow on the
// demo project - measured, not assumed - and it asserts on the LAST section,
// which is the one a clipped page loses first.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/app_state.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/set_for_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a member that overflows prints its last section', () async {
    AppState.instance.project = null;
    final set = appSet(date: DateTime(2026, 12, 25));
    final boq = set.members.firstWhere(
      (m) => m.title.toLowerCase().contains('quantit'),
    );
    expect(boq.page, isNotNull, reason: 'the set carries the BOQ sheet');

    final fonts = await ReportFonts.load();
    final doc = pw.Document();
    for (final page in boq.page!(fonts, doc, 1, 1)) {
      doc.addPage(page);
    }
    final bytes = await doc.save();
    final file = File('/tmp/boq-overflow.pdf')..writeAsBytesSync(bytes);

    final text = Process.runSync('pdftotext', [
      '-layout',
      file.path,
      '-',
    ]).stdout.toString();

    // The last section of the sheet, and the first row of it.
    expect(text, contains('NOT CARRIED, AND WHY'));
    expect(text, contains('Walls'));

    // Presence in the text layer is not presence on the paper. A `pw.Page`
    // paints the overflow past the page boundary: pdftotext still reads those
    // words, and a man holding the sheet sees nothing there. So the last word
    // of the sheet has to sit inside the page box, not below it.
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
    expect(
      RegExp(r'/Type\s*/Page[^s]')
          .allMatches(String.fromCharCodes(bytes))
          .length,
      greaterThan(1),
      reason:
          'the BOQ is the member that overflows; if this is 1 the test '
          'proves nothing about overflow',
    );
  });
}
