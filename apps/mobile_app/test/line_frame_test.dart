import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/beam_loads.dart';
import 'package:monsha/building_model.dart';
import 'package:monsha/line_frame.dart';

// One beam line and the columns under it. The frame must carry its own load:
// what goes in comes out at the supports, and the columns take a real share of
// the joint moment, which is the number the app could not produce before.

void main() {
  final model = BuildingModel();
  final x2 = model.beamLines.firstWhere((l) => l.name == 'X2');
  final result = solveLineFrame(model, x2);

  test('the frame carries the load it is given', () {
    expect(result.totalReactionKN, closeTo(result.totalLoadKN, 1.0));
  });

  test('every column takes a moment, and none takes the whole joint', () {
    final hogging = designBeamLineWithLoads(model, x2).result.maxHogging.abs();
    expect(result.columnTopMomentsKNm.length, x2.beams.length + 1);
    for (final m in result.columnTopMomentsKNm) {
      expect(m.abs(), greaterThan(0.5), reason: 'a joint shares its moment');
      expect(m.abs(), lessThan(hogging), reason: 'the column never takes the whole hogging');
    }
  });

  test('the base moments are reported, so a footing can be designed on them', () {
    expect(result.columnBaseMomentsKNm.length, x2.beams.length + 1);
    for (final m in result.columnBaseMomentsKNm) {
      expect(m.isFinite, isTrue);
    }
  });

  test('the axial the frame gives each column is positive in compression', () {
    for (final n in result.columnAxialKN) {
      expect(n, greaterThan(0));
    }
  });
}
