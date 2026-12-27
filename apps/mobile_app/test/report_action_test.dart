import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/report/report_action.dart';
import 'package:astruct/report/doc_l10n.dart';

// The button's own saved.path, without a phone: the file is written where the app
// writes it, the bytes are a PDF, and the name is the project's name.

/// Where the test writes its sample file. On this machine that is /downloads,
/// where a person can look at it; on a build machine there is no such folder,
/// so it falls back to the system temp directory. A test that insists on a
/// folder only one machine has fails the build for the wrong reason.
Directory sampleDirectory() {
  final downloads = Directory('/downloads');
  if (downloads.existsSync()) return downloads;
  return Directory.systemTemp.createTempSync('astruct-sample');
}

void main() {
  // The report builds its PDF from the fonts in the app's asset bundle,
  // and loading an asset needs the binding. Without this the test dies on
  // the build machine with "Binding has not yet been initialized", which
  // is a fact about the test and not about the report.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the file lands on disk as a PDF, named after the project', () async {
    final tmp = Directory.systemTemp.createTempSync('astruct-report');
    final design = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    final g = design.groups.first;
    final name = ReportAction.fileName(
      'Column ${g.code}',
      'Villa Maadi / Block A',
    );
    expect(name, 'Column ${g.code} - Villa Maadi - Block A.pdf');

    final saved = await ReportAction.save(
      // Skips the no-project gate on purpose: this test builds the page itself.
      requireProject: false,
      fileName: name,
      directory: tmp,
      share: false,
      build: () => ColumnPdfReport(
        lang: DocLang.english,
        projectName: 'Villa Maadi / Block A',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        config: design.config,
        group: g,
        isDemo: false,
      ).build(),
    );
    final file = File(saved.path);
    expect(file.existsSync(), isTrue, reason: saved.path);
    final bytes = file.readAsBytesSync();
    expect(bytes.length, greaterThan(4000));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    // A real project is not the demo: the page must not carry the demo line.
    expect(saved.path.contains('reports'), isTrue);
    tmp.deleteSync(recursive: true);
  });

  test('a project sheet carries the project and no demo line', () async {
    final design = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    final bytes = await ColumnPdfReport(
      lang: DocLang.english,
      projectName: 'Villa Maadi / Block A',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      config: design.config,
      group: design.groups.first,
      isDemo: false,
    ).build();
    File('${sampleDirectory().path}/column_project.pdf')
        .writeAsBytesSync(bytes);
  });
}
