// The saw-tooth: a section of two thicknesses, and the steel counted per step.
//
// The saw-tooth is not a waist slab with another weight rule. Its soffit falls
// to t2 at every riser and returns to t1 at every nose, so the section that is
// designed is the average of the two, t_av = (t1 + t2) / 2, its weight is
// counted per step, and its steel is the reference's five marks. These tests
// hold the arithmetic to that, and hold the drawing to a stepped soffit: the
// failure they exist to prevent is a saw-tooth's marks on a waist slab's
// section.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/stair_detailing.dart';
import 'package:astruct/stair_drawings.dart';
import 'package:astruct/stair_engine.dart';
import 'package:astruct/stair_space.dart';

const _base = StairInput(
  fy: 400,
  fcu: 25,
  coverMm: 20,
  type: StairType.sawTooth,
  toothNoseMm: 150,
  toothRiserMm: 210,
);

StairDetail _detail([StairInput? base, StairSpaceInput? space]) {
  final s = space ?? const StairSpaceInput();
  return StairDetailer.detail(
    spaceInput: s,
    base: base ?? _base,
    space: StairSpaceSolver.solve(s),
  );
}

void main() {
  test('the section is designed on t_av, the average of t1 and t2', () {
    final input = _base.copyWith(goingMm: 300, riserMm: 175);
    final r = StairEngine.run(input);
    expect(r.designThicknessMm, closeTo(180, 1e-9));
    // The effective depth is measured from t_av, not from either thickness and
    // not from the waist field, which a saw-tooth does not use.
    expect(r.effectiveDepthMm, closeTo(180 - 20 - 12 / 2, 1e-9));
    // Move t2 up and the section deepens: the design reads the pair.
    final deeper = StairEngine.run(input.copyWith(toothRiserMm: 250));
    expect(deeper.designThicknessMm, closeTo(200, 1e-9));
    expect(
      deeper.effectiveDepthMm,
      greaterThan(r.effectiveDepthMm),
      reason: 'a thicker tooth is a deeper section',
    );
    expect(
      deeper.asRequired,
      lessThanOrEqualTo(r.asRequired + 1e-9),
      reason: 'more depth never asks for more steel',
    );
  });

  test('the weight is counted per step, on the slope length of one step', () {
    final r = StairEngine.run(_base.copyWith(goingMm: 300, riserMm: 175));
    final slope = (300 * 300 + 175 * 175) / 1.0;
    final sMm = slope > 0 ? _sqrt(300 * 300 + 175 * 175) : 0.0;
    final expected = 24 * (180 / 1000) * sMm / 300;
    expect(r.selfWeightKnm2, closeTo(expected, 1e-9));
    // Per step, per metre of width: the average thickness times the slope
    // length of one step.
    expect(
      r.selfWeightPerStepKnm,
      closeTo(24 * (180 / 1000) * sMm / 1000, 1e-9),
    );
    // A waist slab has no per-step weight: its weight is per square metre of
    // slope, and a zero here is the honest answer rather than a number that
    // looks like one.
    final waist = StairEngine.run(
      _base.copyWith(type: StairType.waistSlab, thicknessMm: 150),
    );
    expect(waist.selfWeightPerStepKnm, 0);
  });

  test('a saw-tooth with no t1 or t2 is refused by name', () {
    final noTeeth = _base.copyWith(toothNoseMm: 0, toothRiserMm: 0);
    expect(noTeeth.missing.join(' '), contains('t1'));
    final d = _detail(noTeeth);
    expect(d.refused, isTrue);
    expect(d.refusal, contains('t1'));
    expect(d.marks, isEmpty);
  });

  test('the marks are the reference\'s five, not the waist slab\'s seven', () {
    final d = _detail();
    expect(d.marks.map((m) => m.mark), ['T1', 'T2', 'T3', 'T4', 'T5', 'T6']);
    expect(d.type, StairType.sawTooth);
    for (final m in d.marks) {
      expect(m.count, greaterThan(0));
      expect(m.cutLengthMm, greaterThan(0));
      expect(m.source, isNotEmpty);
    }
  });

  test('T1 is two bars per step, and T4 is two hangers per riser', () {
    final d = _detail();
    final t1 = d.marks.firstWhere((m) => m.mark == 'T1');
    final t4 = d.marks.firstWhere((m) => m.mark == 'T4');
    // Two bars a step means the bars sit at half a going across the width.
    expect(t1.spacingMm, closeTo(d.space.treadMm / 2, 1e-9));
    // Two hangers for every riser the stair has, and no more.
    expect(t4.count, 2 * d.space.risersTotal);
    expect(t4.diameterMm, 10);
    // A hanger is the tooth's own depth less the cover at both faces.
    expect(t4.cutLengthMm, closeTo(d.designThicknessMm - 2 * d.coverMm, 1e-9));
  });

  test('the distribution is the greater of the reference and the code', () {
    // 5 phi 8/m is 251 mm2/m; 0.0015 b t_av passes it once t_av is over 168.
    final thin = _detail(_base.copyWith(toothNoseMm: 120, toothRiserMm: 160));
    final thick = _detail(_base.copyWith(toothNoseMm: 200, toothRiserMm: 260));
    final thinDist = thin.marks.firstWhere((m) => m.mark == 'T3');
    final thickDist = thick.marks.firstWhere((m) => m.mark == 'T3');
    expect(thinDist.areaPerMetre, greaterThanOrEqualTo(251 - 1e-6));
    expect(
      thickDist.areaPerMetre,
      greaterThan(thinDist.areaPerMetre),
      reason: 'once the code minimum governs, a deeper tooth asks for more',
    );
    final check = thick.checks.firstWhere(
      (c) => c.name == 'Distribution steel, saw-tooth',
    );
    expect(check.passes, isTrue);
    expect(check.detail, contains('0.0015'));
    expect(check.tag, StairTag.codeVerified);
  });

  test(
    'the tooth is thickest at the riser, and a pair the wrong way fails',
    () {
      expect(
        _detail().checks
            .firstWhere((c) => c.name == 'The tooth is thickest at the riser')
            .passes,
        isTrue,
      );
      final upsideDown = _detail(
        _base.copyWith(toothNoseMm: 260, toothRiserMm: 180),
      );
      expect(
        upsideDown.checks
            .firstWhere((c) => c.name == 'The tooth is thickest at the riser')
            .passes,
        isFalse,
      );
    },
  );

  test('the side view draws a stepped soffit, not a straight plate', () {
    final d = _detail();
    final side = StairDrawing.sideView(d);
    // Every tooth has a segment that is neither horizontal nor vertical: the
    // inclined underside of the step. A straight plate would have one.
    var inclined = 0;
    for (final s in side.segs) {
      final dx = (s.b.x - s.a.x).abs();
      final dy = (s.b.y - s.a.y).abs();
      if (dx > 1 && dy > 1) inclined++;
    }
    final goings = d.space.totalRisers - 1;
    expect(
      inclined,
      greaterThanOrEqualTo(goings),
      reason: 'one inclined soffit segment per going',
    );
    expect(side.note, contains('t_av'));
    // And the waist slab still draws its single straight soffit: the branch is
    // a branch, not a replacement.
    final waist = _detail(
      _base.copyWith(type: StairType.waistSlab, thicknessMm: 150),
    );
    final waistSide = StairDrawing.sideView(waist);
    expect(waistSide.note, isNot(contains('t_av')));
  });
}

double _sqrt(double v) {
  var x = v;
  for (var i = 0; i < 40; i++) {
    x = 0.5 * (x + v / x);
  }
  return x;
}
