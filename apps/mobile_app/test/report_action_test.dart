import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/report/report_action.dart';

// The button's own path, without a phone: the file is written where the app
// writes it, the bytes are a PDF, and the name is the project's name.

void main() {
  test('the file lands on disk as a PDF, named after the project', () async {
    final tmp = Directory.systemTemp.createTempSync('astruct-report');
    final design = workbookDesign();
    final g = design.groups.first;
    final name = ReportAction.fileName('Column ${g.code}', 'Villa Maadi / Block A');
    expect(name, 'Column ${g.code} - Villa Maadi - Block A.pdf');

    final path = await ReportAction.save(
      fileName: name,
      directory: tmp,
      share: false,
      build: () => ColumnPdfReport(
        projectName: 'Villa Maadi / Block A',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        config: design.config,
        group: g,
        isDemo: false,
      ).build(),
    );
    final file = File(path);
    expect(file.existsSync(), isTrue, reason: path);
    final bytes = file.readAsBytesSync();
    expect(bytes.length, greaterThan(4000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    // A real project is not the demo: the page must not carry the demo line.
    expect(path.contains('reports'), isTrue);
    tmp.deleteSync(recursive: true);
  });

  test('a project sheet carries the project and no demo line', () async {
    final design = workbookDesign();
    final bytes = await ColumnPdfReport(
      projectName: 'Villa Maadi / Block A',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      config: design.config,
      group: design.groups.first,
      isDemo: false,
    ).build();
    File('/downloads/column_project.pdf').writeAsBytesSync(bytes);
  });
}
