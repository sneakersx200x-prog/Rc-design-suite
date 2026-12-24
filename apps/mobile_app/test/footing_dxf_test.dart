import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/footing_dxf.dart';
import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

import 'fixtures/his_project.dart';

// The footing DXF against the footing the engine sized: the plan is the base
// the engine chose, the bars are its spacings, and the thickness is its own.
void main() {
  test('the footing DXF carries the engine\'s footing', () {
    final model = hisProject().model;
    // The sample's config, named as the sample's: the design refuses without
    // the soil pressure, the two grades and the ratio.
    final design = footingsForModel(model, config: sampleFootingsConfig);
    final footing = design.results.first;

    final doc = FootingDxf(
      footing: footing,
      config: design.config,
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build();
    final text = doc.toDxf();

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);
    File('${out.path}/footing-${footing.code}.dxf').writeAsStringSync(text);

    expect(text.contains(DxfLayers.concrete), isTrue);
    expect(text.contains(r'$INSUNITS'), isTrue);
    // The size on the sheet is the size the engine chose, in mm.
    expect(text.contains((footing.sizeBM * 1000).toStringAsFixed(0)), isTrue);
    expect(text.contains((footing.sizeLM * 1000).toStringAsFixed(0)), isTrue);
    expect(text.contains(footing.thicknessMm.toStringAsFixed(0)), isTrue);
    expect(text.contains(footing.spacingB.toStringAsFixed(0)), isTrue);
  });
}
