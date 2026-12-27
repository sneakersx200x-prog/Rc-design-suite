import 'package:flutter_test/flutter_test.dart';

import 'fixtures/beam_calls.dart';

import 'package:astruct/beam_design.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/report/beam_pdf.dart';
import 'package:astruct/report/column_pdf.dart';
import 'package:astruct/report/slab_pdf.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';
import 'package:astruct/report/doc_l10n.dart';

// A page that prints one number in the strip, another in a note and a third in
// the drawing has lost the reader's trust before he has read a single row. Each
// sheet exposes every string that states a cover, a bar diameter or a section,
// the widgets print those same strings, and this test fails if any two of them
// disagree or if the arithmetic printed beside a number does not reproduce it.

void main() {
  // The report builds its PDF from the fonts in the app's asset bundle,
  // and loading an asset needs the binding. Without this the test dies on
  // the build machine with "Binding has not yet been initialized", which
  // is a fact about the test and not about the report.
  TestWidgetsFlutterBinding.ensureInitialized();
  test('the beam sheet agrees with itself', () {
    final line = ContinuousBeam([
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
      const BeamSpan(lengthM: 5, wKnm: 38.6),
    ]).solve();
    const inputs = BeamDesignInputs(fcu: 30, fy: 400);
    final r = BeamPdfReport(
      lang: DocLang.english,
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: designBeamLine(line, inputs),
      calls: drawnBeamCallsForDesign(designBeamLine(line, inputs), inputs),
    );
    expect(r.disagreements(), isEmpty, reason: r.disagreements().join('; '));
  });

  test('the slab sheet agrees with itself', () {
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
      fcu: 30,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    )!;
    final r = SlabPdfReport(
      lang: DocLang.english,
      projectName: 'Default model (demo)',
      revision: 'A',
      date: DateTime(2026, 12, 21),
      inputs: inputs,
      design: d,
    );
    expect(r.disagreements(), isEmpty, reason: r.disagreements().join('; '));
  });

  test('the column sheet agrees with itself', () {
    final design = workbookDesign(const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 400));
    for (final g in design.groups) {
      final r = ColumnPdfReport(
        lang: DocLang.english,
        projectName: 'Default model (demo)',
        revision: 'A',
        date: DateTime(2026, 12, 21),
        config: design.config,
        group: g,
      );
      expect(
        r.disagreements(),
        isEmpty,
        reason: '${g.code}: ${r.disagreements().join('; ')}',
      );
    }
  });
}
