// A column's clear height is measured to the deepest beam that meets its joint,
// not to one number for the building.
//
// `ColumnsConfig.beamMaxDepthMm` is 700 by default and nothing changed it, so
// every column in every building had its clear height taken off 700: a column
// with 300 mm beams all round read 400 mm shorter than it is, came out less
// slender, and was designed for less added moment than the clause asks. That is
// the unsafe direction, and it is the same defect as a single load for every
// storey - one number standing where the joint's own number belongs.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/app_state.dart';
import 'package:astruct/beam_loads.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/column_engine.dart';
import 'package:astruct/joint_beam_depth.dart';

import 'schedule_materials_fixture.dart';

void main() {
  setUp(projectWithMaterials);
  tearDown(() => AppState.instance.project = null);

  BuildingModel model() => BuildingModel(
    xSpans: const [5.0, 5.0, 5.0],
    ySpans: const [6.0, 6.0],
    floors: 5,
    storeyHeightM: 3.1,
    loads: AppState.instance.loads,
  );

  test('the joint decides the depth, and two joints can decide differently', () {
    final m = model();
    final depths = beamDepthByJoint(m);
    expect(depths, isNotEmpty);

    // Every column meets one X line and one Y line, so its value is the larger
    // of the two. His building's 5 m X lines are shallower than its 6 m Y
    // lines, and the two Y lines are not the same depth - so the columns on
    // them must not come out the same.
    final values = depths.values.toSet();
    expect(
      values.length,
      greaterThan(1),
      reason: 'every joint in the building got one depth: $depths',
    );
  });

  test('300 mm beams leave a longer clear height than a 700 mm beam', () {
    final m = model();
    // Injected depths, so the comparison is about the rule and not about which
    // span the engine happened to size deeper. Y1 is the shallow one.
    final depths = beamDepthByJoint(m, depthMmByLine: {
      'X1': 300, 'X2': 300, 'X3': 300,
      'Y1': 300, 'Y2': 700, 'Y3': 300, 'Y4': 300,
    });
    // Which code sits on which intersection is the model's numbering, not the
    // rule: what the rule says is that a joint meeting the 700 line carries
    // 700 and a joint meeting only 300 lines carries 300, and that both exist.
    final values = depths.values.toSet();
    expect(values, containsAll(<double>[300, 700]), reason: '$depths');
    expect(
      depths.length,
      m.columns.length,
      reason: 'every column is in the map when every line has a depth',
    );

    final shallow = modelColumnDesign(
      m,
      const ColumnsConfig(
        nFloors: 5,
        fcu: 30,
        fy: 400,
        beamMaxDepthMm: 700,
      ),
      const {}, null, null, const {}, null,
    );
    // The end-to-end half: the design's own clear heights differ by the
    // difference between the joints, and neither is 3.1 - 0.7 for every column.
    final byCode = {
      for (final g in shallow.groups)
        if (g.group == 1) g.code: g.clearHeightM,
    };
    expect(byCode, isNotEmpty);
    final distinct = byCode.values.toSet();
    expect(
      distinct.length,
      greaterThan(1),
      reason: 'one clear height for the whole building: $byCode',
    );
    for (final e in byCode.entries) {
      final depth = beamDepthByJoint(m)[e.key.split('-').first]!;
      // Group 1 is measured on the config's ground storey, `hGroundM` 3.5 -
      // the design's own number, not the model's 3.1, which is the input the
      // storey heights are given in and not what the group is cut from.
      expect(
        e.value,
        closeTo(3.5 - depth / 1000, 1e-9),
        reason: '${e.key} is measured to $depth mm',
      );
    }
  });

  test('the building\'s deepest beam is computed, and moves with its lines', () {
    // The sheet's `bm_tmax` is MAX over the active beams, and it was 700 the
    // day it was read - so the code held 700. Two buildings whose deepest line
    // is not the same must not come out with the same number.
    BuildingModel withY(List<double> y) => BuildingModel(
      xSpans: const [5.0, 5.0, 5.0],
      ySpans: y,
      floors: 5,
      loads: AppState.instance.loads,
    );
    double deepest(BuildingModel m) => m.beamLines
        .map((l) => designBeamLineWithLoads(m, l)?.design.depthMm ?? 0)
        .reduce(math.max);

    final shallow = withY(const [4.0, 4.0]);
    final deep = withY(const [9.0, 9.0]);
    final a = beamMaxDepthInBuilding(shallow);
    final b = beamMaxDepthInBuilding(deep);
    expect(a, isNotNull);
    expect(b, isNotNull);
    expect(a, deepest(shallow), reason: 'the deepest line, not a constant');
    expect(b, deepest(deep));
    expect(
      b!,
      greaterThan(a!),
      reason: 'a 9 m line is deeper than a 4 m one, so bm_tmax moves',
    );
  });

  test('the slab is above every joint, and governs when nothing is deeper', () {
    // A flat slab has no beams, and the sheet's `sys_i = 3` branch deducts the
    // slab for exactly that reason: a column under a 200 mm slab on a 3.00 m
    // storey has 2.80 m of clear height, not 3.00. The same maximum covers the
    // beamed case, where the beam is deeper than the slab and governs.
    final m = BuildingModel(
      xSpans: const [5.0, 5.0, 5.0],
      ySpans: const [6.0, 6.0],
      floors: 5,
      storeyHeightM: 3.0,
      slabThicknessM: 0.20,
      loads: AppState.instance.loads,
    );
    // Nothing deeper than the slab: every joint takes the slab's 200 mm.
    final flat = beamDepthByJoint(m, depthMmByLine: {
      'X1': 120, 'X2': 120, 'X3': 120,
      'Y1': 120, 'Y2': 120, 'Y3': 120, 'Y4': 120,
    });
    expect(flat.values.toSet(), {200.0}, reason: '$flat');
    for (final depth in flat.values) {
      expect(3.0 - depth / 1000, closeTo(2.80, 1e-9));
    }

    // Deeper than the slab: the beam governs, as before.
    final beamed = beamDepthByJoint(m, depthMmByLine: {
      'X1': 600, 'X2': 600, 'X3': 600,
      'Y1': 400, 'Y2': 400, 'Y3': 400, 'Y4': 400,
    });
    expect(beamed.values.toSet(), {600.0}, reason: '$beamed');
  });
}
