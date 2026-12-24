import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/portal_frame_engine.dart';
import 'package:astruct/portal_frame_influence.dart';

// The moving load and the load path, held against answers that exist without
// them.
//
// The influence line and the load distribution are both built on a second way
// of solving the same frame: the beam cut into segments at the load boundaries
// instead of one member carrying a uniform load. That split is exact, so the
// symmetric case has to come out at the numbers the rigid-frame engine already
// prints - if it does not, one of the two is wrong and neither is a check on
// the other.
//
// The influence line is then held against the slope-deflection solution of the
// same portal under a single point load at midspan, derived here from the
// member stiffnesses rather than read out of the app.

const _input = PortalFrameInput(fcu: 30, fy: 400);

double _inertia(double widthMm, double depthMm) {
  final b = widthMm / 1000, d = depthMm / 1000;
  return b * d * d * d / 12;
}

/// The hogging at the joint of a symmetric portal with a point load P at
/// midspan, by slope-deflection: the fixed-end moment of a central point load
/// is P L / 8, and the two top joints rotate equally and oppositely, so the
/// beam's end stiffness is 2 EI_b / L.
double _midspanPointHogging(PortalFrameInput i, double p) {
  final e = 4400 * math.sqrt(i.fcu) * 1000;
  final ib = _inertia(i.beamWidthMm, i.beamDepthMm);
  final ic = _inertia(i.columnWidthMm, i.columnDepthMm);
  final fem = p * i.spanM / 8;
  final theta = -fem / (4 * e * ic / i.heightM + 2 * e * ib / i.spanM);
  return (fem + 2 * e * ib / i.spanM * theta).abs();
}

void main() {
  test('the segmented solve reproduces the single-member engine', () {
    final engine = analysePortalFrame(_input);
    final split = solvePortalFrame(
      _input,
      udls: [
        PortalUdl(0, _input.spanM, _input.deadKNm),
        PortalUdl(0, _input.spanM, _input.liveKNm),
      ],
    );
    expect(split.leftAxialKN, closeTo(engine.columnAxialKN, 1e-6));
    expect(
      split.leftAxialKN,
      closeTo(_input.totalKNm * _input.spanM / 2, 1e-6),
    );
    // The joint's hogging, positive at both ends.
    expect(split.beamLeftHoggingKNm, closeTo(engine.beamEndMomentKNm, 1e-6));
    expect(split.beamRightHoggingKNm, closeTo(engine.beamEndMomentKNm, 1e-6));
    expect(
      split.columnTopMomentKNm.abs(),
      closeTo(engine.columnTopMomentKNm, 1e-6),
    );
    expect(split.totalReactionKN, closeTo(split.totalLoadKN, 1e-9));
  });

  test('a load on one half is carried by that half column, not by both', () {
    final d = portalLoadDistribution(_input);
    expect(d.symmetric.leftShare, closeTo(0.5, 1e-6));
    expect(d.symmetric.rightShare, closeTo(0.5, 1e-6));
    expect(d.liveLeft.leftKN, greaterThan(d.liveLeft.rightKN));
    expect(d.liveRight.rightKN, greaterThan(d.liveRight.leftKN));
    // Symmetry: the two half-loaded cases are mirror images.
    expect(d.liveLeft.leftKN, closeTo(d.liveRight.rightKN, 1e-6));
    expect(d.liveLeft.rightKN, closeTo(d.liveRight.leftKN, 1e-6));
    // Equilibrium in every case.
    for (final c in d.cases) {
      expect(c.solve.totalReactionKN, closeTo(c.loadKN, 1e-6));
    }
    // The full-span case hides the split: the loaded column's share rises above
    // half once the live load sits on its own half, even though the full-span
    // case still governs the absolute axial because it carries more load.
    expect(d.imbalance, greaterThan(0));
    expect(d.liveLeft.leftShare, greaterThan(0.5));
    expect(d.liveRight.rightShare, greaterThan(0.5));
    expect(d.governingLeftKN, greaterThanOrEqualTo(d.symmetric.leftKN));
  });

  test('the reactions of the unit load always add up to one', () {
    final il = portalInfluenceLines(_input, steps: 24);
    expect(il.stable, isTrue);
    for (var i = 0; i < il.positions.length; i++) {
      expect(
        il.leftReaction.values[i] + il.rightReaction.values[i],
        closeTo(1.0, 1e-6),
        reason: 'at x = ${il.positions[i]}',
      );
    }
    // A unit load over the left column is carried by the left column. Not
    // exactly: the joint moments give the beam a small end shear, so about a
    // thousandth reaches the far column. The line is checked to that, not to a
    // rounded 1 and 0 that the frame does not produce.
    expect(il.leftReaction.values.first, closeTo(1.0, 2e-3));
    expect(il.rightReaction.values.first, closeTo(0.0, 2e-3));
    expect(il.leftReaction.values.last, closeTo(0.0, 2e-3));
    expect(il.rightReaction.values.last, closeTo(1.0, 2e-3));
    // Halfway, the frame is symmetric and the load splits in two.
    final mid = il.positions.length ~/ 2;
    expect(il.leftReaction.values[mid], closeTo(0.5, 1e-3));
  });

  test('the influence lines are symmetric about the bay', () {
    final il = portalInfluenceLines(_input, steps: 20);
    final n = il.positions.length;
    for (var i = 0; i < n; i++) {
      final j = n - 1 - i;
      expect(
        il.leftReaction.values[i],
        closeTo(il.rightReaction.values[j], 1e-6),
        reason: 'reactions at ${il.positions[i]}',
      );
      expect(
        il.midspanMoment.values[i],
        closeTo(il.midspanMoment.values[j], 1e-5),
        reason: 'midspan moment at ${il.positions[i]}',
      );
    }
  });

  test('the midspan moment peaks at midspan and matches slope-deflection', () {
    final il = portalInfluenceLines(_input, steps: 20);
    final mid = il.positions.length ~/ 2;
    expect(il.positions[mid], closeTo(_input.spanM / 2, 1e-9));
    // The peak of the line is at the middle of the bay.
    expect(il.midspanMoment.xAtMaxValue, closeTo(_input.spanM / 2, 1e-9));

    // The ordinate there is the sagging of the frame under a 1 kN point load at
    // midspan: half the bay from the reaction, less the hogging at the joint.
    final hogging = _midspanPointHogging(_input, 1);
    final expected = _input.spanM / 4 - hogging;
    expect(
      il.midspanMoment.values[mid],
      closeTo(expected, expected.abs() * 0.01),
    );
    // And the joint's own line at midspan is that hogging.
    expect(il.jointMoment.values[mid], closeTo(hogging, hogging * 0.01));
  });

  test('a unit load anywhere on the bay opens the joint moment', () {
    final il = portalInfluenceLines(_input, steps: 16);
    for (final v in il.jointMoment.values) {
      expect(v, greaterThan(0));
    }
    for (final v in il.columnMoment.values) {
      expect(v, greaterThan(0));
    }
    // The joint line is a magnitude: it never turns into a sagging moment at
    // the far end of the bay, which is what the raw end forces would show.
    expect(il.jointMoment.minValue, greaterThan(0));
  });
}
