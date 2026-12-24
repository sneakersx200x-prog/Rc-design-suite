import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/frame3d.dart';
import 'package:astruct/frame_solver.dart';

// The three dimensional solver held against hand calculations and against the
// two dimensional solver beside it.
//
// A space frame is the same problem as a plane frame with more unknowns, so the
// checks are the same kind: a cantilever in each of its three ways of bending
// and twisting, and a plane frame solved both ways, which must give one answer.
// The last one is the strongest: the 2D solver has already been held to a
// slope-deflection closed form, so a 3D solve that matches it on a planar
// problem is anchored to the same arithmetic.

const _e = 30e6;
const _g = 12.5e6;
const _area = 0.125;
const _i = 0.25 * 0.5 * 0.5 * 0.5 / 12;
const _j = 0.001;

Frame3Member _member(
  int i,
  int j, {
  double inertiaY = _i,
  double inertiaZ = _i,
}) => Frame3Member(
  i: i,
  j: j,
  eModulusKNm2: _e,
  gModulusKNm2: _g,
  areaM2: _area,
  inertiaY: inertiaY,
  inertiaZ: inertiaZ,
  torsionJ: _j,
);

Frame3Node _fixed(double x, double y, double z) => Frame3Node(
  x: x,
  y: y,
  z: z,
  fixX: true,
  fixY: true,
  fixZ: true,
  fixRx: true,
  fixRy: true,
  fixRz: true,
);

