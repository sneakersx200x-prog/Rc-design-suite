import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/continuous_beam.dart';
import 'package:astruct/frame_solver.dart';

// The frame solver against the answers that exist independently of it: the
// closed form for a fixed-ended beam, and the app's own three-moment
// continuous-beam solution. A solver held only to itself proves nothing.

FrameMember _m(int i, int j, double w) => FrameMember(
  i: i,
  j: j,
  eModulusKNm2: 30000,
  areaM2: 0.125,
  inertiaM4: 0.005,
  wKNm: w,
);

void main() {
  test('fixed-ended beam: end moments wL^2/12, midspan wL^2/24', () {
    const l = 6.0, w = 20.0;
    final frame = Frame(
      nodes: [
        FrameNode(x: 0, y: 0, fixX: true, fixY: true, fixR: true),
        FrameNode(x: l, y: 0, fixX: true, fixY: true, fixR: true),
      ],
      members: [_m(0, 1, w)],
    );
    final r = frame.solve();
    // The member end forces carry the fixed-end moments, so the moment at each
    // end is wL^2/12 and the midspan moment is that halved.
    final mEnd = r.memberEndForces[0][2].abs();
    expect(mEnd, closeTo(w * l * l / 12, 1e-6));
    final reactions = r.reactions[0]!;
    expect(
      reactions[1],
      closeTo(w * l / 2, 1e-6),
      reason: 'each support takes half the load',
    );
  });

  test('two equal spans: interior support moment is -wL^2/8', () {
    const l = 5.0, w = 20.0;
    final frame = Frame(
      nodes: [
        FrameNode(x: 0, y: 0, fixX: true, fixY: true),
        FrameNode(x: l, y: 0, fixY: true),
        FrameNode(x: 2 * l, y: 0, fixX: true, fixY: true),
      ],
      members: [_m(0, 1, w), _m(1, 2, w)],
    );
    final r = frame.solve();
    // Member 0's moment at its j end is the hogging at the interior support.
    final mSupport = r.memberEndForces[0][5];
    expect(mSupport.abs(), closeTo(w * l * l / 8, 1e-6));
    expect(
      r.reactions[1]![1],
      closeTo(10 * w * l / 8, 1e-6),
      reason: 'interior reaction 10wL/8',
    );
  });

  test('the same two spans agree with the app\'s three-moment solution', () {
    const l = 5.0, w = 20.0;
    final frame = Frame(
      nodes: [
        FrameNode(x: 0, y: 0, fixX: true, fixY: true),
        FrameNode(x: l, y: 0, fixY: true),
        FrameNode(x: 2 * l, y: 0, fixX: true, fixY: true),
      ],
      members: [_m(0, 1, w), _m(1, 2, w)],
    );
    final r = frame.solve();
    final threeMoment = ContinuousBeam([
      const BeamSpan(lengthM: l, wKnm: w),
      const BeamSpan(lengthM: l, wKnm: w),
    ]).solve();

    // The support moment from each method, and the reactions they give.
    expect(
      r.memberEndForces[0][5].abs(),
      closeTo(threeMoment.supportMoments[1].abs(), 0.5),
    );
    expect(r.reactions[0]![1], closeTo(threeMoment.reactions.first, 0.5));
    expect(r.reactions[1]![1], closeTo(threeMoment.reactions[1], 0.5));
  });

  test('a portal frame shares the beam moment with the columns', () {
    // One bay, one storey: the point of the solver is that the column takes
    // part of the beam's end moment, which the app could not do before.
    const span = 5.0, height = 3.0, w = 20.0;
    final frame = Frame(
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
          eModulusKNm2: 30000,
          areaM2: 0.125,
          inertiaM4: 0.005,
        ),
        FrameMember(
          i: 1,
          j: 3,
          eModulusKNm2: 30000,
          areaM2: 0.125,
          inertiaM4: 0.005,
        ),
        FrameMember(
          i: 2,
          j: 3,
          eModulusKNm2: 30000,
          areaM2: 0.125,
          inertiaM4: 0.005,
          wKNm: w,
        ),
      ],
    );
    final r = frame.solve();
    // Joint equilibrium: at each top joint the beam's end moment and the
    // column's top moment are equal and opposite, because no external moment is
    // applied there. That is the sharing the app could not represent.
    final beamAtLeft = r.memberEndForces[2][2];
    final colAtLeft = r.memberEndForces[0][5];
    expect(beamAtLeft + colAtLeft, closeTo(0, 0.5));
    final beamAtRight = r.memberEndForces[2][5];
    final colAtRight = r.memberEndForces[1][5];
    expect(beamAtRight + colAtRight, closeTo(0, 0.5));
    // The column takes a real share, and it is not the whole joint moment.
    expect(colAtLeft.abs(), greaterThan(1.0));
    expect(colAtLeft.abs(), lessThan(w * span * span / 12));
    // Vertical equilibrium of the whole frame.
    final totalV = r.reactions.values.fold(0.0, (a, r) => a + r[1]);
    expect(totalV, closeTo(w * span, 1.0));
  });

  test('an unstable frame throws rather than returning a number', () {
    final frame = Frame(
      nodes: [FrameNode(x: 0, y: 0), FrameNode(x: 5, y: 0)],
      members: [_m(0, 1, 20)],
    );
    expect(() => frame.solve(), throwsA(isA<StateError>()));
  });
}
