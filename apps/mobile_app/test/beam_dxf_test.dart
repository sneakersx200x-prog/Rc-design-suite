import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_bars.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/column_dxf.dart';

import 'fixtures/his_project.dart';

// The beam DXF against the design it was drawn from: the section on the sheet
// is the section the engine chose, the span is the span in the model, and the
// links are the design's own spacing.
void main() {
  test('the beam DXF carries the design it was drawn from', () {
    final model = hisProject().model;
    final line = model.beamLines.first;
    final design = designBeamLineWithLoads(model, line);

    final doc = BeamDxf(
      line: line,
      design: design.design,
      inputs: design.inputs,
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build();
    final text = doc.toDxf();

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);
    File('${out.path}/beam-${line.name}.dxf').writeAsStringSync(text);

    // The layers, the units, the frame.
    for (final layer in [
      DxfLayers.concrete,
      DxfLayers.bars,
      DxfLayers.links,
      DxfLayers.dims,
    ]) {
      expect(text.contains(layer), isTrue, reason: '$layer is declared');
    }
    expect(text.contains(r'$INSUNITS'), isTrue);

    // The numbers on the sheet are the design's numbers.
    final b = design.design.widthMm.toStringAsFixed(0);
    final h = design.design.depthMm.toStringAsFixed(0);
    expect(text.contains('$b x $h'), isTrue, reason: 'the section is $b x $h');
    expect(
      text.contains(design.design.stirrupSpacingMm.toStringAsFixed(0)),
      isTrue,
      reason: 'the link spacing is the design spacing',
    );
    expect(
      text.contains(design.design.asPosMm2.toStringAsFixed(0)),
      isTrue,
      reason: 'the bottom steel is the design steel',
    );

    // The bars are the ones the steel needs, not a tidy layout: every bar the
    // call names is on the sheet and in the section.
    final call = BeamBarCall.of(design.design, design.inputs);
    expect(
      text.contains(call.bottom.label),
      isTrue,
      reason: 'bottom ${call.bottom.label}',
    );
    expect(
      text.contains(call.top.label),
      isTrue,
      reason: 'top ${call.top.label}',
    );
    expect(
      call.bottom.providedMm2,
      greaterThanOrEqualTo(call.bottom.requiredMm2),
      reason: 'the bars drawn carry at least the steel designed',
    );
    expect(call.top.providedMm2, greaterThanOrEqualTo(call.top.requiredMm2));

    // The span dimension measures the model's own span.
    final span = line.beams.first.spanM * 1000;
    expect(text.contains(span.toStringAsFixed(0)), isTrue);
  });
}
