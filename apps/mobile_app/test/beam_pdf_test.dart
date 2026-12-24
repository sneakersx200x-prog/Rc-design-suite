import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'fixtures/beam_calls.dart';

import 'package:astruct/beam_design.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/report/beam_pdf.dart';

import 'report_position.dart';

import 'package:astruct/report/doc_l10n.dart';

// The beam sheet: it builds, every word is drawn inside the page, and the
// numbers on it are the engine's own.

Directory sampleDirectory() {
  final downloads = Directory('/downloads');
  if (downloads.existsSync()) return downloads;
  return Directory.systemTemp.createTempSync('astruct-sample');
}

void main() {
  // The report loads its faces from the asset bundle, which is what a phone
  // has and a bare test process does not until the binding is up.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the beam sheet draws every word inside the page', () async {
    final line = ContinuousBeam([
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
    ]).solve();
    const inputs = BeamDesignInputs(fcu: 30, fy: 400);
    final d = designBeamLine(line, inputs);
    // ignore: avoid_print
    print(
      'beam fields: b=${d.widthMm} h=${d.depthMm} d=${d.dBottomMm} '
      'mu=${d.muKNm.toStringAsFixed(2)} asPos=${d.asPosMm2.toStringAsFixed(0)} '
      'asNeg=${d.asNegMm2.toStringAsFixed(0)} q=${d.qMPa.toStringAsFixed(3)} '
      'qcu=${d.qcuMPa.toStringAsFixed(3)} s=${d.stirrupSpacingMm.toStringAsFixed(0)}',
    );
    final bytes = await BeamPdfReport(
      lang: DocLang.english,
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
      calls: drawnBeamCallsForDesign(d, inputs),
    ).build();
    File('${sampleDirectory().path}/beam_report.pdf').writeAsBytesSync(bytes);
    expectWordsInsideThePage(bytes, what: 'the beam sheet');
  });
}
