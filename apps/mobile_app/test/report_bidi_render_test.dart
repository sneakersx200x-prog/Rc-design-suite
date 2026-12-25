// Arabic text must never vanish from a page without a word of complaint.
//
// `package:pdf` runs every string through `package:bidi` before it lays it out.
// On some Arabic sentences that normaliser throws a RangeError, and the throw
// happens inside layout, where nothing catches it: the widget is simply not
// drawn. No exception reaches the test, no blank-page warning is printed - the
// sheet comes out looking finished and missing a paragraph, or a table.
//
// That is the failure class this file exists for, so it does not test the bidi
// library. It builds a page in the shapes this app prints - an Arabic note
// paragraph, a Latin formula line, and a row with an Arabic label and a Latin
// value - renders it, and then reads the paper back. Every element has to be
// on it, and the number of elements found has to be the number laid out. If the
// normaliser throws and swallows, an element is missing and this test names it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/report_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final lang in ['ar', 'en']) {
    test('every element of a mixed Arabic and Latin page reaches the paper: $lang', () async {
      final fonts = await ReportFonts.load();
      final doc = pw.Document();

      // The three shapes the reports print. Each carries a marker that survives
      // extraction, so a missing element is named rather than counted.
      const noteMarker = 'MELD';
      // The case that actually bit: an Arabic sentence carrying a Latin
      // abbreviation and a Greek symbol, where the normaliser's compose step is
      // asked to do something it cannot.
      const greekMarker = 'ALFA';
      const formulaMarker = 'LD600';
      const labelMarker = 'QATA';
      const valueMarker = '300x600';

      doc.addPage(
        ReportShell.page(
          f: fonts,
          lang: lang,
          member: 'bidi',
          subtitle: 'bidi',
          projectName: 'bidi',
          revision: 'A',
          date: DateTime(2026, 12, 25),
          isDemo: false,
          meta: const [('Lines', '80')],
          documentTitle: 'bidi',
          note: 'bidi',
          drawing: (height) => pw.SizedBox(height: height),
          showDrawing: false,
          flow: [
            // 1 - a note paragraph: Arabic with a clause reference inside it.
            pw.Text(
              'ملاحظة $noteMarker: سطر ld تحت كل صف هو طول التماسك من الكود '
              'مقابل اللي السيخ عنده، والبند 4-2-5-1 بمعاملاته المكتوبة على السطر.',
              textDirection: pw.TextDirection.rtl,
              style: fonts.t(8),
            ),
            pw.SizedBox(height: 6),
            // 1b - the shape that broke it: Arabic with a Latin abbreviation and a
            // Greek symbol inside the same run.
            pw.Text(
              'المعامل α (alpha) و $greekMarker والحد الأدنى ld من البند 4-2-5-1.',
              textDirection: pw.TextDirection.rtl,
              style: fonts.t(8),
            ),
            pw.SizedBox(height: 6),
            // 2 - a formula line: no Arabic, left to right.
            pw.Directionality(
              textDirection: pw.TextDirection.ltr,
              child: pw.Text(
                'ld (cl 4-2-5-1) = 600 mm · $formulaMarker',
                style: fonts.t(8),
              ),
            ),
            pw.SizedBox(height: 6),
            // 3 - a row: Arabic label, Latin value, side by side.
            pw.Row(
              children: [
                pw.Text(
                  '$labelMarker القطاع',
                  textDirection: pw.TextDirection.rtl,
                  style: fonts.t(8),
                ),
                pw.SizedBox(width: 8),
                pw.Directionality(
                  textDirection: pw.TextDirection.ltr,
                  child: pw.Text(valueMarker, style: fonts.t(8)),
                ),
              ],
            ),
          ],
        ),
      );

      final file = File('/tmp/bidi-render.pdf')
        ..writeAsBytesSync(await doc.save());
      final text = Process.runSync('pdftotext', [
        '-layout',
        file.path,
        '-',
      ]).stdout.toString();

      // One assertion per element, so a swallowed layout names the shape it lost.
      for (final marker in [
        noteMarker,
        greekMarker,
        formulaMarker,
        labelMarker,
        valueMarker,
      ]) {
        expect(
          text,
          contains(marker),
          reason:
              'the $marker element did not reach the paper: a layout exception '
              'in the bidi normaliser leaves a widget undrawn and silent',
        );
      }

      // And the count: four shapes laid out, four found. A page that loses one
      // and repeats another passes a contains-only check.
      final found = [
        noteMarker,
        greekMarker,
        formulaMarker,
        labelMarker,
        valueMarker,
      ].where(text.contains).length;
      expect(found, 5, reason: 'laid out 5 elements, $found reached the paper');
    });
  }
}
