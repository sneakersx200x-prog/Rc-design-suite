import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/beam_loads.dart';
import 'package:monsha/building_model.dart';
import 'package:monsha/column_engine.dart';
import 'package:monsha/line_frame.dart';

// His per-floor column reaction is the frame's support reaction times the
// beam's own reaction correction factor (Beams!AE), a load-pattern ratio. These
// hold the factor to its own definition, hold the reaction to the factor, and
// record where the app's own geometry lands against his two values.

void main() {
  final model = BuildingModel();

  test('the factor is the ratio of its own loads, not a constant', () {
    for (final line in model.beamLines) {
      final d = designBeamLineWithLoads(model, line);
      final dead = d.designLoadKNm - d.slabLoadKNm;
      expect(d.reactionFactor,
          closeTo((dead + d.shearLoadKNm) / (dead + d.slabLoadKNm), 1e-12),
          reason: '${line.name}: (dead + Q) / (dead + P)');
      expect(d.reactionFactor, lessThanOrEqualTo(1.0),
          reason: '${line.name}: Q is the lower of the two panel loads');
      expect(d.reactionFactor, greaterThan(0.5),
          reason: '${line.name}: a factor near zero would mean a wrong term');
    }
  });

  test('his two factors, from this model\'s own geometry', () {
    // Beams!AE14 = 0.769316 and AE56 = 0.888881 in build357. His dead part is
    // his own beam self weight, so a small difference is expected and is
    // reported, not tuned away.
    final x2 = designBeamLineWithLoads(
        model, model.beamLines.firstWhere((l) => l.name == 'X2'));
    final y3 = designBeamLineWithLoads(
        model, model.beamLines.firstWhere((l) => l.name == 'Y3'));
    expect(x2.reactionFactor, closeTo(0.769316, 0.005));
    expect(y3.reactionFactor, closeTo(0.888881, 0.005));
  });

  test('the column reaction carries both factors', () {
    final design = modelColumnDesign(model);
    for (final g in design.groups) {
      // Every group of one location carries the same per-floor reaction.
      expect(g.reactionKN, greaterThan(0));
    }
    // C8 sits on X2 and Y3, the interior lines.
    final x2 = solveLineFrame(
        model, model.beamLines.firstWhere((l) => l.name == 'X2'));
    final y3 = solveLineFrame(
        model, model.beamLines.firstWhere((l) => l.name == 'Y3'));
    final fx = designBeamLineWithLoads(
            model, model.beamLines.firstWhere((l) => l.name == 'X2'))
        .reactionFactor;
    final fy = designBeamLineWithLoads(
            model, model.beamLines.firstWhere((l) => l.name == 'Y3'))
        .reactionFactor;
    final c8 = design.groups.firstWhere((g) => g.code == 'C8-G1');
    expect(c8.reactionKN,
        closeTo(x2.columnAxialKN[2].abs() * fx + y3.columnAxialKN[1].abs() * fy,
            1e-6));
  });
}
