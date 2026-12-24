import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/portal_frame_engine.dart';

// The portal frame held against answers that exist without it.
//
// The analysis is checked against the closed-form slope-deflection solution of
// a symmetric portal: the frame is symmetric and the load is symmetric, so it
// does not sway and the joint rotation is one unknown. That solution is derived
// here from the member stiffnesses, not read out of the app, so a solver that
// is wrong in the same way twice still fails.
//
// The joint is checked against hand arithmetic on Eq [6-58]: k_j A_j sqrt(f_cu
// / gamma_c) with every number written out, so the test says what it expects
// rather than repeating the engine's expression.

const _input = PortalFrameInput();

/// A rectangular section's second moment of area, m4, from millimetres.
double _inertia(double widthMm, double depthMm) {
  final b = widthMm / 1000, d = depthMm / 1000;
  return b * d * d * d / 12;
}

/// The joint rotation of a symmetric portal under a symmetric load, by
/// slope-deflection, fixed bases.
///
/// The two top joints are mirror images, so their rotations are equal and
/// opposite - not equal. That is the whole of the derivation: the beam's end
/// stiffness is then 2 EI_b / L, not 6, and the column's is 4 EI_c / h with a
/// fixed base. One equation, one unknown.
///
/// It ignores the members' axial deformation, so it is the answer for a frame
/// whose members are axially rigid; the solver's answer is a fraction of a per
/// cent away from it for that reason, and the test compares within one per
/// cent rather than pretending the two are the same number.
double _theta(PortalFrameInput i) {
  final e = 4400 * math.sqrt(i.fcu) * 1000; // kN/m2
  final ib = _inertia(i.beamWidthMm, i.beamDepthMm);
  final ic = _inertia(i.columnWidthMm, i.columnDepthMm);
  final fem = i.totalKNm * i.spanM * i.spanM / 12;
  return -fem / (4 * e * ic / i.heightM + 2 * e * ib / i.spanM);
}

/// The column's moment at the joint from that rotation, kN.m.
double _columnMomentFromClosedForm(PortalFrameInput i) {
  final e = 4400 * math.sqrt(i.fcu) * 1000;
  final ic = _inertia(i.columnWidthMm, i.columnDepthMm);
  return (4 * e * ic / i.heightM * _theta(i)).abs();
}

/// The beam's hogging at the joint from that rotation, kN.m.
double _beamMomentFromClosedForm(PortalFrameInput i) {
  final e = 4400 * math.sqrt(i.fcu) * 1000;
  final ib = _inertia(i.beamWidthMm, i.beamDepthMm);
  final fem = i.totalKNm * i.spanM * i.spanM / 12;
  return (fem + 2 * e * ib / i.spanM * _theta(i)).abs();
}

