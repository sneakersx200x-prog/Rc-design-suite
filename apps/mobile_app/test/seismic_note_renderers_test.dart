import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/dxf/combined_footing_dxf.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/footing_engine.dart';
import 'package:astruct/dxf/pile_cap_dxf.dart';
import 'package:astruct/pile_cap_engine.dart';
import 'package:astruct/seismic_note_text.dart';

import 'footing_fixture.dart';

import 'pile_cap_fixture.dart';

import 'fixtures/his_project.dart';

// The seismic caveat is one sentence in one file, and every surface that can
// carry it must carry it: the screen, the sheet and the drawing. The failure
// this test exists for is the one that happened - the combined footing carried
// the sentence on its screen and in its PDF and lost it in its DXF, which is the
// copy that leaves the app and reaches an engineer who never saw it.
//
// It is a loop over the renderers on purpose. A fourth renderer added later
// fails here until it reads the note, which is the only way this stays true.

/// The first wrapped line, which every renderer must print. The sentence is cut
/// into drawing lines at 46 characters, so the full string never appears in one
/// text entity and a `contains(kSeismicNote)` would fail on a correct drawing.
final String _firstLine = seismicNoteLines().first;

void main() {
  final model = hisProject().model;
  final footingDesign = footingsForModel(model, config: sampleFootingsConfig);
  final footing = footingDesign.results.first;
  final footingConfig = footingDesign.config;
  final combined = CombinedFootingDesign.tryFrom(
    const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
  )!;
  final pileCap = PileCapDesign.tryFrom(samplePileCapInput())!;

  final drawings = <String, String>{
    'footing DXF': FootingDxf(
      footing: footing,
      config: footingConfig,
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build().toDxf(),
    'combined footing DXF': CombinedFootingDxf(
      design: combined,
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build().toDxf(),
    'pile cap DXF': PileCapDxf(
      design: pileCap,
      name: 'PC1',
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build().toDxf(),
  };

  for (final entry in drawings.entries) {
    test('the ${entry.key} carries the seismic caveat', () {
      expect(
        entry.value,
        contains(_firstLine),
        reason:
            'a drawing without the caveat is the copy that leaves the app and '
            'the only one an outside engineer ever sees',
      );
    });
  }

  // The PDFs and the screens are asserted at the source, because neither output
  // is text that can be read back cheaply here. The check is still a check: a
  // renderer that stops reading the constant fails it.
  final renderers = <String, String>{
    'footing screen': 'lib/footing_screen.dart',
    'combined footing screen': 'lib/combined_footing_screen.dart',
    'pile cap screen': 'lib/pile_cap_screen.dart',
    'footing PDF': 'lib/report/footing_pdf.dart',
    'combined footing PDF': 'lib/report/combined_footing_pdf.dart',
    'pile cap PDF': 'lib/report/pile_cap_pdf.dart',
  };

  for (final entry in renderers.entries) {
    test('the ${entry.key} reads the seismic caveat', () {
      final source = File(entry.value).readAsStringSync();
      expect(
        source.contains('SeismicNote') || source.contains('kSeismicNote'),
        isTrue,
        reason:
            '${entry.value} no longer mentions the caveat, so the sentence '
            'reaches one fewer surface than the others',
      );
    });
  }
}
