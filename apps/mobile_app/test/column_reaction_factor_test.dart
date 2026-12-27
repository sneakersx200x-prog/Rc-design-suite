import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';

// His per-floor column reaction is the frame's support reaction times the
// beam's own reaction correction factor (Beams!AE), a load-pattern ratio. These
// hold the factor to its own definition, hold the reaction to the factor, and
// record where the app's own geometry lands against his two values.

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

  test('the factor is the ratio of its own loads, not a constant', () {
    for (final line in model.beamLines) {
      final d = designBeamLineWithLoads(model, line)!;
      final dead = d.designLoadKNm - d.slabLoadKNm;
      expect(
        d.reactionFactor,
        closeTo((dead + d.shearLoadKNm) / (dead + d.slabLoadKNm), 1e-12),
        reason: '${line.name}: (dead + Q) / (dead + P)',
      );
      expect(
        d.reactionFactor,
        lessThanOrEqualTo(1.0),
        reason: '${line.name}: Q is the lower of the two panel loads',
      );
      expect(
        d.reactionFactor,
        greaterThan(0.5),
        reason: '${line.name}: a factor near zero would mean a wrong term',
      );
    }
  });

  test('his two factors, from this model\'s own geometry', () {
    // Beams!AE14 = 0.769316 and AE56 = 0.888881 in build357. His dead part is
    // his own beam self weight, so a small difference is expected and is
    // reported, not tuned away.
    final x2 = designBeamLineWithLoads(
      model,
      model.beamLines.firstWhere((l) => l.name == 'X2'),
    )!;
    final y3 = designBeamLineWithLoads(
      model,
      model.beamLines.firstWhere((l) => l.name == 'Y3'),
    )!;
    expect(x2.reactionFactor, closeTo(0.769316, 0.005));
    expect(y3.reactionFactor, closeTo(0.888881, 0.005));
  });

  test('the factor is what the reaction is scaled by, not a display value', () {
    // The reaction is the beam's own envelope times the factor, so changing the
    // factor changes the reaction. Held here by recomputing both.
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
    final c8 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    final raw =
        reactionEnvelope(x2, dx.designLoadKNm)[2] +
        reactionEnvelope(y3, dy.designLoadKNm)[1];
    expect(
      c8.reactionKN,
      lessThan(raw),
      reason: 'both factors are below 1, so they must take the reaction down',
    );
    expect(
      c8.reactionKN,
      closeTo(
        reactionEnvelope(x2, dx.designLoadKNm)[2] * dx.reactionFactor +
            reactionEnvelope(y3, dy.designLoadKNm)[1] * dy.reactionFactor,
        1e-6,
      ),
    );
  });
}
