// The minimum-steel floor of clause 6-2-1-2-3 (ص.٦-٦), in both slab engines.
//
// The clause gives 0.15% of the gross concrete section at fcu 30 and 0.18% at
// fcu 40, linear between, against a 0.6/fy floor. The one-way engine carried
// the increment as 0.003 per MPa, ten times too big: at fcu 35 it asked 1.65%
// where the clause asks 0.165%, which on a 140 mm slab is 2310 mm²/m against
// 231. The clamp hid it at fcu 30, which is what the slab screen hardcoded, so
// nothing showed until an engineer typed a higher grade.
//
// Both ratios are of the actual concrete section, Ac, which for a metre strip is
// 1000 t. The engine took them against d1 = d - phi, as the sheet's cells did
// before the workbook side corrected the same clause in build b499j; the app and
// the sheet now read it the same way.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

const t = 140.0;

PanelResult oneWay(double fcu, {double fy = 400}) => designOneWayPanel(
  spanM: 6,
  otherSpanM: 1.5,
  wu: 12,
  fcu: fcu,
  fy: fy,
  thickness: t,
  cover: 20,
  barDiameter: 10,
  continuity: 1,
);

TwoWayDesign twoWay(double fcu, {double fy = 400}) => designTwoWaySolid(
  shortSpan: 5,
  longSpan: 6,
  wuKnm2: 12,
  wDeadKnm2: 6,
  wLiveKnm2: 3,
  fcu: fcu,
  fy: fy,
  coverMm: 20,
  barMm: 10,
  shortContinuity: 1,
  longContinuity: 1,
  thicknessOverrideMm: t,
)!;

void main() {
  // 0.15%, 0.165%, 0.18% of a 1000 x 140 strip.
  const gross = 1000 * t;

  for (final (fcu, rho) in [(30.0, 0.0015), (35.0, 0.00165), (40.0, 0.0018)]) {
    test(
      'one-way As,min at fcu $fcu is ${rho * 100}% of the gross section',
      () {
        final asMin = oneWay(fcu).asMinPerMetreMm2;
        expect(asMin, closeTo(rho * gross, 0.5));
        // And not the d1 reading, which is 157.5 against 210 at fcu 30.
        expect(asMin, isNot(closeTo(0.0015 * 1000 * 105, 0.5)));
      },
    );

    test(
      'two-way As,min at fcu $fcu is ${rho * 100}% of the gross section',
      () {
        expect(twoWay(fcu).asMinPerMetreMm2, closeTo(rho * gross, 0.5));
      },
    );
  }

  test('the 0.6/fy floor still governs on its own at a low grade', () {
    // 0.6 x 140000 / 280 = 300, above every percentage term at these grades.
    final floor = 0.6 * gross / 280;
    expect(oneWay(30, fy: 280).asMinPerMetreMm2, closeTo(floor, 0.5));
    expect(twoWay(30, fy: 280).asMinPerMetreMm2, closeTo(floor, 0.5));
    expect(floor, greaterThan(0.0015 * gross));

    // At fy 400 the two readings are equal, which is why the d-versus-t error
    // was invisible at the default inputs. At fy 280 it is 27.3%: the wrong
    // area gives 0.6 x 1000 x 105 / 280 = 225 against 300.
    expect(floor / (0.6 * 1000 * 105 / 280), closeTo(1.333, 0.001));
    expect(
      oneWay(30, fy: 280).asMinPerMetreMm2,
      greaterThan(0.6 * 1000 * 105 / 280),
    );
    expect(
      twoWay(30, fy: 280).asMinPerMetreMm2,
      greaterThan(0.6 * 1000 * 105 / 280),
    );
  });

  test('the grade does not change the floor below fcu 30 or above 40', () {
    expect(
      oneWay(25).asMinPerMetreMm2,
      closeTo(oneWay(30).asMinPerMetreMm2, 0.5),
    );
    expect(
      oneWay(45).asMinPerMetreMm2,
      closeTo(oneWay(40).asMinPerMetreMm2, 0.5),
    );
    expect(
      twoWay(25).asMinPerMetreMm2,
      closeTo(twoWay(30).asMinPerMetreMm2, 0.5),
    );
    expect(
      twoWay(45).asMinPerMetreMm2,
      closeTo(twoWay(40).asMinPerMetreMm2, 0.5),
    );
  });
}