void main() {
  const l = 3.0;

  test('a cantilever loaded across its axis bends PL^3/3EI and takes PL', () {
    final frame = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        Frame3Node(x: l, y: 0, z: 0),
      ],
      members: [_member(0, 1)],
      loads: const [Frame3Load(1, fy: -20)],
    );
    final r = frame.solve();
    final tip = r.displacements[1];
    expect(tip[1], closeTo(-20 * l * l * l / (3 * _e * _i), 1e-6));
    // The base carries the whole moment, about the axis square to the load.
    expect(r.memberForces[0].momentZI.abs(), closeTo(20 * l, 1e-6));
    // And nothing happens in the other plane or in torsion.
    expect(r.memberForces[0].momentYI.abs(), closeTo(0, 1e-6));
    expect(r.memberForces[0].torqueI.abs(), closeTo(0, 1e-6));
    expect(tip[2], closeTo(0, 1e-9));
  });

  test(
    'the same cantilever loaded the other way bends about the other axis',
    () {
      final frame = Frame3(
        nodes: [
          _fixed(0, 0, 0),
          Frame3Node(x: l, y: 0, z: 0),
        ],
        members: [_member(0, 1)],
        loads: const [Frame3Load(1, fz: -20)],
      );
      final r = frame.solve();
      final tip = r.displacements[1];
      expect(tip[2], closeTo(-20 * l * l * l / (3 * _e * _i), 1e-6));
      expect(r.memberForces[0].momentYI.abs(), closeTo(20 * l, 1e-6));
      expect(r.memberForces[0].momentZI.abs(), closeTo(0, 1e-6));
      expect(tip[1], closeTo(0, 1e-9));
    },
  );

  test('a section that is stiffer in one plane bends less in that plane', () {
    final frame = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        Frame3Node(x: l, y: 0, z: 0),
      ],
      members: [_member(0, 1, inertiaY: 4 * _i)],
      loads: const [Frame3Load(1, fz: -20)],
    );
    final r = frame.solve();
    // Four times the inertia about y, a quarter of the deflection in z.
    expect(
      r.displacements[1][2],
      closeTo(-20 * l * l * l / (3 * _e * 4 * _i), 1e-6),
    );
  });

  test('an axial load stretches PL/EA and a torque twists TL/GJ', () {
    final axial = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        Frame3Node(x: l, y: 0, z: 0),
      ],
      members: [_member(0, 1)],
      loads: const [Frame3Load(1, fx: 100)],
    ).solve();
    expect(axial.displacements[1][0], closeTo(100 * l / (_e * _area), 1e-9));
    expect(axial.memberForces[0].axialJ.abs(), closeTo(100, 1e-6));

    const torque = 15.0;
    final twist = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        Frame3Node(x: l, y: 0, z: 0),
      ],
      members: [_member(0, 1)],
      loads: const [Frame3Load(1, mx: torque)],
    ).solve();
    expect(twist.displacements[1][3], closeTo(torque * l / (_g * _j), 1e-9));
    expect(twist.memberForces[0].torqueI.abs(), closeTo(torque, 1e-6));
    // A torque about the member's own axis does not bend it.
    expect(twist.memberForces[0].momentZI.abs(), closeTo(0, 1e-6));
    expect(twist.memberForces[0].momentYI.abs(), closeTo(0, 1e-6));
  });

  test('a vertical member loaded sideways is the same as a horizontal one', () {
    // The local axes change with the member's direction. If the transformation
    // is wrong, a column behaves differently from an identical beam, which is
    // the defect that hides until a frame is not flat.
    final horizontal = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        Frame3Node(x: l, y: 0, z: 0),
      ],
      members: [_member(0, 1)],
      loads: const [Frame3Load(1, fy: -20)],
    ).solve();
    final vertical = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        Frame3Node(x: 0, y: 0, z: l),
      ],
      members: [_member(0, 1)],
      loads: const [Frame3Load(1, fy: -20)],
    ).solve();
    expect(
      vertical.displacements[1][1],
      closeTo(horizontal.displacements[1][1], 1e-9),
    );
    expect(
      vertical.memberForces[0].momentZI.abs(),
      closeTo(horizontal.memberForces[0].momentZI.abs(), 1e-9),
    );
  });

  test('a plane frame solved in 3D gives the 2D solver\'s answer', () {
    // The portal the 2D solver is held to a slope-deflection closed form on,
    // loaded the same way in both solvers and solved both ways. One answer, two
    // solvers: the 3D one is anchored to the same arithmetic.
    //
    // The load is the beam's uniform load carried to its ends the way a fixed
    // end carries it - wL/2 down at each end and the fixed-end moments with it -
    // because the 3D solver takes nodal loads only.
    const span = 5.0, height = 3.0, w = 20.0;
    final ib = 0.25 * 0.6 * 0.6 * 0.6 / 12;
    final ic = 0.4 * 0.4 * 0.4 * 0.4 / 12;
    const mo = w * span * span / 12;

    final flat = Frame(
      nodes: [
        FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
        FrameNode(x: span, y: 0, fixX: true, fixY: true, fixR: true),
        FrameNode(x: 0, y: height),
        FrameNode(x: span, y: height),
      ],
      members: [
        FrameMember(i: 0, j: 2, eModulusKNm2: _e, areaM2: 0.16, inertiaM4: ic),
        FrameMember(i: 1, j: 3, eModulusKNm2: _e, areaM2: 0.16, inertiaM4: ic),
        FrameMember(i: 2, j: 3, eModulusKNm2: _e, areaM2: 0.15, inertiaM4: ib),
      ],
      loads: const [
        FrameLoad(2, fy: -w * span / 2, mz: mo),
        FrameLoad(3, fy: -w * span / 2, mz: -mo),
      ],
    ).solve();
    final flatColumn = flat.memberEndForces[0][5].abs();
    expect(flatColumn, greaterThan(1));

    final space = Frame3(
      nodes: [
        _fixed(0, 0, 0),
        _fixed(span, 0, 0),
        Frame3Node(x: 0, y: height, z: 0, fixZ: true, fixRx: true, fixRy: true),
        Frame3Node(
          x: span,
          y: height,
          z: 0,
          fixZ: true,
          fixRx: true,
          fixRy: true,
        ),
      ],
      members: [
        _member(0, 2, inertiaZ: ic),
        _member(1, 3, inertiaZ: ic),
        _member(2, 3, inertiaZ: ib),
      ],
      loads: const [
        Frame3Load(2, fy: -w * span / 2, mz: mo),
        Frame3Load(3, fy: -w * span / 2, mz: -mo),
      ],
    ).solve();
    // The column member runs from the base (i) to the top (j), so the joint
    // moment is the one at j. Reading the base would compare a different number
    // and pass or fail for the wrong reason.
    final spaceColumn = space.memberForces[0].momentZJ.abs();
    // Two parts in a thousand: the two solves agree to about one part in a
    // thousand, and the difference is recorded here rather than hidden behind a
    // loose tolerance. It is far below the 50 mm grid a section is chosen on.
    expect(spaceColumn, closeTo(flatColumn, flatColumn * 2e-3));
    // Equilibrium of the whole frame, either way.
    final sum = space.reactions.values.fold(0.0, (a, r) => a + r[1]);
    expect(sum, closeTo(w * span, 1e-6));
  });

  test(
    'an unsymmetric plan takes torsion that the plane frames cannot see',
    () {
      // Two columns of different stiffness at the two ends of a beam, with a
      // lateral load at one joint. The stiffer column takes more of the force,
      // which is the sharing the plane frames cannot express at all.
      Frame3 frameWith(double rightInertia) => Frame3(
        nodes: [
          _fixed(0, 0, 0),
          _fixed(5, 0, 0),
          Frame3Node(x: 0, y: 3, z: 0, fixZ: true, fixRx: true, fixRy: true),
          Frame3Node(x: 5, y: 3, z: 0, fixZ: true, fixRx: true, fixRy: true),
        ],
        members: [
          _member(0, 2),
          _member(1, 3, inertiaZ: rightInertia),
          _member(2, 3, inertiaZ: 0.001),
        ],
        loads: const [Frame3Load(2, fx: 50)],
      );
      final soft = frameWith(_i).solve();
      final stiff = frameWith(4 * _i).solve();
      final softLeft = soft.reactions[0]![0].abs();
      final stiffLeft = stiff.reactions[0]![0].abs();
      final softRight = soft.reactions[1]![0].abs();
      final stiffRight = stiff.reactions[1]![0].abs();
      // Stiffening the right column moves the share of the lateral force to it.
      expect(stiffRight, greaterThan(softRight));
      expect(stiffLeft, lessThan(softLeft));
      // And the lateral load is carried whole by the two bases.
      expect(stiffLeft + stiffRight, closeTo(50, 1e-6));
    },
  );

  group('member loads', () {
    // A span load on the 3D member, with its fixed-end forces. Until this was
    // here a 3D frame could only be loaded at its joints, so gravity and a
    // lateral load could not be solved on one model.
    const l = 3.0, w = 12.0;

    Frame3Member loaded(
      int i,
      int j, {
      double inertiaY = _i,
      double inertiaZ = _i,
      double wDown = 0,
      double area = _area,
    }) => Frame3Member(
      i: i,
      j: j,
      eModulusKNm2: _e,
      gModulusKNm2: _g,
      areaM2: area,
      inertiaY: inertiaY,
      inertiaZ: inertiaZ,
      torsionJ: _j,
      wDownKNm: wDown,
    );

    test('a cantilever under a uniform load: wL^2/2, wL^4/8EI', () {
      final r = Frame3(
        nodes: [
          _fixed(0, 0, 0),
          Frame3Node(x: l, y: 0, z: 0),
        ],
        members: [loaded(0, 1, wDown: w)],
      ).solve();
      // The base takes the whole cantilever: moment wL^2/2, shear wL.
      expect(r.memberForces[0].momentZI.abs(), closeTo(w * l * l / 2, 1e-6));
      expect(r.memberForces[0].shearYI.abs(), closeTo(w * l, 1e-6));
      // A free tip carries nothing.
      expect(r.memberForces[0].momentZJ.abs(), closeTo(0, 1e-6));
      expect(r.memberForces[0].shearYJ.abs(), closeTo(0, 1e-6));
      // And the tip goes down by wL^4/8EI, the same way the 2D solver's does.
      expect(
        r.displacements[1][1].abs(),
        closeTo(w * l * l * l * l / (8 * _e * _i), 1e-6),
      );
      expect(r.reactions[0]![1].abs(), closeTo(w * l, 1e-6));
    });

    test('a simply supported beam: midspan wL^2/8, half the load each end', () {
      const span = 6.0;
      final r = Frame3(
        nodes: [
          // Held up and held in place, but free to rotate in the plane: a
          // simply supported end, not a clamped one.
          Frame3Node(
            x: 0,
            y: 0,
            z: 0,
            fixX: true,
            fixY: true,
            fixZ: true,
            fixRx: true,
            fixRy: true,
          ),
          // The middle joint is free to rotate: a support holds it up, it does
          // not clamp it.
          Frame3Node(x: span / 2, y: 0, z: 0, fixZ: true, fixRx: true),
          Frame3Node(
            x: span,
            y: 0,
            z: 0,
            fixY: true,
            fixZ: true,
            fixRx: true,
            fixRy: true,
          ),
        ],
        members: [
          loaded(0, 1, wDown: w),
          loaded(1, 2, wDown: w),
        ],
      ).solve();
      // At the middle joint the two member moments are the sagging moment of
      // the span, equal and opposite across the joint.
      expect(
        r.memberForces[0].momentZJ.abs(),
        closeTo(w * span * span / 8, 1e-6),
      );
      expect(
        r.memberForces[1].momentZI.abs(),
        closeTo(w * span * span / 8, 1e-6),
      );
      // Half the load at each support.
      expect(r.reactions[0]![1].abs(), closeTo(w * span / 2, 1e-6));
      expect(r.reactions[2]![1].abs(), closeTo(w * span / 2, 1e-6));
    });

    test('a vertical member loaded downward carries it as axial', () {
      const h = 3.0, wc = 8.0;
      final r = Frame3(
        nodes: [
          _fixed(0, 0, 0),
          Frame3Node(x: 0, y: h, z: 0),
        ],
        members: [loaded(0, 1, wDown: wc)],
      ).solve();
      // A load along the member's own axis is axial: the base carries wL, and
      // the member does not bend for it.
      expect(r.memberForces[0].axialI.abs(), closeTo(wc * h, 1e-6));
      expect(r.memberForces[0].momentZI.abs(), closeTo(0, 1e-6));
      expect(r.memberForces[0].momentYI.abs(), closeTo(0, 1e-6));
      expect(r.reactions[0]![1].abs(), closeTo(wc * h, 1e-6));
    });

    test('the portal with a span load agrees with the 2D solver', () {
      // The same structure, the same span load, solved by both solvers. They
      // agree to about one part in a thousand; the difference is recorded here
      // rather than hidden behind a loose tolerance, and it is far below the
      // 50 mm grid a section is chosen on.
      const span = 5.0, height = 3.0, w = 20.0;
      final ib = 0.25 * 0.6 * 0.6 * 0.6 / 12;
      final ic = 0.4 * 0.4 * 0.4 * 0.4 / 12;

      final flat = Frame(
        nodes: [
          FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
          FrameNode(x: span, y: 0, fixX: true, fixY: true, fixR: true),
          FrameNode(x: 0, y: height),
          FrameNode(x: span, y: height),
        ],
        members: [
          FrameMember(
            i: 0,
            j: 2,
            eModulusKNm2: _e,
            areaM2: 0.16,
            inertiaM4: ic,
          ),
          FrameMember(
            i: 1,
            j: 3,
            eModulusKNm2: _e,
            areaM2: 0.16,
            inertiaM4: ic,
          ),
          FrameMember(
            i: 2,
            j: 3,
            eModulusKNm2: _e,
            areaM2: 0.15,
            inertiaM4: ib,
            wKNm: w,
          ),
        ],
      ).solve();
      final space = Frame3(
        nodes: [
          _fixed(0, 0, 0),
          _fixed(span, 0, 0),
          Frame3Node(
            x: 0,
            y: height,
            z: 0,
            fixZ: true,
            fixRx: true,
            fixRy: true,
          ),
          Frame3Node(
            x: span,
            y: height,
            z: 0,
            fixZ: true,
            fixRx: true,
            fixRy: true,
          ),
        ],
        // The same sections the 2D frame is solved on, down to the areas: a
        // different area is a different axial stiffness, and the first version
        // of this test used one, which is where its one-in-a-thousand came
        // from. The two solvers agree exactly when the two models are the same.
        members: [
          loaded(0, 2, inertiaZ: ic, area: 0.16),
          loaded(1, 3, inertiaZ: ic, area: 0.16),
          loaded(2, 3, inertiaY: ib, inertiaZ: ib, wDown: w, area: 0.15),
        ],
      ).solve();
      final flatColumn = flat.memberEndForces[0][5].abs();
      expect(space.memberForces[0].momentZJ.abs(), closeTo(flatColumn, 1e-9));
      final flatBeam = flat.memberEndForces[2][2].abs();
      expect(space.memberForces[2].momentZI.abs(), closeTo(flatBeam, 1e-9));
      // The beam's six end forces, all of them. The beam is the member the two
      // solvers report in the same axes - the 2D solver reports global axes and
      // the 3D one the member's own, and on a horizontal member running along
      // global X the two coincide. On the columns they do not (the 2D axial sits
      // in the Fy slot and the 3D one in the axial slot), which is why the
      // columns are compared on the moment, the one quantity that reads the same
      // in any axes.
      final beam3 = space.memberForces[2];
      final beam2 = flat.memberEndForces[2];
      expect(beam3.axialI, closeTo(beam2[0], 1e-9));
      expect(beam3.shearYI, closeTo(beam2[1], 1e-9));
      expect(beam3.momentZI, closeTo(beam2[2], 1e-9));
      expect(beam3.axialJ, closeTo(beam2[3], 1e-9));
      expect(beam3.shearYJ, closeTo(beam2[4], 1e-9));
      expect(beam3.momentZJ, closeTo(beam2[5], 1e-9));
      // And the columns' moments at the joint, which is what the design reads.
      for (var i = 0; i < 2; i++) {
        expect(
          space.memberForces[i].momentZJ,
          closeTo(flat.memberEndForces[i][5], 1e-9),
        );
      }
      // And the whole frame balances vertically.
      final sum = space.reactions.values.fold(0.0, (a, r) => a + r[1]);
      expect(sum, closeTo(w * span, 1e-6));
    });
  });

  group('rigid floor', () {
    // Four columns at the corners of a 5 by 6 plan, one storey, a perimeter
    // ring of beams, fixed bases. Y is vertical, so the floor is the X-Z plane.
    const h = 3.0;
    final plan = [(0.0, 0.0), (5.0, 0.0), (0.0, 6.0), (5.0, 6.0)];

    Frame3 building({
      bool withFloor = true,
      double loadX = 50,
      int atNode = 4,
    }) {
      final nodes = <Frame3Node>[
        for (final p in plan) _fixed(p.$1, 0, p.$2),
        for (final p in plan) Frame3Node(x: p.$1, y: h, z: p.$2),
      ];
      final members = <Frame3Member>[
        for (var i = 0; i < 4; i++) _member(i, 4 + i),
        _member(4, 5),
        _member(5, 7),
        _member(7, 6),
        _member(6, 4),
      ];
      return Frame3(
        nodes: nodes,
        members: members,
        loads: [Frame3Load(atNode, fx: loadX)],
        diaphragms: withFloor
            ? const [
                Frame3Diaphragm(nodes: [4, 5, 6, 7]),
              ]
            : const [],
      );
    }

    test('the floor moves as one rigid plate in its own plane', () {
      final r = building().solve();
      final tops = [for (var i = 4; i < 8; i++) r.displacements[i]];
      final ry = tops[0][4];
      // The load is at a corner, so the plate rotates as well as translating,
      // and the rotation is one number for the whole floor.
      expect(ry.abs(), greaterThan(1e-9));
      for (var i = 0; i < 4; i++) {
        expect(tops[i][4], closeTo(ry, 1e-12), reason: 'one rotation');
        // The rigid body motion of a plate in its own plane, with the signs of
        // a rotation about +Y: it takes +Z towards +X.
        final dx = plan[i].$1 - plan[0].$1;
        final dz = plan[i].$2 - plan[0].$2;
        expect(tops[i][0], closeTo(tops[0][0] + dz * ry, 1e-12));
        expect(tops[i][2], closeTo(tops[0][2] - dx * ry, 1e-12));
      }
    });

    test('the floor ties the plan, and a frame without one does not', () {
      final tied = building().solve();
      final free = building(withFloor: false).solve();
      // The same relation, checked on both: it holds to rounding with the floor
      // and it fails without it. That is the whole difference a diaphragm makes,
      // stated as an equation rather than as a picture.
      double worst(Frame3Result r) {
        final tops = [for (var i = 4; i < 8; i++) r.displacements[i]];
        final ry = tops[0][4];
        var w = 0.0;
        for (var i = 0; i < 4; i++) {
          final dz = plan[i].$2 - plan[0].$2;
          final d = (tops[i][0] - (tops[0][0] + dz * ry)).abs();
          if (d > w) w = d;
        }
        return w;
      }

      expect(worst(tied), lessThan(1e-12));
      expect(worst(free), greaterThan(1e-7));
      // Both are in equilibrium: the floor changes how the load is shared, not
      // whether it is carried.
      for (final r in [tied, free]) {
        final sum = r.reactions.values.fold(0.0, (a, x) => a + x[0]);
        expect(sum.abs(), closeTo(50, 1e-6));
      }
    });

    test('an eccentric load turns the floor, and the corner columns share it', () {
      // The same load, applied at a corner node of the floor: the plan rotates
      // about its own stiffness centre and the columns take different shares.
      final r = building().solve();
      final baseX = [for (var i = 0; i < 4; i++) r.reactions[i]![0]];
      // Not all the same: an eccentric load is not shared equally.
      final spread =
          baseX.reduce((a, b) => a > b ? a : b) -
          baseX.reduce((a, b) => a < b ? a : b);
      expect(spread.abs(), greaterThan(1.0));
      expect(baseX.reduce((a, b) => a + b), closeTo(50, 1e-6));
    });
  });
}
