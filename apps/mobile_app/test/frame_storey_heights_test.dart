import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/line_frame.dart';

// A frame whose storeys are not the same height has to be solved on the levels
// the model holds, not on one height repeated.

void main() {
  final model = BuildingModel(
    floors: 3,
    storeyHeightM: 3.0,
    storeyHeights: const [3.0, 3.6, 3.0],
  );
  final line = model.beamLines.firstWhere((l) => l.name == 'X2');
  final mesh = buildLineFrame(
    model,
    line,
    List<double>.filled(line.beams.length, 10.0),
  );

  test('the nodes stand on the levels he entered', () {
    final levels = mesh.nodes.map((n) => n.y).toSet().toList()..sort();
    expect(levels.length, model.floors + 1);
    expect(levels[0], closeTo(0.0, 1e-9));
    expect(levels[1], closeTo(3.0, 1e-9));
    expect(levels[2], closeTo(6.6, 1e-9));
    expect(levels[3], closeTo(9.6, 1e-9));
  });

  test('a column is as long as its own storey', () {
    // The solver takes every member length from its two nodes, so the column
    // length is the difference between the levels above and below it.
    final lengths = <double>[];
    for (var s = 0; s < model.floors; s++) {
      final bottom = mesh.nodes.firstWhere(
        (n) => (n.y - model.levelOf(s)).abs() < 1e-9,
      );
      final top = mesh.nodes.firstWhere(
        (n) => (n.y - model.levelOf(s + 1)).abs() < 1e-9,
      );
      lengths.add(top.y - bottom.y);
    }
    expect(lengths[0], closeTo(3.0, 1e-6));
    expect(lengths[1], closeTo(3.6, 1e-6));
    expect(lengths[2], closeTo(3.0, 1e-6));
  });

  test('a uniform building is unchanged by the change', () {
    final flat = BuildingModel();
    final flatLine = flat.beamLines.firstWhere((l) => l.name == 'X2');
    final flatMesh = buildLineFrame(
      flat,
      flatLine,
      List<double>.filled(flatLine.beams.length, 10.0),
    );
    for (final n in flatMesh.nodes) {
      final level = n.y / flat.storeyHeightM;
      expect(
        level,
        closeTo(level.roundToDouble(), 1e-9),
        reason: 'every node sits on a whole storey of the single height',
      );
    }
    final firstTwo = flatMesh.nodes.map((n) => n.y).toSet().toList()..sort();
    expect(firstTwo[1] - firstTwo[0], closeTo(flat.storeyHeightM, 1e-6));
  });
}
