// The dowel's anchorage is computed in the state its bar is in.
//
// cl 4-2-5-1-1, Eq [4-66] on printed p.4-50: L_d = alpha beta eta (f_y/gamma_s)
// / (4 f_bu) x phi, with f_bu = 0.30 sqrt(f_cu/gamma_c) on p.4-51. Table (4-8)
// on p.4-53 gives beta 0.75 for a deformed bar in tension and 0.45 in
// compression, and the minimum of cl 4-2-5-1-ج on p.4-51 is max(40 phi, 300)
// for a deformed bar.
//
// The two routes, by hand, at f_y 420, gamma_s 1.15, f_cu 30, gamma_c 1.5:
//   f_bu        = 0.30 x sqrt(30/1.5)      = 1.34164 N/mm2
//   4 f_bu                                 = 5.36656
//   f_y/gamma_s = 420/1.15                 = 365.217
//   L_d/phi     = 365.217 / 5.36656        = 68.05
//   tension     = 0.75 x 68.05             = 51.04 phi  -> 816.6 mm at phi 16
//                 and Table (4-9) at f_cu 30 is 50 phi, scaled off f_y 400 to
//                 420: 50 x 1.05 = 52.5 phi -> 840 mm, which is the larger of
//                 the two, so the table governs the tension route at 840 mm.
//   compression = 0.45 x 68.05             = 30.62 phi  -> 489.9 mm, below the
//                                            40 phi floor, so the floor's
//                                            640 mm governs.
//
// The old code passed tension: false on every footing, so every dowel was
// anchored on the compression route and a footing whose load fell outside the
// kern was given 640 mm where the clause asks for 816.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/footing_engine.dart';

FootingResult design({required double mxKNm, double puKN = 800}) =>
    FootingsDesign(
      FootingsConfig(
        qAllow: 250,
        // The founding depth is required and has no default: without it the
        // design refuses and every read here throws Bad state. 1.5 m is the
        // sample's own, the same the other footing fixtures are built on.
        foundingDepth: 1.5,
        exposureClass: 1,
        fcu: 30,
        fy: 420,
        serviceRatio: 1.4,
        correctedCover: true,
      ),
      [
        FootingInput(
          code: 'C1',
          type: FootingType.interior,
          puKN: puKN,
          columnBMm: 400,
          columnHMm: 400,
          mxKNm: mxKNm,
          myKNm: 0,
          dowelCount: 8,
        ),
      ],
    ).results.single;

void main() {
  test(
    'the same footing anchors in compression inside the kern and in '
    'tension outside it, and the two lengths are the clause\'s two betas',
    () {
      final concentric = design(mxKNm: 0);
      final eccentric = design(mxKNm: 600);

      // Same column, same bars, same grade: only the state differs.
      expect(concentric.dowelInTension, isFalse);
      expect(eccentric.dowelInTension, isTrue);

      // The compression route: 30.62 phi is under the floor, so 40 phi governs.
      expect(concentric.anchorageMm, 40 * 16);
      // The tension route: the equation gives 51.04 phi = 816.6 mm and Table
      // (4-9) gives 52.5 phi = 840 mm, so 840 is what the bar is given.
      expect(eccentric.anchorageMm, 840.0);

      // The difference is the whole point of the two routes.
      expect(eccentric.anchorageMm - concentric.anchorageMm, greaterThan(150));
    },
  );

  test('the compression length is the floor, not the bond equation', () {
    final concentric = design(mxKNm: 0);
    // The equation would give 30.62 phi = 489.9 mm. If this ever equals that,
    // the floor has been dropped and the bar is being under-anchored.
    expect(concentric.anchorageMm, isNot(closeTo(30.62 * 16, 5)));
    expect(concentric.anchorageMm, 40 * 16);
    expect(concentric.anchorageRoute, contains('compression'));
    expect(concentric.anchorageRoute, contains('4-2-5-1'));
  });

  test('an unknown state is not a concentric one: it takes tension and says '
      'it assumed it', () {
    // No axial load means no eccentricity to measure. Zero over zero is not a
    // concentric footing, and the engine must not read it as one.
    expect(
      dowelAnchorsInTension(puKN: 0, eccentricityMm: 0, halfKernMm: 0.3),
      isTrue,
    );
    // Known states, both sides of the kern.
    expect(
      dowelAnchorsInTension(puKN: 800, eccentricityMm: 0.10, halfKernMm: 0.3),
      isFalse,
    );
    expect(
      dowelAnchorsInTension(puKN: 800, eccentricityMm: 0.50, halfKernMm: 0.3),
      isTrue,
    );
  });
}
