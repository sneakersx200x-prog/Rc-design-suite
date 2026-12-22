import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/report/column_drawing.dart';
import 'package:astruct/report/column_drawing_pdf.dart';
import 'package:astruct/report/report_fonts.dart';

// The drawing as a page: A4 at full size, and the same section on a phone-width
// page. Written where a person can look at it, and nowhere a runner does not
// have.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the column drawing builds at A4 and at phone width', () async {
    final design = convergeColumns(BuildingModel()).design;
    final d = ColumnDrawing.fromGroup(design.groups.first, design.config);
    final fonts = await ReportFonts.load();

    final a4 = pw.Document(title: 'Column drawing ${d.mark}');
    a4.addPage(
      ColumnDrawingPdfReport(
        drawing: d,
        projectName: 'Test project',
        revision: 'A',
        date: DateTime(2026, 12, 22),
        isDemo: true,
      ).page(fonts, a4),
    );
    final a4Bytes = await a4.save();
    expect(a4Bytes.length, greaterThan(4000));

    final phone = pw.Document(title: 'Column drawing ${d.mark} phone');
    phone.addPage(
      ColumnDrawingPdfReport(
        drawing: d,
        projectName: 'Test project',
        revision: 'A',
        date: DateTime(2026, 12, 22),
        isDemo: true,
      ).phonePage(fonts, phone),
    );
    final phoneBytes = await phone.save();
    expect(phoneBytes.length, greaterThan(2000));

    final dir = Directory.systemTemp.createTempSync('astruct-drawing');
    File('${dir.path}/column-a4.pdf').writeAsBytesSync(a4Bytes);
    File('${dir.path}/column-phone.pdf').writeAsBytesSync(phoneBytes);
    // ignore: avoid_print
    print('WROTE ${dir.path}/column-a4.pdf ${a4Bytes.length}');
    // ignore: avoid_print
    print('WROTE ${dir.path}/column-phone.pdf ${phoneBytes.length}');
    // Kept for the person looking at it, not deleted: this test is the render.
    expect(File('${dir.path}/column-a4.pdf').lengthSync(), a4Bytes.length);
  });
}
