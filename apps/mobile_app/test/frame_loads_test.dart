import 'package:flutter_test/flutter_test.dart';
import 'package:monsha/building_model.dart';
import 'package:monsha/frame_loads.dart';
import 'package:monsha/load_model.dart';

void main() {
  final model = BuildingModel();
  const inputs = FrameLoadInputs();

  test('every beam of the grid gets its own line, each load separate', () {
    final r = computeFrameLoads(model, inputs);
    // 3 X lines x 3 spans + 4 Y lines x 2 spans
    expect(r.lines.length, 17);
    final x1 = r.lines.firstWhere((l) => l.name == 'X1-1');
    expect(x1.tributaryWidthM, closeTo(3.0, 1e-9));
    // His own dead: slab self weight 3.500 + SDL 3.395 = 6.895 kN/m2, on the
    // 3.0 m tributary. The frame no longer carries a second set of loads.
    expect(x1.slabDeadKnm, closeTo(3.0 * 6.895, 1e-9));
    expect(x1.wallKnm, closeTo(11.024, 1e-9));
    expect(x1.liveKnm, closeTo(3.0 * 2.0, 1e-9));
    // An interior line carries both sides and has no wall.
    final x2 = r.lines.firstWhere((l) => l.name == 'X2-1');
    expect(x2.tributaryWidthM, closeTo(6.0, 1e-9));
    expect(x2.wallKnm, 0);
  });

  test('the frame is loaded from the same load model as the beams', () {
    // One load model: the factored areal figure the beams design on and the
    // frame's dead and live are the same numbers.
    const loads = LoadModel();
    final r = computeFrameLoads(model, FrameLoadInputs.fromLoads(loads));
    final x1 = r.lines.firstWhere((l) => l.name == 'X1-1');
    expect(loads.factoredKnm2, closeTo(12.853, 1e-9));
    // The slab line is the unfactored dead on its own tributary.
    expect(x1.slabDeadKnm, closeTo(3.0 * loads.totalDeadKnm2, 1e-9));
    // Factored: the whole dead line at 1.4 plus the live at 1.6, nothing else.
    expect(
        x1.factoredKnm(FrameLoadInputs.fromLoads(loads)),
        closeTo(1.4 * x1.deadKnm + 1.6 * x1.liveKnm, 1e-9));
  });

  test('dead and live are combined with the factors that are shown', () {
    final r = computeFrameLoads(model, inputs);
    final l = r.lines.first;
    final expected = 1.4 * l.deadKnm + 1.6 * l.liveKnm;
    expect(l.factoredKnm(inputs), closeTo(expected, 1e-9));
    // Changing a factor changes the result, so the factors are live inputs.
    final heavier = computeFrameLoads(model, inputs.copyWith(liveFactor: 1.5));
    expect(heavier.lines.first.factoredKnm(heavier.inputs),
        lessThan(l.factoredKnm(inputs)));
  });

  test('joint loads are the half-span reactions that meet at the joint', () {
    final r = computeFrameLoads(model, inputs);
    expect(r.joints.length, 12);
    final corner = r.joints.firstWhere((j) => j.name == 'J1-1');
    final x = r.lines.firstWhere((l) => l.name == 'X1-1');
    final y = r.lines.firstWhere((l) => l.name == 'Y1-1');
    expect(corner.loadKN, closeTo(x.endReactionKN(inputs) + y.endReactionKN(inputs), 1e-9));
    // A corner carries less than the heaviest interior joint.
    expect(corner.loadKN, lessThan(r.heaviestJoint!.loadKN));
  });

  test('every editable load reaches the numbers', () {
    final base = computeFrameLoads(model, inputs);
    final moreLive = computeFrameLoads(model, inputs.copyWith(liveKnm2: 3.0));
    expect(moreLive.totalFactoredKnm, greaterThan(base.totalFactoredKnm));
    final noWall = computeFrameLoads(model, inputs.copyWith(wallKnm: 0));
    expect(noWall.totalDeadKnm, lessThan(base.totalDeadKnm));
  });
}
