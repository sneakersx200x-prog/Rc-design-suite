import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/bar_schedules.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/dxf/beam_dxf.dart';
import 'package:astruct/dxf/column_dxf.dart';

import 'fixtures/his_project.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

// The beam DXF against the design it was drawn from: the section on the sheet
// is the section the engine chose, the span is the span in the model, and the
// links are the design's own spacing.
void main() {
  // The project's grades, set once. The app has no fallback for f_cu and f_y:
  // it was removed on purpose, because a design on grades nobody entered is a
  // design for another building. A test that wants a designed element has to
  // give the project its grades.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  test('the beam DXF carries the design it was drawn from', () {
    final model = hisProject().model;
    final line = model.beamLines.first;
    final design = designBeamLineWithLoads(model, line)!;

    final doc = BeamDxf(
      line: line,
      design: design.design,
      inputs: design.inputs,
      calls: drawnBeamCalls(
        beamElementSchedules(model, line, design, nominalMaxAggMm: 20).first,
      ),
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

    // The call on the sheet is the bar schedule's call, not a second one worked
    // out here: this test used to assert the drawing's own layout (3 phi 16 and
    // 4 phi 16 on this beam) while the schedule printed 7Ø10 and 2Ø22 for the
    // same member. One member, one call, and the table decides it.
    final element = beamElementSchedules(
      model,
      line,
      design,
      nominalMaxAggMm: 20,
    ).first;
    final calls = drawnBeamCalls(element);
    expect(
      text.contains(calls.bottomLabel),
      isTrue,
      reason: 'bottom ${calls.bottomLabel} is what the schedule prints',
    );
    expect(
      text.contains(calls.topLabel),
      isTrue,
      reason: 'top ${calls.topLabel} is what the schedule prints',
    );
    expect(calls.bottomCount, greaterThan(0));
    expect(calls.topCount, greaterThan(0));

    // The span dimension measures the model's own span.
    final span = line.beams.first.spanM * 1000;
    expect(text.contains(span.toStringAsFixed(0)), isTrue);
  });
}
