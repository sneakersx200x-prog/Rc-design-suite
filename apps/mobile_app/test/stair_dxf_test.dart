import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/dxf/stair_dxf.dart';
import 'package:astruct/stair_bars.dart';
import 'package:astruct/stair_engine.dart';

import 'dxf_guard.dart';

// The stair sheet: the flight drawn from the engine's own numbers, the bars as
// the engine's calls, and the same rounded values the stair screen prints.
void main() {
  final input = const StairInput();
  final design = StairEngine.run(input);
  final doc = StairDxf(
    input: input,
    design: design,
    projectName: 'Test project',
    date: DateTime(2026, 12, 23),
  ).build();
  final text = doc.toDxf();

  test('the sheet prints the numbers the stair screen prints', () {
    // The screen formats these with the same expressions; a sheet that rounds
    // differently would be a second design on paper.
    expect(text, contains(design.thetaDeg.toStringAsFixed(2)));
    expect(text, contains(design.clearSpanM.toStringAsFixed(3)));
    expect(text, contains(design.spanM.toStringAsFixed(3)));
    expect(text, contains(design.factoredKnm2.toStringAsFixed(3)));
    expect(text, contains(design.momentKnmPerM.toStringAsFixed(3)));
    for (final v in [
      design.minThicknessMm,
      design.effectiveDepthMm,
      design.asRequired,
      design.asMin,
      design.asProvided,
      design.spacingMm,
      design.distribution,
      design.bottomAtSupports,
    ]) {
      expect(text, contains(v.toStringAsFixed(0)), reason: '$v mm');
    }
  });

  test('the main call is the engine spacing, not one this file chose', () {
    final main = StairBars.main(input, design);
    expect(main.diaMm, input.barMm);
    expect(main.spacingMm, design.spacingMm);
    expect(text, contains(main.call));
  });

  test('a deep waist gets a top mesh and a shallow one does not', () {
    const shallow = StairInput(thicknessMm: 150);
    final shallowDoc = StairDxf(
      input: shallow,
      design: StairEngine.run(shallow),
      projectName: 'Test project',
    ).build().toDxf();
    expect(shallowDoc, contains('TOP MESH: none'));

    const deep = StairInput(thicknessMm: 180);
    final deepDesign = StairEngine.run(deep);
    expect(deepDesign.topMesh, greaterThan(0));
    final deepDoc = StairDxf(
      input: deep,
      design: deepDesign,
      projectName: 'Test project',
    ).build().toDxf();
    expect(deepDoc, contains('TOP MESH: phi 8 @'));
  });

  test('the stair sheet passes the guard', () {
    final problems = sheetProblems(text, name: 'stair');
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('the stair sheet is a whole file, written for the eye', () {
    expect(text, contains('AC1021'));
    expect(text, contains('EOF'));
    final dir = Directory('/tmp/astruct-dxf');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('${dir.path}/stair.dxf').writeAsStringSync(text);
  });
}
