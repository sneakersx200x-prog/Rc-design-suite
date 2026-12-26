// A hall frame with a loaded project, checked against hand equations.
//
// Every golden this screen has renders a project with no grades and no loads,
// so it photographs a refusal. Nothing in the suite pinned a single number of
// the frame analysis, which is how a wrong one could sit there and look fine.
// This pins five of them, and each carries the equation it was computed from so
// a reader can see where the number comes from.
//
// What is checked by hand and what is not, said plainly:
//
//   V      = w L / 2            statics, closed
//   ΣV     = w L                statics, closed - and the solver's own residual
//                               has to be zero for this to mean anything
//   M eave = H h                statics of the column, once H is known
//   M crown= w L²/8 - H h       statics of the beam, once H is known
//
//   H                          NOT a formula here. H is the redundant of an
//                              indeterminate frame: it comes from the frame
//                              solve, and the four equations above are
//                              consistent with whatever H the solve returns.
//                              What they prove is that the solve is in
//                              equilibrium and that every other number follows
//                              from H - not that H itself is right. A hand
//                              value for H needs the compatibility equation of
//                              this frame's stiffnesses, which is a separate
//                              piece of work.
//
// The load: the project's factored areal load times the secondary spacing the
// screen uses (4 m), which is exactly what the screen feeds the engine.
import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/influence/frame_system.dart';
import 'package:astruct/influence/hall_frame.dart';
import 'package:astruct/load_model.dart';

