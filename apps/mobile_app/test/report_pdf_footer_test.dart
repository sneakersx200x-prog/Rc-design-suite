import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

import 'report_position.dart';

// Where the words are drawn, not whether they are in the file. A sheet once
// shipped with his credit line present in the content stream and printed below
// the page box, and every check that only looked for the string passed it.

void main() {
  test('the slab sheet draws every word inside the page', () async {
    const inputs = SlabInputs(fcu: 30, fy: 400, cover: 20, barDiameter: 10, thickness: 140);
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
    );
    final bytes = await SlabPdfReport(
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
    ).build();
    expectWordsInsideThePage(bytes, what: 'the slab sheet');
  });

  test('the column sheet draws every word inside the page', () async {
    final design = workbookDesign();
    final g = design.groups.reduce((a, b) =>
        (a.axialUtil > a.bendingUtil ? a.axialUtil : a.bendingUtil) >=
                (b.axialUtil > b.bendingUtil ? b.axialUtil : b.bendingUtil)
            ? a
            : b);
    final bytes = await ColumnPdfReport(
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      config: design.config,
      group: g,
    ).build();
    File('/downloads/column_report.pdf').writeAsBytesSync(bytes);
    expectWordsInsideThePage(bytes, what: 'the column sheet');
  });
}
