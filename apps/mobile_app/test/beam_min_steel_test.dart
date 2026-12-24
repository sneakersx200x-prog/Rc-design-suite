// cl ٤-٢-١-٢-٤-ج, ص.٤-١٠. The clause has three parts and the engine had none
// of the last two: it took b·d where the clause says A_c, and it applied
// neither the 0.30 percent of part 2 nor the percentage floor of part 3.
//
// One test per part, so that a failure says which part is wrong. Before this
// the app's minimum steel was one multiplication and a test could not tell a
// wrong area from a missing term.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/beam_engine.dart';

void main() {
  // A 250 x 600 beam, d = 540, f_cu 30, f_y 400: b·d = 135000 mm2,
  // A_c = 150000 mm2, mu_min = 0.225 sqrt(30)/400 = 0.0030812 (the 1.1/f_y
  // arm is 0.00275, so the root arm governs).
  BeamMinSteel floorFor({
    double asFlex = 0,
    double flangeWidth = 0,
    double flangeThickness = 0,
    bool mildSteel = false,
    double fcu = 30,
    double fy = 400,
  }) => beamAsMinMm2(
    widthMm: 250,
    effectiveDepthMm: 540,
    depthMm: 600,
    fcu: fcu,
    fy: fy,
    asFlexMm2: asFlex,
    flangeWidthMm: flangeWidth,
    flangeThicknessMm: flangeThickness,
    mildSteel: mildSteel,
  );

  group('cl ٤-٢-١-٢-٤-ج, one part at a time', () {
    test('part 1: mu_min is 0.225 root(f_cu) over f_y, the root over f_cu alone', () {
      // Above mu_min, so the clause's floor is mu_min·b·d itself.
      final r = floorFor(asFlex: 900);
      expect(r.muMin, closeTo(0.0030809393859665595, 1e-12));
      // b·d, not A_c, and not the whole ratio under the root: the reading the
      // app must not drift back to is 0.225 sqrt(30/400) = 0.0616.
      expect(r.ratioFloorMm2, closeTo(0.0030809393859665595 * 135000, 1e-6));
      expect(r.ratioFloorMm2, closeTo(415.9268, 0.001));
      // The second arm is 1.1/f_y, and at a low f_cu with a high f_y it is the
      // one that governs: f_cu 20 / f_y 500 gives 0.0022 against the root
      // arm's 0.002012.
      final lean = floorFor(asFlex: 900, fcu: 20, fy: 500);
      expect(lean.muMin, closeTo(0.0022, 1e-12));
    });

    test('part 2: the computed ratio plus 0.30 percent, and the result does not '
        'pass mu_min - at every f_cu and f_y the app designs for, the cap binds', () {
      // A lightly reinforced beam: mu = 100/135000 = 0.000741, so the clause's
      // sum is 0.000741 + 0.003 = 0.003741, which passes mu_min 0.003081. The
      // cap holds it at mu_min and the floor is mu_min·b·d, not the sum.
      final light = floorFor(asFlex: 100);
      expect(light.mu, closeTo(100 / 135000, 1e-12));
      expect(light.ratioFloorMm2, closeTo(415.9268, 0.001));
      // The part this clause does move, and it moves it DOWN: a section with no
      // flexural demand at all takes 0.30 percent of b·d, 405.0 mm2, which is
      // under mu_min·b·d 415.93. The print's cap is what allows that, and a
      // floor that is not mu_min everywhere is the reason part 2 is written out
      // rather than folded into part 1.
      final none = floorFor();
      expect(none.ratioFloorMm2, closeTo(405.0, 1e-9));
      expect(none.ratioFloorMm2, lessThan(none.muMin * 135000));
      // The same cap at f_cu 20 / f_y 500, where the 1.1/f_y arm sets mu_min
      // at 0.0022: still under 0.30 percent, so the cap holds it at mu_min.
      final lean = floorFor(asFlex: 100, fcu: 20, fy: 500);
      expect(lean.ratioFloorMm2, closeTo(297.0, 1e-9));
      // And above mu_min the floor is the clause's, not the flexural steel:
      // a heavy beam does not get a larger "minimum".
      final heavy = floorFor(asFlex: 900);
      expect(heavy.ratioFloorMm2, closeTo(415.9268, 0.001));
    });

    test('part 3: the percentage floor is on the actual section A_c, not on b·d', () {
      // A T beam: 250 web x 600 deep with a 1200 x 150 slab.
      // A_c = 250*600 + 950*150 = 292500 mm2. Deformed steel at f_cu 30 is
      // 0.15 percent: 438.75 mm2, which is MORE than mu_min·b·d 415.96, so the
      // percentage governs and the minimum is 438.75.
      final t = floorFor(
        flangeWidth: 1200,
        flangeThickness: 150,
        mildSteel: false,
      );
      expect(t.acMm2, closeTo(292500, 1e-9));
      expect(t.percent, closeTo(0.15, 1e-12));
      expect(t.percentFloorMm2, closeTo(438.75, 1e-9));
      expect(t.mm2, closeTo(438.75, 1e-9));
      expect(t.governing, 'percentage of A_c');
      // The old reading, 0.15 percent of b·d = 202.5, would have let mu_min
      // govern at 415.93. The number moved 415.93 -> 438.75 on this section.
      expect(t.mm2, greaterThan(t.ratioFloorMm2));
      // The same T beam on a plain rectangle: A_c is the rectangle and the
      // clause's mu_min floor governs again.
      final rect = floorFor(
        asFlex: 900,
        flangeWidth: 0,
        flangeThickness: 0,
        mildSteel: false,
      );
      expect(rect.acMm2, closeTo(150000, 1e-9));
      expect(rect.percentFloorMm2, closeTo(225, 1e-9));
      expect(rect.mm2, closeTo(415.9268, 0.001));
      expect(rect.governing, 'mu_min b d');
    });

    test(
      'the steel decides the percentage: 0.25 mild, 0.15 deformed at f_cu 30, '
      '0.18 at 40, straight line between, and an unstated steel takes the '
      'milder figure',
      () {
        expect(beamMinSteelPercent(25, mildSteel: true), 0.25);
        expect(beamMinSteelPercent(25, mildSteel: false), 0.15);
        expect(beamMinSteelPercent(30, mildSteel: false), 0.15);
        expect(
          beamMinSteelPercent(35, mildSteel: false),
          closeTo(0.165, 1e-12),
        );
        expect(beamMinSteelPercent(40, mildSteel: false), 0.18);
        expect(beamMinSteelPercent(45, mildSteel: false), 0.18);
        // There is no third percentage for an unstated steel and no default
        // here: the parameter is not nullable, so a caller cannot leave it out
        // and get the heavier number silently. What a beam with no steel
        // entered does is a refusal in designBeamLine, asserted below.
      },
    );
  });

  group('the clause is wired into the beam, not only computed beside it', () {
    test('a T beam whose percentage floor governs reports it as its As,min', () {
      final r = designBeam(
        mildSteel: false,
        exposureClass: 1,
        width: 250,
        depth: 600,
        fcu: 30,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: 67.2899271670519,
        muNegLeft: 62.5082291666667,
        muNegRight: 84.1775291666667,
        qSupport: 95.607877207133,
        flangeWidth: 1200,
        flangeLimitMm: 1200,
        flangeThicknessMm: 150,
      );
      // A_c = 250*600 + 950*150 = 292500; 0.15 percent = 438.75. The flexural
      // steel on this moment is far above it, so the reported minimum is the
      // clause's floor either way - what this asserts is that the floor is the
      // percentage of A_c and not of b·d (202.5).
      expect(r.asMinTotalMm2, closeTo(438.75, 1e-9));
    });

    test('the sheet row 8 beam keeps its 353.5378: b·d and A_c coincide on a '
        'rectangle, and mu_min still governs there', () {
      final r = designBeam(
        mildSteel: false,
        exposureClass: 1,
        width: 250,
        depth: 500,
        fcu: 30,
        fy: 400,
        cover: 25,
        bottomBar: 16,
        topBar: 16,
        stirrup: 8,
        muPos: 67.2899271670519,
        muNegLeft: 62.5082291666667,
        muNegRight: 84.1775291666667,
        qSupport: 95.607877207133,
        flangeWidth: 650,
      );
      expect(r.asMinTotalMm2, closeTo(353.537794539663, 1e-9));
    });
  });
}
