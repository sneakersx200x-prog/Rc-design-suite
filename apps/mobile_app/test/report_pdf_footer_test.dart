import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

import 'report_position.dart';

import 'package:astruct/report/doc_l10n.dart';

// Where the words are drawn, not whether they are in the file. A sheet once
// shipped with his credit line present in the content stream and printed below
// the page box, and every check that only looked for the string passed it.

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
  // The report loads its faces from the asset bundle, which is what a phone
  // has and a bare test process does not until the binding is up.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the slab sheet draws every word inside the page', () async {
    const inputs = SlabInputs(
      fcu: 30,
      fy: 400,
      cover: 20,
      barDiameter: 10,
      thickness: 140,
    );
    final d = designTwoWaySolid(
      shortSpan: 5.0,
      longSpan: 6.0,
      wuKnm2: 16.36,
      wDeadKnm2: 9.4,
      wLiveKnm2: 2.0,
      fcu: inputs.fcu,
      fy: inputs.fy,
      coverMm: inputs.cover,
      barMm: inputs.barDiameter,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    )!;
    final bytes = await SlabPdfReport(
      lang: DocLang.english,
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
    ).build();
    expectWordsInsideThePage(bytes, what: 'the slab sheet');
  });

  test('the column sheet draws every word inside the page', () async {
    final design = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    final g = design.groups.reduce(
      (a, b) =>
          (a.axialUtil > a.bendingUtil ? a.axialUtil : a.bendingUtil) >=
              (b.axialUtil > b.bendingUtil ? b.axialUtil : b.bendingUtil)
          ? a
          : b,
    );
    final bytes = await ColumnPdfReport(
      lang: DocLang.english,
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      config: design.config,
      group: g,
    ).build();
    File('${sampleDirectory().path}/column_report.pdf').writeAsBytesSync(bytes);
    expectWordsInsideThePage(bytes, what: 'the column sheet');
  });
}
