import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:astruct/column_engine.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_convergence.dart';
import 'package:astruct/report/column_drawing.dart';
import 'package:astruct/report/column_drawing_pdf.dart';
import 'package:astruct/report/report_fonts.dart';
import 'package:astruct/report/sections_pdf.dart';
import 'package:astruct/schedule_engine.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'wall_fixture.dart';

// The drawing as a page: A4 at full size, and the same section on a phone-width
// page. Written where a person can look at it, and nowhere a runner does not
// have.

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the column drawing builds at A4 and at phone width', () async {
    final design = convergeColumns(
      BuildingModel(),
      config: const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400),
    ).design;
    final g = design.groups.first;
    final row = SectionsPdfReport(
      lang: DocLang.english,
      projectName: 'Test project',
      revision: 'A',
      date: DateTime(2026, 12, 22),
      isDemo: true,
      columns: design,
      schedule: scheduleForModel(BuildingModel()),
      footings: footingsForModel(BuildingModel()),
      walls: designWalls(demoWalls, demoWallConfig),
      slabMarkCount: 0,
    ).columnRows.firstWhere((r) => r[0] == g.code);
    final d = ColumnDrawing.fromRow(g: g, c: design.config, scheduleRow: row);
    final fonts = await ReportFonts.load();

    final a4 = pw.Document(title: 'Column drawing ${d.mark}');
    a4.addPage(
      ColumnDrawingPdfReport(
        lang: DocLang.english,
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
        lang: DocLang.english,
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
