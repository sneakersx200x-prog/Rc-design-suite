// The building frame is built from the project's own grid, and the engine's
// answer is checked against equilibrium and against a closed-form limit.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';

import 'dart:math' as math;

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/influence/building_frame.dart';
import 'package:astruct/influence/frame_model.dart';
import 'package:astruct/influence/frame_solver.dart';

void main() {
  // The engines read the project's grades, and this test designs a column and a
  // beam through them: the project holds the 30/400 the assertions below name,
  // so the sections are the engines' own and not the model's placeholder.
  setUpAll(() {
    final p = AppState.instance.startProjectIfNone('building frame');
    p.setValue('slab', 'fcu', 30.0);
    p.setValue('slab', 'fy', 400.0);
  });
  tearDownAll(() => AppState.instance.project = null);

  final building = BuildingModel(
    xSpans: const [5, 5, 5],
    ySpans: const [6, 6],
    floors: 3,
    storeyHeightM: 3.0,
  );

  test('the geometry is the project grid: nodes, levels, bays', () {
    final f = buildBuildingFrame(building, axis: 'X', lineIndex: 0);
    // 4 column lines × (3 floors + base) = 16 nodes
    expect(f.model.nodes.length, 16);
    expect(f.spanTotal, closeTo(15, 1e-9));
    expect(f.heightM, closeTo(9, 1e-9));
    // the top level sits at 3 × 3.0 m
    expect(
      f.model.nodes.map((n) => n.y).reduce((a, b) => a > b ? a : b),
      closeTo(9, 1e-9),
    );
    expect(f.bays, [5, 5, 5]);
  });

  test('the frame carries the model load and the reactions add up', () {
    final f = buildBuildingFrame(building, axis: 'X');
    final s = solveFrame(f.model);
    expect(s.ok, isTrue, reason: s.error);
    final sum = s.reactions.values.map((r) => r.$2).reduce((a, b) => a + b);
    expect(sum, closeTo(f.perFloorKN * f.floors, 1e-6));
    expect(s.globalResidual, lessThan(1e-6));
  });

  test('the sections are the engines\' own, not a placeholder', () {
    final f = buildBuildingFrame(building, axis: 'X', lineIndex: 0);
    // the column engine's own group-1 size at this column
    final cfg = ColumnsConfig(beamMaxDepthMm: 700, 
      fcu: 30,
      fy: 400,
      nFloors: 3,
      hGroundM: 3.0,
      hTypicalM: 3.0,
    );
    final design = modelColumnDesign(building, cfg);
    final k = building.columns.indexWhere((c) => c.i == 0 && c.j == 0);
    final g1 = design.byLocation[k].firstWhere((r) => r.group == 1);
    expect(f.columnSections[0][0].bMm, g1.bMm);
    expect(f.columnSections[0][0].hMm, g1.hMm);
    // the beam engine's own depth for this line
    final line = building.beamLines.firstWhere((l) => l.name == 'X1');
    final bd = designBeamLineWithLoads(building, line)!.design;
    expect(f.beamSection.hMm, bd.depthMm);
    expect(f.beamSection.bMm, bd.widthMm);
    // and the frame's EI is b·h³/12 of those millimetres
    final m = f.model.members.firstWhere((m) => m.label == 'C1-1');
    expect(
      m.ei,
      closeTo(
        bd.widthMm * 0 +
            f.columnSections[0][0].bM *
                math.pow(f.columnSections[0][0].hM, 3) /
                12,
        1e-12,
      ),
    );
  });

  test(
    'the base is fixed: a fixed base carries a moment, a pinned one does not',
    () {
      final fixed = solveFrame(
        buildBuildingFrame(building, baseSupport: FrameSupport.fixed).model,
      );
      final pinned = solveFrame(
        buildBuildingFrame(building, baseSupport: FrameSupport.pin).model,
      );
      final fixedM = fixed.reactions.values
          .map((r) => r.$3.abs())
          .reduce((a, b) => a + b);
      final pinnedM = pinned.reactions.values
          .map((r) => r.$3.abs())
          .reduce((a, b) => a + b);
      expect(fixedM, greaterThan(1));
      expect(pinnedM, lessThan(1e-6));
    },
  );

  test('the girder stiffness converges to the closed form H·h/2', () {
    // The classic H·h/2 assumes a girder rigid in bending AND axially. Make the
    // girder stiffer in steps and record the gap: it must shrink every time.
    final gaps = <String, double>{};
    for (final k in [1.0, 10.0, 100.0, 1000.0]) {
      final m = FrameModel(
        nodes: const [
          FrameNode(0, 0),
          FrameNode(6, 0),
          FrameNode(0, 4),
          FrameNode(6, 4),
        ],
        members: [
          const FrameMember(0, 2, ea: 0.25, ei: 0.005),
          const FrameMember(1, 3, ea: 0.25, ei: 0.005),
          FrameMember(2, 3, ea: 0.25 * k, ei: 0.005 * k),
        ],
        supports: const {0: FrameSupport.pin, 1: FrameSupport.pin},
        nodalLoads: const {2: (10.0, 0.0, 0.0)},
      );
      final s = solveFrame(m);
      gaps['x${k.round()}'] = (s.at(0, 4).m.abs() - 20).abs();
    }
    // ignore: avoid_print
    print('girder stiffness vs gap from H·h/2 = 20: $gaps');
    final v = gaps.values.toList();
    for (var i = 1; i < v.length; i++) {
      expect(
        v[i],
        lessThan(v[i - 1]),
        reason: 'the gap must shrink with stiffness',
      );
    }
    expect(v.last, lessThan(0.001));
  });

  test('a rigid girder reproduces the closed form H·h/2 at the column tops', () {
    // one storey, one bay, pinned bases, a very stiff girder: each column takes
    // half the lateral load, so its top moment is H·h/2 — the classic limit
    final stiff = FrameModel(
      nodes: const [
        FrameNode(0, 0),
        FrameNode(6, 0),
        FrameNode(0, 4),
        FrameNode(6, 4),
      ],
      members: const [
        FrameMember(0, 2, ea: 0.25, ei: 0.005), // column, 0.5 m square
        FrameMember(1, 3, ea: 0.25, ei: 0.005),
        FrameMember(2, 3, ea: 250.0, ei: 5000.0), // girder, deliberately rigid
      ],
      supports: const {0: FrameSupport.pin, 1: FrameSupport.pin},
      nodalLoads: const {2: (10.0, 0.0, 0.0)},
    );
    final s = solveFrame(stiff);
    expect(s.ok, isTrue, reason: s.error);
    // column 0 top moment: 10/2 × 4 = 20 kNm
    // ignore: avoid_print
    // ignore: avoid_print
    print(
      'col top M = ${s.at(0, 4).m}  col base M = ${s.at(0, 0).m}  '
      'col mid M = ${s.at(0, 2).m}  girder M = ${s.at(2, 3).m}',
    );
    // the girder is finite, so the exact H·h/2 is a limit: 20.006 at EI 5000
    expect(s.at(0, 4).m, closeTo(20, 1e-3));
    // the moment at the pinned base is zero, and the column's mid-height
    // moment is half the top one
    expect(s.at(0, 0).m.abs(), lessThan(1e-6));
    expect(s.at(0, 2).m, closeTo(s.at(0, 4).m / 2, 0.01));
  });
}
