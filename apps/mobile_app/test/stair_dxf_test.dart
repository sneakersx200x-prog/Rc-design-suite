import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/dxf/stair_dxf.dart';
import 'package:astruct/stair_bars.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_space.dart';
import 'package:astruct/report/stair_pdf.dart';
import 'package:astruct/report/doc_l10n.dart';

import 'dxf_guard.dart';

// The stair sheet: the flight drawn from the engine's own numbers, the bars as
// the engine's calls, and the same rounded values the stair screen prints.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final input = const StairInput(fy: 400, fcu: 25, coverMm: 20);
  final design = StairEngine.run(input);
  final doc = StairDxf(
    input: input,
    design: design,
    projectName: 'Test project',
    date: DateTime(2026, 12, 23),
  ).build();
  final text = doc.toDxf();

  test('every bar the model draws as a circle is a CIRCLE in the file', () {
    // The guard for the shape the model could not draw: a bar cut across its
    // axis is a circle, and the file a shop opens has to carry it. A view whose
    // circles are drawn on the screen and dropped by the writer would leave a
    // sheet with no steel on it and nothing to say so.
    final sheets = StairDrawing.sheets(
      StairDetailer.detail(
        spaceInput: const StairSpaceInput(),
        base: input,
        space: StairSpaceSolver.solve(const StairSpaceInput()),
      ),
    );
    final model = sheets.section.circles.length + sheets.detail.circles.length;
    expect(model, greaterThan(0), reason: 'the section draws its bars');
    final inFile = RegExp(r'\nCIRCLE\n').allMatches(text).length;
    expect(inFile, greaterThanOrEqualTo(model));
  });

  test('the PDF draws every bar the model puts in a circle', () async {
    // The DXF guard above is the file a shop opens; this is the sheet a person
    // reads. The PDF prints its sections lengthwise, so the only view on it
    // that cuts a bar across its axis is DETAIL A: the model says how many
    // circles that view carries, and the sheet has to draw every one.
    final detail = StairDetailer.detail(
      spaceInput: const StairSpaceInput(),
      base: input,
      space: StairSpaceSolver.solve(const StairSpaceInput()),
    );
    final model = StairDrawing.sheets(detail).detail.circles.length;
    expect(model, greaterThan(0), reason: 'the detail draws its bars');
    final bytes = await StairPdfReport(
      lang: DocLang.english,
      projectName: 'test',
      revision: 'A',
      date: DateTime(2026, 1, 1),
      detail: detail,
    ).build();
    expect(bytes, isNotEmpty);
    expect(stairPdfCirclesDrawn, model);
  });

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
      design.asMinPerMetreMm2,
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
    const shallow = StairInput(fy: 400, fcu: 25, coverMm: 20, thicknessMm: 150);
    final shallowDoc = StairDxf(
      input: shallow,
      design: StairEngine.run(shallow),
      projectName: 'Test project',
    ).build().toDxf();
    expect(shallowDoc, contains('TOP MESH: none'));

    const deep = StairInput(fy: 400, fcu: 25, coverMm: 20, thicknessMm: 180);
    final deepDesign = StairEngine.run(deep);
    expect(deepDesign.topMesh, greaterThan(0));
    final deepDoc = StairDxf(
      input: deep,
      design: deepDesign,
      projectName: 'Test project',
    ).build().toDxf();
    expect(deepDoc, contains('TOP MESH: phi 8 @'));
  });

  test('every bar call on the sheet carries the area it was made for', () {
    // The bracket beside a call is read as what the call provides, so the call
    // has to provide at least the design's area - and the sheet has to print
    // the provided number, not the required one.
    final calls = <StairBarCall>[
      StairBars.main(input, design),
      StairBars.distribution(input, design),
      ?StairBars.topMesh(input, design),
      ?StairBars.overSupports(input, design),
    ];
    for (final c in calls) {
      expect(
        c.satisfiesDesign,
        isTrue,
        reason:
            '${c.what}: ${c.call} provides '
            '${c.providedMm2.toStringAsFixed(1)} for '
            '${c.fromAreaMm2.toStringAsFixed(1)} mm2/m',
      );
      expect(
        text,
        contains(c.providedMm2.toStringAsFixed(0)),
        reason: '${c.what} prints the area it provides',
      );
    }
  });

  test('a spacing rounded up would have been short, and is not used', () {
    // phi 8 at 125 provides 402 for a design asking 452; the call must be the
    // tighter one.
    final dist = StairBars.distribution(input, design);
    expect(dist.spacingMm, 100);
    expect(dist.providedMm2, greaterThanOrEqualTo(dist.fromAreaMm2));
    expect(spacingFor(452, 8, capMm: 300), 100);
    expect(spacingFor(0, 8, capMm: 300), 300);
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
