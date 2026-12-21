import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

// The page as a file: A4, vector text, selectable. Written to disk here so the
// page can be looked at as a page and the file searched as a file.

void main() {
  test('the slab report is a PDF he could sign', () async {
    const inputs = SlabInputs(fcu: 30, fy: 400, cover: 20, barDiameter: 10, thickness: 140);
    final d = designTwoWaySolid(
      shortSpan: 5.0,
      longSpan: 6.0,
      wuKnm2: 15.5,
      wDeadKnm2: 9.4,
      wLiveKnm2: 2.0,
      fcu: inputs.fcu,
      fy: inputs.fy,
      coverMm: inputs.cover,
      barMm: inputs.barDiameter,
      shortContinuity: 1,
      longContinuity: 0,
    );
    final bytes = await SlabPdfReport(
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
    ).build();
    final out = File('/downloads/slab_report.pdf');
    out.writeAsBytesSync(bytes);
    expect(out.lengthSync(), greaterThan(4000));
  });
}
