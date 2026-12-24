import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/analysis_for_model.dart';
import 'package:astruct/building_model.dart';

// The Analysis module shows the frames the columns are designed on. What it
// must never do is show a frame that does not balance: the load put on it and
// the reactions it gives back have to agree, on every line.
void main() {
  test('every line has a frame, and every frame balances', () {
    final model = BuildingModel();
    final lines = analysisForModel(model).lines;
    expect(lines.length, model.beamLines.length);
    expect(lines.map((l) => l.name), model.beamLines.map((l) => l.name));
    for (final line in lines) {
      final f = line.frame;
      expect(f.storeys, model.floors);
      expect(
        f.totalLoadKN,
        greaterThan(0),
        reason: '${line.name} carries load',
      );
      expect(
        (f.totalReactionKN - f.totalLoadKN).abs(),
        lessThan(1e-6 * (f.totalLoadKN.abs() + 1)),
        reason:
            '${line.name}: load ${f.totalLoadKN} against reactions '
            '${f.totalReactionKN}',
      );
      expect(f.columnTopMomentsKNm, isNotEmpty);
      expect(f.beamEndMomentsKNm, isNotEmpty);
      // Hogging is negative, so the comparison is on magnitudes.
      final worstBeam = f.beamEndMomentsKNm
          .map((e) => e.abs())
          .reduce((a, b) => a > b ? a : b);
      final worstColumn = f.columnTopMomentsKNm
          .map((e) => e.abs())
          .reduce((a, b) => a > b ? a : b);
      expect(worstColumn, lessThanOrEqualTo(worstBeam + 1e-9));
    }
  });
}
