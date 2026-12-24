import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/dxf/column_dxf.dart';
import 'package:astruct/dxf/wall_dxf.dart';
import 'package:astruct/wall_engine.dart';
import 'package:astruct/walls_screen.dart';

import 'wall_fixture.dart';

// The wall DXF against the design: the wall's own thickness, length and height,
// and the steel it needs, with the sheet saying that the bar call is not the
// engine's to make.
void main() {
  test('the wall DXF carries the design it was drawn from', () {
    final design = designWalls(demoWalls, demoWallConfig);
    final wall = design.first;
    final doc = WallDxf(
      wall: wall,
      projectName: 'Test project',
      date: DateTime(2026, 12, 23),
    ).build();
    final text = doc.toDxf();

    final out = Directory('/tmp/astruct-dxf');
    if (!out.existsSync()) out.createSync(recursive: true);
    File('${out.path}/wall-${wall.input.id}.dxf').writeAsStringSync(text);

    expect(text.contains(DxfLayers.concrete), isTrue);
    expect(text.contains(r'$INSUNITS'), isTrue);
    expect(text.contains((wall.input.t ?? 0).toStringAsFixed(0)), isTrue);
    expect(text.contains((wall.input.length ?? 0).toStringAsFixed(0)), isTrue);
    expect(text.contains((wall.input.height ?? 0).toStringAsFixed(0)), isTrue);
    // The sheet states that no bar is chosen, rather than implying one.
    expect(text.contains('chooses no diameter'), isTrue);
  });
}
