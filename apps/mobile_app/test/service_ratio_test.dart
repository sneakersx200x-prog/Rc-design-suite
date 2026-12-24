// The service-to-factored ratio is computed from the project's own loads.
//
// Footings!B9 = MIN(Tables!C101, Loads!C32 / Loads!C35): the sheet divides the
// ultimate floor load by the service floor load and caps it at 1.5. The app
// carried the number that division gave on one project - 1.44496908375492 - as
// a constant. That is a computed value frozen: right until the dead/live split
// changes, and then silently wrong.
import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/loads_engine.dart';

LoadsResult loads({
  required double dead,
  required double live,
  double tSlab = 140,
}) => computeLoads(
  LoadsInputs(
    gConc: 25,
    tSlab: tSlab,
    finishes: dead,
    plaster: 0,
    partitions: 0,
    extra: 0,
    roofFinishes: 0,
    live: live,
    roofLive: 0,
    gammaD: 1.4,
    gammaL: 1.6,
  ),
);

void main() {
  test('the ratio is the loads themselves, divided', () {
    final l = loads(dead: 2, live: 3);
    final r = serviceRatioOf(l)!;
    expect(r.raw, closeTo(l.ultimateFloor / l.service, 1e-12));
    expect(r.capped, isFalse);
    expect(r.ratio, closeTo(r.raw, 1e-12));
  });

  test('two different dead/live splits give two different ratios', () {
    final deadHeavy = serviceRatioOf(loads(dead: 8, live: 1))!;
    final liveHeavy = serviceRatioOf(loads(dead: 1, live: 8))!;
    expect(deadHeavy.ratio, isNot(closeTo(liveHeavy.ratio, 1e-6)));
    // A live-heavy floor is pushed further by its factor, so its ratio is
    // larger: that is the whole reason the ratio cannot be a constant.
    expect(liveHeavy.ratio, greaterThan(deadHeavy.ratio));
  });

  test('the cap names itself when it binds, and does not when it does not', () {
    final capped = serviceRatioOf(loads(dead: 0, live: 100))!;
    expect(capped.raw, greaterThan(ServiceRatio.cap));
    expect(capped.capped, isTrue);
    expect(capped.ratio, closeTo(ServiceRatio.cap, 1e-12));

    final free = serviceRatioOf(loads(dead: 8, live: 1))!;
    expect(free.capped, isFalse);
  });

  test('no service load means no ratio, not a division by zero', () {
    expect(serviceRatioOf(loads(dead: 0, live: 0, tSlab: 0)), isNull);
  });
}
