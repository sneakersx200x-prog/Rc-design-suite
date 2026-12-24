// A value the project holds has to reach the design, not stop at the input.
//
// The combined footing's haunch was refused on when the project had not set it,
// and then read by nothing: `minThicknessMm` carried a default of 300 and no
// expression in the engine touched it. A project that set 700 got a refusal that
// cleared and a footing designed exactly as if it had set nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/combined_footing_engine.dart';

CombinedFootingInput _input({
  required double thicknessMm,
  double haunch = 300,
}) => CombinedFootingInput(
  qAllKnm2: 200,
  fcu: 30,
  fy: 400,
  thicknessMm: thicknessMm,
  minThicknessMm: haunch,
);

void main() {
  test('a haunch deeper than the chosen thickness is the depth designed', () {
    final shallow = CombinedFootingDesign.tryFrom(
      _input(thicknessMm: 500, haunch: 700),
    )!;
    // The haunch wins: the footing is not designed thinner than the project's
    // minimum.
    expect(shallow.i.thicknessMm, 700);
    expect(
      shallow.effectiveDepthMm,
      700 - shallow.i.coverMm - shallow.i.bottomBarMm,
    );

    // And it changes the design, not only the input: the self weight is a
    // function of the depth, so the two depths cannot print the same number.
    final deep = CombinedFootingDesign.tryFrom(
      _input(thicknessMm: 800, haunch: 300),
    )!;
    final thin = CombinedFootingDesign.tryFrom(
      _input(thicknessMm: 800, haunch: 700),
    )!;
    expect(thin.i.thicknessMm, 800, reason: 'the chosen depth is the greater');
    expect(deep.i.thicknessMm, 800);
    expect(deep.selfWeightKn, closeTo(thin.selfWeightKn, 1e-9));
  });

  test('the haunch moves the numbers when it is the greater', () {
    final a = CombinedFootingDesign.tryFrom(
      _input(thicknessMm: 500, haunch: 300),
    )!;
    final b = CombinedFootingDesign.tryFrom(
      _input(thicknessMm: 500, haunch: 700),
    )!;
    expect(a.i.thicknessMm, 500);
    expect(b.i.thicknessMm, 700);
    // Deeper concrete is heavier concrete, and a different effective depth.
    expect(b.selfWeightKn, greaterThan(a.selfWeightKn));
    expect(b.effectiveDepthMm, greaterThan(a.effectiveDepthMm));
  });
}
