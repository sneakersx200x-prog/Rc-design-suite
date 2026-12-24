// The two-way engine returns no design for a panel it cannot build. It used to
// return one anyway, with a zero or negative effective depth, and the sheet
// printed steel areas from it, which reads as a pass.
//
// The engine's signature changed to `TwoWayDesign?` for this. Nothing else in
// the app is affected: every caller that could get a null already refused the
// panel for its own reason (see the `durabilityCoverMm` guard in
// `slab_thickness_path.dart`, which returns no thickness for the same kind of
// impossible input).
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_two_way.dart';

void main() {
  TwoWayDesign? design(
    double thickness, {
    double cover = 25,
    double bar = 16,
  }) => designTwoWaySolid(
    shortSpan: 4,
    longSpan: 5,
    wuKnm2: 12,
    wDeadKnm2: 7,
    wLiveKnm2: 3,
    fcu: 30,
    fy: 400,
    coverMm: cover,
    barMm: bar,
    shortContinuity: 2,
    longContinuity: 2,
    thicknessOverrideMm: thickness,
  );

  test('thickness 0 returns null: there is no slab to design', () {
    expect(design(0), isNull);
  });

  test('thickness 100 with cover 25 and bar 16 is designed', () {
    // 100 - 25 - 8 = 67 mm in the short direction, 100 - 25 - 16 - 8 = 51 mm in
    // the long one. The guard must not fire on a thin but buildable panel: it is
    // a depth test, not a thickness floor. The floor is the code's, and it is
    // applied further down, from the clause's own numbers.
    final d = design(100);
    expect(d, isNotNull);
    expect(d!.dShortMm, closeTo(67, 1e-9));
    expect(d.dLongMm, closeTo(51, 1e-9));
  });

  test('thickness 45 with cover 25 and bar 16 has no effective depth', () {
    // 25 + 16 + 8 = 49 mm of cover and steel, so a 45 mm slab has no concrete
    // above the steel. It returns null rather than a design with d = -4.
    expect(design(45), isNull);
  });

  test('the boundary is exactly cover + bar + half bar', () {
    expect(design(49), isNull);
    expect(design(50), isNotNull);
  });

  test('a negative thickness returns null', () {
    expect(design(-20), isNull);
  });

  test('a zero span returns null', () {
    final d = designTwoWaySolid(
      shortSpan: 0,
      longSpan: 5,
      wuKnm2: 12,
      wDeadKnm2: 7,
      wLiveKnm2: 3,
      fcu: 30,
      fy: 400,
      coverMm: 25,
      barMm: 16,
      shortContinuity: 2,
      longContinuity: 2,
    );
    expect(d, isNull);
  });

  test('zero fcu or fy returns null', () {
    TwoWayDesign? withMaterials(double fcu, double fy) => designTwoWaySolid(
      shortSpan: 4,
      longSpan: 5,
      wuKnm2: 12,
      wDeadKnm2: 7,
      wLiveKnm2: 3,
      fcu: fcu,
      fy: fy,
      coverMm: 25,
      barMm: 16,
      shortContinuity: 2,
      longContinuity: 2,
      thicknessOverrideMm: 140,
    );
    expect(withMaterials(0, 400), isNull);
    expect(withMaterials(30, 0), isNull);
    expect(withMaterials(30, 400), isNotNull);
  });
}