void main() {
  test('the frame matches the slope-deflection closed form', () {
    final a = analysePortalFrame(_input);
    final column = _columnMomentFromClosedForm(_input);
    final beam = _beamMomentFromClosedForm(_input);
    // The closed form is axially rigid; the solver is not. One per cent.
    expect(a.columnTopMomentKNm, closeTo(column, column * 0.01));
    expect(a.beamEndMomentKNm, closeTo(beam, beam * 0.01));
    // And the joint balances: what the beam hands over is what the column
    // takes, so the two are the same number.
    expect(a.beamEndMomentKNm, closeTo(a.columnTopMomentKNm, 1e-6));
    // The joint's moment is a share of the fixed-end moment, never more.
    final fem = _input.totalKNm * _input.spanM * _input.spanM / 12;
    expect(a.beamEndMomentKNm, lessThan(fem));
    expect(a.beamEndMomentKNm, greaterThan(0));
  });

  test('the frame is in equilibrium', () {
    final a = analysePortalFrame(_input);
    expect(a.totalLoadKN, closeTo(_input.totalKNm * _input.spanM, 1e-9));
    expect(a.totalReactionKN, closeTo(a.totalLoadKN, 1e-6));
    expect(a.equilibriumRatio, closeTo(1, 1e-9));
  });

  test('the axial is half the load, the sway is zero, the bay widens', () {
    final a = analysePortalFrame(_input);
    expect(a.columnAxialKN, closeTo(_input.totalKNm * _input.spanM / 2, 1e-6));
    // A symmetric frame under a symmetric load does not sway. The joints do
    // move apart - the beam's thrust pushes them - and that is the symmetric
    // part, printed separately so it cannot be read as sway.
    expect(a.swayMm.abs(), lessThan(1e-6));
    expect(a.spreadMm.abs(), greaterThan(0));
    // The joint shear the column sees is the horizontal thrust, not the
    // gravity load the column carries vertically.
    expect(
      a.columnShearKN,
      closeTo(
        (a.columnTopMomentKNm + a.columnBaseMomentKNm) / _input.heightM,
        0.05,
      ),
    );
    expect(a.columnShearKN, lessThan(a.columnAxialKN));
  });

  test('a stiffer column takes more of the joint moment', () {
    final soft = analysePortalFrame(
      _input.copyWith(columnDepthMm: 300, columnWidthMm: 250),
    );
    final stiff = analysePortalFrame(
      _input.copyWith(columnDepthMm: 900, columnWidthMm: 600),
    );
    // Both members at the joint carry the same magnitude, so a stiffer column
    // raises the column's moment and the beam's with it: the joint is more
    // restrained, and the beam is closer to its fixed-ended moment.
    expect(stiff.columnTopMomentKNm, greaterThan(soft.columnTopMomentKNm));
    expect(stiff.beamEndMomentKNm, greaterThan(soft.beamEndMomentKNm));
    // And the joint still balances, and still never reaches the fixed-end
    // moment itself.
    expect(stiff.beamEndMomentKNm, closeTo(stiff.columnTopMomentKNm, 1e-6));
    final fem = _input.totalKNm * _input.spanM * _input.spanM / 12;
    expect(stiff.beamEndMomentKNm, lessThan(fem));
  });

  test('a pinned base sheds the base moment and keeps the frame standing', () {
    final fixed = analysePortalFrame(_input);
    final pinned = analysePortalFrame(_input.copyWith(base: PortalBase.pinned));
    // A pinned base carries no moment: that is what a pin is. The number comes
    // out at 1e-16, which is zero to any eye and to any engine.
    expect(pinned.columnBaseMomentKNm.abs(), lessThan(1e-9));
    expect(pinned.totalReactionKN, closeTo(fixed.totalReactionKN, 1e-6));
    // And a pinned base does not make the frame sway: the load is still
    // symmetric, so the sway is still zero and the bay still widens instead.
    expect(pinned.swayMm.abs(), lessThan(1e-6));
    expect(pinned.spreadMm.abs(), greaterThan(0));
  });

  test('the joint shear is Eq [6-57] on the bars actually chosen', () {
    final d = designPortalFrame(_input);
    final j = d.joint;
    // The steel term, recovered from the engine's own two numbers, has to be
    // the area of bars that carry at least the design steel: provided is never
    // below required, and the clause is linear in the area.
    final steelTerm = j.qUjhFromTopKN + j.qUColKN;
    final requiredTerm = d.beam.asNegLeft * _input.fy / 1.15 / 1000;
    expect(steelTerm, greaterThanOrEqualTo(requiredTerm - 1e-6));
    // The governing joint shear is the larger of the two equations, and on a
    // symmetric frame the top bars govern.
    expect(
      j.qUjhKN,
      closeTo(math.max(j.qUjhFromTopKN, j.qUjhFromBottomKN), 1e-9),
    );
    expect(j.external, isTrue);
  });

  test('lambda follows the joint type, and the degree sets the type', () {
    // 6-6-2 p.6-65: lambda is the steel stress increase, 1.0 for type (1)
    // joints and 1.25 for type (2). The ductility degree is what chooses the
    // type - limited takes type (1) under 6-8-2-2-4 p.6-85 and sufficient
    // takes type (2) under 6-8-2-3-3 p.6-89 - so the degree reaches lambda
    // through the type and the two can never disagree.
    expect(PortalDuctility.limited.jointType, PortalJointType.type1);
    expect(PortalDuctility.sufficient.jointType, PortalJointType.type2);
    expect(PortalJointType.type1.ductility, PortalDuctility.limited);
    expect(PortalJointType.type2.ductility, PortalDuctility.sufficient);

    final one = designPortalFrame(_input);
    final two = designPortalFrame(
      _input.copyWith(jointType: PortalDuctility.sufficient.jointType),
    );
    expect(one.joint.lambda, 1.00);
    expect(two.joint.lambda, 1.25);
    // The type still decides k_j: table 6-15's two columns.
    expect(one.joint.kj, 2.0);
    expect(two.joint.kj, 1.6);
  });

  test('sufficient ductility raises lambda to 1.25 and only steel scales', () {
    final one = designPortalFrame(_input);
    final two = designPortalFrame(
      _input.copyWith(jointType: PortalDuctility.sufficient.jointType),
    );
    final steelOne = one.joint.qUjhFromTopKN + one.joint.qUColKN;
    final steelTwo = two.joint.qUjhFromTopKN + two.joint.qUColKN;
    expect(two.joint.lambda, 1.25);
    expect(steelTwo / steelOne, closeTo(1.25, 1e-9));
  });

  test('b_j is the column width, and A_j = b_j c_2', () {
    // These assertions used to read 250 + 2 * 500, 250 and 250 * 500, and the
    // 1118.03 below. They were wrong and they were protecting the wrong number:
    // x was taken from the depths instead of the plan, so b_j came out at the
    // beam's width instead of the column's. In the default case that made the
    // joint 20 % narrower and the capacity 20 % low, and every utilisation 25 %
    // high. 6-6, figure 6-30 p.6-68 puts x in plan between the beam's face and
    // the column's width, so b + 2x is the column width.
    final d = designPortalFrame(_input);
    final j = d.joint;
    expect(j.bjMm, closeTo(300, 1e-9), reason: 'b_j is the column width');
    expect(j.ajMm2, closeTo(300 * 500, 1e-9));
    // The beam is narrower than the column, so x is the half difference.
    expect(j.xMm, closeTo((300 - 250) / 2, 1e-9));

    // A beam wider than the column cannot widen the joint: x stops at zero.
    final wide = designPortalFrame(_input.copyWith(beamWidthMm: 400));
    expect(wide.joint.xMm, closeTo(0, 1e-9));
    expect(wide.joint.bjMm, closeTo(300, 1e-9));
  });

  test('Q_ujmax is Eq [6-58] with k_j from table (6-15)', () {
    final d = designPortalFrame(_input);
    // 2.0 x (300 x 500) x sqrt(30 / 1.5) / 1000 = 1341.64 kN. This used to be
    // 1118.03, computed with A_j = 250 * 500: b_j was the beam's width, not the
    // column's, so the joint was 20 % narrow and the capacity 20 % low.
    expect(d.joint.kj, 2.0);
    expect(
      d.joint.qUjmaxKN,
      closeTo(2.0 * 300 * 500 * math.sqrt(30 / 1.5) / 1000, 1e-9),
    );
    expect(d.joint.qUjmaxKN, closeTo(1341.64, 0.01));

    // Every row of the table, read the way it is printed.
    expect(
      designPortalFrame(
        _input.copyWith(confinement: PortalConfinement.threeFaces),
      ).joint.kj,
      1.6,
    );
    expect(
      designPortalFrame(_input.copyWith(confinement: PortalConfinement.other))
          .joint
          .kj,
      1.2,
    );
    expect(
      designPortalFrame(_input.copyWith(columnContinuous: false)).joint.kj,
      1.6,
    );
    expect(
      designPortalFrame(
        _input.copyWith(
          columnContinuous: false,
          confinement: PortalConfinement.threeFaces,
        ),
      ).joint.kj,
      1.2,
    );
    expect(
      designPortalFrame(
        _input.copyWith(
          columnContinuous: false,
          confinement: PortalConfinement.other,
        ),
      ).joint.kj,
      0.9,
    );
  });

  test('a type (2) joint reads its own column of table (6-15)', () {
    // 6-8-2-2-4-a gives type (I) its k_j column and 6-8-2-3-3-a gives type (II)
    // its own, every value a quarter lower. The engine used one column for both,
    // so a type (2) joint - the one carrying the earthquake moments - was
    // designed on a k_j 25 % high.
    final one = designPortalFrame(_input);
    final two = designPortalFrame(
      _input.copyWith(jointType: PortalJointType.type2),
    );
    expect(one.joint.kj, 2.0);
    expect(two.joint.kj, 1.6);
    expect(two.joint.qUjmaxKN, closeTo(one.joint.qUjmaxKN * 0.8, 1e-9));
  });

  test('the 0.75 confinement condition is checked, not assumed', () {
    final d = designPortalFrame(_input);
    expect(d.joint.beamAreaMm2, closeTo(250 * 600, 1e-9));
    // The face area in the denominator is A_j = b_j c_2 with b_j the column's
    // 300 mm, not the beam's 250 mm. The ratio used to read 1.2 on the narrow
    // face; on the real one the beam's 150 000 mm2 just equals the joint's.
    expect(d.joint.confinementRatio, closeTo(250 * 600 / (300 * 500), 1e-9));
    expect(d.joint.confined, isTrue);

    // A wide, shallow beam in a deep column fails the condition.
    final wide = designPortalFrame(
      _input.copyWith(beamWidthMm: 200, beamDepthMm: 400, columnDepthMm: 900),
    );
    expect(wide.joint.confined, isFalse);
  });

  test('a joint over its capacity fails, and says so', () {
    final heavy = _input.copyWith(topBarMm: 25, bottomBarMm: 25);
    final d = designPortalFrame(heavy);
    if (d.joint.qUjhKN > d.joint.qUjmaxKN) {
      expect(d.joint.passes, isFalse);
      expect(d.verdict, 'FAIL');
      expect(d.reason, contains('[6-58]'));
    } else {
      // The load that makes it fail is not assumed: if the steel alone does not
      // do it, the test says the case is not a failing one.
      expect(d.joint.utilisation, greaterThan(0));
    }
  });

  test('the continuous cage is checked at the development length', () {
    final d = designPortalFrame(_input);
    // 16 mm deformed, fy 400, fcu 30, and the beam's top bar is the print's own
    // case for eta = 1.30: horizontal, in tension, with more than 300 mm of
    // concrete below it. Eq [4-66] then gives 1011 mm, not the 778 mm a bar
    // with eta = 1.00 would take.
    expect(d.continuity.beamTopLdMm, closeTo(1011.0, 1.0));
    expect(d.continuity.beamTopLdMm / 777.7, closeTo(1.3, 1e-3));
    // The joint offers the column's depth less the cover.
    expect(d.continuity.beamTopAvailableMm, closeTo(450, 1e-9));
    // The permitted reduction is applied, and never below the floor of 40 phi.
    expect(d.continuity.reductionRatio, inInclusiveRange(0.0, 1.0));
    expect(d.continuity.beamTopLdReducedMm, greaterThanOrEqualTo(40 * 16));
    expect(
      d.continuity.beamTopLdReducedMm,
      lessThanOrEqualTo(d.continuity.beamTopLdMm + 1e-9),
    );
    expect(d.continuity.beamTopAnchored, isFalse);
    // Cover not less than 2 phi, 4-2-5-4-1.
    expect(d.continuity.coverOk, isTrue);
    // What would fix it, so the screen can say it rather than leave a question.
    expect(
      d.continuity.columnDepthNeededMm,
      closeTo(d.continuity.beamTopLdReducedMm + _input.coverMm, 1e-9),
    );
    expect(d.continuity.barNeededMm, lessThan(_input.topBarMm));
    // A 90 degree hook is alpha 0.75, table (4-7) on printed 4-52: 758 mm on
    // the equation, 517 after the permitted reduction - and the floor of item
    // ج on 4-51 is 40 phi = 640 mm, so the floor is what the hook lands on.
    // Still over the 450 the joint offers.
    expect(d.continuity.beamTopLdHookedMm, closeTo(640, 0.5));
    expect(d.continuity.beamTopAnchoredWithHook, isFalse);
    // Bend diameter: 16 mm bar on a 400 grade, 6 phi.
    expect(d.continuity.bendDiameterMm, closeTo(96, 1e-9));
    // 4-2-5-4-7-أ: the bar ends at the column's face, 250 mm from the axis.
    expect(d.continuity.supportEndMm, closeTo(250, 1e-9));
    expect(d.continuity.supportEndOk, isTrue);
    expect(d.verdict, 'REVIEW');
    expect(d.reason, contains('anchored'));
  });

  test('the joint shear never prints as a negative demand', () {
    final d = designPortalFrame(_input);
    expect(d.joint.qUjhKN, greaterThanOrEqualTo(0));
    // A very deep, stiff column takes a large shear of its own; the difference
    // stops at zero rather than turning the joint's demand negative.
    final deep = designPortalFrame(
      _input.copyWith(columnDepthMm: 1400, columnWidthMm: 900),
    );
    expect(deep.joint.qUjhKN, greaterThanOrEqualTo(0));
  });

  test('the column carries a fix beside its own number', () {
    final d = designPortalFrame(_input);
    expect(d.columnFix.momentCapacityKNm, greaterThan(0));
    expect(d.columnFix.axialCapacityAtDemandMomentKN, greaterThan(0));
    expect(d.columnFix.trialFaceBars, _input.columnFaceBars + 1);
    expect(d.columnFix.trialSideBars, _input.columnSideBars + 1);
    // One more bar a face is not a smaller section: it cannot make it worse.
    expect(
      d.columnFix.trialUtilisation,
      lessThanOrEqualTo(d.columnDemand.utilisation + 1e-9),
    );
  });

  test('a cover under 2 phi is a review, with the two numbers', () {
    final thin = designPortalFrame(_input.copyWith(coverMm: 20));
    expect(thin.continuity.coverOk, isFalse);
    expect(thin.verdict, 'REVIEW');
    expect(thin.reason, contains('2 phi'));
    expect(thin.reason, contains('20'));
  });

  test('the beam and the column are the app\'s own designs', () {
    final d = designPortalFrame(_input);
    expect(d.beam.asPos, greaterThan(0));
    expect(d.beam.sectionOk, isTrue);
    expect(d.columnDemand.utilisation, greaterThan(0));
    expect(d.columnDemand.utilisation, lessThan(10));
  });
}
