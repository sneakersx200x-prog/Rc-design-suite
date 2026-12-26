// The plan sheet as a DXF: read back, not merely produced.
//
// A file that was written is not evidence. This parses the group codes back out
// of the text with the same parser the other DXF guards use, and looks for every
// claim the sheet makes: the units, the layers, one closed outline per wall, a
// square per column, a crossed box per hole, the two overall dimensions, and the
// title.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Offset;

import 'package:astruct/dxf/plan_dxf.dart';
import 'package:astruct/plan_editor/plan_doc.dart';

import 'dxf_guard.dart';

PlanDoc _doc() => PlanDoc.empty
    .addWall(const Offset(0, 0), const Offset(6, 0), thicknessM: 0.25)
    .addWall(const Offset(6, 0), const Offset(6, 4), thicknessM: 0.25)
    .addWall(const Offset(6, 4), const Offset(0, 4), thicknessM: 0.25)
    .addWall(const Offset(0, 4), const Offset(0, 0), thicknessM: 0.25)
    .addColumn(const Offset(3, 2), sizeM: 0.4)
    .addOpening(const Offset(1, 3), const Offset(2.5, 4));

void main() {
  final text = PlanDxf(
    doc: _doc(),
    projectName: 'Test project',
    date: DateTime(2026, 12, 26),
  ).build().toDxf();

  test('the file is a millimetre drawing a reader can open', () {
    final pairs = dxfPairs(text);
    expect(pairs, isNotEmpty);
    final values = pairs.map((p) => p.$2.trim()).toList();
    expect(
      values,
      contains('AC1021'),
      reason: 'not the UTF-8 DXF: an Arabic name would not survive',
    );
    final at = values.indexOf(r'$INSUNITS');
    expect(at, greaterThan(-1), reason: 'no unit header');
    expect(values[at + 1], '4', reason: 'the drawing is not in millimetres');
  });

  test('the layers say what each line is', () {
    final layers = dxfLayers(text);
    for (final name in ['CONCRETE', 'DIM', 'TEXT', 'TITLE', 'OPENING']) {
      expect(
        layers.containsKey(name),
        isTrue,
        reason:
            'no $name layer: the file is there but a reader cannot tell '
            'what is what',
      );
    }
  });

  test('every wall is a closed outline at its own thickness', () {
    final entities = dxfEntities(text);
    final walls = entities
        .where((e) => e.type == 'LWPOLYLINE' && e.layer == 'CONCRETE')
        .length;
    expect(walls, 4, reason: 'four walls were drawn, $walls are on the sheet');
    // 250 mm thick, on the wall drawn along y = 0: the sheet holds the axes'
    // 900 mm of overshoot, so that wall's own y is 4900 and its two faces are
    // at 4775 and 5025.
    expect(text, contains('4775.0'));
    expect(text, contains('5025.0'));
  });

  test('the column and the hole are drawn as themselves', () {
    final entities = dxfEntities(text);
    expect(
      entities
          .where((e) => e.type == 'LWPOLYLINE' && e.layer == 'COLUMN')
          .length,
      1,
      reason: 'the column is not on its own layer',
    );
    final opening = entities.where((e) => e.layer == 'OPENING').toList();
    // The box plus its two diagonals.
    expect(
      opening.length,
      greaterThanOrEqualTo(3),
      reason:
          'the hole is a box with no cross: a rectangle with no cross is '
          'a shaft, not a hole',
    );
  });

  test('the two numbers that set the building out are dimensions', () {
    final dims = dxfEntities(text).where((e) => e.type == 'DIMENSION').length;
    expect(dims, 2, reason: 'expected width and depth, got $dims');
    // The two numbers are the building's own, not the sheet's: the axes reach
    // 900 mm past it, and a dimension that measured the overshoot would set the
    // building out 1.8 m too wide. The measured span is in the dimension's own
    // definition points, so that is what is read.
    final pairs = dxfPairs(text);
    final spans = <double>[];
    for (var i = 0; i < pairs.length; i++) {
      if (pairs[i].$1 != 0 || pairs[i].$2.trim() != 'DIMENSION') continue;
      double? x13, x14, y13, y14;
      for (var j = i + 1; j < pairs.length && pairs[j].$1 != 0; j++) {
        final c = pairs[j].$1, v = double.tryParse(pairs[j].$2.trim());
        if (c == 13) x13 = v;
        if (c == 14) x14 = v;
        if (c == 23) y13 = v;
        if (c == 24) y14 = v;
      }
      final dx = (x14! - x13!).abs();
      final dy = (y14! - y13!).abs();
      spans.add(dx > dy ? dx : dy);
    }
    expect(spans..sort(), [4000.0, 6000.0]);
  });

  test('the title says which floor, which project and which date', () {
    expect(text, contains('PLAN · LEVEL 1'));
    expect(text, contains('Test project'));
    expect(text, contains('2026-12-26'));
    expect(text, contains('All dimensions in mm'));
  });

  test('an empty floor still makes a file', () {
    final empty = PlanDxf(doc: PlanDoc.empty, projectName: 'p').build().toDxf();
    expect(empty.length, greaterThan(1000));
    expect(empty, contains('PLAN · LEVEL 1'));
  });
}
