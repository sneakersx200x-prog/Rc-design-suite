import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/continuous_beam.dart';

// The column axial is the beam line's own support reaction, the largest any
// load pattern can put at that column, times the beam's reaction correction
// factor. These hold the envelope to the cases it is the maximum of, and record
// where it lands against his sheet.

import 'package:astruct/app_state.dart';
import 'package:astruct/project_store.dart';

void main() {
  // The project's grades, set once: the app has no fallback for f_cu and f_y,
  // because a design on grades nobody entered belongs to another building.
  setUp(() {
    AppState.instance.project = Project(
      name: 'grades',
      modules: <String, Map<String, dynamic>>{
        'slab': <String, dynamic>{'fcu': 30, 'fy': 420},
      },
    );
  });
  tearDown(() => AppState.instance.project = null);

  final model = BuildingModel();

  test('the envelope is at least every single pattern case', () {
    final line = model.beamLines.firstWhere((l) => l.name == 'X2');
    final d = designBeamLineWithLoads(model, line)!;
    final env = reactionEnvelope(line, d.designLoadKNm);
    final n = line.beams.length;
    for (var c = 0; c < (1 << n); c++) {
      final r = ContinuousBeam([
        for (var i = 0; i < n; i++)
          BeamSpan(
            lengthM: line.beams[i].spanM,
            wKnm: ((c >> i) & 1) == 1 ? d.designLoadKNm : 0.0,
          ),
      ]).solve().reactions;
      for (var i = 0; i <= n; i++) {
        expect(
          env[i],
          greaterThanOrEqualTo(r[i].abs() - 1e-9),
          reason: 'case $c at support $i',
        );
      }
    }
  });

  test('a three-span line puts 1.2 wL on the interior support', () {
    // Two adjacent spans loaded and the third empty is the governing pattern
    // for an interior support of three equal spans, and the answer is 1.2 wL.
    // His station formula cannot produce it, which is why the app does not take
    // his envelope.
    final w = 45.993;
    final r = ContinuousBeam([
      BeamSpan(lengthM: 5, wKnm: w),
      BeamSpan(lengthM: 5, wKnm: w),
      BeamSpan(lengthM: 5, wKnm: 0),
    ]).solve().reactions;
    expect(r[1] / (w * 5), closeTo(1.2, 1e-9));
    expect(
      r.reduce((a, b) => a + b),
      closeTo(2 * w * 5, 1e-9),
      reason: 'the reactions balance the load on the two loaded spans',
    );
  });

  test('the column reaction is the envelope times the factor, both directions', () {
    final design = modelColumnDesign(
      model,
      // The project's grades, not a pair of the test's own: the beam side of
      // this comparison is designed by designBeamLineWithLoads, which reads
      // f_cu and f_y from the project (30 and 420 here, his workbook's steel).
      // A column designed on 400 against beams designed on 420 is two buildings
      // compared, and the reaction cannot match.
      const ColumnsConfig(beamMaxDepthMm: 700, nFloors: 5, fcu: 30, fy: 420),
    );
    final x2 = model.beamLines.firstWhere((l) => l.name == 'X2');
    final y3 = model.beamLines.firstWhere((l) => l.name == 'Y3');
    final dx = designBeamLineWithLoads(model, x2)!;
    final dy = designBeamLineWithLoads(model, y3)!;
    final ex = reactionEnvelope(x2, dx.designLoadKNm);
    final ey = reactionEnvelope(y3, dy.designLoadKNm);
    final c8 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    expect(
      c8.reactionKN,
      closeTo(ex[2] * dx.reactionFactor + ey[1] * dy.reactionFactor, 1e-6),
    );
  });
}