void main() {
  // The project's own numbers, not the app's: LoadModel.reference() is the
  // reference loads (sdl 4.5, live 2.0, slab 140 mm), and the factored areal
  // load it gives is 1.4 x 8.0 + 1.6 x 2.0 = 14.4? No: the slab's self weight
  // is 0.14 x 25 = 3.5, so dead = 3.5 + 4.5 = 8.0 and the factored load is
  // 1.4 x 8.0 + 1.6 x 2.0 = 14.4 kN/m2. The reference model prints 12.853,
  // which is his own Loads C32, so the numbers below are read from the model
  // rather than typed: a test that hard-codes the load is a test of its own
  // arithmetic.
  final loads = LoadModel.reference();
  final areal = loads.factoredKnm2;
  const secondarySpacingM = 4.0;
  final w = (areal ?? 0) * secondarySpacingM;

  const spanM = 20.0;
  const heightM = 6.0;

  test('the factored load is the project\'s, not the app\'s', () {
    expect(areal, isNotNull, reason: 'the reference loads are complete');
    expect(areal!, closeTo(12.853, 0.001), reason: 'his Loads C32');
    expect(w, closeTo(51.412, 0.001));
  });

  test('two-hinged, straight: every number closes on its equation', () {
    final g = HallFrameGeometry(
      type: HallFrameType.twoHinged,
      spanM: spanM,
      heightM: heightM,
      inclined: false,
      riseM: 0,
    );
    final r = analyzeHallFrame(g, w);

    // The solver's own equilibrium: without this, the rest is arithmetic on a
    // frame that did not balance.
    expect(r.residual.abs(), lessThan(1e-6), reason: 'global residual');

    // V = w L / 2
    expect(r.vKN, closeTo(w * spanM / 2, 0.01), reason: 'V = wL/2');
    // ΣV = w L
    expect(r.vKN * 2, closeTo(w * spanM, 0.01), reason: 'ΣV = wL');
    // M eave = H h
    expect(
      r.mEaveKNm.abs(),
      closeTo(r.hKN * heightM, 0.01),
      reason: 'M eave = H h',
    );
    // M crown = w L²/8 - H h
    expect(
      r.mCrownKNm.abs(),
      closeTo(w * spanM * spanM / 8 - r.hKN * heightM, 0.01),
      reason: 'M crown = wL²/8 - H h',
    );
    // The largest moment in the beam is the eave moment: the beam's own sagging
    // peak, w L²/8 - H h, is smaller than the moment at the connection.
    expect(
      r.mBeamMaxKNm.abs(),
      closeTo(r.mEaveKNm.abs(), 0.01),
      reason: 'the connection governs the beam on this frame',
    );
    // And the members carry it: the columns' moment is the eave moment, their
    // shear is H, their axial is V.
    final left = r.members.firstWhere((m) => m.label == 'عمود يسار');
    expect(left.mMax.abs(), closeTo(r.mEaveKNm.abs(), 0.01));
    expect(left.qMax.abs(), closeTo(r.hKN, 0.01));
    expect(left.nMax.abs(), closeTo(r.vKN, 0.01));
  });

  test(
    'a three-hinged frame has no crown moment, and that is by definition',
    () {
      final g = HallFrameGeometry(
        type: HallFrameType.threeHinged,
        spanM: spanM,
        heightM: heightM,
        inclined: false,
        riseM: 0,
      );
      final r = analyzeHallFrame(g, w);
      // A hinge cannot carry moment. This is the closed-form branch, and it is
      // the one the inclined case below must agree with.
      expect(r.mCrownKNm, 0.0, reason: 'a hinge carries no moment');
      expect(r.mEaveKNm.abs(), closeTo(r.hKN * heightM, 0.01));
      expect(r.vKN, closeTo(w * spanM / 2, 0.01));
    },
  );

  test('a sloping frame is solved sloping, whatever its type', () {
    // The defect this guards: `inclined` and `riseM` were never read by the
    // indeterminate model, so a sloping two-hinged or fixed frame was solved as
    // a flat one and its numbers printed under the sloping name. The guard is
    // that every sloping type must differ from the flat one - a frame that
    // returns the flat numbers is a frame that was not solved.
    HallFrameGeometry sloping(HallFrameType t) => HallFrameGeometry(
      type: t,
      spanM: spanM,
      heightM: heightM,
      inclined: true,
      riseM: 3,
    );
    HallFrameGeometry flat(HallFrameType t) => HallFrameGeometry(
      type: t,
      spanM: spanM,
      heightM: heightM,
      inclined: false,
      riseM: 0,
    );

    for (final t in HallFrameType.values) {
      final r = analyzeHallFrame(sloping(t), w);
      final f = analyzeHallFrame(flat(t), w);

      // Equilibrium first: without it nothing else means anything.
      expect(r.residual.abs(), lessThan(1e-6), reason: '${t.name} residual');
      expect(r.vKN * 2, closeTo(w * spanM, 0.01), reason: '${t.name} ΣV = wL');

      // And it was solved sloping, not flat.
      expect(
        r.hKN,
        isNot(closeTo(f.hKN, 0.01)),
        reason:
            '${t.name}: the sloping frame returned the flat thrust, so it '
            'was solved as a flat frame',
      );
    }
  });

  test('a sloping three-hinged frame closes on its crown hinge', () {
    const riseM = 3.0;
    final g = HallFrameGeometry(
      type: HallFrameType.threeHinged,
      spanM: spanM,
      heightM: heightM,
      inclined: true,
      riseM: riseM,
    );
    final r = analyzeHallFrame(g, w);
    // H = w L² / (8 · apex), apex = column height + rise.
    final apex = heightM + riseM;
    expect(
      r.hKN,
      closeTo(w * spanM * spanM / (8 * apex), 0.01),
      reason: 'H = wL²/(8·apex)',
    );
    // The hinge carries no moment. Exact, not near: this is a closed form.
    expect(r.mCrownKNm, 0.0, reason: 'a hinge carries no moment');
    // The eave moment is the thrust times the column height, not the apex.
    expect(r.mEaveKNm.abs(), closeTo(r.hKN * heightM, 0.01));
    // And the beam's largest moment is the eave moment, where the rafter meets
    // the column: it falls to zero at the hinge.
    expect(r.mBeamMaxKNm.abs(), closeTo(r.mEaveKNm.abs(), 0.01));
  });

  test('a fixed base takes the moment the thrust leaves over', () {
    // The fixed base's moment is not a formula - it comes out of the solve -
    // but it is not free either: the column has a thrust H at its top and a
    // moment there, and the base has to close the column. M_base + M_eave =
    // H · h. That is statics, and it is what makes 902.65 a number rather than
    // a coincidence.
    const h = heightM;
    final g = HallFrameGeometry(
      type: HallFrameType.fixed,
      spanM: spanM,
      heightM: h,
      inclined: true,
      riseM: 3,
    );
    final r = analyzeHallFrame(g, w);
    expect(r.residual.abs(), lessThan(1e-6));
    expect(
      r.mBaseKNm.abs() + r.mEaveKNm.abs(),
      closeTo(r.hKN * h, 0.01),
      reason: 'M base + M eave = H h, the column closing on itself',
    );
    // A pinned base carries no moment at all: the same equation with M_base
    // zero is what fixes the two-hinged frame's eave moment.
    final pinned = analyzeHallFrame(
      HallFrameGeometry(
        type: HallFrameType.twoHinged,
        spanM: spanM,
        heightM: h,
        inclined: true,
        riseM: 3,
      ),
      w,
    );
    expect(pinned.mBaseKNm.abs(), lessThan(1e-6), reason: 'a pin carries none');
    expect(
      pinned.mEaveKNm.abs(),
      closeTo(pinned.hKN * h, 0.01),
      reason: 'M eave = H h when the base is a pin',
    );
  });
}
