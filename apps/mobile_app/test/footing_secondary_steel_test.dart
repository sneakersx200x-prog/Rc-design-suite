import 'package:flutter_test/flutter_test.dart';

import 'package:astruct/footing_engine.dart';

import 'footing_fixture.dart';

// 6-7-1 item 3, p.6-69: the shrinkage and temperature steel is 0.10 % and not
// less than 20 % of the main steel. The engine holds each direction to a
// quarter of the other, which is stricter than the clause.
//
// The clamp is tested directly, on hand-made areas, and not through a design:
// no footing the engine produces reaches a 4:1 ratio between its two
// directions - measured over eight of them, from a 150 mm column to a 10000 mm
// one, the ratio converges on about 3.5 - so a test that walked a design would
// pass with the rule deleted. That is what this file replaces.
void main() {
  test('the secondary direction is raised to a quarter of the main', () {
    final (b, l) = quarterOfEachOther(1000, 200);
    expect(b, 1000, reason: 'the main direction is not moved');
    expect(l, 250, reason: '200 is below a quarter of 1000, so it is raised');
  });

  test('a secondary already above the quarter is left alone', () {
    final (b, l) = quarterOfEachOther(1000, 400);
    expect(b, 1000);
    expect(l, 400, reason: 'a quarter of 1000 is 250, and 400 is above it');
  });

  test('the rule works in either direction', () {
    final (b, l) = quarterOfEachOther(200, 1000);
    expect(l, 1000, reason: 'the main is the larger, whichever side it is on');
    expect(b, 250);
  });

  test('equal areas are untouched', () {
    final (b, l) = quarterOfEachOther(1071, 1071);
    expect(b, 1071);
    expect(l, 1071);
  });

  test('every footing the engine designs obeys the quarter', () {
    for (final d in [sampleFootings(), hisFootings()]) {
      for (final r in d.results) {
        expect(r.asL, greaterThanOrEqualTo(r.asB / 4 - 1e-9));
        expect(r.asB, greaterThanOrEqualTo(r.asL / 4 - 1e-9));
      }
    }
  });
}
