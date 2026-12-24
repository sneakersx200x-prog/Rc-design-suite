import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/bar_spacing.dart';
import 'package:astruct/combined_footing_engine.dart';
import 'package:astruct/dxf/combined_footing_dxf.dart';

import 'dxf_guard.dart';

// The combined footing sheet: the engine's numbers, the plan and the section,
// and a bar call that carries at least the area it was made for.
void main() {
  final design = CombinedFootingDesign.tryFrom(
    const CombinedFootingInput(qAllKnm2: 200, fcu: 30, fy: 400),
  )!;
  final doc = CombinedFootingDxf(
    design: design,
    projectName: 'Test project',
    date: DateTime(2026, 12, 23),
  ).build();
  final text = doc.toDxf();

  test('the sheet carries the engine geometry', () {
    expect(text, contains(design.lengthMm.toStringAsFixed(0)));
    expect(text, contains(design.a1Mm.toStringAsFixed(0)));
    expect(text, contains(design.a2Mm.toStringAsFixed(0)));
    expect(text, contains(design.barsLongitudinal.toString()));
    expect(text, contains(design.barSpacingMm.toStringAsFixed(0)));
  });

  test('the longitudinal call is the engine count and spacing', () {
    final provided = design.barsLongitudinal * barAreaMm2(design.i.bottomBarMm);
    expect(
      provided + 1e-6,
      greaterThanOrEqualTo(design.asAdoptedMm2),
      reason: 'the engine counts the bars up, so the count provides the area',
    );
    expect(text, contains('${design.barsLongitudinal} phi'));
  });

  test('the transverse call provides what the engine asked for', () {
    final spacing = spacingFor(
      design.asTransverseAdoptedPerM,
      design.i.bottomBarMm,
      capMm: 300,
    );
    final provided = providedMm2PerM(design.i.bottomBarMm, spacing);
    expect(
      provided + 1e-6,
      greaterThanOrEqualTo(design.asTransverseAdoptedPerM),
      reason:
          'phi ${design.i.bottomBarMm} @ $spacing provides $provided '
          'for ${design.asTransverseAdoptedPerM}',
    );
    expect(text, contains('@ ${spacing.toStringAsFixed(0)} c/c'));
  });

  test('the footing sheet passes the guard', () {
    final problems = sheetProblems(text, name: 'combined footing');
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('the footing sheet is a whole file, written for the eye', () {
    expect(text, contains('AC1021'));
    expect(text, contains('EOF'));
    final dir = Directory('/tmp/astruct-dxf');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    File('${dir.path}/combined-footing.dxf').writeAsStringSync(text);
  });
}
