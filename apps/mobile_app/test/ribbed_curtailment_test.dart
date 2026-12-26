import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/ribbed_slab.dart';

// The note on curtailment in 6-2-2-4 is not read in this app. What the app
// computes is the bar count, the development length it already has, and a
// cut-off point only where the moment along the span is known. A two-way panel
// has no moment diagram along the span, so it claims no cut-off at all rather
// than cutting bars on a diagram it does not have.
void main() {
  RibCurtailment? cut({
    required bool oneWay,
    required bool continuous,
    double asMm2 = 200,
    double wu = 12.85,
  }) => ribCurtailment(
    asRequiredMm2: asMm2,
    barMm: 12,
    spanMm: 5000,
    wuKnm2: wu,
    ribSpacingM: 0.5,
    ribWidthMm: 120,
    depthMm: 300,
    coverMm: 25,
        stirrupMm: 8,
    fy: 400,
    fcu: 30,
    oneWay: oneWay,
    continuous: continuous,
  );

  test('a two-way or continuous panel claims no cut-off', () {
    for (final c in [
      cut(oneWay: false, continuous: false)!,
      cut(oneWay: true, continuous: true)!,
    ]) {
      expect(c.cutOffFromFaceMm, isNull);
      expect(c.caveat, contains('6-2-2-4'));
      expect(c.developmentMm, greaterThan(0));
      expect(c.barsToSupport, c.barsRequired);
    }
  });

  test('a one-way simply supported rib gets a cut-off past the development', () {
    // Four bars for 400 mm2, two of which run to the support: the other two
    // stop where those two can still carry the moment.
    // A heavy load so the two bars that run on are not enough at mid-span: the
    // other two stop where the demand drops to what those two carry.
    final c = cut(oneWay: true, continuous: false, asMm2: 400, wu: 20)!;
    expect(c.cutOffFromFaceMm, isNotNull);
    expect(c.cutOffFromFaceMm!, greaterThan(c.developmentMm));
    expect(c.cutOffFromFaceMm!, lessThanOrEqualTo(5000));
    expect(c.barsToSupport, lessThan(c.barsRequired));
    // ignore: avoid_print
    print(
      'CUT bars=${c.barsRequired} toSupport=${c.barsToSupport} '
      'ld=${c.developmentMm.toStringAsFixed(0)} '
      'cut=${c.cutOffFromFaceMm!.toStringAsFixed(0)}',
    );
  });

  test('more steel asks for more bars, and the bars are whole bars', () {
    final light = cut(oneWay: true, continuous: false, asMm2: 120)!;
    final heavy = cut(oneWay: true, continuous: false, asMm2: 400)!;
    expect(heavy.barsRequired, greaterThan(light.barsRequired));
    expect(light.barsRequired, greaterThan(0));
  });
}
