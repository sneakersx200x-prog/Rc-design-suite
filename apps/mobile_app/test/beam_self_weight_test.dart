// A beam's own weight has one law, and the frame and the chain both read it.
//
// The frame carried `beamWidth x beamDepthM x 25` for every line: the deepest
// line's depth applied to all seven, with no slab deducted. On the building the
// app opens on that is 406.9 kN of beam a floor where the chain carries
// 252.375 - and every joint load and column moment in the frame sits on the
// frame's number.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/frame_loads.dart';

import 'app_frame.dart';

void main() {
  setUp(() {
    AppState.instance.project = null;
  });

  /// The building the app opens on, with the loads and the two grades the beam
  /// design needs to size each line.
  void enterEverything() {
    final p = AppState.instance.startProjectIfNone('beam weight');
    enterLoads();
    enterCover();
    p
      ..setValue('slab', 'fcu', 30.0)
      ..setValue('slab', 'fy', 400.0);
  }

  test('the frame weighs the beams exactly what the chain weighs', () {
    enterEverything();
    final m = AppState.instance.model;
    final inputs = FrameLoadInputs.ofLoads(m.loads);
    expect(inputs, isNotNull);
    final frame = computeFrameLoads(m, inputs!);
    final chain = AppState.instance.loadChain;

    var total = 0.0;
    for (final l in frame.lines) {
      total += l.selfWeightKnm * l.spanM;
    }
    // Not "close to": the same law, the same lines, the same depths. A frame
    // that weighs the beams differently from the chain is a frame whose joints
    // carry a number the footings never see.
    expect(total, closeTo(chain.beamWeightKN, 1e-9));
    expect(total, greaterThan(0));
  });

  test('two lines of different depths do not weigh the same', () {
    enterEverything();
    final m = AppState.instance.model;
    final depths = m.beamDepthPerLineM;
    expect(depths.length, greaterThan(1));
    final shallow = depths.entries.reduce((a, b) => a.value <= b.value ? a : b);
    final deep = depths.entries.reduce((a, b) => a.value >= b.value ? a : b);
    expect(shallow.value, lessThan(deep.value));
    expect(
      m.beamSelfWeightKnm(shallow.key, depthPerLineM: depths),
      lessThan(m.beamSelfWeightKnm(deep.key, depthPerLineM: depths)),
    );
    // And the slab is deducted: the weight is the net section, not the full
    // depth, because the floor already carries the slab's own concrete.
    final net = deep.value - m.slabThicknessM;
    expect(
      m.beamSelfWeightKnm(deep.key, depthPerLineM: depths),
      closeTo(m.beamWidthM * net * 25.0, 1e-9),
    );
  });
}
