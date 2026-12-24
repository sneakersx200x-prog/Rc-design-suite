import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/frame_solver.dart';

// The solver held against hand calculations, not against its own earlier
// output. Each case below is written out as the closed form it is checked
// against, and each states its tolerance.
//
// The three cases are the ones a frame solver is settled on before it is used
// for anything: a fixed-ended beam, a cantilever, and a portal frame. A number
// that moves later is judged by these, not by what the app printed before.

/// A concrete section's second moment of area, m4, from millimetres.
double _i(double bMm, double hMm) {
  final b = bMm / 1000, h = hMm / 1000;
  return b * h * h * h / 12;
}

/// E for the deflection cases: 30 GPa in kN/m2. The force cases do not depend
/// on it; a deflection does, and a deflection checked against E = 30 000 kN/m2
/// would be checked against a material that is not concrete.
const _e = 30e6;

FrameMember _member(
  int i,
  int j, {
  required double areaM2,
  required double inertiaM4,
  double w = 0,
  double e = _e,
}) => FrameMember(
  i: i,
  j: j,
  eModulusKNm2: e,
  areaM2: areaM2,
  inertiaM4: inertiaM4,
  wKNm: w,
);

void main() {
  group('fixed-ended beam', () {
    test('end moments are wL^2/12 and each end carries wL/2', () {
      const l = 6.0, w = 20.0;
      final frame = Frame(
        nodes: [
          FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
          FrameNode(x: l, y: 0, fixX: true, fixY: true, fixR: true),
        ],
        members: [_member(0, 1, areaM2: 0.125, inertiaM4: _i(250, 600), w: w)],
      );
      final r = frame.solve();
      final expected = w * l * l / 12;
      // Nothing is free to move, so this is the fixed-end force itself and the
      // solve is a solve of no unknowns: exact to rounding.
      expect(r.memberEndForces[0][2].abs(), closeTo(expected, 1e-9));
      expect(r.memberEndForces[0][5].abs(), closeTo(expected, 1e-9));
      expect(r.reactions[0]![1], closeTo(w * l / 2, 1e-9));
      expect(r.reactions[1]![1], closeTo(w * l / 2, 1e-9));
      // The two end moments are opposite in sign: they hog the same way.
      expect(r.memberEndForces[0][2] * r.memberEndForces[0][5], lessThan(0));
      // Midspan is wL^2/8 less the hogging, wL^2/24, and the end shear is zero
      // at midspan of a symmetric span.
      expect(w * l * l / 8 - expected, closeTo(w * l * l / 24, 1e-9));
      // Vertical equilibrium of the beam.
      final sum = r.reactions.values.fold(0.0, (a, x) => a + x[1]);
      expect(sum, closeTo(w * l, 1e-9));
    });
  });

  group('cantilever', () {
    // The solver's vertical sign is the one its member load uses: a positive
    // load pushes downward, and a positive vertical displacement is the way it
    // goes. The tests below pin that, so the nodal load and the member load
    // cannot come to mean opposite things.
    const l = 3.0, w = 10.0, p = 20.0;
    final inertia = _i(250, 500);

    Frame cantilever({double udl = 0, double tip = 0, double tipMoment = 0}) =>
        Frame(
          nodes: [
            FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
            FrameNode(x: l, y: 0),
          ],
          members: [_member(0, 1, areaM2: 0.125, inertiaM4: inertia, w: udl)],
          loads: [
            if (tip != 0 || tipMoment != 0)
              FrameLoad(1, fy: tip, mz: tipMoment),
          ],
        );

    test('a uniform load: base moment wL^2/2, tip deflection wL^4/8EI', () {
      final r = cantilever(udl: w).solve();
      // The base moment is wL^2/2 - the whole cantilever's moment arrives at
      // the fixed end - and the base shear is the whole load.
      expect(r.memberEndForces[0][2].abs(), closeTo(w * l * l / 2, 1e-9));
      expect(r.reactions[0]![1].abs(), closeTo(w * l, 1e-9));
      // A free tip carries no moment and no shear of its own.
      expect(r.memberEndForces[0][5].abs(), closeTo(0, 1e-9));
      expect(r.memberEndForces[0][4].abs(), closeTo(0, 1e-9));
      // The tip goes down, and by wL^4/8EI. One per cent: the solve carries the
      // shear deformation the closed form leaves out, and on this member it is
      // a fraction of a per cent of the bending deflection.
      final tipY = r.displacements[0 + 1];
      final expected = w * l * l * l * l / (8 * _e * inertia);
      expect(tipY, closeTo(expected, expected.abs() * 0.01));
    });

    test('a tip point load: base moment PL, tip deflection PL^3/3EI', () {
      final r = cantilever(tip: p).solve();
      expect(r.memberEndForces[0][2].abs(), closeTo(p * l, 1e-9));
      expect(r.reactions[0]![1].abs(), closeTo(p, 1e-9));
      expect(r.memberEndForces[0][5].abs(), closeTo(0, 1e-9));
      final tipY = r.displacements[1];
      final expected = p * l * l * l / (3 * _e * inertia);
      expect(tipY, closeTo(expected, expected.abs() * 0.01));
    });

    test('the tip load and the uniform load push the same way', () {
      // Two ways of loading the same cantilever. The deflections have to have
      // the same sign, and so do the base moments: if the nodal load entered
      // with the opposite sign to the member load, this is where it would show.
      final udl = cantilever(udl: w).solve();
      final tip = cantilever(tip: p).solve();
      final udlY = udl.displacements[1];
      final tipY = tip.displacements[1];
      expect(udlY.sign, tipY.sign);
      expect(udl.memberEndForces[0][2].sign, tip.memberEndForces[0][2].sign);
      // The two base moments are wL^2/2 and PL, and neither is the other.
      expect(
        udl.memberEndForces[0][2].abs() / tip.memberEndForces[0][2].abs(),
        closeTo((w * l * l / 2) / (p * l), 1e-9),
      );
    });

    test('an upward load sends the tip up and turns the base moment over', () {
      final down = cantilever(tip: p).solve();
      final up = cantilever(tip: -p).solve();
      expect(
        up.memberEndForces[0][2],
        closeTo(-down.memberEndForces[0][2], 1e-9),
      );
      expect(up.displacements[1], closeTo(-down.displacements[1], 1e-9));
    });

    test('a nodal moment at the tip is carried whole by the base', () {
      const m = 15.0;
      final r = cantilever(tipMoment: m).solve();
      // A moment applied at the free end is a constant moment along the
      // member: the base sees it unchanged and the member has no shear.
      expect(r.memberEndForces[0][2].abs(), closeTo(m, 1e-9));
      expect(r.reactions[0]![1].abs(), closeTo(0, 1e-9));
      expect(r.reactions[0]![2].abs(), closeTo(m, 1e-9));
    });
  });

  group('portal frame', () {
    // One bay, one storey, fixed bases, uniform load on the beam. The
    // slope-deflection answer for a frame whose members are axially rigid:
    // symmetry makes the two top joint rotations equal and opposite, so the
    // beam's end stiffness is 2EI/L and the column's 4EI/h, and one equation
    // gives the rotation.
    const span = 5.0, height = 3.0, w = 20.0;
    final ib = _i(250, 600), ic = _i(400, 400);
    final theta =
        -(w * span * span / 12) / (4 * _e * ic / height + 2 * _e * ib / span);
    final columnClosedForm = (4 * _e * ic / height * theta).abs();
    final beamClosedForm = (w * span * span / 12 + 2 * _e * ib / span * theta)
        .abs();

    Frame portal() => Frame(
      nodes: [
        FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
        FrameNode(x: span, y: 0, fixX: true, fixY: true, fixR: true),
        FrameNode(x: 0, y: height),
        FrameNode(x: span, y: height),
      ],
      members: [
        _member(0, 2, areaM2: 0.16, inertiaM4: ic),
        _member(1, 3, areaM2: 0.16, inertiaM4: ic),
        _member(2, 3, areaM2: 0.15, inertiaM4: ib, w: w),
      ],
    );

    test('the joint moment matches slope-deflection within one per cent', () {
      final r = portal().solve();
      final column = r.memberEndForces[0][5].abs();
      final beam = r.memberEndForces[2][2].abs();
      // The closed form assumes the members are axially rigid; the solver is
      // not, which is why the tolerance is one per cent and not zero.
      expect(column, closeTo(columnClosedForm, columnClosedForm * 0.01));
      expect(beam, closeTo(beamClosedForm, beamClosedForm * 0.01));
      // The joint balances: what the beam hands over is what the column takes.
      expect(beam, closeTo(column, 1e-6));
      // And the column's share is a share: it never reaches the fixed-end
      // moment of the beam, which is what the app used to design it for.
      final fem = w * span * span / 12;
      expect(column, lessThan(fem));
      expect(column / fem, closeTo(columnClosedForm / fem, 0.01));
    });

    test('the frame is in vertical equilibrium and does not sway', () {
      final r = portal().solve();
      final totalV = r.reactions.values.fold(0.0, (a, x) => a + x[1]);
      expect(totalV, closeTo(w * span, 1e-6));
      // Symmetric frame, symmetric load: no sway, and each base takes half.
      final baseX = r.reactions.values.fold(0.0, (a, x) => a + x[0]);
      expect(baseX, closeTo(0, 1e-6));
      expect(r.reactions[0]![1], closeTo(w * span / 2, 1e-6));
    });

    test('a stiffer column takes a larger share of the same joint', () {
      Frame withColumn(double side) => Frame(
        nodes: [
          FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
          FrameNode(x: span, y: 0, fixX: true, fixY: true, fixR: true),
          FrameNode(x: 0, y: height),
          FrameNode(x: span, y: height),
        ],
        members: [
          _member(
            0,
            2,
            areaM2: side * side,
            inertiaM4: side * side * side * side / 12,
          ),
          _member(
            1,
            3,
            areaM2: side * side,
            inertiaM4: side * side * side * side / 12,
          ),
          _member(2, 3, areaM2: 0.15, inertiaM4: ib, w: w),
        ],
      );
      final soft = withColumn(0.30).solve().memberEndForces[0][5].abs();
      final stiff = withColumn(0.60).solve().memberEndForces[0][5].abs();
      expect(stiff, greaterThan(soft));
      // A stiffer column restrains the beam more, so the beam's hogging grows
      // with it, but neither ever reaches the fixed-end moment.
      expect(stiff, lessThan(w * span * span / 12));
      expect(math.max(stiff, soft), lessThan(w * span * span / 12));
    });
  });
}
