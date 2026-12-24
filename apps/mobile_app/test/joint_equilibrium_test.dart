import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/building_model.dart';
import 'package:astruct/frame_solver.dart';
import 'package:astruct/line_frame.dart';

import 'schedule_materials_fixture.dart';

// Joint equilibrium: what arrives at a joint leaves it.
//
// This is the statement the whole column design rests on. A beam frames into a
// joint with its end moment; the columns above and below that joint carry it
// away between them; and the column is designed for its share, not for the
// beam's moment. Each test below states the equilibrium in a form that can be
// checked by hand, so a solver that is wrong in the same way twice still fails.

void main() {
  // The grades and the loads are the project's: these read the app's own frame
  // and its own beam design, and a project with no grades designs nothing - the
  // refusal is the correct answer, so the test supplies a building.
  setUp(projectWithMaterials);

  test('every joint of a two bay, three storey frame balances', () {
    // Two bays of 5 m, three storeys of 3 m, fixed bases, uniform load on every
    // beam. No moment is applied at any joint, so the member end moments that
    // meet there must sum to zero.
    const bay = 5.0, storey = 3.0, w = 25.0;
    const columns = 3, storeys = 3;
    final nodes = <FrameNode>[];
    int node(int support, int level) => support * (storeys + 1) + level;
    for (var s = 0; s < columns; s++) {
      for (var l = 0; l <= storeys; l++) {
        nodes.add(
          FrameNode(
            x: s * bay,
            y: l * storey,
            fixX: l == 0,
            fixY: l == 0,
            fixR: l == 0,
          ),
        );
      }
    }
    final members = <FrameMember>[];
    for (var l = 0; l < storeys; l++) {
      for (var s = 0; s < columns; s++) {
        members.add(
          FrameMember(
            i: node(s, l),
            j: node(s, l + 1),
            eModulusKNm2: 30e6,
            areaM2: 0.16,
            inertiaM4: 0.4 * 0.4 * 0.4 * 0.4 / 12,
          ),
        );
      }
    }
    for (var l = 1; l <= storeys; l++) {
      for (var s = 0; s < columns - 1; s++) {
        members.add(
          FrameMember(
            i: node(s, l),
            j: node(s + 1, l),
            eModulusKNm2: 30e6,
            areaM2: 0.15,
            inertiaM4: 0.25 * 0.6 * 0.6 * 0.6 / 12,
            wKNm: w,
          ),
        );
      }
    }
    // The solver reports per member index, so the test indexes the same way.
    final frame = Frame(nodes: nodes, members: members);
    final r = frame.solve();
    for (var l = 1; l <= storeys; l++) {
      for (var s = 0; s < columns; s++) {
        final n = node(s, l);
        var sum = 0.0;
        var largest = 0.0;
        for (var mi = 0; mi < members.length; mi++) {
          final m = members[mi];
          if (m.i != n && m.j != n) continue;
          final end = r.memberEndForces[mi][m.i == n ? 2 : 5];
          sum += end;
          if (end.abs() > largest) largest = end.abs();
        }
        // The joint is in equilibrium to rounding, and it is carrying real
        // moments: a zero sum of zeros would prove nothing.
        expect(largest, greaterThan(1.0), reason: 'joint $s at level $l');
        expect(
          sum.abs(),
          lessThan(1e-6 * largest),
          reason: 'joint $s at level $l',
        );
      }
    }
  });

  test('a joint splits its moment between the members by their stiffness', () {
    // A node with three members whose far ends are all fixed. An external
    // moment at the node is shared in proportion to 4EI/L, which is the
    // stiffness of a member whose far end does not rotate. This is the
    // distribution the column design depends on, written out as arithmetic.
    const m = 100.0; // kN.m applied at the joint
    const e = 30e6;
    // Three members of different lengths and sections, all horizontal, with
    // their far ends fully fixed.
    final specs = [
      (length: 4.0, inertia: 0.4 * 0.4 * 0.4 * 0.4 / 12),
      (length: 6.0, inertia: 0.25 * 0.5 * 0.5 * 0.5 / 12),
      (length: 3.0, inertia: 0.3 * 0.3 * 0.3 * 0.3 / 12),
    ];
    final k = [for (final s in specs) 4 * e * s.inertia / s.length];
    final total = k.reduce((a, b) => a + b);
    // The joint is held against translation and free to rotate. That is the
    // assumption the 4EI/L distribution is made under: joints that do not move
    // relative to each other, so the moment can only go round the corner.
    final nodes = <FrameNode>[FrameNode(x: 0, y: 0, fixX: true, fixY: true)];
    final members = <FrameMember>[];
    // Each member leaves the joint in its own direction, so every length is the
    // length its stiffness is computed from and no two members lie on top of
    // one another.
    const angles = [0.0, math.pi / 2, math.pi];
    for (var i = 0; i < specs.length; i++) {
      final s = specs[i];
      final far = nodes.length;
      nodes.add(
        FrameNode(
          x: s.length * math.cos(angles[i]),
          y: s.length * math.sin(angles[i]),
          fixX: true,
          fixY: true,
          fixR: true,
        ),
      );
      members.add(
        FrameMember(
          i: 0,
          j: far,
          eModulusKNm2: e,
          areaM2: 0.1,
          inertiaM4: s.inertia,
        ),
      );
    }
    final frame = Frame(
      nodes: nodes,
      members: members,
      loads: const [FrameLoad(0, mz: m)],
    );
    final r = frame.solve();
    for (var i = 0; i < members.length; i++) {
      final atJoint = r.memberEndForces[i][2].abs();
      expect(
        atJoint,
        closeTo(m * k[i] / total, 1e-9),
        reason: 'member $i takes its stiffness share',
      );
    }
    // The shares add up to the moment applied, which is the whole point.
    final sum = [
      for (var i = 0; i < members.length; i++) r.memberEndForces[i][2],
    ].fold(0.0, (a, b) => a + b);
    expect(sum.abs(), closeTo(m, 1e-9));
  });

  test(
    'the column above and the column below split the joint by stiffness',
    () {
      // The case the app has to get right: a joint with a column below and a
      // column above. When the two are the same section and height, the joint
      // moment halves between them; when the lower one is twice as stiff, it
      // takes two thirds.
      double lowerShare(double lowerInertia, double upperInertia) {
        const e = 30e6, height = 3.0;
        final nodes = [
          FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
          FrameNode(x: 0, y: height, fixX: true, fixY: true),
          FrameNode(x: 0, y: 2 * height, fixX: true, fixY: true, fixR: true),
        ];
        final frame = Frame(
          nodes: nodes,
          members: [
            FrameMember(
              i: 0,
              j: 1,
              eModulusKNm2: e,
              areaM2: 0.16,
              inertiaM4: lowerInertia,
            ),
            FrameMember(
              i: 1,
              j: 2,
              eModulusKNm2: e,
              areaM2: 0.16,
              inertiaM4: upperInertia,
            ),
          ],
          loads: const [FrameLoad(1, mz: 90)],
        );
        final r = frame.solve();
        // Both members' moments at the joint, as a share of the 90 applied.
        final lower = r.memberEndForces[0][5].abs();
        final upper = r.memberEndForces[1][2].abs();
        expect(lower + upper, closeTo(90, 1e-9));
        return lower / 90;
      }

      final equal = 0.4 * 0.4 * 0.4 * 0.4 / 12;
      expect(lowerShare(equal, equal), closeTo(0.5, 1e-9));
      expect(lowerShare(2 * equal, equal), closeTo(2 / 3, 1e-9));
      expect(lowerShare(equal, 3 * equal), closeTo(0.25, 1e-9));
    },
  );

  test('on the app\'s own line frame, the column takes the joint\'s balance', () {
    // The frame the column design actually reads: one beam line with its
    // columns, built by the app. At every joint, the two beam ends and the two
    // columns must sum to zero, and the column's moment must equal what the
    // beams leave behind. This is the defect the whole piece of work is about,
    // stated on the real geometry rather than on a textbook frame.
    final model = BuildingModel();
    final line = model.beamLines.first;
    final spans = [for (final b in line.beams) b.spanM];
    final loads = spanLoads(model, line)!;
    final w = [
      for (var i = 0; i < spans.length; i++) loads.dead[i] + loads.live[i],
    ];
    final mesh = buildLineFrame(model, line, w);
    final r = Frame(nodes: mesh.nodes, members: mesh.members).solve();

    var checked = 0;
    for (var level = 1; level <= mesh.storeys; level++) {
      for (var support = 0; support < mesh.supports; support++) {
        var sum = 0.0;
        var largest = 0.0;
        void add(int member, bool atJ) {
          final end = r.memberEndForces[member][atJ ? 5 : 2];
          sum += end;
          if (end.abs() > largest) largest = end.abs();
        }

        // The column below the joint ends there; the column above starts there.
        if (level - 1 < mesh.storeys)
          add(mesh.columnMember(level - 1, support), true);
        if (level <= mesh.storeys && level < mesh.storeys) {
          add(mesh.columnMember(level, support), false);
        }
        // The beam to the left ends there; the beam to the right starts there.
        if (support > 0) add(mesh.beamMember(level, support - 1), true);
        if (support < spans.length) add(mesh.beamMember(level, support), false);

        expect(
          largest,
          greaterThan(0.5),
          reason: 'joint $support at level $level',
        );
        expect(
          sum.abs(),
          lessThan(1e-6 * largest),
          reason: 'joint $support at level $level',
        );
        checked++;
      }
    }
    expect(checked, greaterThan(4));
  });

  test('an interior column never takes the beam\'s hogging whole', () {
    // The old defect, as a statement: on a line where both spans are loaded
    // alike, the two beam ends at an interior joint carry nearly equal hogging,
    // and what is left for the column is their difference - a small number, not
    // the beam's moment. The test fails if the column is ever handed the beam's
    // own end moment again.
    final model = BuildingModel();
    final line = model.beamLines.first;
    final loads = spanLoads(model, line)!;
    final w = [
      for (var i = 0; i < line.beams.length; i++) loads.dead[i] + loads.live[i],
    ];
    final mesh = buildLineFrame(model, line, w);
    final r = Frame(nodes: mesh.nodes, members: mesh.members).solve();
    final level = mesh.storeys;
    final interior = 1;
    final beamLeft = r.memberEndForces[mesh.beamMember(level, interior - 1)][5];
    final beamRight = r.memberEndForces[mesh.beamMember(level, interior)][2];
    final column = r.memberEndForces[mesh.columnMember(level - 1, interior)][5];
    expect(beamLeft.abs(), greaterThan(20));
    expect(column.abs(), lessThan(beamLeft.abs() / 2));
    expect(column + beamLeft + beamRight, closeTo(0, 1e-6));
  });
}
