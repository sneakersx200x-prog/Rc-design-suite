import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/report/doc_l10n.dart';

// The page as a file: A4, vector text, selectable. Written to disk here so the
// page can be looked at as a page and the file searched as a file.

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
  test('the slab report is a PDF he could sign', () async {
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
    // The screen reads these same fields (slabs_screen.dart: As, Steel short,
    // Steel long). Printed here so the page and the screen can be compared by
    // number, not by claim.
    // ignore: avoid_print
    print(
      'screen fields: asPosShort=${d.asPosShort.toStringAsFixed(1)} '
      'asNegShort=${d.asNegShort.toStringAsFixed(1)} '
      'asPosLong=${d.asPosLong.toStringAsFixed(1)} '
      'asNegLong=${d.asNegLong.toStringAsFixed(1)} asMin=${d.asMinPerMetreMm2.toStringAsFixed(1)} '
      'thickness=${d.thickness.toStringAsFixed(1)}',
    );
    final bytes = await SlabPdfReport(
      lang: DocLang.english,
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
    ).build();
    final out = File('${sampleDirectory().path}/slab_report.pdf');
    out.writeAsBytesSync(bytes);
    expect(out.lengthSync(), greaterThan(4000));
  });
}
