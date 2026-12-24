// The shear limit a slab is judged against is the one the page prints.
//
// Both engines reported q_cu = 0.12 sqrt(fcu/gamma_c) once the demand passed
// 0.16 sqrt(fcu/gamma_c). The verdict was unchanged - a demand over 0.16 is over
// 0.12 as well - but the number on the page was not the clause's limit, and a
// reader comparing demand against 0.12 sees a failure worse than the truth.
//
// 0.16 is the solid-slab value in this code; 0.12 is the beam value.

import 'package:flutter_test/flutter_test.dart';
import 'package:astruct/slab_engine.dart';
import 'package:astruct/slab_two_way.dart';

void main() {
  const fcu = 30.0;
  final limit = 0.16 * _sqrt(fcu / 1.5);

  test('a one-way section over the limit still prints the limit it failed', () {
    // Heavy enough that q exceeds 0.16 sqrt(fcu/gamma_c).
    final heavy = designOneWayPanel(
      spanM: 4,
      otherSpanM: 1.2,
      wu: 400,
      fcu: fcu,
      fy: 400,
      thickness: 140,
      cover: 20,
      barDiameter: 10,
      continuity: 2,
    );
    expect(heavy.q, greaterThan(limit));
    expect(heavy.qcu, closeTo(limit, 1e-9));
  });

  test('a one-way section under the limit prints the same limit', () {
    final light = designOneWayPanel(
      spanM: 4,
      otherSpanM: 1.2,
      wu: 5,
      fcu: fcu,
      fy: 400,
      thickness: 140,
      cover: 20,
      barDiameter: 10,
      continuity: 2,
    );
    expect(light.q, lessThan(limit));
    expect(light.qcu, closeTo(limit, 1e-9));
  });

  test('the two-way engine reports the same limit either side of it', () {
    final light = designTwoWaySolid(
      shortSpan: 5,
      longSpan: 6,
      wuKnm2: 6,
      wDeadKnm2: 4,
      wLiveKnm2: 2,
      fcu: fcu,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    )!;
    expect(light.qcu, closeTo(limit, 1e-9));

    final heavy = designTwoWaySolid(
      shortSpan: 5,
      longSpan: 6,
      wuKnm2: 400,
      wDeadKnm2: 200,
      wLiveKnm2: 100,
      fcu: fcu,
      fy: 400,
      coverMm: 20,
      barMm: 10,
      shortContinuity: 1,
      longContinuity: 1,
      thicknessOverrideMm: 140,
    )!;
    expect(heavy.qcu, closeTo(limit, 1e-9));
  });
}

double _sqrt(double v) {
  var g = v > 1 ? v / 2 : 1.0;
  for (var i = 0; i < 60; i++) {
    g = 0.5 * (g + v / g);
  }
  return g;
}
